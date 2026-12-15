//! Bounded, incremental directory traversal for the explicit file chooser.
//! No global index, no writes, no symlink traversal, no dependency on rg/fzf.
const std = @import("std");

pub const max_files = 100_000;
pub const max_path_bytes = 16 * 1024 * 1024;
pub const max_depth = 64;
pub const max_preview_bytes = 12 * 1024;

pub fn skip_directory(name: []const u8) bool {
    if (name.len == 0 or name[0] == '.') return true;
    for ([_][]const u8{ "node_modules", "__pycache__", "venv", "site-packages", "AppData", "zig-cache", "zig-out" }) |excluded| {
        if (std.ascii.eqlIgnoreCase(name, excluded)) return true;
    }
    return false;
}

pub const Scanner = struct {
    a: std.mem.Allocator,
    root_dir: std.Io.Dir,
    frame: ?Frame = null,
    pending: std.ArrayList(Pending) = .empty,
    next_dir: usize = 0,
    pending_bytes: usize = 0,
    paths: std.ArrayList([]const u8) = .empty,
    path_bytes: usize = 0,
    limited: bool = false,
    skipped: usize = 0,
    const Pending = struct { path: []u8, depth: usize };
    const Frame = struct { dir: std.Io.Dir, iter: std.Io.Dir.Iterator, prefix: []u8, depth: usize };

    pub fn init(a: std.mem.Allocator, io: std.Io, directory: []const u8) !Scanner {
        return initAt(a, io, std.Io.Dir.cwd(), directory);
    }
    fn initAt(a: std.mem.Allocator, io: std.Io, parent: std.Io.Dir, directory: []const u8) !Scanner {
        const dir = try parent.openDir(io, directory, .{ .iterate = true, .follow_symlinks = false });
        var self: Scanner = .{ .a = a, .root_dir = dir };
        errdefer self.deinit(io);
        try self.enqueue("", 0);
        return self;
    }
    fn enqueue(self: *Scanner, path: []const u8, depth: usize) !void {
        // Bound directory bookkeeping even for trees containing no files.
        if (self.pending.items.len >= max_files or self.pending_bytes + path.len > max_path_bytes) {
            self.limited = true;
            return;
        }
        const owned = try self.a.dupe(u8, path);
        errdefer self.a.free(owned);
        try self.pending.append(self.a, .{ .path = owned, .depth = depth });
        self.pending_bytes += path.len;
    }
    fn closeFrame(self: *Scanner, io: std.Io) void {
        if (self.frame) |frame| {
            frame.dir.close(io);
            self.a.free(frame.prefix);
            self.frame = null;
        }
    }
    fn openNext(self: *Scanner, io: std.Io) !void {
        const pending = self.pending.items[self.next_dir];
        self.next_dir += 1;
        self.pending_bytes -= pending.path.len;
        // Open every component without following symlinks, including if a
        // directory was replaced between discovering it and visiting it.
        var dir = try self.root_dir.openDir(io, ".", .{ .iterate = true, .follow_symlinks = false });
        errdefer dir.close(io);
        var components = std.mem.tokenizeAny(u8, pending.path, if (@import("builtin").os.tag == .windows) "/\\" else "/");
        while (components.next()) |component| {
            const child = try dir.openDir(io, component, .{ .iterate = true, .follow_symlinks = false });
            dir.close(io);
            dir = child;
        }
        self.frame = .{ .dir = dir, .iter = dir.iterate(), .prefix = pending.path, .depth = pending.depth };
    }
    pub fn deinit(self: *Scanner, io: std.Io) void {
        self.closeFrame(io);
        self.root_dir.close(io);
        for (self.pending.items[self.next_dir..]) |pending| self.a.free(pending.path);
        self.pending.deinit(self.a);
        for (self.paths.items) |path| self.a.free(path);
        self.paths.deinit(self.a);
    }
    /// A step is bounded by visited entries and directory opens. The FIFO
    /// visits every shallower directory before descending to the next level.
    pub fn step(self: *Scanner, io: std.Io, budget: usize) !bool {
        for (0..budget) |_| {
            if (self.frame == null) {
                if (self.next_dir == self.pending.items.len) return true;
                const pending = self.pending.items[self.next_dir];
                self.openNext(io) catch {
                    self.a.free(pending.path);
                    self.skipped += 1;
                };
                continue;
            }
            const frame = &self.frame.?;
            const entry = frame.iter.next(io) catch {
                self.skipped += 1;
                self.closeFrame(io);
                continue;
            } orelse {
                self.closeFrame(io);
                continue;
            };
            if (entry.kind != .directory and entry.kind != .file) continue;
            if (!std.unicode.utf8ValidateSlice(entry.name)) continue;
            if (std.mem.indexOfAny(u8, entry.name, "\x00\x1b\n\r\t") != null) continue;
            if (entry.kind == .directory and (skip_directory(entry.name) or frame.depth + 1 >= max_depth)) continue;
            const path = if (frame.prefix.len == 0) try self.a.dupe(u8, entry.name) else try std.fs.path.join(self.a, &.{ frame.prefix, entry.name });
            if (entry.kind == .directory) {
                defer self.a.free(path);
                try self.enqueue(path, frame.depth + 1);
            } else {
                if (self.paths.items.len >= max_files or self.path_bytes + path.len > max_path_bytes) {
                    self.a.free(path);
                    self.limited = true;
                    self.closeFrame(io);
                    return true;
                }
                errdefer self.a.free(path);
                try self.paths.append(self.a, path);
                self.path_bytes += path.len;
            }
        }
        return self.frame == null and self.next_dir == self.pending.items.len;
    }
};

/// Avoid decoding arbitrary binary or terminal control data. A truncated UTF-8
/// code point at the byte limit is trimmed, not replaced with malformed bytes.
pub fn preview_text(bytes: []const u8, truncated: bool) ?[]const u8 {
    for (bytes) |b| if (b == 127 or (b < 32 and b != '\n' and b != '\r' and b != '\t')) return null;
    if (std.unicode.utf8ValidateSlice(bytes)) return bytes;
    if (truncated) {
        for (1..4) |n| {
            if (n > bytes.len) break;
            if (std.unicode.utf8ValidateSlice(bytes[0 .. bytes.len - n])) return bytes[0 .. bytes.len - n];
        }
    }
    return null;
}

test "scanner skips hidden caches and symlinks, includes normal subdirectories and dotfiles" {
    const a = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "course/sub");
    try tmp.dir.createDirPath(io, "course/.venv");
    try tmp.dir.writeFile(io, .{ .sub_path = "course/sub/example.py", .data = "print(1)" });
    try tmp.dir.writeFile(io, .{ .sub_path = "course/.venv/hidden.py", .data = "" });
    try tmp.dir.writeFile(io, .{ .sub_path = "course/.gitignore", .data = "" });
    if (@import("builtin").os.tag != .windows) try tmp.dir.symLink(io, "sub", "course/link", .{ .is_directory = true });
    var scanner = try Scanner.initAt(a, io, tmp.dir, "course");
    defer scanner.deinit(io);
    var steps: usize = 0;
    while (!try scanner.step(io, 1)) steps += 1;
    try std.testing.expect(steps >= 3);
    try std.testing.expectEqual(@as(usize, 2), scanner.paths.items.len);
    for (scanner.paths.items) |path| try std.testing.expect(!std.mem.startsWith(u8, path, ".venv"));
}

test "preview rejects binary, invalid UTF-8 and ESC" {
    try std.testing.expectEqualStrings("zażółć\n\t", preview_text("zażółć\n\t", false).?);
    try std.testing.expect(preview_text("abc\x00", false) == null);
    try std.testing.expect(preview_text("abc\x1b[2J", false) == null);
    try std.testing.expect(preview_text("abc\xff", false) == null);
    try std.testing.expectEqualStrings("abc", preview_text("abc\xc5", true).?);
}

test "scanner returns files in breadth-first order" {
    const a = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "course/a/deep");
    try tmp.dir.createDirPath(io, "course/b");
    try tmp.dir.writeFile(io, .{ .sub_path = "course/a/deep/deep.py", .data = "" });
    try tmp.dir.writeFile(io, .{ .sub_path = "course/b/near.py", .data = "" });
    try tmp.dir.writeFile(io, .{ .sub_path = "course/root.py", .data = "" });
    var scanner = try Scanner.initAt(a, io, tmp.dir, "course");
    defer scanner.deinit(io);
    while (!try scanner.step(io, 1)) {}
    try std.testing.expectEqual(@as(usize, 3), scanner.paths.items.len);
    try std.testing.expectEqualStrings("root.py", scanner.paths.items[0]);
    try std.testing.expect(std.mem.endsWith(u8, scanner.paths.items[1], "near.py"));
    try std.testing.expect(std.mem.endsWith(u8, scanner.paths.items[2], "deep.py"));
}

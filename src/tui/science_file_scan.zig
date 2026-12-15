//! Bounded, incremental directory traversal for the explicit file chooser.
//! No global index, no writes, no symlink traversal, no dependency on rg/fzf.
const std = @import("std");

pub const max_files = 100_000;
pub const max_path_bytes = 16 * 1024 * 1024;
pub const max_depth = 64;
pub const max_preview_bytes = 12 * 1024;

pub fn skip_directory(name: []const u8) bool {
    if (name.len == 0 or name[0] == '.') return true;
    for ([_][]const u8{ "node_modules", "__pycache__", "venv", "site-packages", "AppData" }) |excluded| {
        if (std.ascii.eqlIgnoreCase(name, excluded)) return true;
    }
    return false;
}

pub const Scanner = struct {
    a: std.mem.Allocator,
    frames: std.ArrayList(Frame) = .empty,
    paths: std.ArrayList([]const u8) = .empty,
    path_bytes: usize = 0,
    limited: bool = false,
    skipped: usize = 0,
    const Frame = struct { dir: std.Io.Dir, iter: std.Io.Dir.Iterator, prefix: []u8 };

    pub fn init(a: std.mem.Allocator, io: std.Io, directory: []const u8) !Scanner {
        var self: Scanner = .{ .a = a };
        errdefer self.deinit(io);
        try self.push(io, std.Io.Dir.cwd(), directory, "");
        return self;
    }
    fn push(self: *Scanner, io: std.Io, parent: std.Io.Dir, name: []const u8, prefix: []const u8) !void {
        const dir = try parent.openDir(io, name, .{ .iterate = true, .follow_symlinks = false });
        errdefer dir.close(io);
        const owned = try self.a.dupe(u8, prefix);
        errdefer self.a.free(owned);
        try self.frames.append(self.a, .{ .dir = dir, .iter = dir.iterate(), .prefix = owned });
    }
    fn pop(self: *Scanner, io: std.Io) void {
        const frame = self.frames.pop() orelse return;
        frame.dir.close(io);
        self.a.free(frame.prefix);
    }
    pub fn deinit(self: *Scanner, io: std.Io) void {
        while (self.frames.items.len != 0) self.pop(io);
        self.frames.deinit(self.a);
        for (self.paths.items) |path| self.a.free(path);
        self.paths.deinit(self.a);
    }
    /// A step is bounded by visited directory entries, not matched files.
    /// The caller can process keystrokes or cancellation between steps.
    pub fn step(self: *Scanner, io: std.Io, budget: usize) !bool {
        for (0..budget) |_| {
            if (self.frames.items.len == 0) return true;
            const frame = &self.frames.items[self.frames.items.len - 1];
            const entry = frame.iter.next(io) catch {
                self.skipped += 1;
                self.pop(io);
                continue;
            } orelse {
                self.pop(io);
                continue;
            };
            if (entry.kind != .directory and entry.kind != .file) continue;
            if (!std.unicode.utf8ValidateSlice(entry.name)) continue;
            if (std.mem.indexOfAny(u8, entry.name, "\x00\x1b\n\r\t") != null) continue;
            if (entry.kind == .directory and (skip_directory(entry.name) or self.frames.items.len >= max_depth)) continue;
            const path = if (frame.prefix.len == 0) try self.a.dupe(u8, entry.name) else try std.fs.path.join(self.a, &.{ frame.prefix, entry.name });
            if (entry.kind == .directory) {
                defer self.a.free(path);
                self.push(io, frame.dir, entry.name, path) catch {
                    self.skipped += 1;
                };
            } else {
                if (self.paths.items.len >= max_files or self.path_bytes + path.len > max_path_bytes) {
                    self.a.free(path);
                    self.limited = true;
                    while (self.frames.items.len != 0) self.pop(io);
                    return true;
                }
                errdefer self.a.free(path);
                try self.paths.append(self.a, path);
                self.path_bytes += path.len;
            }
        }
        return self.frames.items.len == 0;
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
    var scanner = try Scanner.init(a, io, ".");
    // Replace cwd frame with test directory, without changing global cwd.
    scanner.pop(io);
    try scanner.push(io, tmp.dir, "course", "");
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

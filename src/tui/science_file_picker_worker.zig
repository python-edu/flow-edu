//! One short-lived worker per file picker. Directory I/O and ranking never run
//! on the UI actor. Requests carry revisions so old results cannot be opened.
const std = @import("std");
const tp = @import("thespian");
const root = @import("soft_root").root;
const unicode = @import("Buffer").unicode;
const scan = @import("science_file_scan.zig");
const matching = @import("science_file_match.zig");
const a = std.heap.c_allocator;
const max_results = 64;
var next_id: usize = 0;

pub const Worker = struct {
    pid: tp.pid,
    id: usize,

    pub fn create(directory: []const u8) !Worker {
        next_id +%= 1;
        return .{ .id = next_id, .pid = try Process.create(directory, next_id) };
    }
    pub fn deinit(self: *Worker) void {
        self.pid.send(.{"stop"}) catch {};
        self.pid.deinit();
    }
    pub fn query(self: Worker, revision: usize, text: []const u8) !void {
        try self.pid.send(.{ "query", revision, text });
    }
    pub fn preview(self: Worker, revision: usize, relative: []const u8) !void {
        try self.pid.send(.{ "preview", revision, relative });
    }
};

const Process = struct {
    parent: tp.pid,
    receiver: tp.Receiver(*Process),
    directory: []u8,
    id: usize,
    scanner: ?scan.Scanner = null,
    done: bool = false,
    ticks: usize = 0,
    query_text: []const u8 = "",
    revision: usize = 0,
    best: [max_results]Candidate = undefined,
    count: usize = 0,
    matches: usize = 0,
    ranked: usize = 0,

    fn create(directory: []const u8, id: usize) !tp.pid {
        const self = try a.create(Process);
        errdefer a.destroy(self);
        const owned = try a.dupe(u8, directory);
        errdefer a.free(owned);
        self.* = .{ .parent = tp.self_pid().clone(), .receiver = .init(receive, destroy, self), .directory = owned, .id = id };
        errdefer self.parent.deinit();
        return tp.spawn_link(a, self, start, "science_file_picker");
    }
    fn start(self: *Process) tp.result {
        tp.receive(&self.receiver);
        self.scanner = scan.Scanner.init(a, root.get_io(), self.directory) catch null;
        if (self.scanner == null) {
            self.done = true;
            return;
        }
        return tp.self_pid().send(.{"scan"});
    }
    fn destroy(self: *Process) void {
        self.reset_ranking();
        if (self.scanner) |*s| s.deinit(root.get_io());
        if (self.query_text.len != 0) a.free(self.query_text);
        a.free(self.directory);
        self.parent.deinit();
        a.destroy(self);
    }
    fn receive(self: *Process, _: tp.pid_ref, m: tp.message) tp.result {
        if (try m.match(.{"stop"})) return tp.exit_normal();
        if (try m.match(.{"scan"})) {
            if (self.done) return;
            if (self.scanner) |*s| {
                self.done = s.step(root.get_io(), 256) catch true;
                self.ticks += 1;
                // Publish periodically, not one message for every scanned path.
                if (self.done or self.ticks % 8 == 1) self.publish() catch {};
            } else self.done = true;
            if (!self.done) try tp.self_pid().send(.{"scan"});
            return;
        }
        var revision: usize = 0;
        var text: []const u8 = undefined;
        if (try m.match(.{ "query", tp.extract(&revision), tp.extract(&text) })) {
            // Avoid an unbounded allocation from pasted query text.
            if (text.len > 256) return;
            const next = a.dupe(u8, text) catch return;
            if (self.query_text.len != 0) a.free(self.query_text);
            self.query_text = next;
            self.reset_ranking();
            self.revision = revision;
            self.publish() catch {};
        } else if (try m.match(.{ "preview", tp.extract(&revision), tp.extract(&text) })) {
            self.send_preview(revision, text) catch {};
        }
    }
    const Candidate = struct {
        path: []const u8,
        match: matching.Match,
        fn better(lhs: Candidate, rhs: Candidate) bool {
            const ld = std.mem.count(u8, lhs.path, std.fs.path.sep_str);
            const rd = std.mem.count(u8, rhs.path, std.fs.path.sep_str);
            if (ld != rd) return ld < rd;
            if (lhs.match.score != rhs.match.score) return lhs.match.score > rhs.match.score;
            if (lhs.path.len != rhs.path.len) return lhs.path.len < rhs.path.len;
            return std.mem.lessThan(u8, lhs.path, rhs.path);
        }
    };
    fn reset_ranking(self: *Process) void {
        for (self.best[0..self.count]) |candidate| candidate.match.deinit(a);
        self.count = 0;
        self.matches = 0;
        self.ranked = 0;
    }
    fn publish(self: *Process) !void {
        if (self.scanner) |*s| {
            for (s.paths.items[self.ranked..]) |path| {
                if (path.len > std.fs.max_path_bytes) continue;
                const result = (try matching.rank(a, path, self.query_text, unicode.starts_with_folded)) orelse continue;
                self.matches += 1;
                const item: Candidate = .{ .path = path, .match = result };
                var pos: usize = 0;
                while (pos < self.count and !item.better(self.best[pos])) : (pos += 1) {}
                if (pos == max_results) {
                    result.deinit(a);
                    continue;
                }
                if (self.count == max_results) self.best[self.count - 1].match.deinit(a) else self.count += 1;
                var j = self.count - 1;
                while (j > pos) : (j -= 1) self.best[j] = self.best[j - 1];
                self.best[pos] = item;
            }
            self.ranked = s.paths.items.len;
        }
        const scanned = if (self.scanner) |*s| s.paths.items.len else 0;
        const limited = if (self.scanner) |*s| s.limited else false;
        const unavailable = self.scanner == null;
        try self.parent.send(.{ "SCIENCE_PICKER", self.id, self.revision, "begin", self.matches, scanned, self.done, limited, unavailable });
        for (self.best[0..self.count]) |candidate| {
            // Positions are sent as CBOR, just like the existing project picker.
            try self.parent.send(.{ "SCIENCE_PICKER", self.id, self.revision, "row", candidate.path, candidate.match.positions });
        }
        try self.parent.send(.{ "SCIENCE_PICKER", self.id, self.revision, "end" });
    }
    fn send_preview(self: *Process, revision: usize, relative: []const u8) !void {
        // Only paths produced by the scan are eligible. No shell, no directory
        // changes, no device files. Read at most the first 12 KiB.
        const s = if (self.scanner) |*scanner| scanner else return;
        var found = false;
        for (s.paths.items) |path| if (std.mem.eql(u8, path, relative)) {
            found = true;
            break;
        };
        if (!found) return;
        const path = try std.fs.path.join(a, &.{ self.directory, relative });
        defer a.free(path);
        const io = root.get_io();
        const dir = std.Io.Dir.cwd();
        const content = blk: {
            const st = dir.statFile(io, path, .{ .follow_symlinks = false }) catch break :blk "Preview unavailable";
            if (st.kind != .file) break :blk "Not a regular file";
            const file = dir.openFile(io, path, .{ .follow_symlinks = false, .allow_directory = false }) catch break :blk "Preview unavailable";
            defer file.close(io);
            const opened = file.stat(io) catch break :blk "Preview unavailable";
            if (opened.kind != .file) break :blk "Not a regular file";
            var buf: [scan.max_preview_bytes]u8 = undefined;
            const n = file.readPositionalAll(io, &buf, 0) catch break :blk "Preview unavailable";
            const text = scan.preview_text(buf[0..n], opened.size > n) orelse break :blk "Binary file — no text preview";
            return self.parent.send(.{ "SCIENCE_PREVIEW", self.id, revision, relative, text });
        };
        return self.parent.send(.{ "SCIENCE_PREVIEW", self.id, revision, relative, content });
    }
};

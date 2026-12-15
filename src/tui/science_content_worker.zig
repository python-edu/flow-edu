//! Asynchronous, cancellable ripgrep process for the split content picker.
const std = @import("std");
const tp = @import("thespian");
const cbor = @import("cbor");
const root = @import("soft_root").root;
const config = @import("config");
const results = @import("science_content_results.zig");
const a = std.heap.c_allocator;
var next_id: usize = 0;

pub const Worker = struct {
    pid: tp.pid,
    id: usize,
    pub fn create(directory: []const u8, query: []const u8, mode: config.FindMode, filter: config.FindInFilesFilter) !Worker {
        next_id +%= 1;
        return .{ .id = next_id, .pid = try Process.create(directory, query, mode, filter, next_id) };
    }
    pub fn deinit(self: *Worker) void {
        self.pid.send(.{"cancel"}) catch {};
        self.pid.deinit();
    }
};

const Process = struct {
    parent: tp.pid,
    receiver: tp.Receiver(*Process),
    id: usize,
    directory: []u8,
    query: []u8,
    mode: config.FindMode,
    filter: config.FindInFilesFilter,
    sp: ?tp.subprocess = null,
    output: std.ArrayList(u8) = .empty,
    const tag = "science_rg";

    fn create(directory: []const u8, query: []const u8, mode: config.FindMode, filter: config.FindInFilesFilter, id: usize) !tp.pid {
        const self = try a.create(Process);
        errdefer a.destroy(self);
        const dir = try a.dupe(u8, directory);
        errdefer a.free(dir);
        const q = try a.dupe(u8, query);
        errdefer a.free(q);
        self.* = .{ .parent = tp.self_pid().clone(), .receiver = .init(receive, destroy, self), .id = id, .directory = dir, .query = q, .mode = mode, .filter = filter };
        errdefer self.parent.deinit();
        return tp.spawn_link(a, self, start, "science_content_picker");
    }
    fn stop_child(self: *Process) void {
        if (self.sp) |*sp| sp.term() catch {};
        self.sp = null;
    }
    fn destroy(self: *Process) void {
        self.stop_child();
        self.output.deinit(a);
        self.parent.deinit();
        a.free(self.directory);
        a.free(self.query);
        a.destroy(self);
    }
    fn start(self: *Process) tp.result {
        _ = tp.set_trap(true);
        tp.receive(&self.receiver);
        var buf: [32][]const u8 = undefined;
        var argv: std.ArrayList([]const u8) = .initBuffer(&buf);
        argv.appendSliceAssumeCapacity(&.{ "rg", "--no-config", "--json", "--context=2", "--max-filesize=2M", "--threads=2" });
        switch (self.mode) {
            .auto, .exact, .case_folded => argv.appendAssumeCapacity("--fixed-strings"),
            else => {},
        }
        argv.appendAssumeCapacity(switch (self.mode) {
            .auto, .regex_auto => "--smart-case",
            .exact, .regex => "--case-sensitive",
            .case_folded, .regex_case_folded => "--ignore-case",
        });
        argv.appendSliceAssumeCapacity(switch (self.filter) {
            .default => &.{},
            .hidden => &.{ "--hidden", "--glob=!.git" },
            .no_ignore => &.{"--no-ignore"},
            .all => &.{ "--hidden", "--no-ignore", "--glob=!.git" },
        });
        if (self.filter == .default or self.filter == .hidden) argv.appendSliceAssumeCapacity(&.{ "--glob=!**/.venv/**", "--glob=!**/__pycache__/**", "--glob=!**/node_modules/**", "--glob=!**/.cache/**" });
        argv.appendSliceAssumeCapacity(&.{ "--glob=!*.qcow2", "--glob=!*.vdi", "--glob=!*.vmdk", "-e", self.query, "--", self.directory });
        var msg_buf: [tp.max_message_size]u8 = undefined;
        var writer: std.Io.Writer = .fixed(&msg_buf);
        cbor.writeValue(&writer, argv.items) catch return self.finish("Search arguments too large");
        self.sp = tp.subprocess.init(root.get_io(), a, .{ .buf = writer.buffered() }, tag, .close) catch return self.finish("Cannot start ripgrep");
    }
    fn receive(self: *Process, _: tp.pid_ref, m: tp.message) tp.result {
        if (try m.match(.{"cancel"})) {
            self.stop_child();
            return tp.exit_normal();
        }
        var bytes: []const u8 = undefined;
        if (try m.match(.{ tag, "stdout", tp.extract(&bytes) })) {
            const remaining = results.max_output -| self.output.items.len;
            self.output.appendSlice(a, bytes[0..@min(remaining, bytes.len)]) catch return self.finish("Search memory limit");
            if (self.output.items.len >= results.max_output) {
                self.stop_child();
                return self.finish("Output limit reached");
            }
        } else if (try m.match(.{ tag, "term", tp.more })) {
            const success = (try m.match(.{ tag, "term", "exited", 0 })) or (try m.match(.{ tag, "term", "exited", 1 }));
            return self.finish(if (success) "" else "Search incomplete or invalid regex");
        } else if (try m.match(.{ tag, "stderr", tp.more })) {
            // No raw terminal control data or one error per inaccessible file.
        } else if (try m.match(.{ "exit", "normal" })) {
            return tp.exit_normal();
        }
    }
    fn finish(self: *Process, status: []const u8) tp.result {
        var arena = std.heap.ArenaAllocator.init(a);
        defer arena.deinit();
        const alloc = arena.allocator();
        const rows = results.parse(alloc, self.output.items) catch {
            self.parent.send(.{ "SCIENCE_CONTENT", self.id, "end", "Cannot decode results" }) catch {};
            return tp.exit_normal();
        };
        var count: usize = 0;
        var limited = false;
        for (rows.items, 0..) |row, i| {
            if (!row.matched) continue;
            if (count >= results.max_matches) {
                limited = true;
                break;
            }
            const preview = results.excerpt(alloc, rows.items, i) catch continue;
            try self.parent.send(.{ "SCIENCE_CONTENT", self.id, "row", row.path, row.number, preview });
            count += 1;
        }
        try self.parent.send(.{ "SCIENCE_CONTENT", self.id, "end", if (limited) "Result limit reached" else status });
        return tp.exit_normal();
    }
};

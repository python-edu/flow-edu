//! Ask for a name before creating the buffer. No file is written until Save.
const std = @import("std");
const tp = @import("thespian");
const command = @import("command");
const root = @import("soft_root").root;
const tui = @import("../../tui.zig");
pub const Type = @import("palette.zig").Create(@This());
pub const label = "New file: enter filename or path";
pub const name = "new file";
pub const description = "New file";
pub const Entry = struct { label: []const u8 };
pub fn load_entries(p: *Type) !usize {
    p.quick_activate_enabled = false;
    return 0;
}
pub fn add_list_box_entry(_: *Type, _: *Entry, _: ?[]const usize) !void {}

pub fn activate_query(_: Type.ActivateMode, query: []const u8) command.Result {
    if (query.len == 0 or query.len > std.fs.max_path_bytes) return;
    if (std.mem.eql(u8, query, "~") or std.mem.trim(u8, query, " \t\r\n").len == 0 or std.fs.path.isSep(query[query.len - 1])) {
        tui.message("Enter a file name, not a directory", .{});
        return;
    }
    for (query) |ch| if (ch < 32 or ch == 127) {
        tui.message("Invalid file name", .{});
        return;
    };
    const a = std.heap.c_allocator;
    const project = tp.env.get().str("project");
    var expanded_buf: std.ArrayList(u8) = .empty;
    defer expanded_buf.deinit(a);
    const expanded = @import("project_manager").expand_home(a, &expanded_buf, query);
    const path = if (std.fs.path.isAbsolute(expanded)) a.dupe(u8, expanded) catch return error.OutOfMemory else std.fs.path.join(a, &.{ project, expanded }) catch return error.OutOfMemory;
    defer a.free(path);
    const io = root.get_io();
    const dir = std.Io.Dir.cwd();
    if (dir.statFile(io, path, .{ .follow_symlinks = false })) |_| {
        tui.message("File already exists; use Open file", .{});
        return;
    } else |e| if (e != error.FileNotFound) {
        tui.message("Cannot access this path", .{});
        return;
    }
    const parent = std.fs.path.dirname(path) orelse project;
    const st = dir.statFile(io, parent, .{}) catch {
        tui.message("Parent directory does not exist", .{});
        return;
    };
    if (st.kind != .directory) return;
    if (tui.get_buffer_manager()) |bm| if (bm.get_buffer_for_file(path) != null) {
        tui.message("Buffer already exists; switch to it", .{});
        return;
    };
    // Named .file buffers are non-ephemeral; no language picker is needed.
    const ft = @import("file_type_config").guess_file_type(path, "");
    const language: ?[]const u8 = if (ft) |info| info.name else null;
    try tp.self_pid().send(.{ "cmd", "exit_overlay_mode" });
    return tp.self_pid().send(.{ "cmd", "create_buffer", .{ "file", path, language } });
}

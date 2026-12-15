//! Prefer documented primary shortcuts, but only if present in the active map.
const std = @import("std");
pub fn preferred(hints: []const u8, cmd: []const u8, profile: []const u8) []const u8 {
    const flow = std.mem.eql(u8, profile, "flow");
    const hx = std.mem.eql(u8, profile, "helix") or std.mem.eql(u8, profile, "helix2");
    const want: []const u8 = if (flow) blk: {
        for ([_][2][]const u8{ .{ "find_file", "ctrl+p" }, .{ "open_file_mini", "ctrl+o" }, .{ "create_new_file", "ctrl+n" }, .{ "open_terminal", "ctrl+t" }, .{ "find_in_files", "ctrl+shift+f" }, .{ "open_command_palette", "ctrl+shift+p" } }) |pair| {
            if (std.mem.eql(u8, cmd, pair[0])) break :blk pair[1];
        }
        break :blk "";
    } else if (hx) blk: {
        for ([_][2][]const u8{ .{ "find_file", "space f" }, .{ "open_file_mini", "space F" }, .{ "find_in_files", "space /" }, .{ "open_terminal", "space t" }, .{ "science_git_menu", "space g" } }) |pair| {
            if (std.mem.eql(u8, cmd, pair[0])) break :blk pair[1];
        }
        break :blk "";
    } else "";
    var it = std.mem.splitSequence(u8, hints, ", ");
    const first = it.first();
    if (want.len == 0) return first;
    if (std.mem.eql(u8, first, want)) return first;
    while (it.next()) |hint| if (std.mem.eql(u8, hint, want)) return hint;
    return first;
}
test "prefer only a shortcut actually in the active map" {
    try std.testing.expectEqualStrings("ctrl+p", preferred("ctrl+e, ctrl+p", "find_file", "flow"));
    try std.testing.expectEqualStrings("ctrl+e", preferred("ctrl+e", "find_file", "flow"));
    try std.testing.expectEqualStrings("space f", preferred("f, space f", "find_file", "helix2"));
    try std.testing.expectEqualStrings("ctrl+shift+n", preferred("ctrl+shift+n", "create_new_file", "helix2"));
}

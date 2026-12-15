//! Bounded, read-only Git views for the active file repository. No shell invocation.
const std = @import("std");
const cbor = @import("cbor");
const tp = @import("thespian");
const root = @import("soft_root").root;
const command = @import("command");
const tui = @import("../../tui.zig");
pub const Type = @import("palette.zig").Create(@This());
pub const label = "Git information (read-only)";
pub const name = "git info";
pub const description = "git information";
pub const preserve_entry_order = true;
pub const placement = .center;
pub const Entry = struct { label: []const u8, hash: []const u8 = "", action: []const u8 = "" };
pub const ValueType = struct { output: ?[]u8 = null };
pub const defaultValue: ValueType = .{};

fn run(a: std.mem.Allocator, argv: []const []const u8) !std.process.RunResult {
    return std.process.run(a, root.get_io(), .{
        .argv = argv,
        .stdout_limit = .limited(2 * 1024 * 1024),
        .stderr_limit = .limited(32 * 1024),
        .timeout = .{ .duration = .{ .raw = .fromMilliseconds(1200), .clock = .awake } },
    });
}
fn ok(r: std.process.RunResult) bool {
    return r.term == .exited and r.term.exited == 0;
}
fn isHash(s: []const u8) bool {
    if (s.len < 7 or s.len > 64) return false;
    for (s) |ch| if (!std.ascii.isHex(ch)) return false;
    return true;
}
pub fn load_entries_with_args(p: *Type, ctx: command.Context) !usize {
    const a = p.allocator;
    var mode: []const u8 = "status";
    var hash: []const u8 = "";
    _ = (ctx.args.match(.{ tp.extract(&mode), tp.extract(&hash) }) catch false) or (ctx.args.match(.{tp.extract(&mode)}) catch false);
    if (std.mem.eql(u8, mode, "menu")) {
        p.quick_activate_enabled = false;
        for ([_]Entry{
            .{ .label = "Git status", .action = "status" },
            .{ .label = "Git log --oneline", .action = "oneline" },
            .{ .label = "Git log (full)", .action = "log" },
            .{ .label = "Git diff", .action = "diff" },
            .{ .label = "Git branches", .action = "branch" },
        }) |entry| try p.entries.append(a, entry);
        return 0;
    }
    const project = tp.env.get().str("project");
    const current_path = try @import("../../vcs_repo.zig").current_path(a);
    defer a.free(current_path);
    var home_buf: std.ArrayList(u8) = .empty;
    defer home_buf.deinit(a);
    const expanded = @import("project_manager").expand_home(a, &home_buf, current_path);
    const file = if (expanded.len > 0 and !std.fs.path.isAbsolute(expanded))
        try std.fs.path.join(a, &.{ project, expanded })
    else
        try a.dupe(u8, expanded);
    defer a.free(file);
    const directory = if (file.len > 0) std.fs.path.dirname(file) orelse project else project;
    p.quick_activate_enabled = false;
    if (directory.len == 0) {
        try p.entries.append(a, .{ .label = "Not a Git repository" });
        return 0;
    }
    const probe = run(a, &.{ "git", "--no-optional-locks", "-C", directory, "rev-parse", "--show-toplevel" }) catch {
        try p.entries.append(a, .{ .label = "Git unavailable or timed out" });
        return 0;
    };
    defer a.free(probe.stdout);
    defer a.free(probe.stderr);
    const repo = std.mem.trimEnd(u8, probe.stdout, "\r\n");
    if (!ok(probe) or repo.len == 0) {
        try p.entries.append(a, .{ .label = "Not a Git repository" });
        return 0;
    }
    const oneline = std.mem.eql(u8, mode, "oneline");
    const args: []const []const u8 = if (std.mem.eql(u8, mode, "status")) &.{ "status", "--short", "--branch" } else if (oneline) &.{ "log", "--oneline", "--abbrev=12", "-n", "100" } else if (std.mem.eql(u8, mode, "log")) &.{ "log", "-n", "100" } else if (std.mem.eql(u8, mode, "diff")) &.{ "diff", "--no-ext-diff", "--no-textconv" } else if (std.mem.eql(u8, mode, "branch")) &.{ "branch", "--no-color" } else if (std.mem.eql(u8, mode, "show") and isHash(hash)) &.{ "show", "--no-ext-diff", "--no-textconv", hash, "--" } else return 0;
    var argv: std.ArrayList([]const u8) = .empty;
    defer argv.deinit(a);
    try argv.appendSlice(a, &.{ "git", "--no-pager", "--no-optional-locks", "-c", "color.ui=false", "-C", repo });
    try argv.appendSlice(a, args);
    const r = run(a, argv.items) catch {
        try p.entries.append(a, .{ .label = "Git output too large, unavailable or timed out" });
        return 0;
    };
    defer a.free(r.stderr);
    if (ok(r)) p.value.output = r.stdout else {
        a.free(r.stdout);
        p.value.output = try a.dupe(u8, r.stderr);
    }
    var lines = std.mem.splitScalar(u8, p.value.output.?, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trimEnd(u8, raw, "\r");
        if (line.len == 0) continue;
        const id = if (oneline and ok(r)) blk: {
            const space = std.mem.indexOfScalar(u8, line, ' ') orelse break :blk "";
            const h = line[0..space];
            break :blk if (isHash(h)) h else "";
        } else "";
        try p.entries.append(a, .{ .label = line, .hash = id });
        if (p.entries.items.len >= 10000) break;
    }
    if (p.entries.items.len == 0) try p.entries.append(a, .{ .label = "No output" });
    return 0;
}
pub fn deinit(p: *Type) void {
    if (p.value.output) |buf| p.allocator.free(buf);
}
pub fn add_list_box_entry(p: *Type, entry: *Entry, matches: ?[]const usize) !void {
    var value: std.Io.Writer.Allocating = .init(p.allocator);
    defer value.deinit();
    try cbor.writeValue(&value.writer, entry.label);
    try cbor.writeValue(&value.writer, "");
    try cbor.writeValue(&value.writer, matches orelse &[_]usize{});
    try cbor.writeValue(&value.writer, entry.hash);
    try cbor.writeValue(&value.writer, entry.action);
    try p.list_box.add_item_with_handler(value.written(), select);
    p.items += 1;
}
fn select(list_box: **Type.ListBoxType, button: *Type.ButtonType, _: Type.Pos) void {
    var unused: []const u8 = undefined;
    var hash: []const u8 = undefined;
    var iter = button.opts.label;
    if (!(cbor.matchString(&iter, &unused) catch false)) return;
    if (!(cbor.matchString(&iter, &unused) catch false)) return;
    var len = cbor.decodeArrayHeader(&iter) catch return;
    while (len > 0) : (len -= 1) cbor.skipValue(&iter) catch return;
    if (!(cbor.matchString(&iter, &hash) catch false)) return;
    var action: []const u8 = undefined;
    if (!(cbor.matchString(&iter, &action) catch false)) return;
    const logger = list_box.*.opts.ctx.logger;
    if (action.len > 0) {
        tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch |e| logger.err("git info", e);
        tp.self_pid().send(.{ "cmd", "helix2_git_info", .{action} }) catch |e| logger.err("git info", e);
    } else if (isHash(hash)) {
        tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch |e| logger.err("git info", e);
        tp.self_pid().send(.{ "cmd", "helix2_git_info", .{ "show", hash } }) catch |e| logger.err("git info", e);
    }
}

//! Bounded, read-only project Git views for Helix2. No shell invocation.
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
pub const Entry = struct { label: []const u8, hash: []const u8 = "" };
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
    const project = tp.env.get().str("project");
    p.quick_activate_enabled = false;
    if (project.len == 0) {
        try p.entries.append(a, .{ .label = "Not a Git repository" });
        return 0;
    }
    const probe = run(a, &.{ "git", "--no-optional-locks", "-C", project, "rev-parse", "--is-inside-work-tree" }) catch {
        try p.entries.append(a, .{ .label = "Git unavailable or timed out" });
        return 0;
    };
    defer a.free(probe.stdout);
    defer a.free(probe.stderr);
    if (!ok(probe) or !std.mem.eql(u8, std.mem.trim(u8, probe.stdout, "\r\n "), "true")) {
        try p.entries.append(a, .{ .label = "Not a Git repository" });
        return 0;
    }
    const oneline = std.mem.eql(u8, mode, "oneline");
    const args: []const []const u8 = if (std.mem.eql(u8, mode, "status")) &.{ "status", "--short", "--branch" } else if (oneline) &.{ "log", "--oneline", "--abbrev=12", "-n", "100" } else if (std.mem.eql(u8, mode, "log")) &.{ "log", "-n", "100" } else if (std.mem.eql(u8, mode, "diff")) &.{ "diff", "--no-ext-diff", "--no-textconv" } else if (std.mem.eql(u8, mode, "branch")) &.{ "branch", "--no-color" } else if (std.mem.eql(u8, mode, "show") and isHash(hash)) &.{ "show", "--no-ext-diff", "--no-textconv", hash, "--" } else return 0;
    var argv: std.ArrayList([]const u8) = .empty;
    defer argv.deinit(a);
    try argv.appendSlice(a, &.{ "git", "--no-pager", "--no-optional-locks", "-c", "color.ui=false", "-C", project });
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
    if (!(cbor.matchString(&iter, &hash) catch false) or !isHash(hash)) return;
    const logger = list_box.*.opts.ctx.logger;
    tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch |e| logger.err("git info", e);
    tp.self_pid().send(.{ "cmd", "helix2_git_info", .{ "show", hash } }) catch |e| logger.err("git info", e);
}

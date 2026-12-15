//! Search the contents of the current project in the same split layout as
//! Open file. A search result is never interpreted as a file name to create.
const std = @import("std");
const tp = @import("thespian");
const cbor = @import("cbor");
const command = @import("command");
const root = @import("soft_root").root;
const tui = @import("../../tui.zig");
const Widget = @import("../../Widget.zig");
const MessageFilter = @import("../../MessageFilter.zig");
const Preview = @import("science_file_picker.zig").Preview;
const Worker = @import("../../science_content_worker.zig").Worker;
const Buffer = @import("Buffer");
const config = @import("config");

pub const Type = @import("palette.zig").Create(@This());
pub const label = "Find in files";
pub const name = "content search";
pub const description = "Find in files";
pub const wide_science_window = true;
pub const keybind_mode = "overlay/science_content";
pub const Entry = struct { label: []const u8 };
pub fn add_list_box_entry(_: *Type, _: *Entry, _: ?[]const usize) !void {}

pub const ValueType = struct {
    worker: ?Worker = null,
    directory: []const u8 = "",
    preview: ?*Preview = null,
    mode: config.FindMode = .auto,
    filter: config.FindInFilesFilter = .default,
    searching: bool = false,
    status: []const u8 = "",
};
pub const defaultValue: ValueType = .{};

pub fn load_entries(p: *Type) !usize {
    p.value.directory = try p.allocator.dupe(u8, tp.env.get().str("project"));
    errdefer p.allocator.free(p.value.directory);
    p.value.mode = tui.config().find_in_files_mode;
    p.value.filter = tui.config().find_in_files_filter;
    p.quick_activate_enabled = false;
    const preview = try Preview.create(p.allocator, p.list_box.container.plane, p.value.directory);
    errdefer preview.deinit(p.allocator);
    try tui.message_filters().add(MessageFilter.bind(p, receive));
    errdefer tui.message_filters().remove_ptr(p);
    try p.list_box.container.add(Widget.to(preview));
    p.value.preview = preview;
    try prefix(p);
    return 0;
}

pub fn initial_query(_: *Type, a: std.mem.Allocator) ![]u8 {
    if (tui.get_active_selection(a)) |text| {
        if (text.len <= 1024 and std.mem.indexOfAny(u8, text, "\n\r") == null) return text;
        a.free(text);
    }
    return a.dupe(u8, "");
}

pub fn deinit(p: *Type) void {
    if (p.value.worker) |*w| w.deinit();
    p.allocator.free(p.value.directory);
}
fn prefix(p: *Type) !void {
    const mode: []const u8 = switch (p.value.mode) {
        .auto => "",
        .exact => " [case]",
        .case_folded => " [icase]",
        .regex_auto => " [regex]",
        .regex => " [regex, C]",
        .regex_case_folded => " [regex, i]",
    };
    const filter: []const u8 = switch (p.value.filter) {
        .default => "",
        .hidden => " H",
        .no_ignore => " I",
        .all => " IH",
    };
    const text = try std.fmt.allocPrint(p.allocator, "Find{s}{s}: ", .{ mode, filter });
    defer p.allocator.free(text);
    try p.inputbox.mini_editor.set_prefix(text);
}

pub fn query(p: *Type, text: []const u8) MessageFilter.Error!void {
    if (p.value.worker) |*w| w.deinit();
    p.value.worker = null;
    p.items = 0;
    p.total_items = 0;
    p.list_box.reset_items();
    p.list_box.selected = null;
    p.value.searching = false;
    p.value.status = "";
    p.refresh_layout();
    if (text.len == 0 or text.len > 1024 or std.mem.indexOfAny(u8, text, "\r\n") != null) {
        if (p.value.preview) |preview| try preview.set(p.value.directory, if (text.len == 0) "Type text to search. Alt+r regex · Alt+c case · Alt+h filters" else "Enter a single line of up to 1024 bytes");
        update_count_hint(p);
        return;
    }
    if (p.value.preview) |preview| try preview.set(p.value.directory, "Searching…");
    p.value.worker = Worker.create(p.value.directory, text, p.value.mode, p.value.filter) catch return error.ThespianSpawnFailed;
    p.value.searching = true;
    update_count_hint(p);
}

pub fn update_count_hint(p: *Type) void {
    p.inputbox.hint.clearRetainingCapacity();
    p.inputbox.hint.print(p.inputbox.allocator, "{d}{s} · Alt+r/c/h", .{ p.items, if (p.value.searching) " searching" else p.value.status }) catch {};
}

pub fn action(p: *Type, _: ?*Type.ButtonType, ctx: command.Context) command.Result {
    var what: []const u8 = undefined;
    if (!try ctx.args.match(.{tp.extract(&what)})) return;
    if (std.mem.eql(u8, what, "regex")) p.value.mode = Buffer.find_mode.toggleRegex(p.value.mode) else if (std.mem.eql(u8, what, "case")) p.value.mode = Buffer.find_mode.toggleCase(p.value.mode) else if (std.mem.eql(u8, what, "filter")) p.value.filter = switch (p.value.filter) {
        .default => .hidden,
        .hidden => .no_ignore,
        .no_ignore => .all,
        .all => .default,
    } else return;
    tui.config_mut().find_in_files_mode = p.value.mode;
    tui.config_mut().find_in_files_filter = p.value.filter;
    try tui.save_config();
    try prefix(p);
    try query(p, p.inputbox.mini_editor.bytes());
}

fn receive(p: *Type, _: tp.pid_ref, m: tp.message) MessageFilter.Error!bool {
    var id: usize = undefined;
    var path: []const u8 = undefined;
    var line: usize = undefined;
    var content: []const u8 = undefined;
    const worker = p.value.worker orelse return false;
    if (try cbor.match(m.buf, .{ "SCIENCE_CONTENT", tp.extract(&id), "row", tp.extract(&path), tp.extract(&line), tp.extract(&content) })) {
        if (id != worker.id) return true;
        const rel = if (std.mem.startsWith(u8, path, p.value.directory) and path.len > p.value.directory.len and std.fs.path.isSep(path[p.value.directory.len])) path[p.value.directory.len + 1 ..] else path;
        const row = try std.fmt.allocPrint(p.allocator, "{s}:{d}", .{ rel, line });
        defer p.allocator.free(row);
        var data: std.Io.Writer.Allocating = .init(p.allocator);
        defer data.deinit();
        try cbor.writeValue(&data.writer, row);
        try cbor.writeValue(&data.writer, "");
        try cbor.writeValue(&data.writer, &[_]usize{});
        try cbor.writeValue(&data.writer, path);
        try cbor.writeValue(&data.writer, line);
        try cbor.writeValue(&data.writer, content);
        try p.append_async_item(data.written(), open);
        return true;
    }
    var status: []const u8 = undefined;
    if (try cbor.match(m.buf, .{ "SCIENCE_CONTENT", tp.extract(&id), "end", tp.extract(&status) })) {
        if (id != worker.id) return true;
        p.value.searching = false;
        p.value.status = if (status.len == 0) " results" else " limited/error";
        update_count_hint(p);
        if (p.items == 0) {
            if (p.value.preview) |preview| try preview.set(p.value.directory, if (status.len == 0) "No matches" else status);
        } else updated(p, p.list_box.get_selected()) catch {};
        if (status.len != 0) tui.message("{s}", .{status});
        p.refresh_layout();
        tui.need_render(@src());
        return true;
    }
    return false;
}

const Selection = struct { path: []const u8, line: usize, content: []const u8 };
fn selected(button: *Type.ButtonType) ?Selection {
    var it = button.opts.label;
    // Skip label, hint, match positions, then decode the hidden payload.
    for (0..3) |_| cbor.skipValue(&it) catch return null;
    var path: []const u8 = undefined;
    var line: usize = undefined;
    var content: []const u8 = undefined;
    if (!(cbor.matchString(&it, &path) catch false)) return null;
    if (!(cbor.matchValue(&it, cbor.extract(&line)) catch false)) return null;
    if (!(cbor.matchString(&it, &content) catch false)) return null;
    return .{ .path = path, .line = line, .content = content };
}
pub fn updated(p: *Type, button: ?*Type.ButtonType) !void {
    const result = selected(button orelse return) orelse return;
    if (p.value.preview) |preview| try preview.set(result.path, result.content);
}
fn open(list_box: **Type.ListBoxType, button: *Type.ButtonType, _: Type.Pos) void {
    const p = list_box.*.opts.ctx;
    const result = selected(button) orelse return;
    const path = if (std.fs.path.isAbsolute(result.path)) p.allocator.dupe(u8, result.path) catch return else std.fs.path.join(p.allocator, &.{ p.value.directory, result.path }) catch return;
    defer p.allocator.free(path);
    const st = std.Io.Dir.cwd().statFile(root.get_io(), path, .{ .follow_symlinks = false }) catch {
        tui.message("File unavailable", .{});
        return;
    };
    if (st.kind != .file) return;
    tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch return;
    tp.self_pid().send(.{ "cmd", "navigate", .{ .file = path, .line = result.line, .column = @as(usize, 1) } }) catch {};
}

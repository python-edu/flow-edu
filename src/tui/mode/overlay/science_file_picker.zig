//! A single file chooser for the current directory and HOME, with a read-only
//! preview beside the results. Filesystem work belongs to the worker actor.
const std = @import("std");
const tp = @import("thespian");
const cbor = @import("cbor");
const command = @import("command");
const root = @import("soft_root").root;
const tui = @import("../../tui.zig");
const Widget = @import("../../Widget.zig");
const Plane = @import("renderer").Plane;
const MessageFilter = @import("../../MessageFilter.zig");
const Worker = @import("../../science_file_picker_worker.zig").Worker;

pub const Type = @import("palette.zig").Create(@This());
pub const label = "Open file";
pub const name = "file picker";
pub const description = "Open file";
pub const wide_science_window = true;
pub const keybind_mode = "overlay/science_file";
pub const Entry = struct { label: []const u8 };
pub fn add_list_box_entry(_: *Type, _: *Entry, _: ?[]const usize) !void {}

pub const Preview = struct {
    plane: Plane,
    title: []u8,
    content: []u8,
    allocator: std.mem.Allocator,
    pub fn create(a: std.mem.Allocator, parent: Plane, directory: []const u8) !*Preview {
        const self = try a.create(Preview);
        errdefer a.destroy(self);
        const title = try a.dupe(u8, directory);
        errdefer a.free(title);
        const content = try a.dupe(u8, "Scanning files…");
        errdefer a.free(content);
        self.* = .{ .allocator = a, .plane = try Plane.init(&(Widget.Box{}).opts("picker.preview"), parent), .title = title, .content = content };
        return self;
    }
    pub fn deinit(self: *Preview, a: std.mem.Allocator) void {
        a.free(self.title);
        a.free(self.content);
        self.plane.deinit();
        a.destroy(self);
    }
    pub fn set(self: *Preview, title: []const u8, content: []const u8) !void {
        const t = try self.allocator.dupe(u8, title);
        errdefer self.allocator.free(t);
        const c = try self.allocator.dupe(u8, content);
        self.allocator.free(self.title);
        self.allocator.free(self.content);
        self.title = t;
        self.content = c;
        tui.need_render(@src());
    }
    pub fn render(self: *Preview, theme: *const Widget.Theme) bool {
        const w = self.plane.dim_x();
        const h = self.plane.dim_y();
        self.plane.set_base_style(theme.editor_widget);
        self.plane.erase();
        if (w < 4 or h < 2) return false;
        self.plane.set_style(theme.input_placeholder);
        self.plane.cursor_move_yx(0, 1);
        _ = self.plane.print("{s}", .{self.title}) catch {};
        self.plane.set_style(theme.editor_widget);
        var lines = std.mem.splitScalar(u8, self.content, '\n');
        var row: usize = 1;
        while (lines.next()) |line| : (row += 1) {
            if (row >= h) break;
            self.plane.cursor_move_yx(@intCast(row), 1);
            _ = self.plane.print("{s}", .{std.mem.trimEnd(u8, line, "\r")}) catch {};
        }
        return false;
    }
};

pub const ValueType = struct {
    worker: ?Worker = null,
    directory: []const u8 = "",
    home: bool = false,
    preview: ?*Preview = null,
    revision: usize = 0,
    preview_revision: usize = 0,
    query_text: []const u8 = "",
    current_result: bool = false,
    receiving: bool = false,
    matched: usize = 0,
    scanned: usize = 0,
    done: bool = false,
    limited: bool = false,
    unavailable: bool = false,
};
pub const defaultValue: ValueType = .{};

pub fn load_entries_with_args(p: *Type, ctx: command.Context) !usize {
    var scope: []const u8 = "cwd";
    _ = ctx.args.match(.{tp.extract(&scope)}) catch false;
    const env = root.get_init().environ_map;
    const project = tp.env.get().str("project");
    const home = env.get(if (@import("builtin").os.tag == .windows) "USERPROFILE" else "HOME") orelse project;
    p.value.home = std.mem.eql(u8, scope, "home");
    p.value.directory = try p.allocator.dupe(u8, if (p.value.home) home else project);
    errdefer p.allocator.free(p.value.directory);
    p.quick_activate_enabled = false;
    try set_prefix(p);
    p.value.worker = try Worker.create(p.value.directory);
    errdefer if (p.value.worker) |*w| w.deinit();
    const preview = try Preview.create(p.allocator, p.list_box.container.plane, p.value.directory);
    errdefer preview.deinit(p.allocator);
    try tui.message_filters().add(MessageFilter.bind(p, receive));
    errdefer tui.message_filters().remove_ptr(p);
    try p.list_box.container.add(Widget.to(preview));
    p.value.preview = preview;
    return 0;
}

fn set_prefix(p: *Type) !void {
    try p.inputbox.mini_editor.set_prefix(if (p.value.home) "Open file [Home]: " else "Open file [Current]: ");
}

pub fn action(p: *Type, _: ?*Type.ButtonType, ctx: command.Context) command.Result {
    var what: []const u8 = undefined;
    if (!try ctx.args.match(.{tp.extract(&what)}) or !std.mem.eql(u8, what, "scope")) return;
    const env = root.get_init().environ_map;
    const project = tp.env.get().str("project");
    const home = env.get(if (@import("builtin").os.tag == .windows) "USERPROFILE" else "HOME") orelse project;
    const new_directory = try p.allocator.dupe(u8, if (p.value.home) project else home);
    const worker = Worker.create(new_directory) catch |e| {
        p.allocator.free(new_directory);
        return e;
    };
    if (p.value.worker) |*w| w.deinit();
    p.value.worker = worker;
    p.allocator.free(p.value.directory);
    p.value.directory = new_directory;
    p.value.home = !p.value.home;
    p.value.revision = 0;
    p.value.done = false;
    p.value.limited = false;
    p.value.matched = 0;
    try set_prefix(p);
    try query(p, p.inputbox.mini_editor.bytes());
}

pub fn deinit(p: *Type) void {
    if (p.value.worker) |*w| w.deinit();
    p.allocator.free(p.value.directory);
    if (p.value.query_text.len != 0) p.allocator.free(p.value.query_text);
}

fn clear_results(p: *Type) void {
    p.items = 0;
    p.total_items = 0;
    p.list_box.reset_items();
    p.list_box.selected = null;
    p.value.current_result = false;
    p.value.preview_revision +%= 1;
}

pub fn query(p: *Type, text: []const u8) MessageFilter.Error!void {
    // InputBox can call the change callback as well as start_query explicitly.
    if (p.value.revision != 0 and std.mem.eql(u8, p.value.query_text, text)) return;
    const copy = try p.allocator.dupe(u8, text);
    if (p.value.query_text.len != 0) p.allocator.free(p.value.query_text);
    p.value.query_text = copy;
    p.value.revision +%= 1;
    clear_results(p);
    p.value.receiving = false;
    if (p.value.preview) |preview| try preview.set(p.value.directory, "Searching…");
    p.refresh_layout();
    if (text.len > 256) {
        if (p.value.preview) |preview| try preview.set(p.value.directory, "Query too long (maximum 256 bytes)");
        return;
    }
    if (p.value.worker) |w| w.query(p.value.revision, text) catch return error.SendFailed;
}

pub fn update_count_hint(p: *Type) void {
    p.inputbox.hint.clearRetainingCapacity();
    p.inputbox.hint.print(p.inputbox.allocator, "{d}/{d}{s} · Alt+s", .{ p.items, p.value.matched, if (p.value.limited) " limit" else if (!p.value.done) " scanning" else "" }) catch {};
}

fn receive(p: *Type, _: tp.pid_ref, m: tp.message) MessageFilter.Error!bool {
    var id: usize = 0;
    var revision: usize = 0;
    var path: []const u8 = undefined;
    var content: []const u8 = undefined;
    var positions: []const u8 = undefined;
    const worker = p.value.worker orelse return false;
    if (try cbor.match(m.buf, .{ "SCIENCE_PREVIEW", tp.extract(&id), tp.extract(&revision), tp.extract(&path), tp.extract(&content) })) {
        if (id == worker.id and revision == p.value.preview_revision) if (p.value.preview) |preview| try preview.set(path, content);
        return true;
    }
    var matched: usize = 0;
    var scanned: usize = 0;
    var done: bool = false;
    var limited: bool = false;
    var unavailable: bool = false;
    if (try cbor.match(m.buf, .{ "SCIENCE_PICKER", tp.extract(&id), tp.extract(&revision), "begin", tp.extract(&matched), tp.extract(&scanned), tp.extract(&done), tp.extract(&limited), tp.extract(&unavailable) })) {
        if (id != worker.id or revision != p.value.revision) return true;
        // Once the user navigates a completed batch, don't move its selection
        // while background scanning continues. The next keystroke refreshes it.
        if (p.value.current_result and (p.list_box.selected orelse 0) > 0) {
            p.value.receiving = false;
            return true;
        }
        clear_results(p);
        p.value.receiving = true;
        p.value.matched = matched;
        p.value.scanned = scanned;
        p.value.done = done;
        p.value.limited = limited;
        p.value.unavailable = unavailable;
        return true;
    }
    if (try cbor.match(m.buf, .{ "SCIENCE_PICKER", tp.extract(&id), tp.extract(&revision), "row", tp.extract(&path), tp.extract_cbor(&positions) })) {
        if (id != worker.id or revision != p.value.revision or !p.value.receiving) return true;
        var data: std.Io.Writer.Allocating = .init(p.allocator);
        defer data.deinit();
        const writer = &data.writer;
        try cbor.writeValue(writer, path);
        try cbor.writeValue(writer, "");
        try cbor.writeValue(writer, @as(u24, 0));
        try cbor.writeValue(writer, "");
        try writer.writeAll(positions);
        try p.append_async_item(data.written(), open);
        return true;
    }
    if (try cbor.match(m.buf, .{ "SCIENCE_PICKER", tp.extract(&id), tp.extract(&revision), "end" })) {
        if (id != worker.id or revision != p.value.revision or !p.value.receiving) return true;
        p.value.receiving = false;
        p.value.current_result = true;
        update_count_hint(p);
        p.refresh_layout();
        if (p.items == 0) {
            if (p.value.preview) |preview| try preview.set(p.value.directory, if (p.value.unavailable) "Directory unavailable" else if (p.value.done) "No matching files" else "Scanning files…");
        } else updated(p, p.list_box.get_selected()) catch {};
        tui.need_render(@src());
        return true;
    }
    return false;
}

pub fn on_render_list_box(_: *Type, button: *Type.ButtonType, theme: *const Widget.Theme, selected: bool) bool {
    return tui.render_file_item_cbor(&button.plane, button.opts.label, button.active, selected, button.hover, theme);
}

fn selected_path(button: *Type.ButtonType) ?[]const u8 {
    var iter = button.opts.label;
    var path: []const u8 = undefined;
    if (!(cbor.matchString(&iter, &path) catch false)) return null;
    return path;
}

pub fn updated(p: *Type, button: ?*Type.ButtonType) !void {
    if (!p.value.current_result) return;
    const path = selected_path(button orelse return) orelse return;
    p.value.preview_revision +%= 1;
    if (p.value.preview) |preview| try preview.set(path, "Loading preview…");
    if (p.value.worker) |w| try w.preview(p.value.preview_revision, path);
}

fn open(list_box: **Type.ListBoxType, button: *Type.ButtonType, _: Type.Pos) void {
    const p = list_box.*.opts.ctx;
    if (!p.value.current_result or p.value.receiving) return;
    const relative = selected_path(button) orelse return;
    const path = std.fs.path.join(p.allocator, &.{ p.value.directory, relative }) catch return;
    defer p.allocator.free(path);
    // A vanished or inaccessible result must not create a new buffer.
    const st = std.Io.Dir.cwd().statFile(root.get_io(), path, .{ .follow_symlinks = false }) catch {
        tui.message("File unavailable", .{});
        return;
    };
    if (st.kind != .file) return;
    tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch return;
    tp.self_pid().send(.{ "cmd", "navigate", .{ .file = path } }) catch {};
}

const std = @import("std");
const EventHandler = @import("EventHandler");
const Plane = @import("renderer").Plane;
const Widget = @import("../Widget.zig");
const Button = @import("../Button.zig");
const tui = @import("../tui.zig");
const command = @import("command");
const Self = @This();
const ButtonType = Button.Options(Self).ButtonType;

pub fn create(allocator: std.mem.Allocator, parent: Plane, event_handler: ?EventHandler, _: ?[]const u8) @import("widget.zig").CreateError!Widget {
    return Button.create_widget(Self, allocator, parent, .{
        .ctx = .{},
        .label = " F6 Help ",
        .on_click = on_click,
        .on_layout = layout,
        .on_render = render,
        .on_event = event_handler,
    });
}
fn on_click(_: *Self, _: *ButtonType, _: Widget.Pos) void {
    command.executeName("edu_quick_help", .empty()) catch {};
}
fn layout(_: *Self, _: *ButtonType) Widget.Layout {
    return .{ .static = if (tui.screen().w < 65) 0 else 9 };
}
fn render(_: *Self, btn: *ButtonType, theme: *const Widget.Theme) bool {
    btn.plane.set_base_style(theme.editor);
    btn.plane.erase();
    btn.plane.home();
    btn.plane.set_style(if (btn.hover) theme.statusbar_hover else theme.statusbar);
    _ = btn.plane.putstr(" F6 Help ") catch {};
    return false;
}

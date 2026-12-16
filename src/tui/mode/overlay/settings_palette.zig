//! Explicit choices for persistent user settings. No changes until activation.
const std = @import("std");
const cbor = @import("cbor");
const tp = @import("thespian");
const tui = @import("../../tui.zig");
const root = @import("soft_root").root;

pub fn save(comptime key: []const u8, value: []const u8) !void {
    const a = std.heap.c_allocator;
    const FT = @FieldType(@import("config"), key);
    const encoded = if (FT == bool or @typeInfo(FT) == .int)
        try a.dupe(u8, value)
    else
        try std.json.Stringify.valueAlloc(a, value, .{});
    defer a.free(encoded);
    try root.set_science_setting(key, encoded, a);
    tui.reload_user_config();
    tui.message("Saved {s}: {s}", .{ key, value });
}

pub fn Picker(comptime key: []const u8, comptime title: []const u8) type {
    return Options(key, title, &.{}).Type;
}

pub fn NumberPicker(comptime key: []const u8, comptime title: []const u8, comptime choices: []const []const u8) type {
    return Options(key, title, choices).Type;
}

fn Options(comptime key: []const u8, comptime title: []const u8, comptime choices: []const []const u8) type {
    return struct {
        pub const Type = @import("palette.zig").Create(@This());
        pub const label = title;
        pub const name = title;
        pub const description = title;
        pub const placement = .center;
        pub const preserve_entry_order = true;
        pub const Entry = struct { label: []const u8, current: bool };
        pub const ValueType = struct { current_label: [32]u8 = undefined };
        pub const defaultValue: ValueType = .{};

        const FT = @FieldType(@import("config"), key);
        const optional = @typeInfo(FT) == .optional;
        const E = if (optional) @typeInfo(FT).optional.child else FT;

        fn default_label() []const u8 {
            const defaults: @import("config") = .{};
            const value: ?E = comptime @field(defaults, key);
            if (comptime value != null) {
                const v = comptime value.?;
                if (comptime E == bool) {
                    return if (v) "true" else "false";
                } else if (comptime @typeInfo(E) == .int) {
                    return std.fmt.comptimePrint("{d}", .{v});
                } else {
                    return @tagName(v);
                }
            }
            return "automatic";
        }

        const reset_label = "Restore default (" ++ default_label() ++ ")";

        pub fn load_entries(p: *Type) !usize {
            p.quick_activate_enabled = false;
            const current: ?E = @field(tui.config().*, key);
            if (comptime @typeInfo(E) == .int) {
                const current_label = try std.fmt.bufPrint(&p.value.current_label, "{d}", .{current.?});
                var found = false;
                for (choices, 0..) |label_, i| {
                    const selected = std.mem.eql(u8, current_label, label_);
                    try p.entries.append(p.allocator, .{ .label = label_, .current = selected });
                    if (selected) {
                        found = true;
                        p.initial_selected = i + 1;
                    }
                }
                if (!found) {
                    try p.entries.append(p.allocator, .{ .label = current_label, .current = true });
                    p.initial_selected = p.entries.items.len;
                }
                try p.entries.append(p.allocator, .{ .label = reset_label, .current = false });
                return 9;
            } else if (comptime E == bool) {
                for ([_]bool{ true, false }, 0..) |value, i| {
                    const selected = current == value;
                    try p.entries.append(p.allocator, .{ .label = if (value) "true" else "false", .current = selected });
                    if (selected) p.initial_selected = i + 1;
                }
                try p.entries.append(p.allocator, .{ .label = reset_label, .current = false });
                return 9;
            } else {
                for (std.enums.values(E), 0..) |value, i| {
                    const selected = current == value;
                    try p.entries.append(p.allocator, .{ .label = @tagName(value), .current = selected });
                    if (selected) p.initial_selected = i + 1;
                }
                if (optional) {
                    try p.entries.append(p.allocator, .{ .label = "automatic", .current = current == null });
                    if (current == null) p.initial_selected = p.entries.items.len;
                }
                try p.entries.append(p.allocator, .{ .label = reset_label, .current = false });
                return 9;
            }
        }

        pub fn add_list_box_entry(p: *Type, entry: *Entry, matches: ?[]const usize) !void {
            var value: std.Io.Writer.Allocating = .init(p.allocator);
            defer value.deinit();
            try cbor.writeValue(&value.writer, entry.label);
            try cbor.writeValue(&value.writer, @as([]const u8, if (entry.current) "current" else ""));
            try cbor.writeValue(&value.writer, matches orelse &[_]usize{});
            try p.list_box.add_item_with_handler(value.written(), select);
            p.items += 1;
        }

        fn select(list_box: **Type.ListBoxType, button: *Type.ButtonType, _: Type.Pos) void {
            var value: []const u8 = undefined;
            var iter = button.opts.label;
            if (!(cbor.matchString(&iter, &value) catch false)) return;
            save(key, if (std.mem.eql(u8, value, reset_label)) default_label() else value) catch |e| {
                list_box.*.opts.ctx.logger.err("settings_palette", e);
                return;
            };
            tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch |e| list_box.*.opts.ctx.logger.err("settings_palette", e);
        }
    };
}

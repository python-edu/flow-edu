const std = @import("std");
const cbor = @import("cbor");
const tp = @import("thespian");
const command = @import("command");

pub const Type = @import("palette.zig").Create(@This());
pub const label = "Spelling corrections";
pub const name = "spelling";
pub const description = "spelling corrections";
pub const preserve_entry_order = true;
pub const no_query = true;
pub const numbered_choices = true;
pub const Entry = struct { label: []const u8 };

pub fn load_entries_with_args(palette: *Type, ctx: command.Context) !usize {
    var text: []const u8 = undefined;
    if (!try ctx.args.match(.{tp.extract(&text)})) return 0;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |word| {
        const index = palette.entries.items.len + 1;
        const owned = if (index <= 9)
            try std.fmt.allocPrint(palette.allocator, "{d}. {s}", .{ index, word })
        else
            try palette.allocator.dupe(u8, word);
        errdefer palette.allocator.free(owned);
        try palette.entries.append(palette.allocator, .{ .label = owned });
    }
    return 0;
}

pub fn deinit(palette: *Type) void {
    for (palette.entries.items) |entry| palette.allocator.free(entry.label);
}

pub fn add_list_box_entry(palette: *Type, entry: *Entry, matches: ?[]const usize) !void {
    var value: std.Io.Writer.Allocating = .init(palette.allocator);
    defer value.deinit();
    try cbor.writeValue(&value.writer, entry.label);
    try cbor.writeValue(&value.writer, @as([]const u8, ""));
    try cbor.writeValue(&value.writer, matches orelse &[_]usize{});
    try palette.list_box.add_item_with_handler(value.written(), select);
    palette.items += 1;
}

fn select(list_box: **Type.ListBoxType, button: *Type.ButtonType, _: Type.Pos) void {
    var word: []const u8 = undefined;
    var iter = button.opts.label;
    if (!(cbor.matchString(&iter, &word) catch false)) return;
    if (word.len >= 3 and word[0] >= '1' and word[0] <= '9' and std.mem.eql(u8, word[1..3], ". ")) word = word[3..];
    tp.self_pid().send(.{ "cmd", "exit_overlay_mode" }) catch |e| list_box.*.opts.ctx.logger.err("spell_palette", e);
    tp.self_pid().send(.{ "cmd", "spell_replace_word", .{word} }) catch |e| list_box.*.opts.ctx.logger.err("spell_palette", e);
}

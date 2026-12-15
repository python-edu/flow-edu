//! Bounded decoding of ripgrep JSON output and nearby lines for the picker.
const std = @import("std");
const scan = @import("science_file_scan.zig");

pub const max_output = 1024 * 1024;
pub const max_matches = 128;
pub const Line = struct { path: []const u8, number: usize, text: []const u8, matched: bool };

fn field(v: std.json.Value, key: []const u8) ?std.json.Value {
    return if (v == .object) v.object.get(key) else null;
}
fn string(v: std.json.Value) ?[]const u8 {
    return if (v == .string) v.string else null;
}
fn text_field(v: std.json.Value, key: []const u8) ?[]const u8 {
    return string(field(field(v, key) orelse return null, "text") orelse return null);
}

/// The allocator is an arena owned by the worker. Ignore non-text/binary paths
/// and incomplete JSON records (for example at the output limit).
pub fn parse(a: std.mem.Allocator, bytes: []const u8) !std.ArrayList(Line) {
    var result: std.ArrayList(Line) = .empty;
    var it = std.mem.splitScalar(u8, bytes[0..@min(bytes.len, max_output)], '\n');
    while (it.next()) |raw| {
        if (raw.len == 0) continue;
        const parsed = std.json.parseFromSlice(std.json.Value, a, raw, .{ .allocate = .alloc_always }) catch continue;
        const v = parsed.value;
        const kind = string(field(v, "type") orelse continue) orelse continue;
        const matched = std.mem.eql(u8, kind, "match");
        if (!matched and !std.mem.eql(u8, kind, "context")) continue;
        const data = field(v, "data") orelse continue;
        const path = text_field(data, "path") orelse continue;
        if (path.len == 0 or path.len > std.fs.max_path_bytes or !std.unicode.utf8ValidateSlice(path) or std.mem.indexOfAny(u8, path, "\x00\x1b\n\r\t") != null) continue;
        const n = field(data, "line_number") orelse continue;
        if (n != .integer or n.integer < 1) continue;
        const text = text_field(data, "lines") orelse continue;
        if (text.len > 4096 or scan.preview_text(text, false) == null) continue;
        try result.append(a, .{ .path = path, .number = @intCast(n.integer), .text = std.mem.trimEnd(u8, text, "\r\n"), .matched = matched });
    }
    return result;
}

pub fn excerpt(a: std.mem.Allocator, rows: []const Line, index: usize) ![]u8 {
    var out: std.Io.Writer.Allocating = .init(a);
    errdefer out.deinit();
    const selected = rows[index];
    for (rows[index -| 2..@min(rows.len, index + 3)]) |row| {
        if (!std.mem.eql(u8, row.path, selected.path)) continue;
        if (row.number < selected.number -| 2 or row.number > selected.number + 2) continue;
        // A long source line may be clipped in the UI, never split UTF-8 bytes.
        try out.writer.print("{s} {d}  {s}\n", .{ if (row.number == selected.number) ">" else " ", row.number, row.text });
    }
    return out.toOwnedSlice();
}

test "decode match and surrounding context without mixing files" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const rows = try parse(a,
        \\{"type":"context","data":{"path":{"text":"a.py"},"line_number":2,"lines":{"text":"before\n"}}}
        \\{"type":"match","data":{"path":{"text":"a.py"},"line_number":3,"lines":{"text":"żółć\n"}}}
        \\{"type":"context","data":{"path":{"text":"a.py"},"line_number":4,"lines":{"text":"after\n"}}}
        \\{"type":"match","data":{"path":{"text":"b.py"},"line_number":4,"lines":{"text":"other\n"}}}
        \\{"type":"match","data":{"path":{"text":"evil\u001b"},"line_number":1,"lines":{"text":"bad"}}}
        \\{"type":"match"
    );
    try std.testing.expectEqual(@as(usize, 4), rows.items.len);
    try std.testing.expect(rows.items[1].matched);
    try std.testing.expectEqualStrings("  2  before\n> 3  żółć\n  4  after\n", try excerpt(a, rows.items, 1));
}

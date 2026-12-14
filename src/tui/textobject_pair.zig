//! Bounded delimiter-pair search. Positions are half-open only when converted
//! into selections by the caller; this module returns the two delimiter positions.
const std = @import("std");

pub fn Pair(comptime Pos: type) type {
    return struct { left: Pos, right: Pos };
}

/// Reader supplies Pos, token(pos), left(*pos), right(*pos), after(a,b).
/// Symmetric delimiters are matched on a single line, respecting escapes.
/// Asymmetric delimiters support nesting and multiple lines. This is a raw
/// text fallback, not a syntax-aware parser.
pub fn find(reader: anytype, anchor: @TypeOf(reader).Pos, open: []const u8, close: []const u8, limit: usize) ?Pair(@TypeOf(reader).Pos) {
    if (std.mem.eql(u8, open, close)) return findQuote(reader, anchor, open, limit);
    var pos = anchor;
    if (std.mem.eql(u8, reader.token(pos), close) and !reader.left(&pos)) return null;
    var depth: usize = 0;
    var left: ?@TypeOf(reader).Pos = null;
    for (0..limit) |_| {
        const token = reader.token(pos);
        if (std.mem.eql(u8, token, close)) {
            depth += 1;
        } else if (std.mem.eql(u8, token, open)) {
            if (depth == 0) {
                left = pos;
                break;
            }
            depth -= 1;
        }
        if (!reader.left(&pos)) break;
    }
    const begin = left orelse return null;
    pos = begin;
    depth = 0;
    for (0..limit) |_| {
        if (!reader.right(&pos)) return null;
        const token = reader.token(pos);
        if (std.mem.eql(u8, token, open)) {
            depth += 1;
        } else if (std.mem.eql(u8, token, close)) {
            if (depth == 0) {
                if (reader.after(anchor, pos)) return null;
                return .{ .left = begin, .right = pos };
            }
            depth -= 1;
        }
    }
    return null;
}

fn findQuote(reader: anytype, anchor: @TypeOf(reader).Pos, quote: []const u8, limit: usize) ?Pair(@TypeOf(reader).Pos) {
    var pos = anchor;
    // Start at the actual beginning of the line, not at a truncated window,
    // because otherwise the opening/closing quote parity would be unknown.
    var reached_start = false;
    for (0..limit) |_| {
        var prev = pos;
        if (!reader.left(&prev) or std.mem.eql(u8, reader.token(prev), "\n")) {
            reached_start = true;
            break;
        }
        pos = prev;
    }
    if (!reached_start) return null;
    var left: ?@TypeOf(reader).Pos = null;
    var escaped = false;
    for (0..limit) |_| {
        const token = reader.token(pos);
        if (token.len == 0 or std.mem.eql(u8, token, "\n")) break;
        if (escaped) {
            escaped = false;
        } else if (std.mem.eql(u8, token, "\\")) {
            escaped = true;
        } else if (std.mem.eql(u8, token, quote)) {
            if (left) |begin| {
                if (!reader.after(begin, anchor) and !reader.after(anchor, pos)) return .{ .left = begin, .right = pos };
                left = null;
            } else {
                if (reader.after(pos, anchor)) return null;
                left = pos;
            }
        }
        if (!reader.right(&pos)) break;
    }
    return null;
}

const TestReader = struct {
    text: []const u8,
    const Pos = usize;
    fn token(self: @This(), pos: Pos) []const u8 {
        return if (pos < self.text.len) self.text[pos..][0..1] else "";
    }
    fn left(_: @This(), pos: *Pos) bool {
        if (pos.* == 0) return false;
        pos.* -= 1;
        return true;
    }
    fn right(self: @This(), pos: *Pos) bool {
        if (pos.* >= self.text.len) return false;
        pos.* += 1;
        return true;
    }
    fn after(_: @This(), a: Pos, b: Pos) bool {
        return a > b;
    }
};

test "nested, multiple-line and boundary brackets" {
    const cases = [_]struct { text: []const u8, at: usize, open: []const u8, close: []const u8, left: usize, right: usize }{
        .{ .text = "print(values)", .at = 7, .open = "(", .close = ")", .left = 5, .right = 12 },
        .{ .text = "a(b(c)d)e", .at = 4, .open = "(", .close = ")", .left = 3, .right = 5 },
        .{ .text = "a(b(c)d)e", .at = 5, .open = "(", .close = ")", .left = 3, .right = 5 },
        .{ .text = "a(b(c)d)e", .at = 6, .open = "(", .close = ")", .left = 1, .right = 7 },
        .{ .text = "[\n  a\n]", .at = 4, .open = "[", .close = "]", .left = 0, .right = 6 },
        .{ .text = "{}", .at = 0, .open = "{", .close = "}", .left = 0, .right = 1 },
    };
    for (cases) |c| {
        const result = find(TestReader{ .text = c.text }, c.at, c.open, c.close, 64).?;
        try std.testing.expectEqual(c.left, result.left);
        try std.testing.expectEqual(c.right, result.right);
    }
}

test "quotes respect escapes and containing pair" {
    const text = "a = \"a\\\"b\" + \"cd\"";
    const first = find(TestReader{ .text = text }, 8, "\"", "\"", 64).?;
    try std.testing.expectEqual(@as(usize, 4), first.left);
    try std.testing.expectEqual(@as(usize, 9), first.right);
    const second = find(TestReader{ .text = text }, 15, "\"", "\"", 64).?;
    try std.testing.expectEqual(@as(usize, 13), second.left);
    try std.testing.expectEqual(@as(usize, 16), second.right);
    try std.testing.expect(find(TestReader{ .text = text }, 11, "\"", "\"", 64) == null);
}

test "no pair, unmatched delimiters and search limit" {
    try std.testing.expect(find(TestReader{ .text = "a(b)c" }, 4, "(", ")", 64) == null);
    try std.testing.expect(find(TestReader{ .text = "a(b" }, 2, "(", ")", 64) == null);
    try std.testing.expect(find(TestReader{ .text = "a(b)c" }, 2, "(", ")", 1) == null);
    try std.testing.expect(find(TestReader{ .text = "\"x\ny\"" }, 1, "\"", "\"", 64) == null);
}

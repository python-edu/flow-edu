//! Bounded, presentation-only delimited text layout. No buffer writes.
const std = @import("std");
const Allocator = std.mem.Allocator;

pub const max_bytes = 128 * 1024;
pub const max_rows = 2048;
pub const max_fields = 64;
pub const max_line_bytes = 8192;
const candidates = [_]u8{ ',', ';', '\t', '|', ':', '@' };

pub fn validSeparator(c: u8) bool {
    return c == '\t' or (c >= 32 and c < 127 and c != '"');
}

const Fields = struct {
    ends: [max_fields]usize = undefined,
    count: usize = 0,
    fn add(self: *Fields, end: usize) !void {
        if (self.count == max_fields) return error.TooManyFields;
        self.ends[self.count] = end;
        self.count += 1;
    }
};

// A record may contain quoted separators and doubled quotes. Physical multiline
// records are deliberately left in raw view, rather than misrepresenting them.
fn parse(line: []const u8, sep: u8) !Fields {
    if (line.len > max_line_bytes) return error.LineTooLong;
    var result: Fields = .{};
    var state: enum { start, plain, quoted, closed } = .start;
    var i: usize = 0;
    while (i < line.len) : (i += 1) {
        const c = line[i];
        if (state == .quoted) {
            if (c == '"') {
                if (i + 1 < line.len and line[i + 1] == '"') i += 1 else state = .closed;
            }
        } else if (c == sep) {
            try result.add(i);
            state = .start;
        } else if (state == .start and c == '"') {
            state = .quoted;
        } else if (state == .closed) {
            // Some producers put spaces between the closing quote and delimiter.
            if (c != ' ') return error.InvalidQuote;
        } else {
            state = .plain;
        }
    }
    if (state == .quoted) return error.MultilineOrIncompleteQuote;
    try result.add(line.len);
    return result;
}

fn record(line: []const u8) []const u8 {
    return if (std.mem.endsWith(u8, line, "\r")) line[0 .. line.len - 1] else line;
}

pub fn detect(text: []const u8) ?u8 {
    if (text.len > max_bytes) return null;
    const common = detectCandidates(text, &candidates, false);
    if (common.found) return common.separator;
    // Only try unusual punctuation if no conventional delimiter is plausible.
    // Require at least two records to avoid guessing from a single text line.
    return detectCandidates(text, "!#$%&'()*+-./<=>?[]\\^_`{}~", true).separator;
}

const Detection = struct { separator: ?u8, found: bool };
fn detectCandidates(text: []const u8, choices: []const u8, unusual: bool) Detection {
    var best: ?u8 = null;
    var best_score: usize = 0;
    var tie = false;
    for (choices) |sep| {
        var lines = std.mem.splitScalar(u8, text, '\n');
        var count: usize = 0;
        var expected: usize = 0;
        var matching: usize = 0;
        var failed = false;
        while (lines.next()) |raw| {
            const line = record(raw);
            if (line.len == 0) continue;
            const fields = parse(line, sep) catch {
                failed = true;
                break;
            };
            if (count == 0) expected = fields.count;
            if (expected < 2 or fields.count != expected) {
                failed = true;
                break;
            }
            count += 1;
            matching += 1;
            if (count >= 32) break;
        }
        if (failed or expected < 2 or count < @as(usize, if (unusual) 2 else 1) or matching != count) continue;
        const score = matching * (expected - 1);
        if (score > best_score) {
            best = sep;
            best_score = score;
            tie = false;
        } else if (score == best_score) tie = true;
    }
    return .{ .separator = if (tie) null else best, .found = best != null };
}

const Pad = struct { col: usize, amount: usize, separator: bool = false };
const Row = struct { begin: usize, end: usize };

pub const Layout = struct {
    allocator: Allocator,
    rows: std.ArrayList(Row) = .empty,
    pads: std.ArrayList(Pad) = .empty,
    separator: u8,
    max_width: usize = 0,

    pub fn deinit(self: *Layout) void {
        self.rows.deinit(self.allocator);
        self.pads.deinit(self.allocator);
    }
    fn rowPads(self: *const Layout, row: usize) []const Pad {
        if (row >= self.rows.items.len) return &.{};
        const r = self.rows.items[row];
        return self.pads.items[r.begin..r.end];
    }
    pub fn visualCol(self: *const Layout, row: usize, raw: usize) usize {
        var visual = raw;
        for (self.rowPads(row)) |pad| {
            if (pad.col > raw) break;
            visual += pad.amount;
        }
        return visual;
    }
    pub fn rawCol(self: *const Layout, row: usize, visual: usize) usize {
        var shift: usize = 0;
        for (self.rowPads(row)) |pad| {
            if (visual < pad.col + shift) break;
            if (visual < pad.col + shift + pad.amount) return pad.col;
            shift += pad.amount;
        }
        return visual -| shift;
    }
    pub fn isSeparator(self: *const Layout, row: usize, raw: usize) bool {
        for (self.rowPads(row)) |pad| {
            if (pad.col > raw) break;
            if (pad.col == raw and pad.separator) return true;
        }
        return false;
    }

    // width returns the display width of the actual bytes at their raw column.
    // Tab separators retain their raw width; virtual trailing padding makes
    // their total display width uniform across rows.
    pub fn build(a: Allocator, text: []const u8, sep: u8, context: anytype, comptime width: anytype, tab_width: usize) !?Layout {
        if (text.len > max_bytes or !validSeparator(sep)) return null;
        var widths: [max_fields]usize = @splat(0);
        var max_sep_width: usize = if (sep == '\t') tab_width else 1;
        var lines = std.mem.splitScalar(u8, text, '\n');
        var n: usize = 0;
        var found = false;
        while (lines.next()) |raw| {
            n += 1;
            if (n > max_rows) return null;
            const line = record(raw);
            const fields = parse(line, sep) catch return null;
            found = found or fields.count > 1;
            var start: usize = 0;
            var col: usize = 0;
            for (fields.ends[0..fields.count], 0..) |end, j| {
                const w = width(context, line[start..end], col);
                widths[j] = @max(widths[j], w);
                col += w;
                if (end < line.len) {
                    const sw = width(context, line[end .. end + 1], col);
                    max_sep_width = @max(max_sep_width, sw);
                    col += sw;
                }
                start = end + 1;
            }
        }
        if (!found) return null;
        var layout: Layout = .{ .allocator = a, .separator = sep };
        errdefer layout.deinit();
        lines = std.mem.splitScalar(u8, text, '\n');
        while (lines.next()) |raw| {
            const begin = layout.pads.items.len;
            const line = record(raw);
            const fields = parse(line, sep) catch unreachable;
            var start: usize = 0;
            var col: usize = 0;
            var shift: usize = 0;
            for (fields.ends[0..fields.count], 0..) |end, j| {
                const w = width(context, line[start..end], col);
                col += w;
                if (end < line.len) {
                    const before = widths[j] - w;
                    try layout.pads.append(a, .{ .col = col, .amount = before, .separator = true });
                    shift += before;
                    const sw = width(context, line[end .. end + 1], col);
                    col += sw;
                    const after = max_sep_width - sw;
                    if (after > 0) try layout.pads.append(a, .{ .col = col, .amount = after });
                    shift += after;
                }
                start = end + 1;
            }
            try layout.rows.append(a, .{ .begin = begin, .end = layout.pads.items.len });
            layout.max_width = @max(layout.max_width, col + shift);
        }
        return layout;
    }
};

fn testWidth(_: void, text: []const u8, raw: usize) usize {
    var col = raw;
    for (text) |c| {
        if (c == '\t') col += 4 - col % 4 else if (c & 0xc0 != 0x80) col += 1;
    }
    return col - raw;
}

test "detect conventional delimiters, reject ambiguity" {
    try std.testing.expectEqual(@as(?u8, ';'), detect("a;b\n1;2\n"));
    try std.testing.expectEqual(@as(?u8, ','), detect("a,b\n\"x,y\",z\n"));
    try std.testing.expectEqual(@as(?u8, '\t'), detect("a\tb\n1\t2"));
    try std.testing.expectEqual(@as(?u8, '|'), detect("a|b\n1|2"));
    try std.testing.expectEqual(@as(?u8, '@'), detect("a@b@c\n1@\"x@y\"@3\n2@@4\n"));
    try std.testing.expectEqual(@as(?u8, null), detect("a,b;c\n1,2;3"));
}
test "quoted delimiters and escaped quotes" {
    const f = try parse("\"a,b\",\"x\"\"y\",,", ',');
    try std.testing.expectEqualSlices(usize, &.{ 5, 12, 13, 14 }, f.ends[0..f.count]);
    try std.testing.expectError(error.MultilineOrIncompleteQuote, parse("\"a,b", ','));
}
test "visual mapping with padding, empty fields and Unicode" {
    var l = (try Layout.build(std.testing.allocator, "a,,z\nłąka,bb,z", ',', {}, testWidth, 4)).?;
    defer l.deinit();
    try std.testing.expectEqual(@as(usize, 4), l.visualCol(0, 1));
    try std.testing.expectEqual(@as(usize, 7), l.visualCol(0, 2));
    try std.testing.expectEqual(@as(usize, 1), l.rawCol(0, 2));
    try std.testing.expectEqual(@as(usize, 2), l.rawCol(0, 6));
    for (0..4) |col| try std.testing.expectEqual(col, l.rawCol(0, l.visualCol(0, col)));
}
test "tab separators preserve raw position and align fields" {
    var l = (try Layout.build(std.testing.allocator, "a\tb\nabc\tc", '\t', {}, testWidth, 4)).?;
    defer l.deinit();
    try std.testing.expectEqual(@as(usize, 3), l.visualCol(0, 1));
    try std.testing.expectEqual(@as(usize, 7), l.visualCol(0, 4));
    try std.testing.expectEqual(@as(usize, 7), l.visualCol(1, 4));
    try std.testing.expectEqual(@as(usize, 4), l.rawCol(1, 5));
}
test "custom separator, CRLF and incomplete data fallback" {
    var l = (try Layout.build(std.testing.allocator, "x^y\r\nlong^z\r\n", '^', {}, testWidth, 4)).?;
    defer l.deinit();
    try std.testing.expectEqual(@as(usize, 4), l.visualCol(0, 1));
    try std.testing.expect((try Layout.build(std.testing.allocator, "\"x\ny\",z", ',', {}, testWidth, 4)) == null);
    try std.testing.expect((try Layout.build(std.testing.allocator, "abc", ',', {}, testWidth, 4)) == null);
}

test "unusual punctuation and conservative fallback" {
    try std.testing.expectEqual(@as(?u8, '&'), detect("id&city&value\n1&Kraków&2.5\n2&\"A&B\"&3.2\n3&&4.0\n"));
    try std.testing.expectEqual(@as(?u8, '#'), detect("id#city#value\n1#Kraków#2.5\n2##3.2\n"));
    try std.testing.expectEqual(@as(?u8, null), detect("a&b#c\n1&2#3\n"));
    try std.testing.expectEqual(@as(?u8, null), detect("a&b"));
    try std.testing.expectEqual(@as(?u8, ';'), detect("id;value\n1;2.5\n2;3.5\n"));
}

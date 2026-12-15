//! Ranking for the file picker only. Continuous matches always outrank fuzzy ones.
//! Match positions are UTF-8 byte offsets, never offsets into a multibyte character.
const std = @import("std");

pub const Match = struct {
    score: i32,
    positions: []usize,
    pub fn deinit(self: Match, a: std.mem.Allocator) void {
        a.free(self.positions);
    }
};

pub const Fold = *const fn ([]const u8, []const u8) bool;

fn find_contiguous(text: []const u8, needle: []const u8, folded: Fold) ?usize {
    var it = (std.unicode.Utf8View.init(text) catch return null).iterator();
    var offset: usize = 0;
    while (it.nextCodepointSlice()) |cp| {
        if (folded(text[offset..], needle)) return offset;
        offset += cp.len;
    }
    return null;
}

/// The caller supplies Unicode-aware prefix comparison. Only this selector uses
/// fuzzy fallback; command palettes and completion retain their current rules.
pub fn rank(a: std.mem.Allocator, path: []const u8, query: []const u8, folded: Fold) !?Match {
    if (!std.unicode.utf8ValidateSlice(path) or !std.unicode.utf8ValidateSlice(query)) return null;
    const base_start = if (std.mem.lastIndexOfAny(u8, path, "/\\")) |p| p + 1 else 0;
    var positions: std.ArrayList(usize) = .empty;
    errdefer positions.deinit(a);
    var terms = std.mem.tokenizeAny(u8, query, " \t");
    var score: i32 = 0;
    var all_contiguous = true;
    var count: usize = 0;
    while (terms.next()) |term| {
        count += 1;
        const in_base = find_contiguous(path[base_start..], term, folded);
        const start = if (in_base) |p| base_start + p else find_contiguous(path, term, folded);
        if (start) |s| {
            var h = (std.unicode.Utf8View.init(path[s..]) catch unreachable).iterator();
            var n = (std.unicode.Utf8View.init(term) catch unreachable).iterator();
            var offset = s;
            while (n.nextCodepointSlice()) |_| {
                try positions.append(a, offset);
                offset += (h.nextCodepointSlice() orelse unreachable).len;
            }
            score += if (in_base != null) @as(i32, 200) else 100;
            if (s == base_start) score += 40;
            if (s >= base_start and offset == path.len) score += 30;
        } else {
            all_contiguous = false;
            var n = (std.unicode.Utf8View.init(term) catch unreachable).iterator();
            var h = (std.unicode.Utf8View.init(path) catch unreachable).iterator();
            var offset: usize = 0;
            while (n.nextCodepointSlice()) |wanted| {
                var matched = false;
                while (h.nextCodepointSlice()) |cp| {
                    const at = offset;
                    offset += cp.len;
                    if (!folded(cp, wanted)) continue;
                    try positions.append(a, at);
                    matched = true;
                    break;
                }
                if (!matched) {
                    positions.deinit(a);
                    return null;
                }
            }
        }
    }
    // Reserve a separate score band for all-contiguous matches, irrespective
    // of number of terms or length. Prefer shorter paths on ties in caller.
    score = @min(score, 99999);
    if (count != 0 and all_contiguous) score += 100000;
    std.mem.sort(usize, positions.items, {}, std.sort.asc(usize));
    var unique: usize = 0;
    for (positions.items) |p| {
        if (unique != 0 and positions.items[unique - 1] == p) continue;
        positions.items[unique] = p;
        unique += 1;
    }
    positions.shrinkRetainingCapacity(unique);
    return .{ .score = score, .positions = try positions.toOwnedSlice(a) };
}

fn ascii_fold(text: []const u8, needle: []const u8) bool {
    return needle.len <= text.len and std.ascii.eqlIgnoreCase(text[0..needle.len], needle);
}

test "continuous results outrank distributed characters" {
    const a = std.testing.allocator;
    const exact = (try rank(a, "docs/python_install.md", "python", ascii_fold)).?;
    defer exact.deinit(a);
    const scattered = (try rank(a, "p-y-t-h-o-n.txt", "python", ascii_fold)).?;
    defer scattered.deinit(a);
    try std.testing.expect(exact.score > scattered.score);
    try std.testing.expectEqualSlices(usize, &.{ 5, 6, 7, 8, 9, 10 }, exact.positions);
}

test "multiple fragments and filename ranking" {
    const a = std.testing.allocator;
    const exact = (try rank(a, "docs/python_install.md", "INSTALL python", ascii_fold)).?;
    defer exact.deinit(a);
    const in_dir = (try rank(a, "python/install/readme.md", "INSTALL python", ascii_fold)).?;
    defer in_dir.deinit(a);
    try std.testing.expect(exact.score > in_dir.score);
    try std.testing.expect((try rank(a, "docs/python_install.md", "python raster", ascii_fold)) == null);
}

test "fuzzy abbreviation and valid UTF-8 offsets" {
    const a = std.testing.allocator;
    const m = (try rank(a, "Łódź/python_install.md", "pyinst", ascii_fold)).?;
    defer m.deinit(a);
    try std.testing.expectEqualSlices(usize, &.{ 8, 9, 15, 16, 17, 18 }, m.positions);
    const polish = (try rank(a, "Łódź/żółć.txt", "żó", ascii_fold)).?;
    defer polish.deinit(a);
    try std.testing.expectEqualSlices(usize, &.{ 8, 10 }, polish.positions);
    try std.testing.expect((try rank(a, "\xff", "x", ascii_fold)) == null);
}

test "empty and duplicate terms" {
    const a = std.testing.allocator;
    const empty = (try rank(a, "a.py", "", ascii_fold)).?;
    defer empty.deinit(a);
    try std.testing.expectEqual(@as(usize, 0), empty.positions.len);
    const dup = (try rank(a, "a.py", "py py", ascii_fold)).?;
    defer dup.deinit(a);
    try std.testing.expectEqualSlices(usize, &.{ 2, 3 }, dup.positions);
}

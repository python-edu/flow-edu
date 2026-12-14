const std = @import("std");

pub const Placement = struct { y: usize, rows: usize };

// Coordinates are absolute terminal rows. `limit` is exclusive and excludes
// the status line. The returned client box leaves room for both borders.
pub fn place(limit: usize, cursor: usize, desired: usize, top: usize, bottom: usize) Placement {
    const gap = top + bottom;
    const below_y = cursor + 1 + top;
    const below = limit -| below_y -| bottom;
    const above = @min(cursor, limit) -| gap;
    if (below >= desired or below >= above) return .{ .y = @min(below_y, limit), .rows = @min(desired, below) };
    const rows = @min(desired, above);
    return .{ .y = @min(cursor, limit) -| bottom -| rows, .rows = rows };
}

test "fits below cursor" {
    try std.testing.expectEqual(Placement{ .y = 7, .rows = 8 }, place(39, 5, 8, 1, 1));
}
test "opens above bottom cursor with full menu" {
    try std.testing.expectEqual(Placement{ .y = 29, .rows = 8 }, place(39, 38, 8, 1, 1));
}
test "small terminal clips to larger side" {
    try std.testing.expectEqual(Placement{ .y = 1, .rows = 3 }, place(8, 5, 8, 1, 1));
}
test "does not underflow in tiny terminal" {
    try std.testing.expectEqual(@as(usize, 0), place(1, 0, 8, 1, 1).rows);
}

test "nonempty menu never covers cursor or status line" {
    for (3..48) |limit| {
        for (0..limit) |cursor| {
            for (1..10) |desired| {
                const p = place(limit, cursor, desired, 1, 1);
                if (p.rows == 0) continue;
                try std.testing.expect(p.y >= 1);
                try std.testing.expect(p.y + p.rows + 1 <= limit);
                try std.testing.expect(p.y + p.rows + 1 <= cursor or p.y - 1 > cursor);
            }
        }
    }
}

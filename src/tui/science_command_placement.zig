//! Command palette: fixed lower-left anchor; expand upward as matches grow.
const std = @import("std");

pub const Layout = struct { y: usize, x: usize, h: usize, w: usize, view_rows: usize };

pub fn place(rows: usize, cols: usize, desired_width: usize, matches: usize, headers: usize, top: usize, bottom: usize, left: usize, right: usize) Layout {
    // Reserve the last row for the status bar. A small palette is centred
    // vertically near the middle of the lower half, not at the status bar.
    const usable = rows -| 1;
    const anchor = @min(usable, usable - usable / 4 + 2);
    const padding_y = top + bottom;
    const max_h = @min(anchor, @max(usable / 2, headers + padding_y + 1));
    const capacity = max_h -| padding_y -| headers;
    const h = @min(headers, max_h -| padding_y) + @min(matches, capacity);
    const x = @min(cols / 4, cols -| left -| right -| 1);
    // Wide terminals: left half. Narrow terminals: allow more space for labels.
    const max_width = @max(cols / 2, @min(cols, 64));
    const w = @min(desired_width, @min(max_width -| left -| right, cols -| x -| left -| right));
    return .{ .y = anchor -| bottom -| h, .x = x + left, .w = w, .h = h, .view_rows = capacity };
}

test "one result is near the centre of lower left quadrant" {
    const p = place(40, 140, 96, 1, 1, 1, 1, 0, 0);
    try std.testing.expectEqual(Layout{ .y = 29, .x = 35, .h = 2, .w = 70, .view_rows = 16 }, p);
}
test "long list grows upward, with unchanged bottom and width" {
    const short = place(40, 140, 96, 1, 1, 1, 1, 0, 0);
    const long = place(40, 140, 96, 500, 1, 1, 1, 0, 0);
    try std.testing.expectEqual(short.y + short.h, long.y + long.h);
    try std.testing.expectEqual(short.w, long.w);
    try std.testing.expect(long.y < short.y);
    try std.testing.expectEqual(@as(usize, 17), long.h);
}
test "empty list retains input row" {
    const p = place(40, 140, 96, 0, 1, 1, 1, 0, 0);
    try std.testing.expectEqual(@as(usize, 1), p.h);
    try std.testing.expectEqual(@as(usize, 31), p.y + p.h);
}
test "normal terminal sizes and padding stay inside usable screen" {
    for (5..100) |rows| for (8..180) |cols| for (0..3) |pad| {
        const p = place(rows, cols, 100, 500, 1, pad, pad, pad, pad);
        try std.testing.expect(p.x >= pad);
        try std.testing.expect(p.x + p.w + pad <= cols);
        if (p.h == 0) continue;
        try std.testing.expect(p.y >= pad);
        try std.testing.expect(p.y + p.h + pad <= rows - 1);
    };
}

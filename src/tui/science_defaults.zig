const std = @import("std");

// Values are counts of normal-background display columns, not hard wrap limits.
pub fn columns(language: []const u8, fallback: []const u16) []const u16 {
    if (std.mem.eql(u8, language, "python")) return &.{79};
    for ([_][]const u8{ "text", "markdown", "markdown-inline", "latex", "typst", "org", "rst", "asciidoc" }) |name|
        if (std.mem.eql(u8, language, name)) return &.{120};
    for ([_][]const u8{ "javascript", "typescript", "tsx", "jsx", "html", "css" }) |name|
        if (std.mem.eql(u8, language, name)) return &.{80};
    for ([_][]const u8{ "go", "csv", "tsv" }) |name|
        if (std.mem.eql(u8, language, name)) return &.{};
    if (std.mem.eql(u8, language, "rust")) return &.{100};
    return fallback;
}

test "Science overflow boundaries" {
    const fallback: []const u16 = &.{88};
    try std.testing.expectEqualSlices(u16, &.{79}, columns("python", fallback));
    for ([_][]const u8{ "text", "markdown", "latex" }) |name|
        try std.testing.expectEqualSlices(u16, &.{120}, columns(name, fallback));
    try std.testing.expectEqualSlices(u16, &.{100}, columns("rust", fallback));
    try std.testing.expectEqualSlices(u16, &.{80}, columns("javascript", fallback));
    try std.testing.expectEqualSlices(u16, &.{}, columns("csv", fallback));
    try std.testing.expectEqualSlices(u16, &.{}, columns("go", fallback));
    try std.testing.expectEqualSlices(u16, fallback, columns("zig", fallback));
}

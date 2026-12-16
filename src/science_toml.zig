//! Flat TOML settings supported by Flow Edu. This is intentionally a
//! documented subset, not a general TOML implementation.
const std = @import("std");
fn trim(s: []const u8) []const u8 {
    return std.mem.trim(u8, s, " \t\r");
}

fn uncomment(line: []const u8) []const u8 {
    var quoted = false;
    var escaped = false;
    for (line, 0..) |ch, i| {
        if (escaped) {
            escaped = false;
            continue;
        }
        if (quoted and ch == '\\') {
            escaped = true;
            continue;
        }
        if (ch == '"') quoted = !quoted;
        if (!quoted and ch == '#') return line[0..i];
    }
    return line;
}

/// The supplied allocator must be an arena. On failure, target is unchanged.
/// Supported values: double-quoted strings, decimal numbers, booleans and
/// single-line arrays thereof. No sections, inline tables or null values.
pub fn parse(comptime T: type, a: std.mem.Allocator, target: *T, text: []const u8, bad_line: *usize) !void {
    return parse_mask(T, a, target, text, bad_line, null);
}

pub fn Mask(comptime T: type) type {
    return [@typeInfo(T).@"struct".field_names.len]bool;
}

pub fn parse_mask(comptime T: type, a: std.mem.Allocator, target: *T, text: []const u8, bad_line: *usize, mask: ?*Mask(T)) !void {
    @setEvalBranchQuota(100_000);
    var next = target.*;
    var touched: Mask(T) = @splat(false);
    var seen: std.StringHashMapUnmanaged(void) = .empty;
    defer seen.deinit(a);
    var lines = std.mem.splitScalar(u8, text, '\n');
    bad_line.* = 0;
    while (lines.next()) |raw| {
        bad_line.* += 1;
        const line = trim(uncomment(raw));
        if (line.len == 0) continue;
        const eq = std.mem.indexOfScalar(u8, line, '=') orelse return error.ExpectedAssignment;
        const key = trim(line[0..eq]);
        const value = trim(line[eq + 1 ..]);
        if (key.len == 0 or value.len == 0) return error.ExpectedAssignment;
        if (seen.contains(key)) return error.DuplicateKey;
        try seen.put(a, key, {});
        if (std.mem.eql(u8, key, "include_files")) return error.UnsupportedKey;
        var known = false;
        inline for (@typeInfo(T).@"struct".field_names, @typeInfo(T).@"struct".field_types, 0..) |name, FT, idx| {
            if (std.mem.eql(u8, key, name)) {
                known = true;
                const automatic = if (comptime std.mem.eql(u8, name, "gutter_line_numbers_mode")) std.mem.eql(u8, value, "\"automatic\"") else false;
                if (automatic) {
                    if (comptime std.mem.eql(u8, name, "gutter_line_numbers_mode")) @field(next, name) = null;
                } else {
                    const parsed = std.json.parseFromSliceLeaky(FT, a, value, .{ .allocate = .alloc_always }) catch return error.InvalidValue;
                    if (comptime @typeInfo(FT) == .optional) if (parsed == null) return error.InvalidValue;
                    @field(next, name) = parsed;
                }
                touched[idx] = true;
            }
        }
        if (!known) return error.UnknownKey;
    }
    target.* = next;
    if (mask) |m| m.* = touched;
}

pub fn defaults(comptime T: type, w: *std.Io.Writer) !void {
    try w.writeAll("# Flow Edu: built-in defaults (flat TOML subset).\n# Copy only settings you want to override. Omitted keys inherit defaults.\n# Optional null settings are omitted because TOML has no null.\n\n");
    @setEvalBranchQuota(100_000);
    const conf: T = .{};
    inline for (@typeInfo(T).@"struct".field_names, @typeInfo(T).@"struct".field_types) |name, FT| {
        const value = @field(conf, name);
        if (comptime !std.mem.eql(u8, name, "include_files")) {
            if (comptime @typeInfo(FT) == .optional) {
                if (value == null) {
                    try w.print("# {s}: unset\n", .{name});
                    continue;
                }
            }
            try w.print("{s} = ", .{name});
            var s: std.json.Stringify = .{ .writer = w };
            try s.write(value);
            try w.writeByte('\n');
        }
    }
}

const Example = struct { theme: []const u8 = "default", size: usize = 2, active: bool = true, sources: []const []const u8 = &.{"buffer"}, mode: enum { normal, other } = .normal, optional: ?usize = null };
test "flat settings and quoted hash" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var c: Example = .{};
    var line: usize = 0;
    try parse(Example, arena.allocator(), &c, "theme = \"#value\" # comment\r\nsize = 3\nactive = false\nsources = [\"buffer\", \"lsp\"]\nmode = \"other\"\n", &line);
    try std.testing.expectEqualStrings("#value", c.theme);
    try std.testing.expectEqual(@as(usize, 3), c.size);
    try std.testing.expect(!c.active);
    try std.testing.expectEqualStrings("lsp", c.sources[1]);
    try std.testing.expect(c.mode == .other);
}
test "invalid override is atomic" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var c: Example = .{};
    var line: usize = 0;
    try std.testing.expectError(error.UnknownKey, parse(Example, arena.allocator(), &c, "size = 9\nmissing = true", &line));
    try std.testing.expectEqual(@as(usize, 2), c.size);
    try std.testing.expectEqual(@as(usize, 2), line);
    try std.testing.expectError(error.DuplicateKey, parse(Example, arena.allocator(), &c, "size = 9\nsize = 10", &line));
    try std.testing.expectError(error.InvalidValue, parse(Example, arena.allocator(), &c, "optional = null", &line));
    try std.testing.expectError(error.InvalidValue, parse(Example, arena.allocator(), &c, "size = \"bad\"", &line));
}

/// Replace one assignment without rewriting unrelated settings or comments.
pub fn replace_assignment(w: *std.Io.Writer, text: []const u8, key: []const u8, value: []const u8) !void {
    const body = if (std.mem.endsWith(u8, text, "\n")) text[0 .. text.len - 1] else text;
    var lines = std.mem.splitScalar(u8, body, '\n');
    var found = false;
    while (lines.next()) |raw| {
        if (text.len == 0) break;
        const line = trim(uncomment(raw));
        if (std.mem.indexOfScalar(u8, line, '=')) |eq| {
            if (std.mem.eql(u8, trim(line[0..eq]), key)) {
                try w.print("{s} = {s}", .{ key, value });
                const code = uncomment(raw);
                if (code.len < raw.len) try w.print(" {s}", .{raw[code.len..]});
                try w.writeByte('\n');
                found = true;
                continue;
            }
        }
        try w.print("{s}\n", .{raw});
    }
    if (!found) try w.print("{s} = {s}\n", .{ key, value });
}

test "replace one assignment preserves other settings" {
    var out: std.Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try replace_assignment(&out.writer, "# header\nsize = 2 # keep\nactive = false\n", "size", "4");
    try std.testing.expectEqualStrings("# header\nsize = 4 # keep\nactive = false\n", out.written());
}

test "automatic line number mode is a TOML string" {
    const Config = struct { gutter_line_numbers_mode: ?enum { absolute, relative } = .relative };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var conf: Config = .{};
    var line: usize = 0;
    try parse(Config, arena.allocator(), &conf, "gutter_line_numbers_mode = \"automatic\"", &line);
    try std.testing.expect(conf.gutter_line_numbers_mode == null);
}

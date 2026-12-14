pub fn control_code_to_unicode(code: u8) [:0]const u8 {
    return switch (code) {
        '\x00' => "␀",
        '\x01' => "␁",
        '\x02' => "␂",
        '\x03' => "␃",
        '\x04' => "␄",
        '\x05' => "␅",
        '\x06' => "␆",
        '\x07' => "␇",
        '\x08' => "␈",
        '\x09' => "␉",
        '\x0A' => "␊",
        '\x0B' => "␋",
        '\x0C' => "␌",
        '\x0D' => "␍",
        '\x0E' => "␎",
        '\x0F' => "␏",
        '\x10' => "␐",
        '\x11' => "␑",
        '\x12' => "␒",
        '\x13' => "␓",
        '\x14' => "␔",
        '\x15' => "␕",
        '\x16' => "␖",
        '\x17' => "␗",
        '\x18' => "␘",
        '\x19' => "␙",
        '\x1A' => "␚",
        '\x1B' => "␛",
        '\x1C' => "␜",
        '\x1D' => "␝",
        '\x1E' => "␞",
        '\x1F' => "␟",
        '\x20' => "␠",
        '\x7F' => "␡",
        else => "",
    };
}

pub const char_pairs = [_]struct { []const u8, []const u8 }{
    .{ "\"", "\"" },
    .{ "'", "'" },
    .{ "`", "`" },
    .{ "(", ")" },
    .{ "[", "]" },
    .{ "<", ">" },
    .{ "{", "}" },
    .{ "‘", "’" },
    .{ "“", "”" },
    .{ "‚", "‘" },
    .{ "«", "»" },
    .{ "¿", "?" },
    .{ "¡", "!" },
};

pub const open_close_pairs = [_]struct { []const u8, []const u8 }{
    .{ "(", ")" },
    .{ "[", "]" },
    .{ "<", ">" },
    .{ "{", "}" },
    .{ "‘", "’" },
    .{ "“", "”" },
    .{ "«", "»" },
    .{ "¿", "?" },
    .{ "¡", "!" },
};

const spinner = [_][]const u8{
    "⠋",
    "⠙",
    "⠹",
    "⠸",
    "⠼",
    "⠴",
    "⠦",
    "⠧",
    "⠇",
};

const spinner_short = [_][]const u8{
    "⠋",
    "⠙",
    "⠸",
    "⠴",
    "⠦",
    "⠇",
};

fn raw_byte_to_utf8(cp: u8, buf: []u8) ![]const u8 {
    var utf16le: [1]u16 = undefined;
    const utf16le_as_bytes = std.mem.sliceAsBytes(utf16le[0..]);
    std.mem.writeInt(u16, utf16le_as_bytes[0..2], cp, .little);
    return buf[0..try utf16LeToUtf8(buf, &utf16le)];
}

pub fn utf8_sanitize(allocator: std.mem.Allocator, input: []const u8) error{
    OutOfMemory,
    WriteFailed,
    DanglingSurrogateHalf,
    ExpectedSecondSurrogateHalf,
    UnexpectedSecondSurrogateHalf,
}![]u8 {
    var output: std.Io.Writer.Allocating = .init(allocator);
    defer output.deinit();
    var buf: [4]u8 = undefined;
    for (input) |byte| try output.writer.writeAll(try raw_byte_to_utf8(byte, &buf));
    return output.toOwnedSlice();
}

pub const TransformError = error{
    OutOfMemory,
    Utf8CannotEncodeSurrogateHalf,
    CodepointTooLarge,
    WriteFailed,
};

fn utf8_write_transform_T(comptime View: anytype, comptime field: uucode.FieldEnum, writer: *std.Io.Writer, text: []const u8) TransformError!@typeInfo(@TypeOf(View.iterator)).@"fn".return_type.? {
    const view: View = .initUnchecked(text);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const cp_ = switch (field) {
            .simple_uppercase_mapping, .simple_lowercase_mapping => uucode.get(field, cp),
            .case_folding_simple => uucode.get(field, cp),
            else => @compileError(@tagName(field) ++ " is not a unicode transformation"),
        };
        var utf8_buf: [6]u8 = undefined;
        const size = try utf8Encode(cp_, &utf8_buf);
        try writer.writeAll(utf8_buf[0..size]);
    }
    return it;
}

fn utf8_write_transform(comptime field: uucode.FieldEnum, writer: *std.Io.Writer, text: []const u8) TransformError!void {
    _ = try utf8_write_transform_T(Utf8View, field, writer, text);
}

fn utf8_partial_write_transform(comptime field: uucode.FieldEnum, writer: *std.Io.Writer, text: []const u8) TransformError![]const u8 {
    const it = try utf8_write_transform_T(Utf8PartialView, field, writer, text);
    return text[0..it.end];
}

fn utf8_transform(comptime field: uucode.FieldEnum, allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    var result: std.Io.Writer.Allocating = .init(allocator);
    defer result.deinit();
    try utf8_write_transform(field, &result.writer, text);
    return result.toOwnedSlice();
}

fn utf8_predicate_all(comptime field: uucode.FieldEnum, text: []const u8) bool {
    const view: Utf8View = .initUnchecked(text);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const result = switch (field) {
            .is_lowercase => uucode.get(field, cp),
            .changes_when_casefolded => uucode.get(field, cp),
            .changes_when_lowercased => uucode.get(field, cp),
            else => @compileError(@tagName(field) ++ " is not a unicode predicate"),
        };
        if (!result) return false;
    }
    return true;
}

fn utf8_predicate_any(comptime field: uucode.FieldEnum, text: []const u8) bool {
    const view: Utf8View = .initUnchecked(text);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const result = switch (field) {
            .is_lowercase => uucode.get(field, cp),
            .changes_when_casefolded => uucode.get(field, cp),
            .changes_when_lowercased => uucode.get(field, cp),
            else => @compileError(@tagName(field) ++ " is not a unicode predicate"),
        };
        if (result) return true;
    }
    return false;
}

pub fn to_upper(allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    return utf8_transform(.simple_uppercase_mapping, allocator, text);
}

pub fn to_lower(allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    return utf8_transform(.simple_lowercase_mapping, allocator, text);
}

/// Compare whole Unicode code points, without fuzzy matching or allocating.
pub fn starts_with_folded(text: []const u8, prefix: []const u8) bool {
    const text_view = std.unicode.Utf8View.init(text) catch return false;
    const prefix_view = std.unicode.Utf8View.init(prefix) catch return false;
    var t = text_view.iterator();
    var p = prefix_view.iterator();
    while (p.nextCodepoint()) |pc| {
        const tc = t.nextCodepoint() orelse return false;
        if (uucode.get(.case_folding_simple, tc) != uucode.get(.case_folding_simple, pc)) return false;
    }
    return true;
}

/// Byte offsets of the first contiguous case-insensitive match. Caller owns the slice.
pub fn folded_match_positions(allocator: std.mem.Allocator, text: []const u8, query: []const u8) std.mem.Allocator.Error!?[]usize {
    if (query.len == 0) return null;
    var iter = (std.unicode.Utf8View.init(text) catch return null).iterator();
    const needle_view = std.unicode.Utf8View.init(query) catch return null;
    var offset: usize = 0;
    while (iter.nextCodepointSlice()) |cp| {
        if (starts_with_folded(text[offset..], query)) {
            var positions: std.ArrayList(usize) = .empty;
            errdefer positions.deinit(allocator);
            var found = (std.unicode.Utf8View.init(text[offset..]) catch unreachable).iterator();
            var needle = needle_view.iterator();
            var pos = offset;
            while (needle.nextCodepointSlice()) |_| {
                const c = found.nextCodepointSlice() orelse unreachable;
                try positions.append(allocator, pos);
                pos += c.len;
            }
            return try positions.toOwnedSlice(allocator);
        }
        offset += cp.len;
    }
    return null;
}

/// Match a contiguous sequence of Unicode code points, ignoring case.
pub fn contains_folded(text: []const u8, query: []const u8) bool {
    if (query.len == 0) return true;
    const view = std.unicode.Utf8View.init(text) catch return false;
    var iter = view.iterator();
    var offset: usize = 0;
    while (iter.nextCodepointSlice()) |cp| {
        if (starts_with_folded(text[offset..], query)) return true;
        offset += cp.len;
    }
    return false;
}

pub fn case_fold(allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    return utf8_transform(.case_folding_simple, allocator, text);
}

pub fn case_folded_write(writer: *std.Io.Writer, text: []const u8) TransformError!void {
    return utf8_write_transform(.case_folding_simple, writer, text);
}

pub fn case_folded_write_partial(writer: *std.Io.Writer, text: []const u8) TransformError![]const u8 {
    return utf8_partial_write_transform(.case_folding_simple, writer, text);
}

pub fn switch_case(allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    return if (utf8_predicate_any(.changes_when_lowercased, text))
        to_lower(allocator, text)
    else
        to_upper(allocator, text);
}

pub fn toggle_case(allocator: std.mem.Allocator, text: []const u8) TransformError![]u8 {
    var result: std.Io.Writer.Allocating = .init(allocator);
    defer result.deinit();
    const writer = &result.writer;
    const view: Utf8View = .initUnchecked(text);
    var it = view.iterator();
    while (it.nextCodepoint()) |cp| {
        const cp_ = if (uucode.get(.changes_when_lowercased, cp))
            uucode.get(.simple_lowercase_mapping, cp)
        else
            uucode.get(.simple_uppercase_mapping, cp);
        var utf8_buf: [6]u8 = undefined;
        const size = try utf8Encode(cp_, &utf8_buf);
        try writer.writeAll(utf8_buf[0..size]);
    }
    return result.toOwnedSlice();
}

pub fn is_lowercase(text: []const u8) bool {
    return utf8_predicate_all(.is_lowercase, text);
}

const std = @import("std");
const uucode = @import("vaxis").uucode;

const utf16LeToUtf8 = std.unicode.utf16LeToUtf8;
const utf8ByteSequenceLength = std.unicode.utf8ByteSequenceLength;
const utf8Decode = std.unicode.utf8Decode;
const utf8Encode = std.unicode.utf8Encode;
const Utf8View = std.unicode.Utf8View;

const Utf8PartialIterator = struct {
    bytes: []const u8,
    end: usize,

    fn nextCodepointSlice(it: *Utf8PartialIterator) ?[]const u8 {
        if (it.end >= it.bytes.len) {
            return null;
        }

        const cp_len = utf8ByteSequenceLength(it.bytes[it.end]) catch return null;
        if (it.end + cp_len > it.bytes.len) {
            return null;
        }
        it.end += cp_len;
        return it.bytes[it.end - cp_len .. it.end];
    }

    fn nextCodepoint(it: *Utf8PartialIterator) ?u21 {
        const slice = it.nextCodepointSlice() orelse return null;
        return utf8Decode(slice) catch unreachable;
    }
};

const Utf8PartialView = struct {
    bytes: []const u8,

    fn initUnchecked(s: []const u8) Utf8PartialView {
        return Utf8PartialView{ .bytes = s };
    }

    fn iterator(s: Utf8PartialView) Utf8PartialIterator {
        return Utf8PartialIterator{
            .bytes = s.bytes,
            .end = 0,
        };
    }
};

/// Word classes for Science motions. Whitespace is never a separate word.
pub const ScienceWordClass = enum { space, word, punctuation };

pub fn science_word_class(egc: []const u8) ScienceWordClass {
    if (egc.len == 0) return .space;
    var iter = Utf8View.initUnchecked(egc).iterator();
    const cp = iter.nextCodepoint() orelse return .space;
    switch (cp) {
        ' ', '\t', '\n', '\r', 0x0b, 0x0c, 0x85 => return .space,
        else => {},
    }
    return switch (uucode.get(.general_category, cp)) {
        .separator_space, .separator_line, .separator_paragraph => .space,
        .letter_uppercase, .letter_lowercase, .letter_titlecase, .letter_modifier, .letter_other, .number_decimal_digit, .number_letter, .number_other, .mark_nonspacing, .mark_spacing_combining, .mark_enclosing, .punctuation_connector => .word,
        else => .punctuation,
    };
}

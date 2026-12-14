const std = @import("std");
const Buffer = @import("Buffer");
const cbor = @import("cbor");
const EditSet = @import("EditSet");

// Hard limits on synchronous work and memory per query. Never flatten large files.
pub const max_buffer_bytes = 128 * 1024;
pub const max_total_bytes = 512 * 1024;
pub const max_results = 64;
pub const max_word_bytes = 256;

pub const Source = enum { buffer, open_buffers, lsp };
pub const disabled_rank = std.math.maxInt(usize);

pub fn rank(sources: []const []const u8, source: Source) usize {
    for (sources, 0..) |name, i| {
        if (std.mem.eql(u8, name, @tagName(source))) return i;
    }
    return disabled_rank;
}
pub const Word = struct { text: []const u8, source: Source };

pub fn is_word(bytes: []const u8) bool {
    if (bytes.len == 1 and bytes[0] < 128) return std.ascii.isAlphanumeric(bytes[0]) or bytes[0] == '_';
    return Buffer.unicode.science_word_class(bytes) == .word;
}

pub fn valid_prefix(text: []const u8) bool {
    if (text.len == 0 or text.len > max_word_bytes) return false;
    const view = std.unicode.Utf8View.init(text) catch return false;
    var iter = view.iterator();
    while (iter.nextCodepointSlice()) |bytes| {
        if (!is_word(bytes)) return false;
    }
    return true;
}

// All slices refer to the caller's text, which remains valid for the query.
pub fn collect(text: []const u8, prefix: []const u8, source: Source, words: *std.ArrayList(Word), a: std.mem.Allocator) !void {
    if (words.items.len >= max_results or !valid_prefix(prefix)) return;
    var start: ?usize = null;
    var i: usize = 0;
    while (i < text.len) {
        const n = std.unicode.utf8ByteSequenceLength(text[i]) catch 1;
        const end = @min(text.len, i + n);
        const bytes = text[i..end];
        if ((n == 1 and bytes[0] < 128 and is_word(bytes)) or (n > 1 and std.unicode.utf8ValidateSlice(bytes) and is_word(bytes))) {
            if (start == null) start = i;
        } else if (start) |s| {
            try add(text[s..i], prefix, source, words, a);
            start = null;
            if (words.items.len >= max_results) return;
        }
        i = end;
    }
    if (start) |s| try add(text[s..], prefix, source, words, a);
}

fn add(word: []const u8, prefix: []const u8, source: Source, words: *std.ArrayList(Word), a: std.mem.Allocator) !void {
    if (!valid_prefix(word) or std.mem.eql(u8, word, prefix) or word.len > max_word_bytes or !Buffer.unicode.starts_with_folded(word, prefix)) return;
    for (words.items) |w| if (std.mem.eql(u8, w.text, word)) return;
    try words.append(a, .{ .text = word, .source = source });
}

pub fn encode(a: std.mem.Allocator, words: []const Word, file: []const u8, row: usize, begin: usize, cursor: usize, end: usize) !std.ArrayList(u8) {
    var result: std.Io.Writer.Allocating = .init(a);
    defer result.deinit();
    var edits: std.Io.Writer.Allocating = .init(a);
    defer edits.deinit();
    try EditSet.write(&edits.writer, &.{}, .{});
    for (words) |word| {
        const label: []const u8 = if (word.source == .buffer) "buffer" else "open buffer";
        var sort_buf: [max_word_bytes + 1]u8 = undefined;
        sort_buf[0] = if (word.source == .buffer) '0' else '1';
        @memcpy(sort_buf[1..][0..word.text.len], word.text);
        // Same CBOR record as LSPClient.send_completion_item. Null item denotes a local source.
        try cbor.writeValue(&result.writer, .{
            file,                row,                          cursor,                    false,                                word.text,                        @as([]const u8, ""), label,
            @as(u8, 1),          @as([]const u8, ""),          @as([]const u8, ""),       @as([]const u8, ""),                  sort_buf[0 .. word.text.len + 1], word.text,           @as(usize, 1),
            @as([]const u8, ""), .{ row, begin, row, cursor }, .{ row, begin, row, end }, cbor.Raw{ .bytes = edits.written() }, @as(?usize, null),
        });
    }
    return .fromOwnedSlice(try result.toOwnedSlice());
}

// A locally encoded Text item uses a single-byte CBOR kind field. Function
// and Method also fit in one byte. Preserve every other field, including
// the null LSP item (source ranking) and the local replacement ranges.
pub fn mark_local_callable(entry: []u8, kind: u8) !void {
    if (kind != 2 and kind != 3) return;
    var field: []const u8 = undefined;
    if (!try cbor.match(entry, .{
        cbor.any,                  cbor.any,  cbor.any, cbor.any, cbor.any, cbor.any, cbor.any,
        cbor.extract_cbor(&field), cbor.more,
    })) return;
    if (field.len != 1 or field[0] != 1) return;
    const offset = @intFromPtr(field.ptr) - @intFromPtr(entry.ptr);
    entry[offset] = kind;
}

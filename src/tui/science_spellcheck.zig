//! Hunspell C ABI adapter. A Dictionary/Set must be owned by one worker.
const std = @import("std");
const Handle = opaque {};
extern "c" fn Hunspell_create(aff: [*:0]const u8, dic: [*:0]const u8) ?*Handle;
extern "c" fn Hunspell_destroy(h: *Handle) void;
extern "c" fn Hunspell_spell(h: *Handle, word: [*:0]const u8) c_int;
extern "c" fn Hunspell_get_dic_encoding(h: *Handle) ?[*:0]const u8;
extern "c" fn Hunspell_add(h: *Handle, word: [*:0]const u8) c_int;
extern "c" fn Hunspell_suggest(h: *Handle, list: *?[*][*:0]u8, word: [*:0]const u8) c_int;
extern "c" fn Hunspell_free_list(h: *Handle, list: *?[*][*:0]u8, n: c_int) void;

pub const max_word_bytes = 256;
pub const max_suggestions = 16;

fn terminatedWord(word: []const u8, buf: *[max_word_bytes + 1]u8) ![:0]const u8 {
    if (word.len == 0 or word.len > max_word_bytes or std.mem.indexOfScalar(u8, word, 0) != null or !std.unicode.utf8ValidateSlice(word)) return error.InvalidWord;
    @memcpy(buf[0..word.len], word);
    buf[word.len] = 0;
    return buf[0..word.len :0];
}

pub const Dictionary = struct {
    handle: *Handle,

    // Caller supplies validated paths. Hunspell itself can return a handle
    // for missing files, so verify the paths before calling its constructor.
    pub fn open(io: std.Io, aff: [:0]const u8, dic: [:0]const u8) !Dictionary {
        for ([_][]const u8{ aff, dic }) |path| {
            const stat = try std.Io.Dir.cwd().statFile(io, path, .{});
            if (stat.kind != .file or stat.size == 0) return error.InvalidDictionary;
        }
        const h = Hunspell_create(aff, dic) orelse return error.CannotOpenDictionary;
        errdefer Hunspell_destroy(h);
        const encoding = Hunspell_get_dic_encoding(h) orelse return error.UnsupportedEncoding;
        if (!std.ascii.eqlIgnoreCase(std.mem.span(encoding), "UTF-8")) return error.UnsupportedEncoding;
        return .{ .handle = h };
    }

    pub fn close(self: *Dictionary) void {
        Hunspell_destroy(self.handle);
        self.* = undefined;
    }

    pub fn accepts(self: Dictionary, word: []const u8) !bool {
        var buf: [max_word_bytes + 1]u8 = undefined;
        return Hunspell_spell(self.handle, try terminatedWord(word, &buf)) != 0;
    }

    pub fn add(self: Dictionary, word: []const u8) !void {
        var buf: [max_word_bytes + 1]u8 = undefined;
        if (Hunspell_add(self.handle, try terminatedWord(word, &buf)) != 0) return error.AddFailed;
    }
};

pub const Verdict = enum { correct, misspelled, unavailable, skipped };

pub fn check(dicts: []const Dictionary, word: []const u8) Verdict {
    if (dicts.len == 0) return .unavailable;
    var buf: [max_word_bytes + 1]u8 = undefined;
    const z = terminatedWord(word, &buf) catch return .skipped;
    for (dicts) |d| if (Hunspell_spell(d.handle, z) != 0) return .correct;
    return .misspelled;
}

pub const Suggestions = struct {
    values: std.ArrayList([]const u8) = .empty,
    pub fn deinit(self: *Suggestions, a: std.mem.Allocator) void {
        for (self.values.items) |s| a.free(s);
        self.values.deinit(a);
    }
};

pub fn suggest(a: std.mem.Allocator, dicts: []const Dictionary, word: []const u8) !Suggestions {
    var result: Suggestions = .{};
    errdefer result.deinit(a);
    var buf: [max_word_bytes + 1]u8 = undefined;
    const z = try terminatedWord(word, &buf);
    for (dicts) |d| {
        var list: ?[*][*:0]u8 = null;
        const n = Hunspell_suggest(d.handle, &list, z);
        if (n <= 0 or list == null) continue;
        defer Hunspell_free_list(d.handle, &list, n);
        for (list.?[0..@intCast(n)]) |s| {
            if (result.values.items.len == max_suggestions) return result;
            const bytes = std.mem.span(s);
            if (!std.unicode.utf8ValidateSlice(bytes)) continue;
            var duplicate = false;
            for (result.values.items) |v| if (std.mem.eql(u8, bytes, v)) {
                duplicate = true;
                break;
            };
            if (duplicate) continue;
            const copy = try a.dupe(u8, bytes);
            errdefer a.free(copy);
            try result.values.append(a, copy);
        }
    }
    return result;
}

fn openEnglish() !Dictionary {
    return Dictionary.open(std.testing.io, "src/tui/spell_assets/en_US.aff", "src/tui/spell_assets/en_US.dic");
}
fn openPolish() !Dictionary {
    return Dictionary.open(std.testing.io, "src/tui/spell_assets/pl_PL.aff", "src/tui/spell_assets/pl_PL.dic");
}

test "Polish inflections and Unicode" {
    var d = try openPolish();
    defer d.close();
    for ([_][]const u8{ "środowisko", "środowiska", "przyrodniczego", "pomiarami", "obliczeniowych", "teledetekcja", "żółć" }) |w| try std.testing.expect(try d.accepts(w));
}

test "English inflections" {
    var d = try openEnglish();
    defer d.close();
    for ([_][]const u8{ "environment", "environmental", "measurements", "researchers" }) |w| try std.testing.expect(try d.accepts(w));
}

test "mixed languages, no dictionary and malformed input" {
    var pl = try openPolish();
    defer pl.close();
    var en = try openEnglish();
    defer en.close();
    const dicts = [_]Dictionary{ en, pl };
    for ([_][]const u8{ "środowisko", "environmental", "żółć", "measurements" }) |w| try std.testing.expectEqual(Verdict.correct, check(&dicts, w));
    for ([_][]const u8{ "środowisok", "enviromental", "przyrdoniczego" }) |w| try std.testing.expectEqual(Verdict.misspelled, check(&dicts, w));
    try std.testing.expectEqual(Verdict.unavailable, check(&.{}, "word"));
    for ([_][]const u8{ "", "bad\x00word", "\xff" }) |w| try std.testing.expectEqual(Verdict.skipped, check(&dicts, w));
}

test "suggestions and deduplication" {
    var pl = try openPolish();
    defer pl.close();
    var en = try openEnglish();
    defer en.close();
    for ([_]struct { wrong: []const u8, right: []const u8 }{ .{ .wrong = "środowisok", .right = "środowisko" }, .{ .wrong = "enviromental", .right = "environmental" } }) |pair| {
        var s = try suggest(std.testing.allocator, &.{ pl, en }, pair.wrong);
        defer s.deinit(std.testing.allocator);
        var found = false;
        for (s.values.items, 0..) |v, i| {
            if (std.mem.eql(u8, v, pair.right)) found = true;
            for (s.values.items[0..i]) |p| try std.testing.expect(!std.mem.eql(u8, p, v));
        }
        try std.testing.expect(found);
        try std.testing.expect(s.values.items.len <= max_suggestions);
    }
}

test "custom terminology" {
    var d = try openPolish();
    defer d.close();
    try std.testing.expect(!(try d.accepts("flowzscience")));
    try d.add("flowzscience");
    try std.testing.expect(try d.accepts("flowzscience"));
}

test "missing files" {
    try std.testing.expectError(error.FileNotFound, Dictionary.open(std.testing.io, "src/tui/spell_assets/not_present.aff", "src/tui/spell_assets/not_present.dic"));
}

//! One asynchronous Hunspell worker per TUI. Only this worker owns dictionary handles.
const std = @import("std");
const tp = @import("thespian");
const Buffer = @import("Buffer");
const root = @import("soft_root").root;
const spell = @import("science_spellcheck.zig");
const a = std.heap.c_allocator;

pub const max_rows = 128;
pub const max_line_bytes = 2048;
var next_job: usize = 0;

pub const Worker = struct {
    pid: tp.pid,

    pub fn create() !Worker {
        return .{ .pid = try Process.create() };
    }
    pub fn deinit(self: *Worker) void {
        self.pid.send(.{"shutdown"}) catch {};
        self.pid.deinit();
    }
    pub fn request(self: Worker, operation: []const u8, languages: []const u8, text: []const u8) !usize {
        next_job +%= 1;
        try self.pid.send(.{ "spell", next_job, operation, languages, text });
        return next_job;
    }
};

fn installAsset(directory: []const u8, filename: []const u8, data: []const u8) !void {
    const io = root.get_io();
    const path = try std.fs.path.join(a, &.{ directory, filename });
    defer a.free(path);
    if (std.Io.Dir.cwd().statFile(io, path, .{})) |stat| {
        if (stat.kind == .file and stat.size == data.len) return;
    } else |_| {}
    const temp = try std.fmt.allocPrint(a, "{s}.{d}.tmp", .{ path, root.get_pid() });
    defer a.free(temp);
    defer std.Io.Dir.deleteFileAbsolute(io, temp) catch {};
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = temp, .data = data });
    try std.Io.Dir.renameAbsolute(temp, path, io);
}

fn dictionaryDirectory(lang: []const u8) ![]u8 {
    const io = root.get_io();
    if (std.mem.eql(u8, lang, "pl_PL") or std.mem.eql(u8, lang, "en_US")) {
        const dir = try std.fs.path.join(a, &.{ try root.get_cache_dir(null), "spell-dictionaries-v1" });
        errdefer a.free(dir);
        try std.Io.Dir.cwd().createDirPath(io, dir);
        if (std.mem.eql(u8, lang, "pl_PL")) {
            try installAsset(dir, "pl_PL.aff", @embedFile("spell_assets/pl_PL.aff"));
            try installAsset(dir, "pl_PL.dic", @embedFile("spell_assets/pl_PL.dic"));
        } else {
            try installAsset(dir, "en_US.aff", @embedFile("spell_assets/en_US.aff"));
            try installAsset(dir, "en_US.dic", @embedFile("spell_assets/en_US.dic"));
        }
        return dir;
    }
    return std.fs.path.join(a, &.{ try root.get_config_dir(null), "dictionaries" });
}

fn openDictionary(lang: []const u8) !spell.Dictionary {
    if (lang.len == 0 or lang.len > 64) return error.InvalidLanguage;
    for (lang) |ch| if (!std.ascii.isAlphanumeric(ch) and ch != '_' and ch != '-') return error.InvalidLanguage;
    const dir = try dictionaryDirectory(lang);
    defer a.free(dir);
    const prefix = try std.fs.path.join(a, &.{ dir, lang });
    defer a.free(prefix);
    const aff = try std.fmt.allocPrintSentinel(a, "{s}.aff", .{prefix}, 0);
    defer a.free(aff);
    const dic = try std.fmt.allocPrintSentinel(a, "{s}.dic", .{prefix}, 0);
    defer a.free(dic);
    return spell.Dictionary.open(root.get_io(), aff, dic);
}

fn userDictionaryPath() ![]u8 {
    return std.fs.path.join(a, &.{ try root.get_config_dir(null), "spell-user.txt" });
}

// Ignore complete technical tokens (URLs, emails, identifiers and numbers).
fn technicalToken(token: []const u8) bool {
    if (std.mem.indexOf(u8, token, "://") != null or std.mem.indexOf(u8, token, "www.") != null or
        std.mem.indexOfScalar(u8, token, '@') != null or std.mem.indexOfScalar(u8, token, '_') != null) return true;
    for (token) |ch| if (std.ascii.isDigit(ch)) return true;
    var lower = false;
    var upper = false;
    var camel = false;
    for (token) |ch| {
        if (std.ascii.isLower(ch)) lower = true;
        if (std.ascii.isUpper(ch)) {
            upper = true;
            if (lower) camel = true;
        }
    }
    return camel or (upper and !lower);
}

fn wordChar(bytes: []const u8) bool {
    if (bytes.len == 1) return std.ascii.isAlphabetic(bytes[0]);
    if (!std.unicode.utf8ValidateSlice(bytes)) return false;
    return Buffer.unicode.science_word_class(bytes) == .word;
}

fn badWord(dicts: []const spell.Dictionary, token: []const u8) ?[]const u8 {
    if (token.len < 2 or technicalToken(token)) return null;
    var start: ?usize = null;
    var i: usize = 0;
    while (i < token.len) {
        const n = std.unicode.utf8ByteSequenceLength(token[i]) catch 1;
        const end = @min(token.len, i + n);
        const bytes = token[i..end];
        const apostrophe = bytes.len == 1 and bytes[0] == '\'' and start != null and end < token.len and std.ascii.isAlphabetic(token[end]);
        if (wordChar(bytes) or apostrophe) {
            if (start == null) start = i;
        } else if (start) |s| {
            if (i - s >= 2 and spell.check(dicts, token[s..i]) == .misspelled) return token[s..i];
            start = null;
        }
        i = end;
    }
    if (start) |s| if (token.len - s >= 2 and spell.check(dicts, token[s..]) == .misspelled) return token[s..];
    return null;
}

// Return the first misspelled word as a byte range in the original line.
pub const Issue = struct { start: usize = 0, len: usize = 0 };
fn checkLine(dicts: []const spell.Dictionary, line: []const u8) Issue {
    var tokens = std.mem.tokenizeAny(u8, line, " \t\r\n;,|");
    while (tokens.next()) |token| if (badWord(dicts, token)) |word| {
        return .{ .start = @intFromPtr(word.ptr) - @intFromPtr(line.ptr), .len = word.len };
    };
    return .{};
}

const Process = struct {
    receiver: tp.Receiver(*Process),
    dicts: std.ArrayList(spell.Dictionary) = .empty,
    languages: ?[]u8 = null,
    line_cache: std.StringHashMapUnmanaged(Issue) = .empty,
    cache_bytes: usize = 0,

    fn create() !tp.pid {
        const self = try a.create(Process);
        errdefer a.destroy(self);
        self.* = .{ .receiver = .init(receive, dtor, self) };
        return tp.spawn_link(a, self, start, "science_spell_worker");
    }
    fn start(self: *Process) tp.result {
        tp.receive(&self.receiver);
    }
    fn dtor(self: *Process) void {
        self.clear();
        self.dicts.deinit(a);
        self.line_cache.deinit(a);
        a.destroy(self);
    }
    fn clearCache(self: *Process) void {
        var iter = self.line_cache.keyIterator();
        while (iter.next()) |key| a.free(key.*);
        self.line_cache.clearRetainingCapacity();
        self.cache_bytes = 0;
    }
    fn cachedCheck(self: *Process, text: []const u8) Issue {
        if (self.line_cache.get(text)) |bad| return bad;
        const bad = checkLine(self.dicts.items, text);
        if (self.line_cache.count() >= 1024 or self.cache_bytes + text.len > 1024 * 1024) self.clearCache();
        const owned = a.dupe(u8, text) catch return bad;
        self.line_cache.put(a, owned, bad) catch {
            a.free(owned);
            return bad;
        };
        self.cache_bytes += text.len;
        return bad;
    }
    fn clear(self: *Process) void {
        self.clearCache();
        for (self.dicts.items) |*d| d.close();
        self.dicts.clearRetainingCapacity();
        if (self.languages) |old| a.free(old);
        self.languages = null;
    }
    fn load(self: *Process, languages: []const u8) !void {
        if (self.languages) |old| if (std.mem.eql(u8, old, languages)) return;
        self.clear();
        self.languages = try a.dupe(u8, languages);
        var iter = std.mem.tokenizeScalar(u8, languages, ',');
        while (iter.next()) |lang| {
            if (self.dicts.items.len >= 8) break;
            var d = openDictionary(lang) catch continue;
            self.dicts.append(a, d) catch |e| {
                d.close();
                return e;
            };
        }
        const path = try userDictionaryPath();
        defer a.free(path);
        const data = std.Io.Dir.cwd().readFileAlloc(root.get_io(), path, a, .limited(1024 * 1024)) catch return;
        defer a.free(data);
        var words = std.mem.tokenizeAny(u8, data, "\r\n");
        while (words.next()) |word| for (self.dicts.items) |d| d.add(word) catch {};
    }
    fn addUserWord(self: *Process, word: []const u8) !void {
        if (word.len == 0 or word.len > spell.max_word_bytes or !std.unicode.utf8ValidateSlice(word)) return error.InvalidWord;
        if (std.mem.indexOfAny(u8, word, "\x00\r\n\t ") != null) return error.InvalidWord;
        if (self.dicts.items.len == 0) return error.NoDictionary;
        const path = try userDictionaryPath();
        defer a.free(path);
        const io = root.get_io();
        const old = std.Io.Dir.cwd().readFileAlloc(io, path, a, .limited(1024 * 1024)) catch |e| switch (e) {
            error.FileNotFound => try a.alloc(u8, 0),
            else => return e,
        };
        defer a.free(old);
        var existing = std.mem.tokenizeAny(u8, old, "\r\n");
        while (existing.next()) |w| if (std.mem.eql(u8, w, word)) return;
        const data = try std.fmt.allocPrint(a, "{s}{s}{s}\n", .{ old, if (old.len > 0 and old[old.len - 1] != '\n') "\n" else "", word });
        defer a.free(data);
        if (data.len > 1024 * 1024) return error.DictionaryTooLarge;
        const temp = try std.fmt.allocPrint(a, "{s}.{d}.tmp", .{ path, root.get_pid() });
        defer a.free(temp);
        defer std.Io.Dir.deleteFileAbsolute(io, temp) catch {};
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = temp, .data = data });
        try std.Io.Dir.renameAbsolute(temp, path, io);
        for (self.dicts.items) |d| d.add(word) catch {};
        self.clearCache();
    }
    fn receive(self: *Process, from: tp.pid_ref, m: tp.message) tp.result {
        var id: usize = 0;
        var operation: []const u8 = undefined;
        var languages: []const u8 = undefined;
        var text: []const u8 = undefined;
        if (try m.match(.{"shutdown"})) return tp.exit_normal();
        if (!try m.match(.{ "spell", tp.extract(&id), tp.extract(&operation), tp.extract(&languages), tp.extract(&text) })) return;
        self.load(languages) catch {};
        if (std.mem.eql(u8, operation, "check")) {
            var result: std.Io.Writer.Allocating = .init(a);
            defer result.deinit();
            var count: usize = 0;
            var lines = std.mem.splitScalar(u8, text, '\n');
            while (lines.next()) |line| {
                if (count == max_rows) break;
                const issue = self.cachedCheck(line);
                result.writer.print("{d}:{d}\n", .{ issue.start, issue.len }) catch return;
                count += 1;
            }
            return from.send(.{ "SCIENCE_SPELL", id, "check", result.written() });
        }
        if (std.mem.eql(u8, operation, "suggest")) {
            var result = spell.suggest(a, self.dicts.items, text) catch return from.send(.{ "SCIENCE_SPELL", id, "suggest", "No suggestions" });
            defer result.deinit(a);
            const joined = std.mem.join(a, "\n", result.values.items) catch return from.send(.{ "SCIENCE_SPELL", id, "suggest", "No suggestions" });
            defer a.free(joined);
            return from.send(.{ "SCIENCE_SPELL", id, "suggest", if (joined.len == 0) "No suggestions" else joined });
        }
        if (std.mem.eql(u8, operation, "add")) {
            self.addUserWord(text) catch return from.send(.{ "SCIENCE_SPELL", id, "add", "Could not add word to user dictionary" });
            return from.send(.{ "SCIENCE_SPELL", id, "add", "Added to user dictionary" });
        }
    }
};

//! Conservative single-line Python suite indentation, independent of LSP.
const std = @import("std");

pub fn opensSuite(line: []const u8) bool {
    const text = std.mem.trimStart(u8, line, " \t");
    const keywords = [_][]const u8{ "def", "class", "if", "elif", "else", "for", "while", "try", "except", "finally", "with", "match", "case", "async" };
    var header = false;
    for (keywords) |keyword| {
        if (std.mem.startsWith(u8, text, keyword) and text.len > keyword.len and
            (std.ascii.isWhitespace(text[keyword.len]) or text[keyword.len] == ':'))
        {
            header = true;
            break;
        }
    }
    if (!header) return false;
    var quote: u8 = 0;
    var escaped = false;
    var depth: usize = 0;
    var colon = false;
    for (text, 0..) |c, i| {
        if (quote != 0) {
            if (escaped) {
                escaped = false;
            } else if (c == '\\') {
                escaped = true;
            } else if (c == quote) {
                quote = 0;
            }
            continue;
        }
        switch (c) {
            '#' => break,
            ' ', '\t', '\r' => {},
            '\'', '"' => {
                // Multiline strings require syntax context; don't guess.
                if (i + 2 < text.len and text[i + 1] == c and text[i + 2] == c) return false;
                quote = c;
                colon = false;
            },
            '(', '[', '{' => {
                depth += 1;
                colon = false;
            },
            ')', ']', '}' => {
                if (depth == 0) return false;
                depth -= 1;
                colon = false;
            },
            ':' => colon = depth == 0,
            else => colon = false,
        }
    }
    return quote == 0 and depth == 0 and colon;
}

test "Python suite headers" {
    for ([_][]const u8{ "def f(x):", "    if x > 0:", "else:", "try:", "except ValueError:", "async def f():", "class Foo:", "for x in values:  # loop", "if x == '#':", "def f(x: int = 0) -> int:" }) |line| {
        try std.testing.expect(opensSuite(line));
    }
}
test "not a suite or incomplete header" {
    for ([_][]const u8{ "x: int", "data = {'a':", "# def f():", "def f(): pass", "if x == 'abc:", "if (x:", "default:", "    print('a:')", "return x", "if x: # comment" }) |line| {
        if (std.mem.eql(u8, line, "if x: # comment")) {
            try std.testing.expect(opensSuite(line));
        } else try std.testing.expect(!opensSuite(line));
    }
}

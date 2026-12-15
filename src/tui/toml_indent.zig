//! Conservative single-line TOML array indentation, independent of LSP.
const std = @import("std");

pub fn opensArray(line: []const u8) bool {
    var quote: u8 = 0;
    var escaped = false;
    var last: u8 = 0;
    var assignment = false;
    var first: u8 = 0;
    for (line, 0..) |c, i| {
        if (quote != 0) {
            if (escaped) {
                escaped = false;
            } else if (c == '\\' and quote == '"') {
                escaped = true;
            } else if (c == quote) {
                quote = 0;
            }
            continue;
        }
        switch (c) {
            ' ', '\t', '\r' => continue,
            '#' => break,
            '\'', '"' => {
                // A multiline string needs context outside this line.
                if (i + 2 < line.len and line[i + 1] == c and line[i + 2] == c) return false;
                quote = c;
            },
            '=' => assignment = true,
            else => {},
        }
        if (first == 0) first = c;
        last = c;
    }
    // An opening array after an assignment, or a nested array on its own line.
    return quote == 0 and last == '[' and (assignment or first == '[');
}

test "TOML array openers" {
    for ([_][]const u8{ "documents = [", "    values = [  # comment", "\"quoted key\" = [", "values = [ [", "    [" }) |line| {
        try std.testing.expect(opensArray(line));
    }
}

test "not a TOML array opener" {
    for ([_][]const u8{ "[section]", "[[items]]", "values = []", "values = [1, 2]", "x = \"[\"", "x = '['", "# documents = [", "x = 1 # [", "x = \"escaped \\\" [\"", "x = \"\"\"[", "x = \"[", "plain [" }) |line| {
        try std.testing.expect(!opensArray(line));
    }
}

const std = @import("std");

pub const Help = struct { title: []const u8, text: []const u8 };

pub fn for_profile(profile: []const u8) Help {
    if (std.mem.eql(u8, profile, "helix2") or std.mem.eql(u8, profile, "science")) return .{ .title = "Quick help (HX2)", .text =
    \\HX2 — Quick help
    \\
    \\Escape       Normal mode
    \\i / a        Insert / append
    \\Space f      Find file
    \\Space F      Open file by path
    \\:n           New file
    \\:w           Save file
    \\:bc          Close buffer
    \\:q / :wq     Close file/split (wq saves)
    \\:qa / :wqa   Quit all (wqa saves all)
    \\u            Undo
    \\/            Search open files (selection: local scope)
    \\n / N        Next / previous match in current file
    \\s            Select matches in current file
    \\gn / gp      Next / previous buffer
    \\gz / gu      Next / previous split
    \\:            Command palette
    \\F4           Change editing profile
    \\F6           Quick help
    \\
    };
    if (std.mem.eql(u8, profile, "helix")) return .{ .title = "Quick help (Helix)", .text =
    \\Helix — Quick help
    \\
    \\Escape       Normal mode
    \\i / a        Insert / append
    \\Space f      Find file
    \\Space F      Open file by path
    \\:n           New file
    \\:w           Save file
    \\:bc          Close buffer
    \\:q           Quit
    \\u            Undo
    \\/            Find in current file
    \\n / N        Next / previous match (normal mode)
    \\gn / gp      Next / previous buffer
    \\Ctrl+w h/l   Previous / next split
    \\:            Command palette
    \\F6           Quick help
    \\
    };
    if (std.mem.eql(u8, profile, "vim")) return .{ .title = "Quick help (Vim)", .text =
    \\Vim — Quick help
    \\
    \\Escape       Normal mode
    \\i / a        Insert / append
    \\Space f      Find file
    \\:w           Save file
    \\:q           Quit
    \\u / Ctrl+r   Undo / redo
    \\/            Find in current file
    \\n / N        Next / previous match
    \\gt / gT      Next / previous buffer
    \\Alt+PgUp/Dn  Previous / next split
    \\:            Command palette
    \\F6           Quick help
    \\
    };
    if (std.mem.eql(u8, profile, "emacs")) return .{ .title = "Quick help (Emacs)", .text =
    \\Emacs — Quick help
    \\
    \\Ctrl+r           Find file
    \\Ctrl+x Ctrl+s    Save file
    \\Ctrl+x k         Close buffer
    \\Ctrl+x Ctrl+c    Quit
    \\Ctrl+_           Undo
    \\Ctrl+s           Find in current file
    \\Ctrl+x b         Switch buffers
    \\Alt+x            Command palette
    \\F4               Change editing profile
    \\F6               Quick help
    \\
    };
    return .{ .title = "Quick help (Flow)", .text =
    \\Flow — Quick help
    \\
    \\Ctrl+o          Open file
    \\Ctrl+p          Find file
    \\Ctrl+n          New file
    \\Ctrl+s          Save file
    \\Ctrl+w          Close file
    \\Ctrl+q          Quit
    \\Tab / Shift+Tab Next / previous completion
    \\Enter           Accept completion
    \\Ctrl+z / Ctrl+y Undo / redo
    \\Ctrl+f          Find in current file
    \\Ctrl+k e        Switch buffers
    \\Ctrl+Shift+p    Command palette
    \\F4              Change editing profile
    \\F6              Quick help
    \\
    };
}

test "separate help for each profile" {
    for ([_][]const u8{ "flow", "helix2", "helix", "vim", "emacs" }) |profile| {
        const help = for_profile(profile);
        try std.testing.expect(std.mem.indexOf(u8, help.text, "Save file") != null);
        try std.testing.expect(std.mem.indexOf(u8, help.text, "F6") != null);
    }
    try std.testing.expect(!std.mem.eql(u8, for_profile("helix2").text, for_profile("helix").text));
}

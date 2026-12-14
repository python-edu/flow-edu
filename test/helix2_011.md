# 0.0.11 editing draft

Regression targets: numerical selection in the spelling palette (1–9, with
normal arrow selection preserved), U (without a Ctrl+r alias) in Helix2, replace one
character without an explicit selection, dot completion after a word dropdown,
no unsolicited completion on quotation marks, private member filtering, and
automatic diagnostic popups only on the marked row with Esc dismissal until
leaving that row. Existing numerical buffer completions remain enabled.

The `sys.exit()` diagnostic is valid and must not be deleted. LSP diagnostics
are asynchronous. Private-member filtering is a display policy, not proof
that an object is defined. The complete candidate must be built and tested
before distribution, including slow LSP startup and fallback servers.

Run `python test/helix2_011_pty.py /path/to/flow` with ty and ruff on PATH.

Further acceptance cases from the Debian trial: Tab opens completion outside
leading indentation and still indents or visits snippet tabstops in their
proper contexts. The completion menu fits above the cursor when below it
there is insufficient room. Whitespace-only indented lines no longer show
trailing-space error dots; trailing spaces after real text still do. Hint
and information colour is #B8B18F. Test class completion without sys.exit()
first; ty 1.4.0 does not infer the instance attribute after unreachable code.

Command palette (:): move only the command search to the lower left. The
short result list sits near 75% of screen height, longer lists grow upwards
with a fixed bottom anchor and scroll. Leave the status row free. The colon
is a visual input prefix, not part of the command query. Geometry unit test:
`zig test src/tui/science_command_placement.zig`. The PTY test checks actual
long and filtered single-result positions and Esc dismissal.

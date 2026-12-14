# Helix2 0.0.9 development acceptance tests

The goal of this iteration is editing quality, not new subsystems. Test a
fresh candidate, built for `x86_64-linux-musl` with `-Dcpu=baseline`. A
successful unit test or a correct saved file is not proof of correct rendering.

## Automated checks

- `zig test src/tui/python_indent.zig`: conservative single-line Python suite
  headers, comments, strings and incomplete headers.
- `zig test src/tui/textobject_pair.zig`: nested pairs, escaped quotes, limits.
- `python test/helix2_009_pty.py <binary>`: actual edit ranges, F4 order and
  migration from `science` to `helix2`.
- `python test/helix2_009_render.py <binary>`: ANSI screen cell backgrounds
  and visible cursor position; `w`, repeated `x`, quiet Python editing.
- `python test/helix2_009_completion.py <binary>`: strict case-insensitive
  prefix completion, original spelling, Python Enter/o indentation and
  member completion with real ty if installed on PATH.

Terminal tests use isolated XDG directories. The small ANSI decoder is scoped
to Flow's output and fixed ASCII fixtures; it is not a general emulator.

## Manual acceptance

Compare with the reference Helix editor: selection must show the exact range
that d/c/y operate on, with no unsolicited search matches or green diff
background. Keep a compact menu, symbol kind and a short signature on
selection; F1 in the completion menu (or Ctrl+k Ctrl+o) requests full docs.
After a dot, only member suggestions matching the prefix should appear.

Known limitations of the draft: raw delimiter matching is not syntax-aware;
quotes are matched on a single line; indentation handles single-line Python
suite headers, not all possible Python continuation rules. Full editor build
and terminal tests must pass before publishing an installable patch.

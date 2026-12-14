# Helix2 0.0.10 regression tests

Run `python test/helix2_010_pty.py /path/to/flow` on Linux with pexpect and wcwidth installed. Test settings and documents are isolated. The CSV spelling test selects a real Hunspell suggestion and verifies saved bytes, including an accented preceding field. The numeric completion test requires the two numeric candidates from a CSV in the neighbouring pane.

- `i` inserts at the beginning of a selection; `c` remains replacement.
- `w` on the final word does not consume the newline or next line indentation.
- Numeric keypad digits and Num Lock modifier are normalized.
- Completion menu closes when there are no candidates, and Enter can insert a newline. Numeric buffer completion remains enabled.
- Synchronous palettes match contiguous strings case-insensitively. Search and symbol previews use the muted selection colour; automatic mini-mode hint boxes are disabled.
- In normal Helix2 mode, pausing on a row with a diagnostic shows its details. The box is hidden during insertion and selection.
- Spell checks include delimited files, plain text, comments and string captures in supported syntax grammars. The worker reports the first misspelled word per visible line. `Space z` opens its correction list; arrows select, Enter applies, Escape cancels. `Space Z` adds that word to the user dictionary. The document root is checked before replacement.

Spelling is bounded to 128 visible lines and 2048 bytes per line; it deliberately skips technical tokens. Code diagnostics take precedence in the shared gutter. Multiple spelling errors on a row are exposed successively as they are corrected. This is not a full CSV dialect or cross-platform keyboard conformance test.

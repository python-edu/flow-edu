# Flow Science 0.0.8 — aligned delimited text

CSV and TSV are displayed in an aligned view by default when detection is
unambiguous and a bounded layout can be built. The editor stores and edits
only the original buffer; padding exists exclusively in the renderer.
The original separator stays visible. Tabs are drawn as `⇥` by default.
The last field does not need padding after its content.

## Commands

- `csv` (displayed as `csv: Toggle aligned delimited text view` in the command
  palette): toggle alignment. In a modal profile, press `:` and search for
  `csv`; in Flow mode open the command palette with Ctrl+Shift+P.
- `csv-separator`: select the delimiter for this view. After choosing the
  command, enter `auto`, `tab`, or a single printable ASCII character other
  than `"` in the input field and press Enter. Empty input also resets to
  automatic detection. Explicit selection also enables alignment for a
  normally unaligned file (for example a `.txt` data file).

The local view settings reset when the editor opens a different buffer.

## Optional config.toml settings

```toml
csv_table_view = true
csv_separator = "" # empty = automatic; e.g. ";", "^", or "\t"
csv_tab_marker = "⇥"
```

The tab marker must be a printable character of one display cell; otherwise
it falls back to `⇥`. Automatic detection considers comma, semicolon, tab,
pipe and colon. It checks up to 32 non-empty physical rows, requiring a
consistent number of fields and an unambiguous winning candidate. Detection
is retained while editing the same buffer so a partially edited row does not
continually change the delimiter. Use `csv-separator` to re-detect or override.

## Safety and scope

- No virtual spaces are stored, copied or inserted into the buffer. Cursor
  locations, mouse clicks, drag selections and horizontal scrolling are mapped
  between raw and visual columns. Clicks in virtual padding resolve to the next
  real buffer boundary. Vertical movement retains regular text-editor semantics
  (raw column target), not spreadsheet cell navigation.
- Quoted fields, doubled quotes, empty fields, trailing delimiters and Unicode
  values retain their original characters. Existing buffer line-ending behavior
  is preserved. Multi-line quoted fields and incomplete quoted records fall
  back to raw text. Ragged rows are supported after delimiter selection.
- Maximum 128 KiB, 2048 physical lines, 64 fields per line, 8192 bytes per line.
  Above these limits, or when parsing fails, normal text editing remains
  available. The layout is cached by immutable buffer root and relevant
  settings, and recomputed synchronously within these bounds after edits.
  No unbounded scan is performed. Incremental indexing for larger files and
  VM performance verification are future work.
- Aligned mode is a plain-text presentation: some overlays (syntax, inline
  diagnostics, inline VCS annotations, link highlighting, whitespace guides)
  are suppressed because their original coordinates do not account for virtual
  padding. Raw mode restores the normal rendering path. Spell checking is
  disabled in CSV/TSV and explicitly aligned data views. No overflow guide in
  CSV/TSV. No numeric right alignment or nested CSV editing modes in this release.
- Automatic detection is heuristic. Arbitrary separators may require explicit
  selection. Manual delimiters are single printable ASCII characters or tab;
  Unicode characters are supported in fields, not yet as delimiters.

## Tests

```sh
zig test src/tui/science_csv.zig
python test/science_008_pty.py zig-out/bin/flow
```

The PTY tests require Python and pexpect. They use isolated temporary files and
configuration and check screen positions as well as exact file bytes. Linux
terminal builds only have been validated; no Windows, macOS or VM tests yet.

# Flow Science — testing

Use isolated temporary projects and XDG config/state; never use the user's personal editor configuration for automated tests. Pass the path to the exact stripped candidate as the first argument. Python PTY tests require `pexpect` and `wcwidth` in the test interpreter. LSP tests require appropriate tools on PATH; check for SKIP, not just exit code. The supplied wheels include ty 1.4.0, Ruff 0.17.7 and Jedi language server 0.47.0 with dependencies, but not pexpect/wcwidth. The old 0.0.3–0.0.8 tests may use `science`, older version banners, g0/g9/g1 or older defaults; update their assertions to the agreed semantics without hiding regressions.

## Commands in the restored source tree

```bash
zig test src/tui/python_indent.zig
zig test src/tui/textobject_pair.zig
zig test src/tui/science_command_placement.zig
zig test src/tui/science_dropdown_placement.zig
zig test src/tui/science_csv.zig
zig test src/science_toml.zig -fno-llvm
```

```bash
python test/helix2_009_pty.py /absolute/path/to/flow
python test/helix2_009_render.py /absolute/path/to/flow
python test/helix2_009_completion.py /absolute/path/to/flow
python test/helix2_010_pty.py /absolute/path/to/flow
python test/helix2_011_pty.py /absolute/path/to/flow
python test/helix2_012_pty.py /absolute/path/to/flow
python test/helix2_013_pty.py /absolute/path/to/flow
python test/helix2_014_pty.py /absolute/path/to/flow
python test/helix2_015_keymap.py
python test/helix2_015_pty.py /absolute/path/to/flow
```

Older tests are retained in `test/science_003_pty.py` through `test/science_008_pty.py` and `test/science_007_real.py`. Consult corresponding `.md` files for assumptions. Use `zig build --help` to inspect upstream test targets before running full suite. Do not silently drop old tests; document adaptations and results.

## Evidence at 0.0.11

The release record reports 12 new PTY groups and 9 geometry unit tests. The saved logs show 11 PTY groups passing on first run; the class-member test initially failed because its regex did not allow the drawn border, then the corrected assertion passed on the same binary (`class-final.log`). Regression logs show 10 groups from 0.0.10, three render groups and five completion/indentation/help groups from 0.0.9 (18 total). Combined reported 39/39; original logs are included, not a new test execution. Geometry unit logs were not retained as separate files. The real LSP tests used ty and Ruff. No physical keypad, full upstream suite or Windows/macOS tests yet. The initial build failure (Unicode generator relative path) is retained in `logs/build-now.log`; retry exit status 0.

## New 0.0.12 regression targets

- `/`, Enter, `s`, `r` and `c` on TXT, CSV and Python; verify saved bytes, adjacent matches, empty fields, independent replacement with individual keypresses, and undo. `%` alone selects the document; `%` then `s` without a search must not dispatch the missing `select_regex` command.
- Word motions across blank rows, vertical start-of-line jumps, selection colors beyond overflow, cyclic completion, LSP function/method parentheses without class parentheses.

## Manual acceptance checklist

- F4 from fresh Flow cycles HX2, Helix, Vim, Emacs; mode persists. Verify counts with upper-row digits and physical keypad/Num Lock. `w` final word, `xx`, `5X`, `gh/gl/gs`, `mi/ma`, `i/a/c/r/u/U`, Unicode and multiple cursors: selection/cursor must reflect actual edited bytes.
- Enter and `o` after `def`, `class`, `if`, `else`; no empty completion rectangle consuming Enter. No green diff or automatic bright word matches; no trailing dots on purely indented empty rows.
- `ca` should suggest `Calculate`; not `recalculate`. Numeric candidates from open CSV remain. `import sys; sys.` automatic, `sys.p` prefix only, Tab manual, no irrelevant autoimports or private names without underscore. Test defined class attribute `ax.x` without `sys.exit()` before definition. Test after `sys.exit()` separately as valid unreachable diagnostic. Try f-strings, fast typing, delayed LSP, Escape, bottom-edge and narrow terminal. Full help F1, short signature visible, no giant docs by default.
- Correct spelling in TXT, Markdown, Python comments/docstrings/strings and CSV with accented text; check first misspelling, Space+z digits/arrow, Space+Z, cancel and original raw CSV delimiters/bytes. No virtual padding in saved/copy text. Test with both dictionaries active.
- Diagnostics: marked line popup only, Esc until leaving row, quiet during Insert. Colors: error red, warning yellow, hint yellow-grey, spelling warm muted. `/` and Space+s readable, no unwanted hint box. `:` palette left edge near 25% width and 75% height for short result, grows up, no overlap status.
- `flow -s examples/example.py examples/data.csv`: focused left pane, file headers, Alt+Page and Ctrl+Page behavior. Python overflow column 80, text 121; CSV no guide. Round-trip save, copy, Unicode, malformed/large CSV fallback.
- Verify `--version`, `--health python`, `--config-path`, checksums, clean patch application. Measure startup, scrolling, typing and memory on real Debian/VM; no numeric performance claim without measurements. Inspect target CPU and try other OS only with explicit platform builds.

## Release gate

Build exact candidate with baseline target, strip, run relevant unit + screen + real-LSP tests on it, record all failures/skips. Verify source snapshot and patch by applying to clean preceding version and comparing files. Unpack final release, verify SHA256SUMS, launch from test folder, test overwrite without new directories. Provide only a tested binary; do not claim stable merely because compilation succeeded.

## 0.0.13 regression targets

- `5x`, `/`, query, Enter, `s`, `r` or `c`: only the selected lines change, across TXT, CSV and Python. `%` searches the whole document; verify word range, no match, cancellation, Unicode, adjacent separators, and `n`/`N` within the original range.
- Check actual terminal cells for column alignment after replacing every semicolon by comma or @, and after undo. Quoted and empty fields must survive; saved bytes must contain only requested replacements.
- Run `examples/example.py`; never run `diagnostics.py` or `syntax_error.py` as ordinary programs. Confirm real ty/Ruff LSP diagnostics, hints and Hunspell markers; no artificial markers. See the release audit for results and limitations.

## 0.0.14 regression targets

- Matching LSP kind enriches local/current-buffer and open-buffer candidates, while untyped text, variable and class candidates remain without parentheses. Test plain callable insertion and cursor position, including real ty completion of a locally declared function.
- F4 cycles all five profile labels, including returning to Flow and persistence. See test/helix2_014_pty.py and the release logs.
- Native CI runs Linux automated tests and native CLI smoke checks on all four targets; Windows/macOS interactive tests remain separate acceptance gates.

## 0.0.15 regression targets

- Test `g.` after an edit, `gt/gc/gb` against actual viewport, `gw` labels, system clipboard before/after with OSC52 response, stale response after moving cursor, real ty references/focus/Escape. Check arrows/Enter and project filename search/tree manually as well. Test terminal clipboard permission and actual OS clipboard separately.
- Static inherited press map audit: commands must have metadata or be explicitly unbound; this is not exhaustive runtime execution.

## 0.0.16 regression targets

`test/helix2_016_pty.py`: real ty/Ruff diagnostics focus and movement to distinct lines, no diagnostics and Escape; local clipboard adapter and OSC52 simulated multiline reads, bracketed paste, Unicode and indentation; contiguous filename filter and Unicode, directory labels, mouse-independent prefix hints, redundant bindings, recursive literal project search and missing rg, exact multiline OSC52 copy. Native desktop clipboard permissions remain a manual acceptance gate. The static keymap audit has 314 active and 122 explicitly disabled mode-specific press entries. The old command palette geometry, code colors and other profiles are not intentionally changed. See RELEASE-AUDIT.md for results on the actual binary.

## 0.0.17 regression targets

`test/helix2_017_pty.py`: actual Python interpreter and `VIRTUAL_ENV` in the integrated terminal with/without an active venv; real temporary Git repository (status, branch, diff, full log, oneline and show, no-repo case, unchanged HEAD/index); gf actual file and fallback; CSV # and & visual alignment, exact bytes and undo. Six CSV unit tests, including unusual delimiters and ambiguous input. See RELEASE-AUDIT.md for results on the actual binary. Long Git lines and large repositories remain bounded; native shells may alter PATH. No native Windows/macOS claim.

## 0.0.18 regression targets

`test/helix2_018_pty.py`: actual external/nested Git repos, status/log/show and no HEAD/index changes; exact shared origin for Space, g, m and Space g in actual terminal frames. The original 0.0.17 reproduced the external-repo failure. See RELEASE-AUDIT.md for results on the exact final stripped binary.

## 0.0.19 profile and PTY validation

`test/science_019_profiles_pty.py` exercises shared Git, HOME browsing, terminal shortcuts, and five distinct start-screen profile labels. `scripts/ci_test_pty.py` limits thread pools to two workers and waits longer for pexpect termination. Assertions are unchanged; failure to close a process still fails a test. Keep initial failures and repeat logs. Additional probes check Markdown links, file search in five profiles, scoped stale matches and actual Jedi fallback.

## 0.0.20 additions

`science_020_picker_pty.py` checks current/HOME split filename selection, previews, fuzzy abbreviation, Enter/Escape, named file creation and Save, HOME content-search guard, scope switching, startup hints and shared content search in Flow, HX2 and Helix. Standalone Zig tests cover `science_file_match.zig`, `science_file_scan.zig`, `science_content_results.zig` and `science_keyhint.zig` (8 distinct additional tests; the content parser also imports two scanner tests). The existing project-search test now checks the split picker with the same literal/regex/case/filter/location assertions. Filename color assertion inspects the actual list row rather than the preview title; Git status checks use full status output and a clean fixture.

See STATUS.md and logs for what was actually executed and any failures, not just planned tests.

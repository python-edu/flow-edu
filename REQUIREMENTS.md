# Flow Science — specification v0.4

Status: requirements and source baseline received, 2026-12-13. Not an implemented editor.

## Project baseline

- Upstream: https://github.com/neurocyte/flow
- Selected baseline: `13fa7affadecadcf60d75a0676509c21196ee155` (nightly v0.7.2-2240-g13fa7aff, 2026-12-08).
- Upstream license: MIT; preserve notices and audit all redistributed dependencies, themes and dictionaries.
- Build toolchain: Zig 0.17 development series, exact compatible revision to be established from upstream CI. Upstream documents `zig build -Doptimize=fast`.
- Reference stable binary: v0.7.2, 2026-02-14, Zig 0.15.2.
- Both reference Linux binaries executed successfully for `--version`, `--help`, and `--list-languages`. Neither advertises `--vsplit` or `--health`. Interactive editing and performance have not yet been tested.
- The upstream source archive `flow-source.tar.gz` has been received and extracted for inspection. The local Git branch `science` is clean at `13fa7aff`, as reported by the user. Source `LICENSE` confirms MIT; `build.zig.zon` specifies minimum Zig 0.17.0. Zig is not installed on the user’s Debian machine; the exact compatible development revision remains to be determined. No source modification or compilation has yet been performed. The source archive is a Git snapshot, not a dependency bundle or a Git repository.

## Core principles

- Terminal-first, responsive, stable, lightweight, offline-capable editor for scientific computing, teaching, programming and prose. Stability and input responsiveness take precedence over features.
- Windows 10/11, macOS and Linux; test on constrained virtual machines and ordinary terminals, not only on a powerful development host.
- Ready to use after one installation, with all default settings built in. User-local installation, no mandatory Python, LSP, account, network or configuration step.
- No general-purpose plugin system, embedded scripting language, mandatory background services or telemetry. Standard external tools and configurable LSP integrations are sufficient.
- Preserve upstream Git history and keep changes reviewable and independently testable. Do not overwrite existing Helix or Flow installations; isolate the development configuration and state.

## Modes and editing

- Default non-modal profile based on Flow, aligned with VS Code conventions; separate Vim and Helix compatibility profiles and an enhanced Helix-derived Science profile.
- Switch profiles easily at runtime; persist preference. Full editor functionality in each mode, with compatibility of editing, motions, selections, counts and keymaps as the target; no requirement to reproduce Vim's scripting/plugin ecosystem.
- Preserve multi-selection, multiple cursors, search/replace, undo/redo, mouse, system clipboard, language-specific indentation and buffer navigation.
- Science: `x` selects the entire current line; `5x` selects five complete lines including current line downward; `5X` similarly upward, independent of cursor column. Clamp at file boundaries. Specify repeated commands and selection direction in tests.
- Science: proposed `g0` / `g9` move to physical beginning/end of line; `vg0` / `vg9` extend selection to these boundaries. Proposed `g1` / `vg1` move/select to the first non-whitespace character. These sequences are unassigned in the inspected upstream Helix keymap, but dispatcher and selection semantics must be tested. Retain `gh`, `gl`, `gs` as compatible aliases where practical; an optional single-key alternative for first non-whitespace remains open.
- Preserve all bare digits for numeric counts in Science, including `9x`, `90x` and `19x`. No timing-based ambiguity or special count prefix. Preserve original Vim/Helix profiles.
- Science: `4w` / `4W` select four word motions forward; `4b` / `4B` select four word motions backward. Lowercase uses word boundaries (including punctuation as appropriate for code); uppercase uses whitespace-delimited WORDs. Whitespace runs do not consume a separate count. Define exact selection boundaries and handling of punctuation, underscore, Unicode, tabs, starting inside a word, newline and EOF; verify symmetric behavior and clipping. Original Vim motions remain navigation in Vim Normal mode. Upstream Helix already binds w/W/b/B to forward/backward short/long word operations; correct count and selection behavior rather than replace them unnecessarily. Review other Helix/Vim simplifications only where useful and conflict-free.
- Completion menu follows Helix-style navigation (Tab/Shift+Tab, Enter accept, Escape dismiss), with native non-modal conventions in the VS Code profile. No automatic acceptance of unconfirmed proposals.

## Splits and commands

- Proposed short CLI: `flow -s first.py second.py` (vertical), `flow --vsplit first.py second.py` as descriptive alias; horizontal alias `--hsplit`, a shorter option to be chosen after auditing flags. The nightly already reserves `-v` for version, `-h` for help, `-H` for hold and `-S` for scratch.
- First file displayed on left (or top for horizontal split), second on right/bottom; first pane active after startup. Each pane has its own title immediately above its content, with clear focused state and unsaved indicator. No global left-aligned filename list as a substitute for pane titles.
- Keep buffer navigation distinct from pane focus. Proposed common shortcuts: Ctrl+PageUp/PageDown for previous/next buffer; Alt+PageUp/PageDown for previous/next pane, cycling in visual order. Audit conflicts and terminal behavior; configurable. Mouse focus also works.
- Short commands `:vs` (vertical, side by side), `:hs` (horizontal, stacked; retain `:sp` in Vim compatibility mode and optionally as an alias), `:health`, `:config` (plus descriptive aliases and reload/default-config commands) in modal profiles. Same operations in the non-modal command palette. CLI `--health`, `--health python`, `--config-path`, `--default-config`, `--version`.
- Status report covers settings, version/build, parsers, terminal/clipboard, dictionaries, tools and LSP capability/launch status. Missing optional software is normal, never a popup. Real save failures and data-loss risks must remain visible.

## Visual defaults

- Use actual approved `onedark-science` palette from the supplied Helix archive, not prior illustrative colors. Background #20242B, foreground #C2C9D4, keyword #B694CC, function/method #61AFEF, string #90B084, comment #848D88, decorator #6EA9D0, bracket #C5D4EA, current-line/ruler background #171B20, text selection #2C3846, primary error #FF5252.
- Relative line numbers with absolute active line, current-line highlighting, language-specific overflow background, buffer/pane headers, mode-specific cursor shapes, minimal status bar, tabs/indent guides, configurable whitespace indicators, no distracting animations by default.
- Replace narrow ruler stripes with Flow-style continuous overflow background: normal background in display columns 1–N, darker background from N+1 to the right edge, including empty cells. Exclude line-number gutter; account for tabs, wide Unicode, horizontal scrolling, wrapping and split panes; selection and cursor remain legible. Make color, width and enable/disable configurable per language or file type.
- Python: N=79 (overflow starts at column 80), consistent with PEP 8; Ruff formatting/checking target 79 where supported, while respecting explicit project settings. PEP 8 separately recommends 72 characters for comments and docstrings; do not introduce a second visual boundary by default. Reference: https://peps.python.org/pep-0008/.
- Markdown, plain text and other prose-oriented formats: N=120 (overflow starts at column 121). Visual guidance does not imply hard wrapping, reflow or file modification; wrapping is independently configurable.
- Other programming languages: configurable defaults informed by established conventions. Initial proposed examples: Rust 100 (https://doc.rust-lang.org/style-guide/); JS/TS/HTML/CSS 80 (Prettier print width is a formatting target, not a hard limit: https://prettier.io/docs/options.html); Go no rigid limit (https://go.dev/doc/effective_go), optional guide off by default. Unknown programming languages provisionally 100, pending language-by-language review. CSV/table view has no overflow boundary by default. Do not equate editor display width with formatter character counts in Unicode or tabbed content.
- Diagnostics in gutter, not intrusive underlines, background highlights or automatic panels. Code errors red; spelling errors a distinct muted reddish color (proposed muted warm red-orange #B77B65, subject to visual approval; lower contrast than #FF5252). Detailed diagnostics only on demand or configured cursor/hover behavior.
- Several respected light/dark themes, verified licenses; editable custom themes and inheritance; TOML preferred with Helix-like capture names, live preview/reload if safe. Correct function/method capture precedence and ordinary bracket highlighting; compare known Python highlighting issues.

## Completion and spelling

- Built-in text completion is the primary feature, independent of language server and network. Current buffer first, other open buffers second, LSP third by default; configurable sources/order. Unicode-aware word matching, deduplicate results, configurable trigger length default 2, manual invocation, optional delay, no blocking edits or stale results.
- Incremental or bounded word index; cancellation/debounce and limits for large files. No whole-project indexing required by default.
- Built-in offline spell checking with Polish/English initially, multiple language dictionaries simultaneously, user dictionary and easy language additions; prose, Markdown, comments and docstrings. Skip code identifiers, URLs and non-prose regions by default. Check incrementally, suggest replacements only on request. Audit library/dictionary licensing before distribution.

## Delimited data / CSV view

- Provide a reversible, display-only aligned table view for CSV, TSV and other delimited text, retaining the actual delimiter characters and original text. The user can toggle between raw text and aligned view without changing data, undo history or modified state.
- Detect common delimiters (comma, semicolon, tab, pipe and other plausible separators) from a bounded sample using consistent field counts and quote-aware parsing; allow explicit custom delimiter and override when detection is ambiguous. A literal tab is represented by a configurable visible marker in aligned view. No promise of perfect automatic detection for arbitrary delimiters.
- Preserve quoted fields, escaped quotes, separators inside quotes, empty cells, trailing separators, Unicode and original line endings. Handle multiline quoted fields correctly or fall back safely to raw view for unsupported cases; never silently reinterpret or rewrite values.
- Align columns using virtual display padding only; separators remain visible, with cursor, mouse, selection, editing, copy/paste and horizontal scrolling mapped to original buffer positions. Virtual padding must not enter saved files or copied text. Text left-aligned, optional numerical right alignment; avoid reformatting values.
- Compute column widths with bounded/incremental work; cap pathological widths and gracefully fall back to raw view for large or malformed data. No UI stalls on VMs. First implement read-only rendering prototype, then enable editing only after mapping and round-trip tests pass. Proposed commands `:table` / `:table-off`, also available in command palette; final naming/default auto-activation to be decided after prototype.

## Language integrations

- Tree-sitter included, independent of LSP; cover the reference Helix languages and Markdown injected code; verify actual parser support rather than equating file types with grammars.
- Extend the LSP client with generic per-language server definitions and standard LSP capability routing. No source edits required to add an ordinary compatible server; allow arguments, initialization options, settings, feature inclusion/exclusion, preference/fallback.
- Multiple servers per language where beneficial; no duplicate/conflicting operations. Server discovery from PATH and relevant active environments, no compulsory installation and no missing-tool notifications. User may select providers.
- Configurable completion, hover, signature help, diagnostics timing and presentation, formatting, inlay hints and code actions where protocol/server capabilities permit; background communication, timeouts, cancellation, stale reply handling, crash isolation.
- Python baseline: recovered Helix used Jedi for navigation/completion and Ruff for restricted diagnostics and formatting; newer Flow config used `ty server` plus Ruff formatter. Test Jedi/ty alternatives and Ruff roles; do not make all three mandatory. Formatting and safe fixes on demand, not on save. Preserve undo and unsaved buffer integrity. Select natural VS Code and modal shortcuts after conflict audit rather than blindly copying F5–F8.

## Configuration and optional functions

- TOML preferred for editor, language, keymap and theme definitions. Preserve built-in defaults with optional user overrides, independent state, understandable validation, reload and reset. Standard server settings may retain JSON internally where necessary. Avoid unnecessary rewrites of existing robust subsystems.
- Markdown: syntax and code fences, text completion, spelling, wrap, headings navigation, optional list continuation; preview only if lightweight, possibly browser-based on request.
- Reuse existing command-output/terminal facilities if reliable; no new terminal emulator and no additional terminal complexity required for initial release.

## Development sequence

1. Fetch exact upstream commit, determine compatible Zig from CI, reproduce upstream build and establish baseline tests. Keep current installed editors intact.
2. Audit existing keymap dispatcher, numeric counts, split layout/focus/CLI, command palette, syntax and config. Implement short split CLI and pane header/focus first, then Science motions with regression tests.
3. Embed Science defaults and health report; introduce TOML incrementally, with compatibility and clear precedence.
4. Built-in buffer completion (highest functional priority), responsive menu, multilingual spell checking.
5. LSP feature routing and automatic detection, Python workflow and syntax corrections; language-specific overflow shading and a bounded CSV/table view prototype with round-trip tests.
6. Cross-platform builds, performance and stability tests (including VMs), licensing, packaging and documentation. No release without passing baseline and regression tests.

## Initial acceptance scenarios

- `flow -s a.py b.py`: left pane a.py focused, right pane b.py; separate names above content; next-pane shortcut switches focus without changing buffer.
- `:vs b.py` opens a side-by-side split; `:hs b.py` opens a stacked split; `:health` and `:config` accessible in all modal profiles and via non-modal palette.
- Science motions: `g0`, `g9`, `g1`, `vg0`, `vg9`, `vg1`, `5x`, `5X`, `9x`, `90x`, `4w`, `4W`, `4b`, `4B`; test empty/indented lines, Unicode, EOF, reverse selection, count conflicts and preservation of Vim/Helix profiles.
- With no LSP installed, typing two characters in prose produces matching buffer words without notifications; adding a supported LSP exposes capabilities without user configuration.
- Spelling in Polish and English produces subtle warm reddish-orange gutter markers, no blocking popups, no false checks of identifiers by default.
- With slow or crashed external tools and under VM load, edits remain responsive, files stay intact, and diagnostic details are available on request.

- Python column 80 and prose column 121 begin the darker region; no text is inserted, wrapped or truncated by the visual guide. Verify column boundaries, tabs, Unicode and splits.
- CSV/TSV view aligns fields with visible delimiters, including quoted separators and empty fields; toggling view and saving without edits preserve original bytes. Test cursor/selection/copy/paste mapping before enabling editable aligned view.

# Flow Edu — specification v0.6

Updated 2026-12-14 for evaluation candidate 0.0.18. This is the current requirements baseline, not a declaration that all requirements are implemented. The original v0.4 is preserved in the handoff reference directory. Later explicit decisions below supersede earlier proposals. See PROJECT_STATUS.md for implementation gaps.

## Project baseline

- Upstream: https://github.com/neurocyte/flow, exact commit `13fa7affadecadcf60d75a0676509c21196ee155` (nightly v0.7.2-2240-g13fa7aff). MIT; preserve notices. Public redistribution requires complete dependency/theme/dictionary licensing audit.
- Project name: Flow Edu. Editing profile name: Helix2, not Science. Configuration namespace: `flow-edu`; migrate old `flow-science` settings explicitly.
- Current source evaluation candidate: 0.0.22, Linux x86-64 musl, baseline CPU, Zig 0.17.0; see BUILD.md. Never use native CPU for a distribution binary.
- User repository: `~/flow-edu`, branch `main`; test install: `~/flow-edu-test/flow-edu`. One distribution archive name `flow-edu.tar.gz`, overwrite only the existing test install, not the repo. No automatic push.

## Core principles

- Terminal-first, responsive, stable, lightweight, offline-capable editor for scientific computing, teaching, programming and prose. Stability and input responsiveness take precedence over features.
- Windows 10/11, macOS and Linux; test on constrained virtual machines and ordinary terminals, not only on a powerful development host.
- Ready to use after one installation, with all default settings built in. User-local installation, no mandatory Python, LSP, account, network or configuration step.
- No general-purpose plugin system, embedded scripting language, mandatory background services or telemetry. Standard external tools and configurable LSP integrations are sufficient.
- Preserve upstream Git history and keep changes reviewable and independently testable. Do not overwrite existing Helix or Flow installations; isolate the development configuration and state.

## Modes and editing

- Default non-modal profile based on Flow, aligned with VS Code conventions; separate Vim and Helix compatibility profiles and an enhanced Helix-derived profile named Helix2 (formerly Science).
- F4 cycles Flow → Helix2 → Helix → Vim → Emacs → Flow; default Flow on fresh state, remember the last selected mode. Migrate legacy `science` to `helix2`; normal profile labels `FLOW`, `HX2`, `HELIX`, `VIM`, `EMACS`. Full editor functionality in each mode, with compatibility of editing, motions, selections, counts and keymaps as the target; no requirement to reproduce Vim's scripting/plugin ecosystem.
- Preserve multi-selection, multiple cursors, search/replace, undo/redo, mouse, system clipboard, language-specific indentation and buffer navigation.
- Keep shortcuts for frequent editing and navigation. Use the command palette for infrequent configuration (line numbers, theme, highlights, whitespace, tab width and user configuration). Persistent choices must be explicit and saved in TOML; F4 remains a session-only profile switch, with a separate persistent default-profile setting. Preserve normal text editing and compatibility mappings.
- Helix2: `x` selects the entire current line; `5x` selects five complete lines including current line downward; `5X` similarly upward, independent of cursor column. Clamp at file boundaries. Repeated `x` extends to the next whole line; `X` works upwards. Test both directions, repeated counts and visual cursor/selection agreement.
- Helix2: `gh`, `gl`, `gs` select to physical beginning, end and first nonblank position respectively; `Home`/`End` navigate without selection in Normal mode. `v` extends selections; do not require it for common range motions. Retire the proposed `g0`, `g9`, `g1` shortcuts in Helix2. Preserve upstream Helix and Vim mappings where practical.
- Preserve all bare digits for numeric counts in Helix2, including `9x`, `90x` and `19x`. No timing-based ambiguity or special count prefix. Preserve original Vim/Helix profiles.
- Helix2: `4w` / `4W` select four word motions forward; `4b` / `4B` select four word motions backward. Lowercase uses word boundaries (including punctuation as appropriate for code); uppercase uses whitespace-delimited WORDs. Whitespace runs do not consume a separate count. Define exact selection boundaries and handling of punctuation, underscore, Unicode, tabs, starting inside a word, newline and EOF; verify symmetric behavior and clipping. Original Vim motions remain navigation in Vim Normal mode. Upstream Helix already binds w/W/b/B to forward/backward short/long word operations; correct count and selection behavior rather than replace them unnecessarily. Review other Helix/Vim simplifications only where useful and conflict-free.
- Completion menu follows Helix-style navigation (Tab/Shift+Tab, Enter accept, Escape dismiss). In Helix2 Insert, Tab requests completion outside leading indentation and indents in leading whitespace; snippet tabstops retain priority. Ctrl+x remains an inherited compatibility shortcut, not the preferred invocation. Native non-modal conventions in the Flow profile. No automatic acceptance of unconfirmed proposals.

- Helix2 normal-mode `j`/`k` and Up/Down (including counts) land at the physical start of the target row; `G`/`gg` line jumps also use column one. Whole-line selections keep half-open endpoints: on a downward selection ending at the start of the next row, the visible cursor stays there instead of showing the preceding row's last character.
- `/` searches and highlights all matches, Enter commits the search, `n`/`N` navigate; `s` turns all explicit search results into real selections in Helix2. `r` and `c` act on those selections, including adjacent matches; one undo restores the entire change. With no explicit search, `s` shows a short instruction to use `/` first. `%` continues to select the entire document; it is not required for search-and-replace. Keep identical semantics in CSV/TSV, text and code. A new `/` started from an explicit nonempty selection restricts results to matches fully contained within that original selection (or selected ranges). Without a selection it searches the whole document. `%` followed by `/` covers the whole document. `n`, `N` and `s` use the same search scope; Escape during entry restores the original selection. A previous search result alone does not count as a new explicit scope. After the buffer changes, start a new scoped search instead of silently expanding the old range. The existing matcher scans the document and filters ranges; regex anchors and non-overlap follow document semantics.
- Single `w`/`W`/`b`/`B` skip intervening whitespace and empty rows before selecting the next actual word/WORD; counts select a continuous range. Preserve the final-word rule and horizontal trailing space in forward motions. Do not select only empty rows or the next indentation on an ordinary single motion.
- Tab/Shift+Tab wrap at the ends of the completion dropdown in Helix2. Enter accepts the highlighted candidate. For unambiguous semantic LSP functions/methods, add `()` with the cursor inside when the plain insertion is just the name and no opening parenthesis follows; preserve server snippets and do not add parentheses for classes/variables. Local words without semantic metadata remain ordinary text. A duplicate matching the current LSP function/method candidate receives its semantic kind without changing local-source priority or replacement text.

## Splits and commands

- Proposed short CLI: `flow -s first.py second.py` (vertical), `flow --vsplit first.py second.py` as descriptive alias; horizontal alias `--hsplit`, a shorter option to be chosen after auditing flags. The nightly already reserves `-v` for version, `-h` for help, `-H` for hold and `-S` for scratch.
- First file displayed on left (or top for horizontal split), second on right/bottom; first pane active after startup. Each pane has its own title immediately above its content, with clear focused state and unsaved indicator. No global left-aligned filename list as a substitute for pane titles.
- Keep buffer navigation distinct from pane focus. Proposed common shortcuts: Ctrl+PageUp/PageDown for previous/next buffer; Alt+PageUp/PageDown for previous/next pane, cycling in visual order. Audit conflicts and terminal behavior; configurable. Mouse focus also works.
- Short commands `:vs` (vertical, side by side), `:hs` (horizontal, stacked; retain `:sp` in Vim compatibility mode and optionally as an alias), `:health`, `:config` (plus descriptive aliases and reload/default-config commands) in modal profiles. Same operations in the non-modal command palette. CLI `--health`, `--health python`, `--config-path`, `--default-config`, `--version`.
- Status report covers settings, version/build, parsers, terminal/clipboard, dictionaries, tools and LSP capability/launch status. Missing optional software is normal, never a popup. Real save failures and data-loss risks must remain visible.

## Visual defaults

- Use actual approved `onedark-science` palette from the supplied Helix archive, not prior illustrative colors. Background #20242B, foreground #C2C9D4, keyword #B694CC, function/method #61AFEF, string #90B084, comment #848D88, decorator #6EA9D0, bracket #C5D4EA, current-line/ruler background #171B20, text selection/search match #405266 (supersedes the original #2C3846 proposal), primary error #FF5252.
- Relative line numbers with absolute active line, current-line highlighting, language-specific overflow background, buffer/pane headers, mode-specific cursor shapes, minimal status bar, tabs/indent guides, configurable whitespace indicators, no distracting animations by default.
- Replace narrow ruler stripes with Flow-style continuous overflow background: normal background in display columns 1–N, darker background from N+1 to the right edge, including empty cells. Exclude line-number gutter; account for tabs, wide Unicode, horizontal scrolling, wrapping and split panes; selection retains the same background in all file types, including past the overflow boundary; the cursor remains legible. Make color, width and enable/disable configurable per language or file type.
- Python: N=79 (overflow starts at column 80), consistent with PEP 8; Ruff formatting/checking target 79 where supported, while respecting explicit project settings. PEP 8 separately recommends 72 characters for comments and docstrings; do not introduce a second visual boundary by default. Reference: https://peps.python.org/pep-0008/.
- Markdown, plain text and other prose-oriented formats: N=120 (overflow starts at column 121). Visual guidance does not imply hard wrapping, reflow or file modification; wrapping is independently configurable.
- Other programming languages: configurable defaults informed by established conventions. Initial proposed examples: Rust 100 (https://doc.rust-lang.org/style-guide/); JS/TS/HTML/CSS 80 (Prettier print width is a formatting target, not a hard limit: https://prettier.io/docs/options.html); Go no rigid limit (https://go.dev/doc/effective_go), optional guide off by default. Unknown programming languages provisionally 100, pending language-by-language review. CSV/table view has no overflow boundary by default. Do not equate editor display width with formatter character counts in Unicode or tabbed content.
- Diagnostics in gutter, not intrusive underlines, background highlights or automatic panels. Code errors red; spelling errors a distinct muted reddish color (proposed muted warm red-orange #B77B65, subject to visual approval; lower contrast than #FF5252). Detailed diagnostics automatically on a marked line in normal Helix2 mode, not on all rows covered by a multiline diagnostic, and on demand. Esc dismisses until changing row. Information/hints #B8B18F, warning #E5C07B, spelling #B77B65. Do not mask valid diagnostics.
- Several respected light/dark themes, verified licenses; editable custom themes and inheritance; TOML preferred with Helix-like capture names, live preview/reload if safe. Correct function/method capture precedence and ordinary bracket highlighting; compare known Python highlighting issues.

## Completion and spelling

- Built-in text completion is the primary feature, independent of language server and network. Current buffer first, other open buffers second, LSP third by default; configurable sources/order. Unicode-aware word matching, deduplicate results, configurable trigger length default 2, manual invocation, optional delay, no blocking edits or stale results.
- Incremental or bounded word index; cancellation/debounce and limits for large files. No whole-project indexing required by default.
- Built-in offline spell checking with Polish/English initially, multiple language dictionaries simultaneously, user dictionary and easy language additions; prose, Markdown, comments, docstrings, ordinary string text and CSV/TSV text cells; extend to other languages via recognized syntax captures. Skip code identifiers, URLs, numbers and technical tokens by default. Check incrementally, suggest replacements only on request. Audit library/dictionary licensing before distribution.

## Delimited data / CSV view

- Provide a reversible, display-only aligned table view for CSV, TSV and other delimited text, retaining the actual delimiter characters and original text. The user can toggle between raw text and aligned view without changing data, undo history or modified state.
- Detect common delimiters (comma, semicolon, tab, pipe and other plausible separators) from a bounded sample using consistent field counts and quote-aware parsing; allow explicit custom delimiter and override when detection is ambiguous. A literal tab is represented by a configurable visible marker in aligned view. No promise of perfect automatic detection for arbitrary delimiters.
- Preserve quoted fields, escaped quotes, separators inside quotes, empty cells, trailing separators, Unicode and original line endings. Handle multiline quoted fields correctly or fall back safely to raw view for unsupported cases; never silently reinterpret or rewrite values.
- Align columns using virtual display padding only; separators remain visible, with cursor, mouse, selection, editing, copy/paste and horizontal scrolling mapped to original buffer positions. Virtual padding must not enter saved files or copied text. Text left-aligned, optional numerical right alignment; avoid reformatting values.
- Compute column widths with bounded/incremental work; cap pathological widths and gracefully fall back to raw view for large or malformed data. No UI stalls on VMs. First implement read-only rendering prototype, then enable editing only after mapping and round-trip tests pass. Implemented names: `:csv` toggle and `:csv-separator` explicit delimiter/auto. Auto-align CSV/TSV by default; `csv_table_view`, `csv_separator`, `csv_tab_marker` are configurable. Automatic mode must redetect a consistent delimiter after edits (including replacements between semicolon, comma and @); an explicitly chosen delimiter remains fixed. Consecutive separators represent empty fields, quoted separators remain field content, and general text replacement changes literal matches inside quotes too.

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

## Decisions from hands-on trials 0.0.8–0.0.13

- Editing semantics: preserve Helix's selection-first workflow and simplify inconsistent motions. `w`, `b`, `W`, `B`, `f`, `F`, `t`, `T` select the traversed range; a single final-word `w` stays within the line, may include trailing horizontal whitespace, never the newline or indentation of the next row. Display exactly the effective selection; no misleading extra highlighted character. `h/j/k/l`, arrows and navigation jumps remain ordinary movements in Normal mode. `i` inserts before selection, `a` after; neither replaces it. `c` replaces, `r` replaces the selected characters or the single character at the cursor. `u` undo, uppercase `U` redo; do not add Ctrl+r as redo. Preserve counts and keypad digits; Num Lock must not change unrelated shortcuts.
- Preserve `mi`/`ma` for inside/around word and delimiter objects; `mi(`/`ma(`, brackets and quotes, etc. Preserve useful Helix multi-cursor and text-object commands. Compatibility is a goal, not proof every inherited binding is implemented.
- Quiet rendering: disable auto-find and automatic LSP reference highlighting, inline VCS diff backgrounds and automatic mini-mode hint boxes. Keep deliberate `/` searches and symbol previews readable; selection and match background #405266. No red trailing-space dots on whitespace-only indented lines; trailing spaces following real text can be indicated.
- Completion: strict case-insensitive prefix, not infix/fuzzy; preserve original spelling. Keep numerical buffer suggestions, including CSV data. Prioritize current buffer, then other open buffers, then LSP; deduplicate but use semantic kind/signature when available. No unsolicited autoimport in ty (`completions.autoImport=false`). On `.` request members automatically; filter after the first character, not only after two. Only relevant members; hide leading-underscore names until underscore is typed. Undefined receivers and unknown types must not yield misleading generic proposals; filtering alone is not proof of receiver validity. Do not open empty menus or consume Enter after punctuation. Ordinary quoted text must not trigger irrelevant call-argument suggestions; f-string expressions should still support meaningful completion.
- Menu: compact list with kind (function, method, class, variable, module, keyword, word, etc.) and concise type/signature for active candidate; no full prose by default, no bright match-letter highlights. F1 in menu opens full docs, Space+k requests symbol hover. If insufficient space below, place menu above and bound height to visible area. Preserve keyboard navigation and do not accept without confirmation.
- Palettes: command and synchronous searches should match contiguous case-insensitive text, not scattered letters. `:` palette anchored horizontally at approximately 25% of screen width, short result near 75% screen height, longer list grows upward, max about half screen height, scrollable, leave status row free. The colon is a display prefix, not search input. Other palettes retain own positioning. `/` search and `Space+s` preview use muted selection color.
- Spelling: all relevant text formats, including CSV/TSV and Python strings. Distinct gutter dot; short explanation on marked row, no intrusive underlines/backgrounds. `Space+z` corrections, arrows/Enter or digits 1–9 (including keypad); Esc cancels. `Space+Z` adds to user dictionary. Show first error per row if bounded, then expose subsequent errors. Code diagnostics take priority in shared gutter. Do not disable numerical completion when excluding numbers from spell checks. Do not add contextual capitalization/grammar checking at the cost of performance or false positives.
- Python indentation: Enter and `o` add four spaces after suite headers (`def`, `class`, `if`, `else`, loops, etc.) independent of LSP. General continuation/multiline and dedent semantics remain to be tested/improved. Formatting on demand only, Ruff target 79 when not overridden by explicit project configuration.

## Acceptance and development priorities

1. Stabilize 0.0.18 on real hardware. Fix observed regressions before adding features. Compare basic editing with installed Helix, not merely return values from unit tests.
2. Test complete visual output (cell colors, selection and cursor, popup placement, focus), actual saved bytes and real LSP with isolated configs. Test slow/stale server responses, Unicode, keyboard including Num Lock, multi-cursor, EOF, blank lines, split and narrow windows.
3. Keep all existing tests and source patches; run tests on the exact stripped distribution binary. Commit each accepted change in local repo. No new user folders or manual workaround configurations by default.
4. Improve incomplete subsystems (TOML, CSV limits, indexing, LSP routing, Markdown) only after basic editing is dependable. Test constrained VMs, Windows and macOS, performance and licenses before calling 0.1.0 stable. See TESTING.md and PROJECT_STATUS.md.

## Manual examples

Every evaluation release must include a moderately sized runnable Python example with functions, methods, classes, common containers, loops, f-strings and typed values, plus separate intentional semantic, lint, spelling and syntax-error fixtures. Use real server diagnostics and existing palette; do not inject artificial diagnostics into ordinary editing.

- HX2 shortcut audit: no exposed bindings to undeclared commands. Disable unsupported inherited bindings rather than advertise broken functions. Preserve working core editing and separate compatibility profiles. `g.` returns to last edited row in current loaded buffer, `gt/gc/gb` move to column one of visible top/middle/bottom row. `gr` opens references, `Space+l` focuses the list, arrows/Enter select, Escape closes. `gw` shows temporary jump labels. `Space+p/P` request system clipboard after/before selection; stale replies must not edit another context. `Space+f/e` search project filenames/browse project tree; `:` suffices for commands.

## 0.0.16 interaction and palette audit

- `Space+d` opens and focuses the diagnostics list, or displays `No diagnostics`. Up/Down choose an entry, Enter jumps to it, `Space+l` focuses the open result panel, Esc closes it. `Space+D` and `Space+'` are explicitly unbound in HX2.
- `Space+y` copies exact text to the system clipboard using OSC52. `Space+p/P` read the clipboard using available local adapters (`wl-paste`, `xclip`, `pbpaste` where applicable), otherwise request OSC52. The existing native Windows path is retained. Local adapters are optional and bounded; terminal permissions and real native clipboard integration still need physical testing. Multiline input, Unicode and indentation are preserved in simulated adapter/OSC52 and bracketed-paste tests. Terminal Ctrl+Shift+C/V are normally copy/paste, not editor commands.
- Prefix hints are anchored at 60% of the usable width and 50% of usable height, clamped to available space; pointer movement does not relocate the panel. Command palette geometry remains unchanged.
- Project filename filter uses contiguous case-insensitive Unicode matching, not fuzzy subsequences. File tree uses two-column indentation, disclosure arrows, trailing slash and muted directory color. No artificial empty selectable rows. Common science palette colors: background #282D35, foreground #AAB3C0, matches #8AB8E0 and selection #405266.
- `Space+/` searches project contents recursively using optional `rg`, plain text by default; Alt+r toggles regex, Alt+c case, Alt+h hidden/ignored files. Compact status labels: `[regex, C]` is case-sensitive, `[regex, i]` ignores case, `H` includes hidden files and `I` disables ignore rules. Status identifies project search and result count; missing rg is reported. Enter navigates to result, Esc closes. No separate glob filter or implicit home-directory scan. `/` searches the document or current selection; `Space+f` searches project file names.

## 0.0.17 terminal, Git and CSV

- `Space+t` opens the existing integrated terminal or toggles its focus. A new shell inherits the editor process environment, including `PATH` and `VIRTUAL_ENV`, unless shell startup scripts/profiles override it. No implicit venv activation or switching on buffer change. Use `exit` to leave the shell. Actual Linux Python execution tested both with and without a venv; native Windows/macOS behavior remains untested.
- `Space+g → Git status`: Git status (short, including branch); `Space+g → Git log --oneline`: log --oneline, select a commit with arrows and Enter to open git show; `Space+g → Git log (full)`: full log; `Space+g → Git diff`: unstaged diff; `Space+g → Git branches`: branches. The views operate on the project working directory and reuse a scrollable/filterable palette; Esc closes. Up to 100 commits, 2 MiB process output, 10,000 nonempty lines, 1.2 s timeout per command. Long lines may be clipped by the palette. No shell, no pager, no intentional repository mutation. Git is optional; missing Git/not-a-repository messages are shown. Commit/stage/amend/fetch/push/revert belong in the terminal. The old Git status overlay is redirected and mutation actions are hidden in editor menus; the shared Git chooser is now used by all profiles in 0.0.19.
- `gf`: open a file link at the cursor or selection; if no valid text file link, use the same project filename palette as `Space+f` instead of the bottom mini input in HX2. URL and existing directory-link semantics unchanged.
- CSV: prioritize conventional delimiters (comma, semicolon, tab, pipe, colon, @); when none is plausible, try ASCII punctuation with a consistent field count across at least two records (first 32 nonempty rows sampled). Unambiguous # and & work; ties fall back to raw view. Existing explicit `csv-separator` override, quote handling, empty fields and all size bounds retained. Alignment is display-only, not a CSV-aware replacement command.

## 0.0.18 Git context and prefix hints

Read-only Git commands follow the active file repository, not the editor launch directory; no real file uses project context. All HX2 prefix menus use common fixed-width geometry, left/top anchors (60% horizontal center, common upper edge around 20% height), and clamp to viewport. Do not move `:` or completion menus. Public GitHub source/build evaluation is intended; review public history and redistribution notices, do not auto-publish releases.

## 0.0.19 shared-profile behavior

- Shared functions and palettes are independent of input profile; editing semantics and shortcuts remain profile-specific. Flow uses Ctrl+P (file search), Ctrl+O (path), Ctrl+T (terminal), Ctrl+Shift+G (read-only Git chooser). Helix/HX2 use Space+t and Space+g. Flow retains its existing Tab acceptance; HX2 retains cyclic Tab.
- Open recent projects displays previous directories plus a path-opening entry. In HOME, filename search opens the tree rather than recursively indexing the entire home; content search requests a project directory. Default ripgrep filters exclude common venv/cache directories and VM images.
- Opening selection palettes replaces the previous overlay and hides old result/info panels. Do not terminate an existing shell just because a palette opens. Common geometry applies to primary palettes and prefix hints, with command/completion exceptions.
- Git chooser: arrows, Enter, Escape. Selecting a commit from oneline history opens details. Git operations that modify a repository belong in the terminal.
- Markdown spelling excludes link labels and destinations; ordinary prose remains checked. Start-screen profile labels are distinct.
- This is a Linux evaluation build, not a complete VS Code replacement. The full Ctrl+H replacement dialog is not implemented. Windows/macOS native builds and interactive acceptance remain open.

## 0.0.20 picker requirements

Use one split file selector with two scopes (current project directory recursively and HOME recursively). Scope selection must not silently change the terminal/project directory. Rank contiguous filename/path fragments above fuzzy fallback; the latter is allowed only in filename selection. Display a read-only bounded preview, Enter opens a real existing file, Escape closes. Avoid scanning hidden directories, common caches, virtual environments, symlinks and unbounded paths. Explicit path opening remains available for other files.

Content search uses the same split layout, not the bottom-line file opener. Current project scope only; from HOME require selecting a project first. Enter opens the existing match at its line; never create a file from a content query. Keep existing literal/regex/case/filter controls. Named new-file buffers infer language from suffix and write only on Save. Shared behavior across profiles, profile-specific shortcuts, no competing automatic windows covering previews.

## Project rename (0.0.21)

Flow Edu replaces the public project name Flow Science. Keep executable `flow`, existing keymaps, theme `onedark-science`, and internal Science module names. New environment prefixes: `FLOW_EDU_` and `DEV_FLOW_EDU_`. Existing configuration may be copied from `flow-science`; do not overwrite existing new settings. No automatic migration or GitHub push.

## 0.0.22 editing refinements

- HX2 `gu`/`gz`: previous/next split, cyclic in visual order; `gn`/`gp` and Ctrl+W bindings remain unchanged. Preserve existing modified PageUp/PageDown shortcuts for terminals that deliver them.
- Preserve indentation with `o`, `O` and Enter; add a configured indentation level after TOML array openers as well as existing Python suite headers. No LSP dependency. General multiline syntax-aware indentation remains separate.

### 0.0.22 open-file search, headers and help

- Unscoped HX2 `/` shares the pattern across open files, independent of tabs and splits; no disk traversal. Visible splits highlight matches, and hidden buffers show matches on activation. Existing manual selections retain local scope. `n`/`N` navigate locally; `s` selects locally.
- Filename foreground in the Science theme: `#95839B`, no bold or extra blank line. Split header uses the editor background and retains the active marker.
- Bottom-right `F6 Help` opens a concise reference for the active profile; clickable on the status bar. Ctrl+W is unchanged.
- Current CI evaluation targets Linux and Windows x86-64, with macOS retained as a target platform.

## 0.0.23 editing refinements

- Show a filename once when the tab bar is visible; retain the muted filename color and a fallback split header when the tab bar is hidden.
- F6 help is a centered modal, not a document; Esc or F6 dismisses it without changing the active document or cursor.
- Explicit HX2/Helix `:wq`, `:wqa`, `:q` and `:qa` skip clean-buffer confirmation. Keep warnings for other unsaved documents and do not quit after failed saves. Forced quit commands retain their existing semantics.
- Flow Tab accepts a completion if one is active; otherwise insert configured indentation at the cursor, or indent selected lines. No language server is required. Shift+Tab and Ctrl+W stay unchanged.
- Native CI builds Linux x86-64, Windows x86-64, and macOS ARM64 and Intel.

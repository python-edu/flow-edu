# Helix2 — editing profile

Flow Edu 0.0.18 candidate. Helix2 inherits the Flow implementation of Helix (`src/keybind/builtin/helix.json`) and overrides selected bindings in `helix2.json`. This is not the original Helix codebase. Preserve useful modal semantics and simplify only where there is a clear benefit. Normal status HX2, Insert INS, Select SEL. F4 cycles Flow → Helix2 → Helix → Vim → Emacs; the old `science` setting migrates. Normal-mode profile labels are FLOW, HX2, HELIX, VIM and EMACS.

## Everyday keys

| Key | Normal-mode intent |
| --- | --- |
| `h`, `l`, Left/Right | Navigate horizontally without extending selection |
| `j`, `k`, Up/Down (counts) | Navigate to physical start of target row |
| `x`, `xx`, `5x` | Whole line, extend down, five lines including current |
| `X`, `5X` | Whole lines upwards |
| `w`, `W`, `b`, `B`, `4w`, `4b` | Word/WORD ranges and counts; skip blank rows/indentation on next motion; single final `w` stays on the line |
| `e`, `E` | Inherited forward word-end operations |
| `f<char>`, `F<char>` | Select through character forward/backward |
| `t<char>`, `T<char>` | Select up to character without including it |
| `gl`, `gh`, `gs` | Select to end, beginning, first nonblank |
| `Home`, `End` | Move without selecting in Normal; extend in Select |
| `v`, `;` | Extend/Select mode; collapse selections |
| `gg`, `ge` | Navigate to start/end of buffer |
| `miw`, `maw` | Select inside/around word |
| `mi(`, `ma(`, `mi[`, `ma[`, `mi"`, `ma"` | Inside/around paired delimiters |
| `mm` | Matching bracket (inherited) |
| `i`, `a`, `c` | Insert before, insert after, replace range |
| `o`, `O`, `I`, `A` | New line below/above, insert at line start/end (inherited) |
| `d`, `y`, `p`, `P` | Delete, yank, paste after/before |
| `r` | Replace character(s), not insert |
| `u`, `U` | Undo, redo (no new Ctrl+r alias) |
| `Esc` | Return to Normal or dismiss current popup |
| `C`, `Alt+C` | Add cursor down/up (inherited) |
| `%` | Select entire document |
| `s` | Convert explicit search results into selections for `r`/`c`; search with `/` first |
| `>`, `<` | Indent, unindent |
| `/`, `n`, `N` | Find, next/previous match in Normal |
| `:` | Command palette, left edge at 25% of width |
| `Space+s` | Document symbols |
| `Space+f`, `Space+e`, `Space+b` | Project filename search, project file tree, open buffers |
| `Space+k`, `Space+a`, `Space+d` | Hover, code actions, diagnostics |
| `[d`, `]d` | Previous/next diagnostic |
| `gd`, `gr`, `gy`, `gi` | Definition, references, type definition, implementation (LSP)
| `g.`, `gt`, `gc`, `gb` | Last edited row in current buffer, top/middle/bottom visible row; column one |
| `gw` | Jump by typing displayed two-letter label; Escape cancels |
| `Space+l` | Focus result list; arrows and Enter open reference; Escape closes References |
| `Space+y`, `Space+p`, `Space+P` | Copy to system clipboard; paste after/before selection using system clipboard | |
| `Space+z`, `Space+Z` | Spelling corrections, add word to dictionary |
| `gu`, `gz` | Previous/next split, cyclic |
| `gn`, `gp` | Next/previous buffer |
| `Alt+PageUp/Down` | Previous/next pane |
| `Ctrl+PageUp/Down` | Previous/next buffer |
| `F4` | Next profile |

## Insert and menus

- Tab: manual completion after text; indent when in leading whitespace, preserve snippet tabstops. Ctrl+x/ Ctrl+Space remain inherited completion bindings in Insert.
- Automatic buffer completion after two characters; dot triggers member completion, prefix filtering starts at one character after dot. Tab / Shift+Tab cycle, Enter accepts, Esc cancels. Plain functions/methods with matching LSP kind gain parentheses with the cursor inside, including local buffer candidates enriched by the current LSP response. Classes and untyped words do not. Before semantic metadata arrives, a local word remains plain text. F1 full candidate documentation. Short signature automatically for the active candidate. No unsolicited autoimport.
- Spelling menu: 1–9 choose numbered corrections directly, including keypad; arrows/Enter remain available. Esc cancels. `Space+z` targets first misspelling on current marked row in Normal mode.
- Enter and `o`: preserve indentation and add one configured indent level after supported Python single-line suite headers or TOML array openers. `O` in Helix2 preserves the current line indentation even at column one. In Normal mode, `i` must never replace a range; only `c` does that.

## Scope and compatibility

Exact declarative bindings in HELIX2-KEYMAP.md are generated from the source snapshot (including inherited modes). The presence of a binding is not evidence that its command is complete or that a given terminal delivers the key. Test multi-cursor, text objects, navigation and undo carefully. Raw pair matching is bounded and not fully syntax-aware. Do not claim full Helix parity. `g0/g9/g1` are no longer the preferred bindings; use `gh/gl/gs`. Preserve the original separate Helix/Vim profiles. The user values stability, no visual clutter, and selection-first semantics more than adding more commands.

### Search scope

`/` searches the entire document if there is no explicit selection; with a nonempty selection it restricts results to matches entirely within the selected range(s). Example: `5x`, `/`, enter the query, Enter, `s`, then `r` or `c`. `%` selects the whole document independently. `n` and `N` stay in scope. Escape during query entry restores the original selection. A previous result is not a new manually selected scope. If the buffer has changed, repeat `/` to establish a fresh range; do not silently expand the original range.

## Keymap audit (0.0.15)

Unsupported inherited shortcuts are explicitly unbound in HX2, not advertised as available. `:` is the command palette; redundant `Space+?` is removed. `Space+f` and `Space+e` use the project root (working directory by default); neither implicitly searches the home directory. `Space+F` is removed rather than duplicate the same finder. Other editing profiles are unchanged. `g.` tracks the last edited row during the loaded buffer lifetime, including undo/redo; it is not persistent across reopening a file. OSC52 clipboard reads depend on the terminal allowing them; late replies are rejected if the buffer version, mode or cursor selections changed. Native OS clipboard use still needs physical trials. Static keymap audit checks declared command metadata, not runtime completeness.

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

## 0.0.18 context and geometry

- Git information uses the nearest repository of the active file (project directory only if no real file is active). Commands run from the repository root.
- Prefix menu width is 80 columns, clamped to the screen, with horizontal center at 60% and a common upper edge at approximately 20% height. Short menus have fewer rows; on constrained screens the layout is clamped and scrollable. No mouse dodging. The command palette and completion placement are unchanged.

## 0.0.19 shared-profile behavior

- Shared functions and palettes are independent of input profile; editing semantics and shortcuts remain profile-specific. Flow uses Ctrl+P (file search), Ctrl+O (path), Ctrl+T (terminal), Ctrl+Shift+G (read-only Git chooser). Helix/HX2 use Space+t and Space+g. Flow retains its existing Tab acceptance; HX2 retains cyclic Tab.
- Open recent projects displays previous directories plus a path-opening entry. In HOME, filename search opens the tree rather than recursively indexing the entire home; content search requests a project directory. Default ripgrep filters exclude common venv/cache directories and VM images.
- Opening selection palettes replaces the previous overlay and hides old result/info panels. Do not terminate an existing shell just because a palette opens. Common geometry applies to primary palettes and prefix hints, with command/completion exceptions.
- Git chooser: arrows, Enter, Escape. Selecting a commit from oneline history opens details. Git operations that modify a repository belong in the terminal.
- Markdown spelling excludes link labels and destinations; ordinary prose remains checked. Start-screen profile labels are distinct.
- This is a Linux evaluation build, not a complete VS Code replacement. The full Ctrl+H replacement dialog is not implemented. Windows/macOS native builds and interactive acceptance remain open.

## File and content selection (0.0.20)

Use Space f for current project files or Space F for HOME files. Both open the same split picker. Type a name or path fragment; Alt+s switches scope. Preview on the right, arrows select, Enter opens, Escape closes. Space / opens a similar content picker using ripgrep; it requires a non-HOME project directory. The old explicit path command remains available through the command palette. Do not use fuzzy matching for the command palette or code completion.

An unscoped `/` search shares its query with other open buffers and splits. Visible splits highlight the results immediately; inactive tabs resolve the shared query on activation. `n`, `N` and `s` operate only in the current file. A manually selected range retains its local scope. F6 opens basic profile-specific help.

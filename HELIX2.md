# Helix2 — editing profile

Flow Science 0.0.14 candidate. Helix2 inherits the Flow implementation of Helix (`src/keybind/builtin/helix.json`) and overrides selected bindings in `helix2.json`. This is not the original Helix codebase. Preserve useful modal semantics and simplify only where there is a clear benefit. Normal status HX2, Insert INS, Select SEL. F4 cycles Flow → Helix2 → Helix → Vim → Emacs; the old `science` setting migrates. Normal-mode profile labels are FLOW, HX2, HELIX, VIM and EMACS.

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
| `>`, `<`, `=` | Indent, unindent, format selections (inherited) |
| `/`, `?`, `n`, `N` | Find forwards/backwards, next/previous match |
| `:` | Command palette, left edge at 25% of width |
| `Space+s`, `Space+S` | Document/workspace symbols |
| `Space+f`, `Space+b` | Files, buffers |
| `Space+k`, `Space+a`, `Space+d` | Hover, code actions, diagnostics |
| `[d`, `]d` | Previous/next diagnostic |
| `gd`, `gr`, `gy`, `gi` | Definition, references, type definition, implementation (LSP) |
| `Space+z`, `Space+Z` | Spelling corrections, add word to dictionary |
| `Alt+PageUp/Down` | Previous/next pane |
| `Ctrl+PageUp/Down` | Previous/next buffer |
| `F4` | Next profile |

## Insert and menus

- Tab: manual completion after text; indent when in leading whitespace, preserve snippet tabstops. Ctrl+x/ Ctrl+Space remain inherited completion bindings in Insert.
- Automatic buffer completion after two characters; dot triggers member completion, prefix filtering starts at one character after dot. Tab / Shift+Tab cycle, Enter accepts, Esc cancels. Plain functions/methods with matching LSP kind gain parentheses with the cursor inside, including local buffer candidates enriched by the current LSP response. Classes and untyped words do not. Before semantic metadata arrives, a local word remains plain text. F1 full candidate documentation. Short signature automatically for the active candidate. No unsolicited autoimport.
- Spelling menu: 1–9 choose numbered corrections directly, including keypad; arrows/Enter remain available. Esc cancels. `Space+z` targets first misspelling on current marked row in Normal mode.
- Enter and `o`: four-space indent after supported Python single-line suite headers. In Normal mode, `i` must never replace a range; only `c` does that.

## Scope and compatibility

Exact declarative bindings in HELIX2-KEYMAP.md are generated from the source snapshot (including inherited modes). The presence of a binding is not evidence that its command is complete or that a given terminal delivers the key. Test multi-cursor, text objects, navigation and undo carefully. Raw pair matching is bounded and not fully syntax-aware. Do not claim full Helix parity. `g0/g9/g1` are no longer the preferred bindings; use `gh/gl/gs`. Preserve the original separate Helix/Vim profiles. The user values stability, no visual clutter, and selection-first semantics more than adding more commands.

### Search scope

`/` searches the entire document if there is no explicit selection; with a nonempty selection it restricts results to matches entirely within the selected range(s). Example: `5x`, `/`, enter the query, Enter, `s`, then `r` or `c`. `%` selects the whole document independently. `n` and `N` stay in scope. Escape during query entry restores the original selection. A previous result is not a new manually selected scope. If the buffer has changed, repeat `/` to establish a fresh range; do not silently expand the original range.

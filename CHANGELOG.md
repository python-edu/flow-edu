# Flow Edu — changelog

Private evaluation history, exact upstream baseline `13fa7aff`. Each version is represented by an incremental patch in the handoff history. Earlier results apply to the binary tested at that time, not automatically to later releases.

| Version | Changes |
| --- | --- |
| 0.0.1 | Embedded theme and defaults; language-specific overflow shading; Flow default profile. |
| 0.0.2 | Vertical/horizontal split CLI and commands; pane headers, focus and buffer navigation shortcuts. |
| 0.0.3 | Initial Science modal profile with counted line/word selections and boundary movements. |
| 0.0.4 | Local/open-buffer completion, automatic after two chars, priority before LSP, bounded scans. |
| 0.0.5 | Optional flat TOML, isolated config/state, health and config CLI/palette. |
| 0.0.6 | Embedded Hunspell Polish/English; async bounded visible-line spell checker, gutter markers, user words. |
| 0.0.7 | Python LSP routing: ty primary, Ruff diagnostics/actions, Jedi fallback; configurable policies. |
| 0.0.8 | Editable display-only CSV/TSV alignment, quote-aware delimiter detection and visual/raw coordinate mapping. First portable trial initially crashed on AVX-512; fixed by explicit baseline x86-64 CPU target. |
| 0.0.9 | Science → Helix2, F4 order, quiet visual defaults, corrected selection cursor and repeated x, gh/gl/gs, paired text objects, Python suite indentation, strict prefix completion, concise menu/signature, F1 docs, autoimport off, dot completion. |
| 0.0.10 | i inserts without replacing, final w stays on line, keypad/Num Lock, empty menu/Enter, contiguous palette search, muted search/preview, diagnostics on row, spelling in CSV and Python strings, suggestions/add word. Numerical completions retained. |
| 0.0.11 | Numbered spelling corrections, Tab completion, automatic dot completion, hidden private members until underscore, dropdown placement, no blank-indent dots, muted yellow-grey hints, Esc diagnostics, r replacement, U redo, lower-left command palette. |
| 0.0.12 | Uniform selection background, horizontally repositioned command palette, cyclic completion, callable parentheses (functions/methods only), line-start jumps, word motions across whitespace, explicit search multi-selection, independent adjacent replacements. |
| 0.0.13 | Automatic CSV separator redetection including @; Helix2 search restricted to existing selections with safe scope invalidation; larger Python editing and diagnostic examples. |
| 0.0.14 | Enrich buffer completion with matching LSP callable metadata, preserve priority; distinct profile labels FLOW/HX2/HELIX/VIM/EMACS. |
| 0.0.15 | Fix last-edit and viewport jumps, system clipboard after/before with stale-reply guard, References focus/close; clarify project find/tree and explicitly disable unsupported/redundant HX2 bindings. |
| 0.0.16 | Diagnostics focus, navigation and dismissal; multiline clipboard with optional local adapters and OSC52 fallback; stable prefix menus, clearer tree, contiguous project filename matching, muted palette colors, explicit project search modes and missing ripgrep message. |
| 0.0.17 | Terminal shortcut and environment inheritance, read-only Git information views, gf file picker fallback, conservative unusual CSV delimiter detection. |
| 0.0.18 | Use active file repository for read-only Git information, align all HX2 prefix menus. |
| 0.0.19 | Shared profile UI and Git chooser, Flow shortcuts, home navigation, Markdown link spelling exclusions, start-screen labels. |

0.0.19 is the current Linux evaluation candidate. No claim of stable 0.1.0 or full upstream parity. See RELEASE-AUDIT.md retained in project bundle for original release record and TESTING.md for exact test evidence.

## 0.0.20 (candidate)

- Unified split filename picker for project/HOME with live filtering and bounded preview.
- Contiguous-first, fuzzy-fallback filename matching only.
- Split content search with actual line context, cancellable ripgrep worker, regex/case/filter toggles.
- Named new buffers, full read-only Git status, refreshed startup/F10 key hints.
- Prevent HOME content search from creating a new file, suppress overlapping automatic picker help.

## 0.0.21 (source candidate)

- Rename the project to Flow Edu, including runtime identity and CI packages; keep `flow` executable and existing editor modes.
- Breadth-first file scanning, contiguous matches, virtualized asynchronous results, and corrected relative gutter limit.
- Full acceptance and renamed build pending.

## 0.0.22 (source candidate)

- HX2: cyclic split navigation with `gu` (previous) and `gz` (next). Existing buffer and Ctrl+W bindings unchanged.
- TOML array opener indentation with Enter and `o`; preserve HX2 line indentation with `O`.
- Add focused `editor` CI test scope without changing the existing build-cache key definition.

0.0.22 additional refinements: HX2 shared open-file search with local n/N/s, muted filename headers (#95839B), profile-specific F6 quick help. Native Linux and Windows evaluation jobs enabled; macOS remains a target.

## 0.0.23

- Avoid duplicate split headers when the tab bar is visible.
- F6 opens centered, profile-specific help; Esc or F6 closes it without changing buffers.
- Explicit Helix/HX2 quit commands skip confirmation for clean buffers; dirty-file and save-error protections remain.
- Flow Tab inserts indentation at the cursor when no completion is active, and indents selected lines.
- Enable macOS ARM64 and Intel evaluation builds alongside Linux and Windows.

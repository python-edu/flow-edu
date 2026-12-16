# Flow Edu — project status

Checkpoint: 2026-12-16, 0.0.26 source candidate; compilation and regression tests pending. Start the next conversation here, then read REQUIREMENTS.md, HELIX2.md, BUILD.md and TESTING.md. Do not restart from upstream or implement already completed features again.

## Sources and installations

- Upstream `neurocyte/flow` commit `13fa7affadecadcf60d75a0676509c21196ee155`; restore source snapshot is the `source.tar.gz` from the 0.0.11 release, not the original dependency archive also named `source.tar.gz`. The handoff renames the former `flow-science-source-0.0.11.tar.gz` to avoid ambiguity. It has no Git history and no build cache.
- User repo `~/flow-edu`, branch `main`, public remote `https://github.com/python-edu/flow-edu`. Last explicitly pasted clean HEAD `7886da8e`, Update Flow Edu to 0.0.14. The 0.0.15 patch was replayed against the 0.0.14 snapshot with all 423 tracked source files matching. Apply incremental patches in order; never replace the user Git history. Inspect `git status` and `git log -5 --oneline` before applying patches. Original Git history belongs to user's repo, not temporary assistant replay repo.
- Existing test installation `~/flow-edu-test/flow-edu`; distribution file always `flow-edu.tar.gz`, overwritten in place after closing editor. User tested 0.0.11 on Debian and reported concrete editing, search, completion and rendering issues. 0.0.12 addressed these; user trial found that separator changes lost alignment and selected search ranges were ignored. 0.0.13 addresses these two issues. 0.0.14 addresses the two remaining reported issues: callable completion from local definitions and profile labels. No new per-version folders, no automatic push, no mandatory manual configuration.
- Latest build Linux x86-64 musl, CPU baseline. First native CPU preview used AVX-512 and crashed on user Debian; do not repeat.

## Implemented and bounded

- Configuration: optional flat TOML (no tables, multiline values, full TOML parser); native language/theme/keymaps remain as before. Health checks tool presence only, not startup/capabilities. `~/.config/flow-edu/config.toml` optional.
- Completion: current/open buffers and LSP, case-insensitive prefix, number suggestions kept. Limits 128 KiB per buffer, 512 KiB total, 64 local results. No project index. LSP response timing and context still need extensive real tests.
- Spelling: Hunspell 1.7.2, pl_PL/en_US, visible rows only (128, 2048 bytes per row), first error per line; recognized strings/comments plus text, Markdown and CSV/TSV. No full language/prose or Unicode conformance guarantee. Technical tokens skipped; gutter shares diagnostic priority.
- CSV: 128 KiB, 2048 rows, 64 fields, 8192 bytes per line; raw fallback on limits/malformed or multiline quoted fields. Virtual padding, visible separators. Automatic separator redetection on edits includes @ and comma; explicit separator is preserved. Numeric right alignment, large-file incremental layout and every overlay are not complete.
- LSP: one primary plus diagnostic server and one fallback, not an arbitrary fully routed multi-server client. ty/Ruff tested; see current RELEASE-AUDIT.md for actual test results. Autoimport disabled; hidden underscore candidates are a presentation rule, not semantic validity check. `sys.exit()` legitimately creates unreachable code and can suppress inferred class attributes. Ruff format configured as `ruff format -`; 79 column format target still open.
- Editing: Helix2 improvements tested, not all Helix operations verified. Pair matching not fully syntax-aware; Python indent supports single-line suite headers. Completion/diagnostic/menu behavior on narrow terminals and slow LSP needs more manual trials.

## Open work in order

1. User trial of 0.0.18, especially active-file repository selection and common prefix menu geometry. No new features planned before platform evaluation. Fix only concrete issues first. Keep accepted defaults; do not restore Ctrl+r redo, fuzzy search, bright matches, inline diff or disable numerical completion.
2. Test remaining regressions and full upstream tests, real Jedi fallback and real multi-server interactions; check f-string expression contexts, stale replies, undo and multi-selection, Unicode and clipping. Clean-build metadata restored in 0.0.12.
3. Improve Python indentation and Ruff target, full TOML only if needed, bounded large-file CSV/word handling, robust spell checking. Audit licensing and source provenance, test physical hardware/VM and Windows/macOS. No stable 0.1.0 until acceptable.

## Working agreement

Before instructing the user, execute and verify in the assistant environment. Never report a test as passed without actually running it. Distinguish source edit, unit test, terminal test, full compile, and physical trial. Test exact binary distributed, inspect actual terminal screen and saved bytes. If inputs cannot be fetched, identify the exact missing file/link. Keep user commands minimal and predictable. Use patches and separate local commits for accepted releases; no push unless explicitly requested. Do not promise background work. User communicates in Polish; project docs and code in English.

- Scoped searches: explicit nonempty selection establishes an immutable original range; whole-document search otherwise. Matcher filters fully contained matches before result limit, using byte coordinates. After edits a scoped search must be restarted. Regex anchors and non-overlap remain document-based.
- Manual examples are tracked in source and distributed. The valid example runs; diagnostics and syntax-error fixtures deliberately contain errors and must not be executed.

- Native GitHub Actions workflow prepared for Linux x86-64, Windows x86-64, macOS ARM64 and Intel. Local packaging checked; remote build not run. Public repository is now acceptable to user; licensing/provenance audit before publishing and no automatic publication.

- 0.0.15: user trial revealed dead inherited bindings. Implemented last edited line and viewport navigation, clipboard after/before, References Escape and focus. Clarified file pickers, removed redundant palette and unsupported bindings in HX2 only. Static audit passes (318 active, 116 disabled mode-specific press entries); runtime tests cover a subset. Physical clipboard, Windows/macOS remain open.

- 0.0.16: user-approved UI audit addresses clipboard failure and multiline paste, diagnostics list keyboard focus and Esc, stable hint windows, tree clarity, project filename contiguous search, palette contrast, duplicate shortcuts and project search feedback. Exact release audit is in RELEASE-AUDIT.md. Last confirmed user source commit remains 7886da8e (0.0.14); apply 0.0.15 then 0.0.16 if still at that checkpoint. The 0.0.16 patch replay matched 424 tracked files. Physical clipboard, Windows/macOS, upstream exhaustive tests, and public license/provenance review remain open.

- 0.0.17: approved final usability refinements: unusual CSV delimiters, read-only project Git views, gf file picker fallback and Space+t terminal. Last confirmed user source commit remains 7886da8e (0.0.14); 0.0.15 and 0.0.16 update instructions were given but no subsequent Git log has been pasted. Determine actual current code version before choosing patch chain. 0.0.17 patch replay matched 426 tracked files. Physical clipboard, Windows/macOS, upstream exhaustive tests, and public license/provenance review remain open.

- 0.0.18: user confirmed 0.0.17 test installation but not source commit; last pasted source HEAD 7886da8e (0.0.14). Git info now follows active file, including external and nested repositories. All HX2 prefix menus share width and origin. Update source according to actual code version; GitHub workflow included separately, no remote access or push performed here.

Last confirmed user commit: `d3726fbf`, 0.0.18; no GitHub publication confirmed.

## 0.0.19 shared-profile behavior

- Shared functions and palettes are independent of input profile; editing semantics and shortcuts remain profile-specific. Flow uses Ctrl+P (file search), Ctrl+O (path), Ctrl+T (terminal), Ctrl+Shift+G (read-only Git chooser). Helix/HX2 use Space+t and Space+g. Flow retains its existing Tab acceptance; HX2 retains cyclic Tab.
- Open recent projects displays previous directories plus a path-opening entry. In HOME, filename search opens the tree rather than recursively indexing the entire home; content search requests a project directory. Default ripgrep filters exclude common venv/cache directories and VM images.
- Opening selection palettes replaces the previous overlay and hides old result/info panels. Do not terminate an existing shell just because a palette opens. Common geometry applies to primary palettes and prefix hints, with command/completion exceptions.
- Git chooser: arrows, Enter, Escape. Selecting a commit from oneline history opens details. Git operations that modify a repository belong in the terminal.
- Markdown spelling excludes link labels and destinations; ordinary prose remains checked. Start-screen profile labels are distinct.
- This is a Linux evaluation build, not a complete VS Code replacement. The full Ctrl+H replacement dialog is not implemented. Windows/macOS native builds and interactive acceptance remain open.

## 0.0.20 candidate — unified file and content selection

- Source replay baseline: exact 0.0.19 release source, not a new upstream checkout. Candidate snapshot has 438 tracked files, Git tree `6f931f39a3389d1bc5d4aea45555949b228f0ea4`. Local build commit is `9cac23d` (not the user's Git history). Last user-confirmed repository remains `d3726fbf` (0.0.18); 0.0.19 update instructions were given without a subsequent user Git log.
- The current project and HOME filename scopes share a split picker, with a bounded background scan and text preview. Flow Ctrl+P/Ctrl+O; Helix2 and Helix Space+f/Space+F. Alt+s switches the scope without changing the project's working directory. Contiguous matches outrank fuzzy subsequences; space-separated terms are ANDed. No fzf dependency.
- File scanning excludes hidden directories, common caches/environments, symlinks, invalid UTF-8/control characters in paths; limits: 100,000 files, 16 MiB paths, depth 64, 64 displayed results. Preview reads at most 12 KiB, refuses binary/control content, no full syntax highlighting. Exact-path command remains available for excluded locations.
- Content search is a split picker with ripgrep JSON results and up to two context lines on either side. It searches the current project, not HOME (the HOME guard requests a project folder; does not open/create a buffer). Alt+r/c/h switch regex, case and filters. Output cap 1 MiB, up to 128 matches and 2 MiB per file; previous worker is cancelled on query change.
- New file asks for name first; language inferred from extension, no file written until Save. Git status now uses full status text. Current-profile hints are preferred on the start screen and F10 menu. No automatic top-layer keyhint popup in split pickers.
- Windows/macOS builds, physical terminal key interception, complete F10 audit, large-home performance, and previous timing-sensitive LSP/quit observations require separate validation. Do not equate Linux PTY tests with physical tests.

## 0.0.21 — Flow Edu

Last confirmed user commit: `8ec108f5` (0.0.20, branch `science`). Source candidate: breadth-first file scanning, contiguous matching, asynchronous list scrolling and empty-document gutter fixes. The pre-rename Linux executable built successfully; after GNU strip it is 199179520 bytes, gzip level 1 is 26338245 bytes. The named Python buffer/save PTY test passed on that binary. Renamed executable and full regression suite are pending. CI has not yet run remotely. The branch and theme name `onedark-science` are retained.

## 0.0.22 — editing refinements

GitHub Linux run 49579343415 successfully built and packaged 0.0.21 and passed picker tests in 7m59s with cache. The user downloaded the 24 MB package; full regression verification remains pending. The initial iteration used Linux-only CI; the next evaluation includes Windows (macOS remains a target platform). The 0.0.22 patch adds cyclic HX2 split keys gu/gz, TOML indentation, and focused editor tests. Local standalone Python/TOML indentation tests and static keymap audit pass; the new executable and PTY acceptance tests are not yet verified. Ctrl+W is unchanged.

0.0.22 follow-up candidate: shared HX2 search, local navigation/selection, muted filename labels, F6 help and Windows native CI. The Zig help unit and static keymap audit pass; integrated builds and terminal regression tests are pending.

## 0.0.23 candidate

The 0.0.22 Linux and Windows evaluation packages were generated on GitHub (run 49605185133); Linux focused tests passed, Windows regression invocation rejected the editor-only scope, and the workflow scope and artifact naming were subsequently corrected. User feedback: duplicate split headers, modal F6 help, redundant quit confirmation, and Flow Tab without LSP on Windows. The 0.0.23 source changes address these issues and enable macOS builds. Native compile and integration validation remain pending. User-local installation scripts are a separate next task.

## 0.0.26 candidate (2026-12-16)

- Installed 0.0.25 (`bdf59408`) was confirmed on Linux and Windows; Windows quit waits for a further key event. A shutdown fix is included in the candidate but has not been runtime-tested.
- Explicit settings pickers, TOML writes, theme selection and per-setting default restoration are pending compilation and manual validation. F4 retains its existing behavior. Configuration-only shortcuts are reduced; editing and navigation shortcuts remain.
- `update: Open Flow Edu releases` opens the release page through the existing URL handler. It does not check versions or install anything. Automatic checks and verified, consent-based installation remain open; implement after the release asset layout and installation/update contract are established.
- Distribution target: two files per platform (executable and installer); user-level installation, `flow` and `fe`, `EDITOR=fe`, preserved configuration. License compliance and macOS installer execution remain open. No public release is asserted.

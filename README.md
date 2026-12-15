# Flow Edu

A terminal-first editor for scientific computing, teaching, programming and text, based on [Flow Control](https://github.com/neurocyte/flow) at commit `13fa7affadecadcf60d75a0676509c21196ee155`.

## Current status

0.0.21 is an evaluation source candidate (formerly Flow Science). The renamed binary and remote builds are pending. Linux x86-64 is the locally tested platform. GitHub Actions builds native evaluation packages for Linux, Windows and macOS (Intel and Apple Silicon). Native interactive tests on Windows and macOS are still required before a stable release. The manual workflow builds and validates packages; artifact upload is opt-in after redistribution review.

## Editing

- Flow, Helix2 (HX2), Helix, Vim and Emacs profiles; F4 switches between profiles.
- Buffer and LSP completion, Python integration with optional ty, Ruff and Jedi, and Polish/English spelling.
- Editable aligned CSV display, scoped search and multi-selection replacement.
- Read-only Git views, split file/content selection with preview, and an integrated terminal.
- File picker: Flow Ctrl+P/Ctrl+O, Helix2/Helix Space+f/Space+F. Alt+s switches current project/HOME. Content search requires ripgrep and a project directory.

The executable has built-in defaults. Python and the language servers are optional. See [HELIX2.md](HELIX2.md) and [HELIX2-KEYMAP.md](HELIX2-KEYMAP.md) for editing commands, [BUILD.md](BUILD.md) and [GITHUB-ACTIONS.md](GITHUB-ACTIONS.md) for building, and [TESTING.md](TESTING.md) for verification.

## License and attribution

Derived from Flow Control, copyright CJ van den Berg, MIT license; see [LICENSE](LICENSE). Third-party bundled code and dictionaries retain their own licenses and notices, including `src/vendor/hunspell/` and `src/tui/spell_assets/`. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). An evaluation build is not a declaration of stable cross-platform support or a completed binary-redistribution audit.

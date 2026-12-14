# Science 0.0.6 — spell checking

Hunspell 1.7.2 is linked into the editor; Polish and US English dictionaries are embedded. No external spell checker, language server, network connection or dictionary installation is required. On first use the built-in dictionary files are copied into the editor cache. A word is accepted if any active dictionary accepts it.

A muted orange-red dot in the gutter marks a visible line with a spelling error. Code diagnostics take precedence. No spelling correction is applied automatically. In the command palette (`:` in modal modes), search for **Spelling suggestions for word at cursor** to show suggestions or **Add word at cursor to spelling dictionary** to save a term in the user dictionary (`spell-user.txt` in the configuration directory).

Optional `config.toml` settings:

```toml
spellcheck_enable = true
spellcheck_languages = ["pl_PL", "en_US"]
spellcheck_color = "#B77B65"
```

Additional Hunspell UTF-8 `.aff` and `.dic` pairs can be installed in `dictionaries/` under the configuration directory. Add the common basename to `spellcheck_languages`. Restart the editor after replacing a dictionary file. A missing dictionary is skipped. `--health` displays the configured languages and built-in support, not a full dictionary-load test.

The first implementation checks the visible region asynchronously, up to 128 lines and 2048 bytes per line; it caches recent line results. Plain text, Markdown prose and syntax captures for comments/documentation are supported. Markdown inline/fenced code and link destinations, Python ordinary strings/code, and common technical tokens (URLs, identifiers with underscores/digits, ASCII camelCase and uppercase abbreviations) are skipped. There can be false positives and negatives. Python docstrings are not reliably covered yet (a module-level docstring failed the integration test). Other languages depend on their syntax queries. Suggestions are presented for manual use, not applied as replacements.

## Tests

On Linux, build the editor and run `python test/science_006_pty.py zig-out/bin/flow` (requires pexpect). The Zig module also contains native unit tests; see `src/tui/science_spellcheck.zig`. Windows/macOS and VM performance are not yet verified.

## Licensing

The vendored Hunspell implementation is used under MPL 1.1; the Polish dictionary is used under Apache 2.0. Original attribution and license materials, including those for the US English dictionary, are included in `src/vendor/hunspell/` and `src/tui/spell_assets/`. Distribution of binary releases must retain applicable notices and satisfy source-availability obligations. Polish dictionary encoding has been converted to UTF-8; entries are preserved.

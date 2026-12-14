# Manual editor tests

- `example.py` is runnable. It contains classes, methods, functions, type annotations, lists, dictionaries, comprehensions, loops, f-strings, Unicode, and module/member completion.
- `diagnostics.py` intentionally contains type, name, attribute, argument, lint and spelling errors. Do not execute it.
- `syntax_error.py` intentionally contains a syntax error. Keeping it separate prevents parse failure from masking the other diagnostics.
- `data.csv` includes a quoted separator and an empty field. In the automatic table view, replace `;` with `,` or `@`, then undo; compare the aligned columns and the saved text.
- `notes.md` is a spelling and text-editing example.

Diagnostic severity is assigned by the actual server (ty, Ruff or Jedi), not by the example. Error, warning and spelling markers should be visible with the default tools; information and hint have the same muted colour in the Science theme and may not be emitted by the installed language servers. No artificial diagnostics are injected into normal editing.

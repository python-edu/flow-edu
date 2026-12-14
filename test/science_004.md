# Science 0.0.4 – text completion

Text completion works without a language server or network access. The default
source order is the current buffer, other open buffers, and then LSP. Matching
local words use a case-sensitive Unicode prefix. Repeated proposals are removed.
The LSP completion request is asynchronous, and local suggestions can be shown
before the server responds. Local entries do not open a documentation panel.

## Settings

The existing Flow configuration format is used until the TOML migration:

```text
completion_sources ["buffer","open_buffers","lsp"]
completion_min_chars 2
completion_trigger "automatic"
```

Remove a source to disable it, or change its position to change priority. Set
`completion_trigger "manual"` to disable automatic completion. Manual completion
can be invoked with Ctrl+Space in Flow; Ctrl+X or Ctrl+Space in Helix/Science.
Manual local completion requires at least one typed character.

In the default dropdown, Tab moves to the next item in modal profiles and
Shift+Tab moves to the previous item. Enter accepts the highlighted entry.
In the non-modal Flow profile Tab accepts the highlighted entry as before.
Escape cancels the menu without inserting text. A separator ends a local word.
The existing insert/replace completion setting applies to the replacement range.

## Safety limits and scope

This version uses a bounded synchronous prefix scan, not a persistent incremental
index. The local scan is limited to 128 KiB per buffer, 512 KiB total, 64 inspected
other buffers and 64 unique local results. Large current documents and multiple
cursors skip local completion; LSP can still be invoked explicitly. Generated or
closed buffers are excluded. Individual words are limited to 256 bytes. The
server result collection is limited to 256 entries and 1 MiB. Server responses
for an inactive editor or obsolete buffer/cursor state are discarded. Unknown
sources are ignored. No source text is transmitted for local completion.

Full language-server management, request timeouts and large-file incremental
indexing remain future work. The default terminal dropdown is the target of
this version; the alternative LSP palette retains its upstream behavior.

## Tests

```bash
python test/science_004_pty.py zig-out/bin/flow
python test/science_003_pty.py zig-out/bin/flow
```

The tests create isolated temporary configurations and documents. The LSP
scenarios use a small local mock server, not a real installation of ty or Jedi.

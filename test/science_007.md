# Science 0.0.7 — Language servers

Python defaults use `ty server` as the primary server, `jedi-language-server`
as a fallback if ty is not on PATH, and `ruff server` as an independent
secondary diagnostics and code-action server. Ruff formatting uses the
existing external formatter. No optional program is required for editing.
Restart the editor after installing additional tools.

## Configuration

For example, `~/.config/flow-science/file_type/python.conf` can override
individual built-in file-type defaults (native Flow syntax):

```text
language_server ["ty","server"]
language_server_fallback ["jedi-language-server"]
diagnostic_server ["ruff","server"]
lsp_completion "automatic"
lsp_code_actions "prefer_diagnostic"
lsp_diagnostics "all"
```

Completion policy: `automatic`, `manual`, `disabled`. Buffer-based completion
is independent. Known limitation: server punctuation triggers are not yet
fully governed by the manual policy. Code action routing: `primary`,
`diagnostic`, `prefer_diagnostic`, `disabled`. Diagnostic display:
`all`, `primary`, `diagnostic`, `disabled`. The display setting does not
change when a server analyzes a file. Empty argument arrays disable the
corresponding server. Servers must implement the standard LSP transport.
Server-specific options and settings continue to use Flow's native
`lsp/<name>.json` and `lsp/<name>.settings.json` files.

`flow --health python` or `:health python` displays the configured tools and
routing policies. Presence on PATH is not proof of successful initialization.

## Tests

```sh
python test/science_007_pty.py zig-out/bin/flow
python test/science_007_real.py zig-out/bin/flow
```

The first suite starts local mock servers; the second requires actual ty,
Ruff and Jedi on PATH. Both require Python and pexpect, and use temporary
projects/configurations. They do not install tools. Current limits: two
concurrent servers plus a fallback; no arbitrary per-feature routing or
multiple instances of the same executable; no generic diagnostic scheduling;
no TOML file-type/server configuration yet. Slow completion responses may
require manually requesting completion again. Windows and macOS have not
been tested.

# Science 0.0.5 — editor configuration and health

No user configuration file is required. Built-in defaults still apply on a fresh installation. The existing Flow-generated `config` file retains interactive settings and compatibility with earlier Science versions. The optional `config.toml` is a separate, manually edited override; interactive saves do not rewrite it or bake its values into the generated `config` file. Precedence: built-in defaults, existing Flow config (and its includes), then TOML overrides. When a TOML key is removed, the lower layer applies again. Restart for startup-only settings (for example `input_mode` and `frame_rate`).

## Commands

| Terminal command | Command palette search | Result |
| --- | --- | --- |
| `flow --health` | `health` | Report disk configuration and optional tools. CLI defaults to Python; palette uses the current file type. |
| `flow --health python` | `health python` | Report Python tools. |
| `flow --health rust` | | Report configured Rust tools. Other supported language names work too. |
| `flow --config-path` | `config` | Print TOML path in the CLI; open/create the override in the palette. |
| `flow --default-config` | `default-config` | Show built-in main editor settings in flat TOML. |
| | `config-reload` | Reload settings from disk using the existing live-reload mechanism. |

Use `:` in Science, Helix and Vim, or `Ctrl+Shift+P` in Flow mode. Health is an on-demand presence check, not a server handshake or an executable self-test. A missing optional server does not display a notification or missing-server status badge. Real errors and explicit requests for missing tools can still report errors. The health report distinguishes the configured server (`ty` by default for Python) from an available alternative (`jedi-language-server`). It does not configure or launch alternatives.

## TOML user overrides

The file normally lives at `~/.config/flow-science/config.toml` on Linux. Use `--config-path` to determine the actual platform-specific location. Only specify settings that should override the lower layers:

```toml
# Select a startup mode and configure completion.
input_mode = "science"
completion_min_chars = 2
completion_sources = ["buffer", "open_buffers", "lsp"]
```

This first implementation supports a deliberately small flat TOML subset: bare keys, `=`, comments, double-quoted JSON-compatible strings, decimal numbers, booleans and single-line arrays. Unknown/duplicate keys, unsupported syntax and invalid typed values cause the whole TOML override to be ignored; lower-layer settings remain active. `null`, tables, dotted keys, multiline values and TOML includes are not supported. The existing language, keybinding, theme and server configuration formats are unchanged. The generated default template is valid TOML and can be loaded by this implementation; absent optional values are omitted because TOML has no `null` value. No extra parser dependency has been added.

## Tests

```sh
zig test src/science_toml.zig -fno-llvm
python test/science_005_pty.py zig-out/bin/flow
```

CLI and terminal tests isolate the configuration and state, check precedence and invalid-file rollback, verify that health does not run optional tools, exercise actual completion using TOML and validate palette commands in Flow, Vim, Helix and Science. The tests use the Linux terminal renderer; Windows, macOS and full TOML conformance are not covered.

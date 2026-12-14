# Science mode regression test

`science` is a built-in keybinding overlay inheriting the Flow Helix profile.
The original Flow, Helix and Vim profiles remain available. No user keymap is
required. The default editor profile remains `flow` (non-modal). Choose
**Switch input mode** from the command palette to cycle profiles; the selection
is persisted in the editor configuration.

## Normal and select mode

| Binding | Science behavior |
| --- | --- |
| `x`, `5x` | Select one or five complete lines including the current line, downward. |
| `X`, `5X` | Select one or five complete lines including the current line, upward. |
| `w`, `4w` | Select to the next / fourth next word start. |
| `b`, `4b` | Select to the previous / fourth previous word start. |
| `W`, `4W`, `B`, `4B` | Same operations with whitespace-delimited WORDs. |
| `g0`, `g9` | Move to the physical beginning / end of a line. |
| `g1`, `Home` | Move to the first non-space/tab character without toggling back. |
| `vg0`, `vg9`, `vg1` | Extend a selection to these line boundaries. |

Word selections are contiguous, not just the final word. Forward motions
include inter-word whitespace up to the next word start; backward motions
start from the active cursor. Short words use Unicode letter/number/mark and
connector-punctuation classes, with runs of other non-whitespace characters
forming separate punctuation words. WORDs include all non-whitespace characters.
Whitespace and line breaks do not consume their own count. When starting within
a word, the remaining portion in the direction of motion is the first unit.
Normal word motions replace the previous selection; select-mode motions extend
from its anchor. Complete-line selections replace previous selections and are
clamped at document boundaries. Repeating `x` from the forward selection
endpoint selects the next line, rather than extending the previous selection.

## Run

With a Linux terminal build and `pexpect` installed, run:

```bash
python test/science_003_pty.py zig-out/bin/flow
```

Tests create isolated temporary files and configurations, compare the actual
saved file after editing and check that motion commands themselves do not
modify files. This is not a complete Vim/Helix compatibility or cross-platform
performance test. Large-line performance and other editor motions still need
coverage; word traversal currently uses the existing buffer grapheme access.

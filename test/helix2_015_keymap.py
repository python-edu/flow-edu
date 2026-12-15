"""Static check of the inherited HX2 press map; does not prove runtime behavior."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def key(row):
    return row[0] if isinstance(row[0], str) else row[0][0]


def maps():
    base, derived = [json.loads((ROOT / 'src/keybind/builtin' / (x + '.json')).read_text()) for x in ('helix', 'helix2')]
    for mode in ('normal', 'select', 'insert'):
        effective = {key(row): (row, 'Helix') for row in base[mode]['press']}
        effective.update({key(row): (row, 'Helix2') for row in derived[mode]['press']})
        yield mode, effective


def audit():
    declarations = set()
    for path in (ROOT / 'src').rglob('*.zig'):
        declarations.update(re.findall(r'\b(?:pub\s+)?const\s+(\w+)_meta\s*(?::|=)', path.read_text(errors='replace')))
    active = disabled = 0
    missing = []
    for mode, effective in maps():
        if mode in ('normal', 'select'):
            for key_name, command in (('g u', 'science_previous_pane'), ('g z', 'science_next_pane'),
                                      ('g n', 'next_tab'), ('g p', 'previous_tab')):
                assert effective[key_name][0][1:] == [command], (mode, key_name)
        for k, (row, _) in effective.items():
            args = row[1:]
            commands = [args[0]] if isinstance(args[0], str) else [x[0] for x in args]
            if commands == ['unbind']:
                disabled += 1
                continue
            active += 1
            for cmd in commands:
                if cmd not in declarations:
                    missing.append((mode, k, cmd))
    assert not missing, missing
    print(f'Static HX2 press map: {active} active, {disabled} explicitly disabled; no absent command metadata: PASS')

if __name__ == '__main__':
    audit()

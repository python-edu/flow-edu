"""Editing acceptance tests for the Helix2 development profile.

Run against a newly compiled candidate, not the original 0.0.8 binary.
Each case uses a private configuration and document.
"""
from concurrent.futures import ThreadPoolExecutor
from science_005_pty import Sandbox


def delete_case(case):
    name, text, setup, keys, expected = case
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\n')
        s.path.write_bytes(text)
        initial = s.start()
        assert b'HX2' in initial, name
        if setup:
            s.send(setup)
        for key in keys:
            s.send(bytes([key]), .35)
        assert s.path.read_bytes() == text, name
        for key in (b'd', b':', b'w', b'\r'):
            s.send(key, .5)
        assert s.path.read_bytes() == expected, (name, s.path.read_bytes(), expected)
        print(name + ': PASS', flush=True)


def cycle_case():
    with Sandbox() as s:
        assert 'Input mode: flow' in s.report()
        s.start()
        for mode in ('helix2', 'helix', 'vim', 'emacs', 'flow'):
            s.send(b'\x1bOS', .8)  # xterm F4
            assert f'input_mode "{mode}"' in s.native.read_text(), mode
        print('F4 cycle: PASS', flush=True)


def migration_case():
    with Sandbox() as s:
        s.native.write_text('input_mode "science"\n')
        assert 'Input mode: helix2' in s.report()
        assert b'HX2' in s.start()
        print('old name migration: PASS', flush=True)


def main():
    cases = [
        ('gl', b'alpha beta gamma\n', b'lllll', b'gl', b'alpha\n'),
        ('gh', b'alpha beta gamma\n', b'llllll', b'gh', b'beta gamma\n'),
        ('gs', b'    alpha beta\n', b'lllllllll', b'gs', b'     beta\n'),
        ('xx', b'alpha\nbeta\ngamma\n', b'', b'xx', b'gamma\n'),
        ('5x', b'1\n2\n3\n4\n5\n6\n', b'', b'5x', b'6\n'),
        ('5X', b'1\n2\n3\n4\n5\n6\n', b'jjjj', b'5X', b'6\n'),
        ('4w', b'alpha beta gamma delta epsilon\n', b'', b'4w', b'epsilon\n'),
        ('f', b'alpha beta gamma\n', b'', b'fb', b'eta gamma\n'),
        ('mi parentheses', b'print(values)\n', b'lllllll', b'mi(', b'print()\n'),
        ('ma parentheses', b'print(values)\n', b'lllllll', b'ma(', b'print\n'),
        ('mi quotes', b'name = "Krakow"\n', b'llllllllll', b'mi"', b'name = ""\n'),
        ('ma quotes', b'name = "Krakow"\n', b'llllllllll', b'ma"', b'name = \n'),
        ('x blank line', b'first\n\nlast\n', b'j', b'x', b'first\nlast\n'),
        ('xx to EOF without final newline', b'first\nlast', b'', b'xx', b''),
    ]
    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(delete_case, cases))
    cycle_case()
    migration_case()


if __name__ == '__main__':
    main()

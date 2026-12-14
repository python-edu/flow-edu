"""Visual regression tests using Flow's actual terminal output.

This small decoder supports the cursor addressing and true-colour SGR used
by the terminal renderer. It is not a general terminal emulator. All fixtures
use ASCII document contents and a fixed terminal size. Run with the candidate
binary as first argument, as for helix2_009_pty.py.
"""
import re
from wcwidth import wcwidth
from science_005_pty import Sandbox

CSI = re.compile(r'\x1b\[([0-?]*)([ -/]*)([@-~])')
CONTROL_STRING = re.compile(r'\x1b(?:\]|_|P|\^|X).*?(?:\x1b\\|\x07)', re.S)


class Frame:
    def __init__(self, rows=40, cols=140):
        self.rows, self.cols = rows, cols
        self.cells = {}
        self.y = self.x = 0
        self.bg = None
        self.visible = False

    def feed(self, output):
        text = CONTROL_STRING.sub('', output.decode('utf-8', 'replace'))
        i = 0
        while i < len(text):
            c = text[i]
            if c == '\x1b':
                m = CSI.match(text, i)
                if m:
                    p, _, code = m.groups()
                    if code in ('H', 'f') and not p.startswith('?'):
                        nums = p.split(';')
                        self.y = int(nums[0] or '1') - 1
                        self.x = int(nums[1] or '1') - 1 if len(nums) > 1 else 0
                    elif code == 'm':
                        nums = [int(n or '0') for n in p.split(';') if not n.startswith('?')]
                        while nums:
                            n = nums.pop(0)
                            if n in (0, 49):
                                self.bg = None
                            elif n in (38, 48, 58) and len(nums) >= 4 and nums[0] == 2:
                                rgb = tuple(nums[1:4])
                                del nums[:4]
                                if n == 48:
                                    self.bg = rgb
                            elif n in (38, 48, 58) and len(nums) >= 2 and nums[0] == 5:
                                del nums[:2]
                    elif code == 'J' and p in ('', '0', '2', '3'):
                        self.cells.clear()
                    elif code == 'K':
                        for x in range(self.x, self.cols):
                            self.cells[self.y, x] = (' ', self.bg)
                    elif p == '?25' and code in ('h', 'l'):
                        self.visible = code == 'h'
                    i = m.end()
                    continue
                i += 2
                continue
            if c == '\r':
                self.x = 0
            elif c == '\n':
                self.y += 1
            elif ord(c) >= 32:
                width = wcwidth(c)
                if width > 0:
                    self.cells[self.y, self.x] = (c, self.bg)
                    for dx in range(1, width):
                        self.cells[self.y, self.x + dx] = (' ', self.bg)
                    self.x += width
            i += 1

    def find(self, text):
        for y in range(self.rows):
            row = ''.join(self.cells.get((y, x), (' ', None))[0] for x in range(self.cols))
            x = row.find(text)
            if x >= 0:
                return y, x
        raise AssertionError(f'not found on screen: {text!r}')

    def background(self, y, x):
        return self.cells[y, x][1]


def word_selection():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\n')
        s.path.write_bytes(b'alpha beta gamma\nsecond line\n')
        frame = Frame()
        frame.feed(s.start())
        y, x = frame.find('alpha beta gamma')
        frame.feed(s.send(b'w', .8))
        selection = frame.background(y, x)
        assert selection == (64, 82, 102), selection
        assert all(frame.background(y, x + dx) == selection for dx in range(6))
        assert frame.background(y, x + 6) != selection, 'next word painted as selected'
        assert frame.visible and (frame.y, frame.x) == (y, x + 5), (frame.y, frame.x, y, x)
        print('w: visible selection and cursor agree with edit range: PASS', flush=True)


def repeated_line_selection():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\n')
        s.path.write_bytes(b'alpha\n  beta\ngamma\n')
        frame = Frame()
        frame.feed(s.start())
        y, x = frame.find('alpha')
        frame.feed(s.send(b'x', .6))
        frame.feed(s.send(b'x', .6))
        selection = (64, 82, 102)
        assert all(frame.background(y, x + dx) == selection for dx in range(5))
        assert all(frame.background(y + 1, x + dx) == selection for dx in range(6))
        assert frame.background(y + 2, x) != selection
        print('xx: both complete lines visually selected: PASS', flush=True)



def quiet_python_editing():
    with Sandbox() as s:
        s.path = s.root/'sample.py'
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\ncompletion_trigger = "manual"\n')
        s.path.write_bytes(b'alpha = 123\nalpha = alpha + 1\n')
        frame = Frame(); frame.feed(s.start())
        frame.feed(s.drain(.7))
        y, x = frame.find('alpha = 123')
        # The second line must not have a bright match background just because
        # the cursor is on the same identifier on the first line.
        assert all(frame.background(y+1, x+dx) == (32,36,43) for dx in range(5))
        frame.feed(s.send(b'w', .7))
        assert all(frame.background(y,x+dx) == (64,82,102) for dx in range(6))
        frame.feed(s.send(b';')); frame.feed(s.send(b'A')); frame.feed(s.send(b'    ', .7))
        # End the test before saving: the modified line must not have a green
        # diff background. Its existing text remains on the current-line bg.
        assert all(frame.background(y,x+dx) == (23,27,32) for dx in range(5))
        print('quiet Python editing: no auto-find or inline diff background: PASS',flush=True)


if __name__ == '__main__':
    word_selection()
    repeated_line_selection()
    quiet_python_editing()

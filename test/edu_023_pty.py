"""Flow Edu 0.0.23: modal help, split headers, explicit quit and Flow Tab."""
import pexpect
import time
import traceback
from helix2_015_pty import Sandbox, Frame, screen, CONFIG, keys
from science_005_pty import BINARY
from science_004_pty import Editor

F6 = b'\x1b[17~'


def help_dialog():
    for profile in ('flow', 'helix2', 'helix', 'vim', 'emacs'):
        with Sandbox() as s:
            s.toml.write_text(f'input_mode = "{profile}"\nspellcheck_enable = false\n')
            f = Frame(); f.feed(s.start())
            before = screen(f).splitlines()
            for close in (b'\x1b', F6):
                f.feed(s.send(F6, .7))
                assert 'Quick help' in screen(f) and 'Close (Esc / F6)' in screen(f), screen(f)
                f.feed(s.send(close, .7))
                after = screen(f).splitlines()
                assert 'Quick help' not in screen(f), screen(f)
                assert 'calculate' in '\n'.join(after), (profile, after)
                assert 'sample.txt' in after[-1], after[-1]
                assert before[0] == after[0], (profile, before, after)
            assert s.path.read_text() == 'calculate\n\n'
    print('F6 modal, Escape and F6 dismissal across profiles: PASS', flush=True)


def split_headers():
    for flag in ('--vsplit', '--hsplit'):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
            for path in paths:
                path.write_text('Some text\n')
            s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                   cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
            f = Frame(); f.feed(s.drain(2.5))
            # Exclude bottom status (which legitimately includes the active filename).
            body = '\n'.join(screen(f).splitlines()[:-1])
            for path in paths:
                assert body.count(path.name) == 1, (flag, path.name, body)
    print('One filename per split in the tab bar: PASS', flush=True)


def enter_quit(s, command):
    # Do not drain the final Enter: the old helper could consume EOF before
    # expect() saw it. Keep the actual output for a useful failure report.
    f = Frame()
    keys(s, [b':', command], f)
    s.proc.send(b'\r')
    wait_for_terminal_exit(s.proc, f, command)


def wait_for_terminal_exit(proc, frame, command):
    # pexpect provides a PTY, not a terminal emulator. During shutdown Flow
    # requests Device Status Report (CSI 5 n); a real terminal replies CSI 0 n.
    # Reply to actual queries, but still require EOF and a successful exit.
    deadline = time.monotonic() + 12
    try:
        while True:
            match = proc.expect_exact([b'\x1b[5n', pexpect.EOF],
                                      timeout=max(0, deadline - time.monotonic()))
            frame.feed(proc.before)
            if match == 1:
                break
            if time.monotonic() >= deadline:
                raise pexpect.TIMEOUT('terminal exit deadline')
            proc.send(b'\x1b[0n')
    except pexpect.TIMEOUT as error:
        frame.feed(proc.before)
        raise AssertionError((command, screen(frame), proc.before[-1000:])) from error
    deadline = time.monotonic() + 3
    while proc.isalive() and time.monotonic() < deadline:
        time.sleep(.05)
    assert not proc.isalive(), command
    assert proc.exitstatus == 0, (command, proc.exitstatus, proc.signalstatus)


def quit_commands():
    for command in (b'q', b'qa', b'wq', b'wqa', b'q!', b'qa!'):
        with Sandbox() as s:
            print(f'Testing explicit :{command.decode()}', flush=True)
            s.toml.write_text(CONFIG)
            s.start()
            if command.startswith(b'w') or command.endswith(b'!'):
                keys(s, [b'i', b'X', b'\x1b'])
            enter_quit(s, command)
            expected = 'Xcalculate\n\n' if command.startswith(b'w') else 'calculate\n\n'
            assert s.path.read_text() == expected, (command, s.path.read_text())
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        f = Frame(); f.feed(s.start())
        keys(s, [b'i', b'X', b'\x1b', b':', b'q', b'\r'], f)
        assert s.proc.isalive() and 'unsaved changes' in screen(f), screen(f)
        f.feed(s.send(b'\x1b', .5))
        enter_quit(s, b'q!')
        assert s.path.read_text() == 'calculate\n\n'
    print('Explicit quit, save, and unsaved-change protection: PASS', flush=True)


def split_quit():
    for flag in ('--vsplit', '--hsplit'):
        for scenario in ('clean', 'save', 'force', 'confirm-save', 'confirm-discard'):
            with Sandbox() as s:
                s.toml.write_text(CONFIG)
                paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
                paths[0].write_text('LeftMarker\n')
                paths[1].write_text('RightMarker\n')
                s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                       cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
                f = Frame(); f.feed(s.drain(2.5))
                assert 'LeftMarker' in screen(f) and 'RightMarker' in screen(f), screen(f)
                if scenario != 'clean':
                    keys(s, [b'i', b'X', b'\x1b'], f)
                command = b'wq' if scenario == 'save' else b'q!' if scenario == 'force' else b'q'
                keys(s, [b':', command, b'\r'], f)
                f.feed(s.drain(1.2))
                if scenario.startswith('confirm-'):
                    body = screen(f)
                    assert 'Unsaved changes:' in body and 'pane-one.txt' in body, body
                    assert 'Save and close' in body and 'Close without saving' in body, body
                    assert paths[0].read_text() == 'LeftMarker\n'
                    # Cancel must preserve both views and the unsaved edit.
                    keys(s, [b'\x1b'], f)
                    body = screen(f)
                    assert 'XLeftMarker' in body and 'RightMarker' in body, body
                    assert 'pane-one.txt' in body.splitlines()[0], body
                    keys(s, [b':', b'q', b'\r'], f)
                    assert 'Unsaved changes:' in screen(f), screen(f)
                    # Cancel is selected initially. Move to discard or save.
                    keys(s, [b'\x1b[A'] * (2 if scenario == 'confirm-save' else 1) + [b'\r'], f)
                    f.feed(s.drain(1.2))
                assert s.proc.isalive(), (flag, scenario)
                body = screen(f)
                assert 'RightMarker' in body and 'LeftMarker' not in body, (flag, scenario, body)
                # Closing a view alone is insufficient: the file must also
                # disappear from the visible buffer tabs.
                tabs = body.splitlines()[0]
                assert 'pane-one.txt' not in tabs and 'pane-two.txt' in tabs, (flag, scenario, tabs)
                expected = 'XLeftMarker\n' if scenario in ('save', 'confirm-save') else 'LeftMarker\n'
                assert paths[0].read_text() == expected, (scenario, paths[0].read_text())
                assert paths[1].read_text() == 'RightMarker\n'
                # No hidden dirty buffer should trigger a global warning now.
                enter_quit(s, b'q')
        for command in (b'qa', b'wqa', b'qa!'):
            with Sandbox() as s:
                s.toml.write_text(CONFIG)
                paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
                for path in paths:
                    path.write_text('Some text\n')
                s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                       cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
                s.drain(2.5)
                if command == b'wqa':
                    keys(s, [b'i', b'X', b'\x1b', b'g', b'z', b'i', b'Y', b'\x1b'])
                enter_quit(s, command)
                if command == b'wqa':
                    assert paths[0].read_text() == 'XSome text\n'
                    assert paths[1].read_text() == 'YSome text\n'
    print('HX2 close current split vs quit all: PASS', flush=True)


def flow_tab_no_match():
    # The character after the cursor must not be a word character: inserting
    # f before X creates fX, a valid candidate for the explicit prefix f.
    # Punctuation leaves f as a complete word, which local completion excludes.
    with Editor(b'abc_word\nprint("!")\n', mode='flow', suffix='.py') as e:
        for _ in range(7):
            e.send(b'\x1b[C')
        e.type('f')
        e.send(b'\t'); e.type('Z')
        actual = e.save()
        lines = actual.splitlines()
        assert lines[0] == b'abc_word', actual
        assert lines[1].startswith(b'print("f') and lines[1].endswith(b'Z!")'), actual
        assert lines[1][8:-4] in (b' ', b'  ', b'   ', b'    ', b'\t'), actual
    print('Flow Tab without matches inserts indentation at cursor: PASS', flush=True)


def flow_tab_automatic():
    text = b'calculate calculate_mean calculation\n\n'
    with Editor(text, mode='flow') as e:
        assert b'completion' in e.type('ca')
        e.send(b'\t'); e.send(b'\r')
        e.expect(b'calculate calculate_mean calculation\ncalculate_mean\n')
    print('Flow automatic completion, Tab cycling and Enter: PASS', flush=True)


def flow_tab_manual():
    text = b'calculate calculate_mean calculation\n\n'
    with Editor(text, mode='flow', config='completion_trigger "manual"\n') as e:
        e.type('c')
        assert b'completion' in e.send(b'\t', .7)
        e.send(b'\t'); e.send(b'\x1b[Z'); e.send(b'\r')
        e.expect(b'calculate calculate_mean calculation\ncalculate\n')
    print('Flow explicit completion, Tab and Shift+Tab cycling: PASS', flush=True)


def flow_tab_cancel():
    text = b'calculate calculate_mean calculation\n\n'
    with Editor(text, mode='flow', config='completion_trigger "manual"\n') as e:
        e.type('c')
        assert b'completion' in e.send(b'\t', .7)
        e.send(b'\t'); e.send(b'\x1b')
        e.expect(b'calculate calculate_mean calculation\nc\n')
    print('Flow completion cancellation: PASS', flush=True)


def flow_tab_other_buffer():
    with Editor(b'other\n\n', mode='flow', other=b'calculate\n',
                config='completion_trigger "manual"\n') as e:
        e.type('c')
        assert b'completion' in e.send(b'\t', .7)
        e.send(b'\r')
        e.expect(b'other\ncalculate\n')
    print('Flow explicit completion from another buffer: PASS', flush=True)


if __name__ == '__main__':
    failed = []
    for test in (help_dialog, split_headers, quit_commands, split_quit,
                 flow_tab_no_match, flow_tab_automatic, flow_tab_manual,
                 flow_tab_cancel, flow_tab_other_buffer):
        try:
            test()
        except Exception:
            failed.append(test.__name__)
            traceback.print_exc()
    if failed:
        raise SystemExit('Failed focused editor tests: ' + ', '.join(failed))

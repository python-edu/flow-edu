#!/usr/bin/env python3
"""Build a Flow Edu evaluation artifact on a native GitHub runner.

Uses the pinned Zig distribution and package hashes. No publication or tag push.
Run from the root of the checked-out project. Python 3.13+.
"""
import argparse
import hashlib
import os
import platform
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zipfile
from pathlib import Path

VERSION = '0.17.0'
# SHA-256 from https://ziglang.org/download/index.json (0.17.0).
TARGETS = {
    'x86_64-linux-musl': ('x86_64-linux', '1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026'),
    'x86_64-windows': ('x86_64-windows', 'b5663f69581dcf391293fbf16c06cb80d81d806545ce618b4d0bab7f0eb8c428'),
    'aarch64-macos': ('aarch64-macos', 'b607e9b9234790a008116ae5bdb71c6243b84b9fb42a53a9e70fde41c06c536a'),
    'x86_64-macos': ('x86_64-macos', '4f9a1c5269aa17ebda5e6d3c2b89d6cbf36f7d2b22a0306e9ab98f25f95529c6'),
}
DOCS = ('LICENSE', 'README.md', 'BUILD.md', 'CHANGELOG.md', 'HELIX2-KEYMAP.md', 'HELIX2.md', 'PROJECT_STATUS.md', 'REQUIREMENTS.md', 'TESTING.md', 'GITHUB-ACTIONS.md', 'THIRD-PARTY-NOTICES.md')


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def run(*args, **kwargs):
    print('+', ' '.join(map(str, args)), flush=True)
    try:
        return subprocess.run(list(map(str, args)), check=True, **kwargs)
    except subprocess.CalledProcessError as e:
        if e.stdout:
            print(e.stdout, flush=True)
        if e.stderr:
            print(e.stderr, file=sys.stderr, flush=True)
        raise


def compiler(target, temp, local_archive=None):
    name, expected = TARGETS[target]
    stem = f'zig-{name}-{VERSION}'
    filename = stem + ('.zip' if name.endswith('-windows') else '.tar.xz')
    archive = local_archive or temp / filename
    if local_archive is None and not archive.is_file():
        url = f'https://ziglang.org/download/{VERSION}/{filename}'
        print('Downloading', url, flush=True)
        partial = archive.with_suffix(archive.suffix + '.part')
        with urllib.request.urlopen(url, timeout=180) as response, partial.open('wb') as out:
            shutil.copyfileobj(response, out)
        partial.replace(archive)
    if digest(archive) != expected:
        raise RuntimeError(f'Compiler archive checksum mismatch: {archive}')
    zig = temp / stem / ('zig.exe' if name.endswith('-windows') else 'zig')
    if not zig.is_file():
        if filename.endswith('.zip'):
            with zipfile.ZipFile(archive) as z:
                # Trusted only after checking the pinned digest above.
                z.extractall(temp)
        else:
            with tarfile.open(archive) as t:
                t.extractall(temp, filter='data')
    assert run(zig, 'version', capture_output=True, text=True).stdout.strip() == VERSION
    return zig


def native_target(target):
    machine = platform.machine().lower()
    arch = {'amd64': 'x86_64', 'x86_64': 'x86_64', 'arm64': 'aarch64', 'aarch64': 'aarch64'}.get(machine)
    system = {'Linux': 'linux', 'Windows': 'windows', 'Darwin': 'macos'}.get(platform.system())
    expected = f'{arch}-{system}'
    if TARGETS[target][0] != expected:
        raise RuntimeError(f'Target {target} does not match native runner {expected}')


def copy_licenses(root, stage, zig):
    """Retain available notices from resolved packages, including lazy OS deps.

    This is notice collection, not a completed redistribution-license audit.
    """
    def collect(source, dest):
        for folder, dirs, names in os.walk(source, followlinks=False):
            dirs[:] = [n for n in dirs if n not in {'.git', '.zig-cache', 'zig-out', 'zig-pkg'}]
            for name in names:
                if not name.upper().startswith(('LICENSE', 'LICENCE', 'COPYING', 'NOTICE', 'COPYRIGHT')):
                    continue
                path = Path(folder) / name
                if not path.is_file() or path.is_symlink():
                    continue
                dst = dest / path.relative_to(source)
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, dst)
    collect(root / 'src', stage / 'licenses' / 'source')
    packages = root / 'zig-pkg'
    if not packages.is_dir():
        raise RuntimeError('Resolved Zig package directory missing; cannot collect notices')
    for path in sorted(packages.iterdir()):
        if path.is_dir():
            collect(path.resolve(), stage / 'licenses' / 'dependencies' / path.name)
    license_path = zig.parent / 'LICENSE'
    if license_path.is_file():
        dst = stage / 'licenses' / 'zig' / 'LICENSE'
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(license_path, dst)


def smoke(binary, work):
    version = run(binary, '--version', cwd=work, capture_output=True, text=True).stdout
    print(version, flush=True)
    if not version.startswith('Flow Edu ') or re.search(r'^version: .*dirty', version, re.MULTILINE):
        raise RuntimeError('Unexpected version metadata')
    run(binary, '--health', 'python', cwd=work)
    run(binary, '--config-path', cwd=work)
    return version


def package(root, binary, zig, target, out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='flow-edu-package-') as tmp:
        stage = Path(tmp) / 'flow-edu'; stage.mkdir()
        exe = stage / ("flow.exe" if target.endswith("windows") else "flow")
        shutil.copy2(binary, exe)
        if not target.endswith('windows'):
            exe.chmod(0o755)
        for name in DOCS:
            path = root / name
            if path.is_file():
                shutil.copy2(path, stage / name)
        shutil.copytree(root / 'examples', stage / 'examples', ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
        copy_licenses(root, stage, zig)
        # Archive only committed source (not compiler/cache/personal settings).
        run('git', 'archive', '--format=tar.gz', '--prefix=flow-edu-source/', '-o', stage / 'source.tar.gz', 'HEAD', cwd=root)
        version = smoke(exe, stage)
        (stage / 'BUILD-INFO.txt').write_text(version + '\nEvaluation artifact. Native compile and CLI smoke tests do not establish interactive or public-release acceptance.\n', encoding='utf-8')
        (stage / 'SHA256SUMS').write_text(''.join(f'{digest(p)}  {p.relative_to(stage).as_posix()}\n' for p in sorted(stage.rglob('*')) if p.is_file()), encoding='utf-8')
        label = TARGETS[target][0].split('-')
        suffix = 'zip' if label[1] == 'windows' else 'tar.gz'
        result = out / f'flow-edu-{label[1]}-{label[0]}.{suffix}'
        if suffix == 'zip':
            with zipfile.ZipFile(result, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
                for path in sorted(stage.rglob('*')):
                    if path.is_file():
                        z.write(path, path.relative_to(stage.parent).as_posix())
        else:
            with tarfile.open(result, 'w:gz', compresslevel=6) as t:
                t.add(stage, arcname='flow-edu')
        print('Artifact:', result, 'SHA256:', digest(result), flush=True)
        return result


def verify_linux(root, binary, zig, test_scope="full"):
    run(sys.executable, 'test/helix2_015_keymap.py', cwd=root)
    for unit in ('src/tui/python_indent.zig', 'src/tui/textobject_pair.zig',
                 'src/tui/science_command_placement.zig', 'src/tui/science_dropdown_placement.zig',
                 'src/tui/science_csv.zig', 'src/science_toml.zig',
                 'src/tui/science_file_match.zig', 'src/tui/science_file_scan.zig',
                 'src/tui/science_content_results.zig', 'src/tui/science_keyhint.zig'):
        run(zig, 'test', unit, '-fno-llvm', cwd=root)
    full_suites = ('helix2_009_pty', 'helix2_009_render', 'helix2_009_completion',
                 'helix2_010_pty', 'helix2_011_pty', 'helix2_012_pty', 'helix2_013_pty', 'helix2_014_pty', 'helix2_015_pty', 'helix2_016_pty', 'helix2_017_pty', 'helix2_018_pty', 'science_019_profiles_pty', 'science_020_picker_pty')
    suites = full_suites if test_scope == 'full' else ('helix2_016_pty', 'science_020_picker_pty')
    for test in suites:
        result = run(sys.executable, 'scripts/ci_test_pty.py', f'test/{test}.py', binary, cwd=root,
                     capture_output=True, text=True)
        print(result.stdout, result.stderr, flush=True)
        if 'SKIP' in result.stdout:
            raise RuntimeError(f'Test skipped: {test}')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--target', required=True, choices=TARGETS)
    p.add_argument('--output', type=Path, default=Path('artifacts'))
    p.add_argument('--zig-archive', type=Path, help='optional pinned compiler archive for offline use')
    p.add_argument('--phase', choices=('all', 'build', 'package', 'test'), default='all')
    p.add_argument('--jobs', type=int, default=1)
    p.add_argument('--test-scope', choices=('full', 'picker'), default='full')
    args = p.parse_args()
    if args.jobs < 1:
        p.error('--jobs must be positive')
    root = Path.cwd(); out = args.output.resolve()
    native_target(args.target)
    if run('git', 'status', '--porcelain', '--untracked-files=no', capture_output=True, text=True).stdout.strip():
        raise RuntimeError('Refusing to build with modified tracked source')
    # Stable compiler path and cache paths across CI phases and runs.
    compiler_dir = root / '.cache' / 'ci-zig'
    compiler_dir.mkdir(parents=True, exist_ok=True)
    zig = compiler(args.target, compiler_dir, args.zig_archive)
    binary = root / 'zig-out' / 'bin' / ('flow.exe' if args.target.endswith('windows') else 'flow')
    if args.phase in ('all', 'build'):
        flags = ['-Dtarget=' + args.target, '-Dcpu=baseline', '-Doptimize=small', '-Dstrip=true', '-Drenderer=terminal', f'-j{args.jobs}']
        if args.target.endswith('linux-musl'):
            flags.append('-Duse-llvm=false')
        run(zig, 'build', *flags, cwd=root)
        if args.target.endswith('linux-musl'):
            run('strip', '--strip-all', binary)
    if not binary.is_file():
        raise RuntimeError(f'Expected executable missing: {binary}')
    if args.phase in ('all', 'package'):
        package(root, binary, zig, args.target, out)
    if args.phase in ('all', 'test'):
        if args.target.endswith('linux-musl'):
            verify_linux(root, binary, zig, args.test_scope)
        else:
            smoke(binary, root)


if __name__ == '__main__':
    main()

#!/usr/bin/env python3
"""Repackage four CI artifacts into local evaluation installers."""
import argparse
import hashlib
import io
from pathlib import Path
import re
import tarfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PLATFORMS = ('linux-x86_64', 'windows-x86_64', 'macos-x86_64', 'macos-aarch64')


def read_archive(path):
    if path.suffix == '.zip':
        with zipfile.ZipFile(path) as archive:
            return {i.filename: archive.read(i) for i in archive.infolist() if not i.is_dir()}
    with tarfile.open(path, 'r:gz') as archive:
        return {i.name: archive.extractfile(i).read() for i in archive if i.isfile()}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def package(input_dir, output_dir):
    plans = []
    for platform in PLATFORMS:
        windows = platform.startswith('windows')
        extension = '.zip' if windows else '.tar.gz'
        name = f'flow-edu-{platform}{extension}'
        candidates = [p for p in (input_dir / name, input_dir / name / name) if p.is_file()]
        if len(candidates) != 1:
            raise ValueError(f'Expected exactly one input archive: {name}')
        files = read_archive(candidates[0])
        prefix = 'flow-edu/'
        binary = 'flow.exe' if windows else 'flow'
        data = files[prefix + binary]
        info = files[prefix + 'BUILD-INFO.txt'].decode().replace("\r\n", "\n")
        version = re.search(r'^Flow Edu (\d+\.\d+\.\d+)\b', info, re.M).group(1)
        commit = re.search(r'^version: ([0-9a-f]+)$', info, re.M).group(1)
        checksums = dict((line.split(maxsplit=1)[1].strip(), line.split()[0]) for line in files[prefix + 'SHA256SUMS'].decode().splitlines() if line.strip())
        if checksums.get(binary) != digest(data):
            raise ValueError(f'Binary checksum mismatch: {name}')
        notices = [prefix + 'LICENSE', prefix + 'THIRD-PARTY-NOTICES.md']
        notices += sorted(k for k in files if k.startswith(prefix + 'licenses/'))
        if len(notices) <= 2:
            raise ValueError(f'Missing dependency notices: {name}')
        installer = 'INSTALL.ps1' if windows else 'INSTALL.sh'
        template = (ROOT / 'installers' / installer).read_text()
        if template.count('@SHA256@') != 1:
            raise ValueError('Invalid installer template')
        script = template.replace('@SHA256@', digest(data))
        script += '\n# BEGIN FLOW EDU NOTICES\n# Local evaluation only; public redistribution requires license review.\n'
        for key in notices:
            script += '\n# ' + key + '\n'
            script += ''.join('# ' + line + '\n' for line in files[key].decode('utf-8', errors='strict').splitlines())
        script = script.encode('utf-8-sig' if windows else 'utf-8')
        uninstaller = 'UNINSTALL.ps1' if windows else 'UNINSTALL.sh'
        uninstall_data = (ROOT / 'installers' / uninstaller).read_text().encode('utf-8-sig' if windows else 'utf-8')
        plans.append((version, commit, platform, extension, binary, data, installer, script, uninstaller, uninstall_data))
    if len({(p[0], p[1]) for p in plans}) != 1:
        raise ValueError('Input artifacts must have identical version and commit')
    output_dir.mkdir(parents=True, exist_ok=True)
    for version, commit, platform, extension, binary, data, installer, script, uninstaller, uninstall_data in plans:
        path = output_dir / f'flow-edu-{version}-{platform}-local{extension}'
        if path.exists():
            raise FileExistsError(path)
        if extension == '.zip':
            with zipfile.ZipFile(path, 'x', compression=zipfile.ZIP_DEFLATED, compresslevel=1) as archive:
                archive.writestr(binary, data)
                archive.writestr(installer, script)
                archive.writestr(uninstaller, uninstall_data)
        else:
            with tarfile.open(path, 'x:gz', compresslevel=1) as archive:
                for name, content in ((binary, data), (installer, script), (uninstaller, uninstall_data)):
                    member = tarfile.TarInfo(name)
                    member.size = len(content)
                    member.mode = 0o755
                    archive.addfile(member, io.BytesIO(content))
        if read_archive(path) != {binary: data, installer: script, uninstaller: uninstall_data}:
            raise ValueError(f'Output verification failed: {path}')
        print(f'{path.name}: {version} {commit} ({digest(data)})')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('input_dir', type=Path)
    parser.add_argument('output_dir', type=Path)
    args = parser.parse_args()
    package(args.input_dir, args.output_dir)

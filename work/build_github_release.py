"""Validate the source version and build a release without publishing anything."""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys
import zipfile



COMPANION_FILES = {
    'ForeverSuite_GearData/ForeverSuite_GearData.toc',
    'ForeverSuite_GearData/Catalog.lua',
    'ForeverSuite_GearData/DATA_SOURCES.md',
    'ForeverSuite_ProfessionData/ForeverSuite_ProfessionData.toc',
    'ForeverSuite_ProfessionData/Catalog.lua',
    'ForeverSuite_ProfessionData/Gathering.lua',
    'ForeverSuite_ProfessionData/DATA_SOURCES.md',
}

INTERNAL_FILES = {
    'ForeverSuite/IN_GAME_TEST.md',
    'ForeverSuite/ROADMAP.md',
    'ForeverSuite/GITHUB_UPDATES.md',
}



def metadata(root):
    toc = (root / 'ForeverSuite.toc').read_text(encoding='utf-8-sig')
    matches = re.findall(r'^## Version:\s*(\S+)\s*$', toc, re.M)
    if len(matches) != 1 or not re.fullmatch(r'\d+\.\d+\.\d+', matches[0]):
        raise ValueError('ForeverSuite.toc needs one numeric version, for example 0.8.10.')
    version = matches[0]
    changelog = (root / 'CHANGELOG.md').read_text(encoding='utf-8-sig')
    first = re.search(r'^# (\S+) - (\d{4}-\d{2}-\d{2})\s*$', changelog, re.M)
    if not first or first.group(1) != version:
        raise ValueError('The first CHANGELOG.md heading must describe this version.')
    body = changelog[first.end():].split('\n# ', 1)[0].strip()
    if not body:
        raise ValueError('Add patch notes below the current CHANGELOG.md heading.')
    sources = [s.strip() for s in toc.splitlines() if s.strip() and not s.startswith('#')]
    for name in sources:
        path = PurePosixPath(name.replace('\\', '/'))
        if path.is_absolute() or '..' in path.parts or ':' in name:
            raise ValueError('Invalid TOC path: ' + name)
        if not (root / path).is_file():
            raise ValueError('Missing source file: ' + name)
    iface_match = re.search(r'^## Interface:\s*(\S+)\s*$', toc, re.M)
    main_iface = iface_match.group(1) if iface_match else None
    for companion_toc in ('ForeverSuite_GearData/ForeverSuite_GearData.toc', 'ForeverSuite_ProfessionData/ForeverSuite_ProfessionData.toc'):
        comp_path = root / companion_toc
        if comp_path.is_file():
            ctext = comp_path.read_text(encoding='utf-8-sig')
            cver = re.findall(r'^## Version:\s*(\S+)\s*$', ctext, re.M)
            if len(cver) != 1 or cver[0] != version:
                raise ValueError(f'{companion_toc} ## Version must match ForeverSuite.toc ({version}).')
            if main_iface:
                ciface = re.findall(r'^## Interface:\s*(\S+)\s*$', ctext, re.M)
                if len(ciface) != 1 or ciface[0] != main_iface:
                    raise ValueError(f'{companion_toc} ## Interface must match ForeverSuite.toc ({main_iface}).')
    notes_path = root / 'UI/UpdateNotes.lua'
    if notes_path.is_file():
        ntext = notes_path.read_text(encoding='utf-8-sig')
        nmatch = re.search(r'version\s*=\s*"([^"]+)"', ntext)
        if not nmatch or nmatch.group(1) != version:
            raise ValueError(f'UI/UpdateNotes.lua top version must match ForeverSuite.toc ({version}).')
    return version, body


def build(root):
    version, body = metadata(root)
    subprocess.run([sys.executable, str(root / 'work/package_release.py')], cwd=root, check=True)
    archive = root / 'dist' / f'ForeverSuite-{version}-forever.zip'
    checksum = archive.with_suffix('.sha256')
    with zipfile.ZipFile(archive) as z:
        if z.testzip() is not None:
            raise ValueError('The built ZIP failed its CRC check.')
        names = set(z.namelist())
        if not (COMPANION_FILES | {'ForeverSuite/ForeverSuite.toc'}) <= names:
            raise ValueError('The ZIP must include ForeverSuite and both on-demand catalogs.')
        for name in names:
            if name in COMPANION_FILES:
                continue
            parts = PurePosixPath(name).parts
            if name in INTERNAL_FILES:
                raise ValueError('Internal file included in release: ' + name)
            if parts[0] != 'ForeverSuite' or '..' in parts or any(p in {'work', '.git', '.github', 'dist', 'docs', '.previews'} for p in parts):
                raise ValueError('Unexpected release file: ' + name)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    if checksum.read_text(encoding='utf-8').split()[0] != digest:
        raise ValueError('Release checksum mismatch.')
    notes = archive.parent / f'ForeverSuite-{version}-release-notes.md'
    notes.write_text(f'## ForeverSuite {version}\n\n{body}\n\nDownload: `{archive.name}`.\n', encoding='utf-8')
    info = dict(version=version, tag='v'+version, zip=archive.relative_to(root).as_posix(),
                checksum=checksum.relative_to(root).as_posix(), notes=notes.relative_to(root).as_posix())
    (archive.parent / 'release-info.json').write_text(json.dumps(info, indent=2)+'\n', encoding='utf-8')
    if os.environ.get('GITHUB_OUTPUT'):
        with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
            for key, value in info.items():
                output.write(f'{key}={value}\n')
    print('Validated release:', version, '(not published)')
    return info


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Only validate source metadata.')
    args = parser.parse_args()
    source = Path(__file__).resolve().parent.parent
    if args.check:
        print('Validated source version:', metadata(source)[0])
        notes = (source / 'Modules/TalentAdvisor/DATA_SOURCES.md').read_text(encoding='utf-8')
        match = re.search(r'Checked on \*\*(\d{4}-\d{2}-\d{2})\*\*', notes)
        if match:
            import datetime
            age = (datetime.date.today() - datetime.date.fromisoformat(match.group(1))).days
            if age > 60:
                print(f'WARNING: talent data was last checked {age} days ago. Run work/update_data.py.')
    else:
        build(source)

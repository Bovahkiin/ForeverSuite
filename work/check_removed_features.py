"""Lists references to features that were removed, so leftovers are found in one place.

RULE: when a feature is removed, add a pattern for it to REMOVED in the same change.
CI runs this file with --strict, so a leftover reference fails the build.

Run from the repository root:  python3 work/check_removed_features.py
It reports every match with file and line. It exits 0 by default, so it can be read
before it is made a hard CI gate. Use --strict to exit 1 when anything is found.
"""
import re, sys
from pathlib import Path

REMOVED = {
    'Map coordinates frame': r'coordinateFrame',
    'Map coordinates setting': r'map\.coordinates|key="coordinates"',
    'Map coordinates layout key': r'["\']Coordinates["\']',
    'Nameplate aura group': r'"Auras"|Aura icons',
    'Retired bank window': r'[Bb]ank[A-Za-z]*:CreateWindow|[Bb]ank[A-Za-z]*\.CreateWindow|SelectStoragePane|bankapi',
}
SKIP_DIRS = {'.git', 'work/talent-research', 'work/python-packages', 'dist', 'Assets'}

def scan():
    hits = []
    for path in list(Path('.').rglob('*.lua')) + list(Path('work').rglob('*.py')):
        posix = path.as_posix()
        if any(posix == d or posix.startswith(d + '/') for d in SKIP_DIRS) or path.name == 'check_removed_features.py':
            continue
        for number, line in enumerate(path.read_text(encoding='utf-8', errors='ignore').splitlines(), 1):
            for name, pattern in REMOVED.items():
                if re.search(pattern, line):
                    hits.append((name, f'{path}:{number}', line.strip()[:110]))
    return hits

if __name__ == '__main__':
    hits = scan()
    for name, where, text in hits:
        print(f'{name:28} {where:42} {text}')
    print(f'{len(hits)} reference(s) to removed features')
    sys.exit(1 if hits and '--strict' in sys.argv else 0)

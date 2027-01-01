"""Prepare a separate ForeverSuite.lua from offline copies. Never execute Lua."""
import argparse
from hashlib import sha256
import json
import math
from pathlib import Path
import re

GROUPS = {"account": ("DB", "Stock", "Hub"), "character": ("GuideDB",)}
LIMIT = {"DB": 4, "Hub": 2, "Stock": 0, "GuideDB": 0}
TOKEN = re.compile(
    r'(?P<skip>\s+|--(?!\[)[^\r\n]*)|(?P<string>"(?:[^"\\\r\n]|\\[^\r\n])*")'
    r'|(?P<number>-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|(?P<word>[A-Za-z_]\w*)'
    r'|(?P<symbol>[\[\]{}=,;])', re.ASCII)
LUA_ESCAPE = re.compile(rb"\\([0-9]{1,3}|.)")
LUA_CONTROLS = dict(zip(b"abfnrtv", b"\a\b\f\n\r\t\v"))


def unescape(match):
    """Lua 5.1 strings are bytes. Decimal escapes consume up to three digits."""
    code = match[1]
    if code.isdigit():
        value = int(code)
        if value > 255:
            raise ValueError("Invalid Lua byte escape")
        return bytes([value])
    return bytes([LUA_CONTROLS.get(code[0], code[0])])


class Reader:
    """Recognize only WoW's literal table format, keeping the original value text."""
    def __init__(self, raw):
        if len(raw) > 64 * 1024 * 1024:
            raise ValueError("Input exceeds 64 MiB")
        self.text = raw.decode("utf-8-sig")
        self.offset = 0
        self.next()

    def next(self):
        while self.offset < len(self.text):
            m = TOKEN.match(self.text, self.offset)
            if not m:
                raise ValueError(f"Unsupported syntax at position {self.offset}")
            self.offset = m.end()
            if m.lastgroup != "skip":
                self.kind, self.value, self.start = m.lastgroup, m.group(), m.start()
                return
        self.kind, self.value, self.start = "end", "", self.offset

    def eat(self, token):
        if self.value != token:
            raise ValueError(f"Expected {token} at position {self.start}")
        self.next()

    def scalar(self):
        # Compare table keys as Lua would, without interpreting the saved file.
        # Type tags distinguish true, 1 and "1". Retain the source text for output.
        if self.kind == "number":
            number = float(self.value)
            if not math.isfinite(number):
                raise ValueError("Non-finite Lua number")
            return "number", number
        if self.kind == "string":
            return "string", LUA_ESCAPE.sub(unescape, self.value[1:-1].encode("utf-8"))
        return self.kind, self.value

    def table(self, limit, depth=0):
        if depth > 96:
            raise ValueError("Input nested too deeply")
        self.eat("{")
        keys = set()
        index = 0
        while self.value != "}":
            if self.value == "[":
                self.next()
                if self.kind not in ("string", "number") and self.value not in ("true", "false"):
                    raise ValueError("Unsupported key")
                key = self.scalar()
                if self.kind == "string" and "\\" in self.value and depth == 0:
                    raise ValueError("Escaped top-level keys require manual review")
                self.next()
                self.eat("]")
                self.eat("=")
            else:
                index += 1
                key = "number", index
            if key in keys:
                raise ValueError("Duplicate table key")
            keys.add(key)
            if key == ("string", b"schemaVersion") and (depth == 0 or limit == 4):
                if not self.value.isdigit() or int(self.value) > limit:
                    raise ValueError("Unsupported or newer data schema")
            if self.value == "{":
                self.table(limit, depth+1)
            elif self.kind in ("number", "string") or self.value in ("true", "false", "nil"):
                self.scalar()  # Reject invalid values even when they are not keys.
                self.next()
            else:
                raise ValueError("Expected a literal value")
            if self.value in (",", ";"):
                self.next()
            elif self.value != "}":
                raise ValueError("Expected a field separator")
        end = self.offset
        self.next()
        return end, bool(keys)


def parse(raw, scope, prefix):
    reader = Reader(raw)
    values, seen = {}, set()
    while reader.value:
        name = reader.value
        group = name.removeprefix(prefix)
        if name == group or group not in GROUPS[scope] or group in seen:
            raise ValueError("Unexpected, duplicate or wrong-scope variable")
        seen.add(group)
        reader.next()
        reader.eat("=")
        if reader.value == "nil":
            reader.next()
        else:
            begin = reader.start
            end, populated = reader.table(LIMIT[group])
            if populated:
                values[group] = reader.text[begin:end]
        if reader.value == ";":
            reader.next()
    return values


def prepare(folder, scope, take=(), keep=(), apply=False):
    folder = Path(folder).resolve(strict=True)
    if any(p.lower() in {"wtf", "savedvariables", "addons", ".git"} for p in folder.parts):
        raise ValueError("Use a private folder outside the game and repository")
    if any((p / ".git").exists() for p in (folder, *folder.parents)):
        raise ValueError("Keep player data outside Git")
    files = {}
    for name in ("current.lua", "test.lua"):
        file = folder / name
        if file.is_symlink() or file.is_junction():
            raise ValueError("Only regular copies are supported")
        if file.exists():
            if not file.is_file() or file.stat().st_size > 64 * 1024 * 1024:
                raise ValueError("Invalid input file")
            files[name] = file.read_bytes()
    current = parse(files.get("current.lua", b""), scope, "ForeverSuite")
    test = parse(files.get("test.lua", b""), scope, "ForeverSuiteBeta")
    conflicts = {k for k in current.keys() & test.keys() if current[k] != test[k]}
    if not current and not test:
        return "No saved data. No output."
    if not apply:
        return f"Current: {sorted(current)}. Test: {sorted(test)}. Conflicts: {sorted(conflicts)}. No output."
    if not test:
        raise ValueError("No test data to transfer. Keep the current file.")
    take, keep = set(take), set(keep)
    if take & keep or take | keep != conflicts:
        raise ValueError("Choose --take or --keep for exactly these conflicts: " + ", ".join(sorted(conflicts)))
    result = {**test, **current}
    for key in take:
        result[key] = test[key]
    data = "".join(f"ForeverSuite{k} = {result[k]}\n" for k in GROUPS[scope] if k in result).encode()
    if parse(data, scope, "ForeverSuite") != result:
        raise ValueError("Output failed verification")
    out = folder / "review"
    artifacts = {"ForeverSuite.lua": data, **{"backup-"+n: b for n,b in files.items()}}
    checks = {name: sha256(content).hexdigest() for name,content in artifacts.items()}
    artifacts["checksums.json"] = json.dumps(checks, indent=2).encode()
    if out.is_symlink() or out.is_junction():
        raise ValueError("Unsafe output folder")
    if out.exists():
        if not out.is_dir() or set(p.name for p in out.iterdir()) != set(artifacts):
            raise ValueError("Existing output differs. Use a fresh folder.")
        for name, raw in artifacts.items():
            path = out / name
            if path.is_symlink() or not path.is_file() or path.read_bytes() != raw:
                raise ValueError("Existing output differs. Use a fresh folder.")
        return "Already verified. Nothing changed."
    out.mkdir(mode=0o700)
    for name, raw in artifacts.items():
        path = out / name
        with path.open("xb") as stream:
            stream.write(raw)
        if path.read_bytes() != raw:
            raise ValueError("Output verification failed. Do not install.")
    return "Verified review/ForeverSuite.lua SHA256 " + checks["ForeverSuite.lua"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scope", choices=GROUPS)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--keep", action="append", default=[], choices=LIMIT)
    parser.add_argument("--take", action="append", default=[], choices=LIMIT)
    parser.add_argument("--prepare", action="store_true", help="Write a review copy and backups")
    parser.add_argument("--wow-closed", action="store_true", help="Confirm WoW is fully closed")
    args = parser.parse_args()
    if not args.wow_closed:
        parser.error("Close WoW and confirm with --wow-closed before reading copies")
    try:
        print(prepare(args.folder, args.scope, args.take, args.keep, args.prepare))
    except (OSError, ValueError) as exc:
        parser.error(str(exc))

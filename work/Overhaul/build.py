"""Build the ForeverSuite package from this directory. No game files are accessed."""

from pathlib import Path
import re
import shutil
import tempfile
import zipfile


HERE = Path(__file__).resolve().parent
SOURCE = HERE / "Interface" / "AddOns"
STAGE = HERE / "Stable" / "Interface" / "AddOns"
VERSION = "2.0.0"
ARCHIVE = HERE / f"ForeverSuite-{VERSION}-forever.zip"
TITLE = "ForeverSuite"
PACKS = {"": "", "_GearData": " Gear Data", "_ProfessionData": " Profession Data",
         "_GuideData": " Guide Data"}

# Stable files retain their original TOC names, globals and saved data.
def write(path, data, original):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data, encoding="utf-8", newline="\n")
    # Keep rebuilds reproducible while preserving the original modification dates.
    shutil.copystat(original, path)


def prepare(pack_root, suffix):
    src = SOURCE / ("ForeverSuite" + suffix)
    dest = pack_root / ("ForeverSuite" + suffix)
    original = src / (src.name + ".toc")
    toc = original.read_text(encoding="utf-8-sig")
    if re.findall(r"^## Version: (.+)$", toc, re.M) != [VERSION]:
        raise ValueError("Mismatched FS2 manifest: " + src.name)
    if suffix and "## Dependencies: ForeverSuite\n" not in toc:
        raise ValueError(f"{src.name} must require ForeverSuite")
    entries = [line.strip().replace("\\", "/") for line in toc.splitlines()
               if line.strip() and not line.startswith("#")]
    if not suffix and entries[0] != "Core/Init.lua":
        raise ValueError("Core/Init.lua must run first")
    write(dest / (dest.name + ".toc"), toc, original)
    for entry in entries:
        path = src / entry
        if not path.resolve().is_relative_to(src) or path.suffix != ".lua":
            raise ValueError(f"Unexpected TOC entry {entry}")
        write(dest / entry, path.read_text(encoding="utf-8-sig"), path)
    for doc in ("LICENSE", "COPYRIGHT.txt", "DATA_SOURCES.md"):
        if (src / doc).is_file():
            shutil.copy2(src / doc, dest / doc)
    if not suffix:
        # Keep licenses packaged alongside all active textures and fonts.
        code = "\n".join(p.read_text(encoding="utf-8") for p in dest.rglob("*.lua"))
        for folder in ("Assets", "Fonts"):
            for path in (src / folder).rglob("*"):
                if not path.is_file() or path.name in {"Thumbs.db", ".DS_Store"}:
                    continue
                relative = path.relative_to(src)
                key = relative.parts[1]
                if key in {"ActionBars", "Minimap", "Menu", "Themes", "ZZZicon.png"}:
                    if "Assets\\\\" + key not in code and "Assets/" + key not in code:
                        continue
                target = dest / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, target)
    return dest


def build():
    if STAGE.resolve() != STAGE:
        raise ValueError(f"Unexpected staging path {STAGE.resolve()}")
    STAGE.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=HERE, prefix="fs2-build-") as directory:
        work = Path(directory)
        pack_root = work / "packages"
        packs = [prepare(pack_root, suffix) for suffix in PACKS]
        archive = work / ARCHIVE.name
        with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as output:
            for path in sorted(pack_root.rglob("*")):
                if path.is_file():
                    output.write(path, path.relative_to(pack_root).as_posix())
        with zipfile.ZipFile(archive) as check:
            if check.testzip():
                raise ValueError("Archive verification failed")
            print(f"{TITLE} {VERSION} | {len(check.namelist())} files")
        # Replace just the four generated packs, never the source tree or
        # any other folder placed under Stable/Interface/AddOns.
        for pack in packs:
            target = STAGE / pack.name
            if target.exists() and (target.resolve() != target or not (target / (pack.name + ".toc")).is_file()):
                raise ValueError(f"Unexpected existing stage at {target}")
        moved = []
        try:
            for pack in packs:
                target = STAGE / pack.name
                if target.exists():
                    backup = target.rename(work / ("previous-" + pack.name))
                    moved.append((backup, target))
                pack.rename(target)
                moved.append((target, pack))
            archive.replace(ARCHIVE)
        except OSError:
            for current, original in reversed(moved):
                current.rename(original)
            raise
    print(STAGE)
    print(ARCHIVE)


if __name__ == "__main__":
    build()

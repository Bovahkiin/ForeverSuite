"""Build the ForeverSuite package from this directory. No game files are accessed."""

from pathlib import Path
import re
import shutil
import tempfile
import zipfile


HERE = Path(__file__).resolve().parent
SOURCE = HERE / "Interface" / "AddOns"
STAGE = HERE / "Stable" / "Interface" / "AddOns"
VERSION = "2.0.1"
ARCHIVE = HERE / f"ForeverSuite-{VERSION}-forever.zip"
TITLE = "ForeverSuite"
PACKS = {"": "", "_GearData": " Gear Data", "_ProfessionData": " Profession Data",
         "_GuideData": " Guide Data"}

FONT_NOTICES = {"Assets/Fonts/Cinzel-OFL.txt", "Assets/Fonts/Manrope-OFL.txt"}
LOCAL_FOLDERS = {"savedvariables", "wtf", "logs", "cache", "backup", "backups", "legacy", "screenshots"}


def public_asset(relative):
    """Use the same rules when staging files and verifying the final ZIP."""
    return (len(relative.parts) > 1 and relative.parts[0] in {"Assets", "Fonts"}
            and all(not p.startswith(".") and p.casefold() not in LOCAL_FOLDERS for p in relative.parts)
            and (relative.suffix.lower() in {".png", ".blp", ".tga", ".ttf"}
                 or relative.as_posix() in FONT_NOTICES))


def check_source(path, root):
    if not path.is_relative_to(root) or path.resolve() != path or ".." in path.parts:
        raise ValueError(f"Unexpected source path {path.name}")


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
    check_source(original, src)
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
    source_code = []
    for entry in entries:
        path = src / entry
        check_source(path, src)
        if Path(entry).anchor or path.suffix != ".lua":
            raise ValueError(f"Unexpected TOC entry {entry}")
        text = path.read_text(encoding="utf-8-sig")
        write(dest / entry, text, path)
        if not suffix:
            source_code.append(text)
    for doc in ("LICENSE", "COPYRIGHT.txt", "DATA_SOURCES.md"):
        if (src / doc).is_file():
            check_source(src / doc, src)
            shutil.copy2(src / doc, dest / doc)
    if not suffix:
        # Keep licenses packaged alongside all active textures and fonts.
        code = "\n".join(source_code)
        for folder in ("Assets", "Fonts"):
            check_source(src / folder, src)
            for path in (src / folder).rglob("*"):
                relative = path.relative_to(src)
                if not public_asset(relative):
                    continue
                check_source(path, src)
                if not path.is_file():
                    continue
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

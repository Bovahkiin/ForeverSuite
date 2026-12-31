"""Build the isolated Eclipse test package from this directory. No game files are accessed."""

from pathlib import Path
import re
import shutil
import tempfile
import zipfile


HERE = Path(__file__).resolve().parent
SOURCE = HERE / "Interface" / "AddOns"
STAGE = HERE / "Live" / "Interface" / "AddOns"
ARCHIVE = HERE / "ForeverSuite-2.0-Beta.zip"
VERSION = "2.0.0-beta.1"
TITLE = "ForeverSuite 2.0 Beta"
PACKS = {"": "", "_GearData": " Gear Data", "_ProfessionData": " Profession Data",
         "_GuideData": " Guide Data"}

# OptionalDeps loads an enabled stable suite first. Only the diagnostic slash
# command is registered if that version owns the session.
INIT_GATE = '''if _G.ForeverSuite then
    SLASH_FOREVERSUITEBETA1 = "/fsbeta"
    SlashCmdList.FOREVERSUITEBETA = function()
        local message = "|cffaa91ffForeverSuite 2.0 Beta|r is inactive. Disable ForeverSuite in AddOns, keep the beta enabled and reload the UI."
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(message) else print(message) end
    end
    return
end
'''
FILE_GATE = "if _G.ForeverSuite or not _G.ForeverSuiteBeta then return end\n"


def namespace(text):
    # Rename globals, named frames, saved variables, load-on-demand pack names
    # and paths. Keep visible brand, compatibility IDs and Discord search tags.
    text = re.sub(r"\bForeverSuite(?!(?:Preset|Theme)\b)(?!Beta)(?=[A-Z_])", "ForeverSuiteBeta", text)
    text = re.sub(r"(AddOns[\\/]+)ForeverSuite(?=[\\/])", r"\1ForeverSuiteBeta", text)
    return text


def transform_lua(source, relative):
    text = namespace(source)
    text = re.sub(r"_G\.ForeverSuite\b", "_G.ForeverSuiteBeta", text)
    text = re.sub(r"\b(local\s+FS\s*=\s*)ForeverSuite\b", r"\1ForeverSuiteBeta", text)
    text = re.sub(r'''(["'])ForeverSuite\1(?=\s*\.\.)''', r"\1ForeverSuiteBeta\1", text)
    text = text.replace("FOREVERSUITE_RELOAD", "FOREVERSUITEBETA_RELOAD")
    # Keep external addon settings (e.g. Masque groups) separate as well.
    for prefix in ("library.Group,library,", "api.RegisterMenuToggle,", "api.GetAuctionPriceByItemID,"):
        text = text.replace(prefix + '"ForeverSuite"', prefix + "FS.name")
    if relative == "Core/Config.lua":
        text, changes = re.subn(r'SLASH_FOREVERSUITE1\s*=\s*"/fs"',
                                'SLASH_FOREVERSUITEBETA1 = "/fs"\nSLASH_FOREVERSUITEBETA2 = "/fsbeta"', text)
        if changes != 1 or "SlashCmdList.FOREVERSUITE =" not in text:
            raise ValueError("Check slash registration in Core/Config.lua")
        text = text.replace("SlashCmdList.FOREVERSUITE =", "SlashCmdList.FOREVERSUITEBETA =")
    if relative == "Core/Init.lua":
        if "_G.ForeverSuiteBeta = FS" not in text:
            raise ValueError("Missing beta namespace registration")
        return INIT_GATE + text
    return FILE_GATE + text


def transform_toc(source, suffix):
    lines = []
    optional = False
    for line in namespace(source).splitlines():
        if line.startswith("## Title:"):
            line = "## Title: " + TITLE + PACKS[suffix]
        elif line.startswith("## Version:"):
            line = "## Version: " + VERSION
        elif line.startswith("## Dependencies:"):
            line = re.sub(r"\bForeverSuite\b", "ForeverSuiteBeta", line)
        elif not suffix and line.startswith("## OptionalDeps:"):
            line = "## OptionalDeps: ForeverSuite, " + line.split(":", 1)[1].strip()
            optional = True
        lines.append(line)
    if not suffix and not optional:
        lines.insert(1, "## OptionalDeps: ForeverSuite")
    return "\n".join(lines) + "\n"


def write(path, data, original):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data, encoding="utf-8", newline="\n")
    # Keep rebuilds reproducible while preserving the original modification dates.
    shutil.copystat(original, path)


def prepare(pack_root, suffix):
    src = SOURCE / ("ForeverSuite" + suffix)
    dest = pack_root / ("ForeverSuiteBeta" + suffix)
    original = src / (src.name + ".toc")
    toc = transform_toc(original.read_text(encoding="utf-8-sig"), suffix)
    if suffix and "## Dependencies: ForeverSuiteBeta\n" not in toc:
        raise ValueError(f"{src.name} must require ForeverSuiteBeta")
    entries = [line.strip().replace("\\", "/") for line in toc.splitlines()
               if line.strip() and not line.startswith("#")]
    if not suffix and entries[0] != "Core/Init.lua":
        raise ValueError("The stable-version gate must run first")
    write(dest / (dest.name + ".toc"), toc, original)
    for entry in entries:
        path = src / entry
        if not path.resolve().is_relative_to(src) or path.suffix != ".lua":
            raise ValueError(f"Unexpected TOC entry {entry}")
        write(dest / entry, transform_lua(path.read_text(encoding="utf-8-sig"), entry), path)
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
    with tempfile.TemporaryDirectory(dir=HERE, prefix="beta-build-") as directory:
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
        # any other folder placed under Live/Interface/AddOns.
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

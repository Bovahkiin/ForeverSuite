"""FS2 release builder. The same isolated ZIP is tested and copied to dist."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import zipfile

WORK = Path(__file__).resolve().parent
ROOT = WORK.parent
HERE = WORK / "Overhaul"
sys.path.insert(0, str(HERE))
import build


def metadata():
    version = build.VERSION
    if not re.fullmatch(r"2\.\d+\.\d+", version):
        raise ValueError("This builder supports stable FS2 releases only")
    if set(build.PACKS) != {"", "_GearData", "_ProfessionData", "_GuideData"}:
        raise ValueError("Expected the four FS2 packs")
    for suffix in build.PACKS:
        name = "ForeverSuite" + suffix
        folder = build.SOURCE / name
        toc = (folder / (name + ".toc")).read_text(encoding="utf-8-sig")
        for field, expected in [("Version", version), ("Interface", "16001")]:
            if re.findall(r"^## " + field + r": (.+)$", toc, re.M) != [expected]:
                raise ValueError(f"Unexpected {field} in {name}")
        files = {p.relative_to(folder).as_posix() for p in folder.rglob("*.lua")}
        listed = [s.strip().replace("\\", "/") for s in toc.splitlines() if s.strip() and not s.startswith("#")]
        if not set(listed) <= files or len(listed) != len(set(listed)):
            raise ValueError(f"Invalid, missing or duplicated TOC path in {name}")
    notes = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8").split("\n# ", 1)[0]
    if not notes.startswith("# " + version + " - ") or not notes.partition("\n")[2].strip():
        raise ValueError("Missing FS2 release notes")
    return version, notes


def package(shard=None):
    version, notes = metadata()
    checks = ("check_package", "check_center", "check_eclipse", "check_hud")
    if shard:
        checks = checks[:3] if shard == "A" else checks[3:]
    for script in ("build", *checks):
        subprocess.run([sys.executable, "-B", "-u", str(HERE / (script + ".py"))], cwd=HERE, check=True)
    if shard in (None, "A"):
        subprocess.run([sys.executable, "-B", str(WORK / "check_settings_transfer.py")], check=True)
    if shard:
        return  # Only a complete run may produce a release artifact.
    with zipfile.ZipFile(build.ARCHIVE) as z:
        names = z.namelist()
        packs = {"ForeverSuite" + suffix for suffix in build.PACKS}
        if z.testzip() or len(set(names)) != len(names) or {s.split("/")[0] for s in names} != packs:
            raise ValueError("Corrupt ZIP or incorrect FS2 pack roots")
        allowed = set()
        for pack in packs:
            name = f"{pack}/{pack}.toc"
            toc = z.read(name).decode()
            if re.findall(r"^## Version: (.+)$", toc, re.M) != [version]:
                raise ValueError(name)
            allowed.add(name)
            allowed.update(pack + "/" + s.strip().replace("\\","/") for s in toc.splitlines()
                           if s.strip() and not s.startswith("#"))
        if allowed != {s for s in names if s.lower().endswith((".toc", ".lua"))}:
            raise ValueError("Unexpected code in ZIP")
        for name in names:
            parts = name.split("/")
            if any(s in ("", ".", "..", "Legacy", "work", "Backup") for s in parts) or "\\" in name:
                raise ValueError(name)
            if name not in allowed and parts[1:] not in (["LICENSE"], ["COPYRIGHT.txt"], ["DATA_SOURCES.md"]):
                if parts[1] not in ("Assets", "Fonts") or Path(name).suffix.lower() not in {".png", ".ttf", ".txt", ".tga", ".blp"}:
                    raise ValueError(name)

    out = ROOT / "dist" / ("fs2-" + version)
    out.mkdir(parents=True, exist_ok=True)
    archive = out / f"ForeverSuite-{version}-forever.zip"
    shutil.copyfile(build.ARCHIVE, archive)
    if archive.read_bytes() != build.ARCHIVE.read_bytes():
        raise ValueError("Release ZIP differs from tested ZIP")
    checksum = archive.with_suffix(".sha256")
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    checksum.write_text(f"{digest}  {archive.name}\n", encoding="utf-8")
    body = out / f"ForeverSuite-{version}-release-notes.md"
    body.write_text(notes, encoding="utf-8")
    info = dict(version=version, tag="v"+version, prerelease="false")
    for key, path in dict(zip=archive, checksum=checksum, notes=body).items():
        info[key] = path.relative_to(ROOT).as_posix()
    (out / "release-info.json").write_text(json.dumps(info, indent=2)+"\n", encoding="utf-8")
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as stream:
            for key, value in info.items():
                stream.write(f"{key}={value}\n")
    print("Verified", archive, len(names), digest)


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        print("FS2 release metadata:", metadata()[0])
    elif len(sys.argv) == 3 and sys.argv[1] == "--shard" and sys.argv[2] in ("A", "B"):
        package(sys.argv[2])
    elif not sys.argv[1:]:
        package()
    else:
        raise SystemExit("Usage: build_github_release.py [--check | --shard A|B]")

"""Refresh only FS2 talent data. Run from the root with python work/update_data.py."""
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

WORK = Path(__file__).resolve().parent
ADVISOR = WORK / "Overhaul/Interface/AddOns/ForeverSuite/Modules/TalentAdvisor"
sys.path.insert(0, str(WORK / "python-packages"))
from lupa.lua51 import LuaRuntime


def inventory(folder):
    lua = LuaRuntime(unpack_returned_tuples=True)
    parse = lua.eval("""function(s)
        local fs={TalentCatalogLoaders={}}
        local f=assert(loadstring(s))
        setfenv(f,{})
        f('ForeverSuite',fs)
        local _,load=next(fs.TalentCatalogLoaders)
        return load()
    end""")
    ids, versions, nodes = {}, set(), 0
    known = json.loads((WORK / "talent_ids.json").read_text())
    for file in sorted(folder.glob("*.lua")):
        catalog = parse(file.read_text(encoding="utf-8"))
        versions.add(catalog.version)
        nodes += sum(1 for _ in catalog.nodes)
        for b in catalog.builds.values():
            data = [b["class"], b.spec, b.goal, b.source, [b.order[i] for i in range(1, len(b.order)+1)]]
            key = json.dumps(data, separators=(",", ":"))
            digest = hashlib.sha256(key.encode()).hexdigest()
            if b.id in ids or (b.id in known and known[b.id] != digest):
                raise ValueError("Duplicate or reassigned guide ID: " + b.id)
            if b.id not in known and b.id != "guide-"+b["class"].lower()+"-"+digest[:20]:
                raise ValueError("Unrecognized guide ID: " + b.id)
            ids[b.id] = digest
    if len(versions) != 1 or len(list(folder.glob("*.lua"))) != 9:
        raise ValueError("Incomplete talent catalog")
    return ids, versions.pop(), nodes


def refresh():
    target = ADVISOR / "Data"
    current, version, count = inventory(target)
    with tempfile.TemporaryDirectory(dir=WORK, prefix="fs2-talents-") as temp:
        stage = Path(temp) / "Data"
        stage.mkdir()
        env = dict(os.environ, FS2_SOURCE_CACHE=temp, FS2_CATALOG=str(stage))
        for name in ("prepare_talent_sources.py", "build_talent_catalog.py"):
            subprocess.run([sys.executable, "-B", str(WORK / name)], env=env, check=True)
        report = json.loads((Path(temp)/"catalog-report.json").read_text())
        if report["excluded"]:
            raise ValueError("Incomplete allocations. Review source coverage before updating.")
        new, latest, total = inventory(stage)
        if int(latest.split("-")[0]) < int(version.split("-")[0]):
            raise ValueError("Refusing a catalog downgrade")
        if current.items() - new.items() or total < count:
            raise ValueError("Lost guides or nodes. Review source changes manually.")
        subprocess.run(["lua5.1", str(WORK / "validate_talents.lua")], env=env, check=True)
        notes = ADVISOR / "DATA_SOURCES.md"
        today = datetime.date.today().isoformat()
        header = (f"# Talent Advisor data\n\nRechecked on **{today}**, using talent catalog version **{latest}**.\n"
                  f"The catalog contains **{total} talents** and **{len(new)} distinct build variants** across nine classes.\n\n")
        _, marker, tail = notes.read_text(encoding="utf-8").partition("## Sources and attribution")
        if not marker:
            raise ValueError("Missing attribution")
        text = header + marker + tail
        changes = {target/p.name: p.read_bytes() for p in stage.glob("*.lua")}
        changes[notes] = text.encode()
        original = {path: path.read_bytes() for path in changes}
        written = []
        try:
            for path, data in changes.items():
                if path.read_bytes() != original[path]:
                    raise RuntimeError("Concurrent edit: " + str(path))
                written.append(path)
                path.write_bytes(data)
        except Exception:
            for path in written:
                path.write_bytes(original[path])
            raise
        print("Validated FS2 catalog", latest, total, "nodes", len(new), "builds")


if __name__ == "__main__":
    refresh()

"""Refresh only FS2 talent data. Run from the root with python work/update_data.py."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

WORK = Path(__file__).resolve().parent
ADVISOR = WORK / "Overhaul/Interface/AddOns/ForeverSuite/Modules/TalentAdvisor"
sys.path.insert(0, str(WORK / "python-packages"))
from lupa.lua51 import LuaRuntime, lua_type


def snapshot(value):
    """Compare Lua keys by value, preserving every array index and scalar type."""
    if lua_type(value) == "table":
        return {key: snapshot(item) for key, item in value.items()}
    return type(value), value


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
    ids, versions, nodes, records = {}, set(), 0, {}
    known = json.loads((WORK / "talent_ids.json").read_text())
    for file in sorted(folder.glob("*.lua")):
        catalog = parse(file.read_text(encoding="utf-8"))
        if catalog["class"] != file.stem:
            raise ValueError("Unexpected talent class in " + file.name)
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
            # Article timestamps and fetch dates are not talent changes. This only
            # alters the comparison copy, never the Lua files used for validation.
            b.checked = b.updated = None
        catalog.checked = None
        records[file.name] = snapshot(catalog)
    if len(versions) != 1 or len(records) != 9:
        raise ValueError("Incomplete talent catalog")
    return ids, versions.pop(), nodes, records


def refresh():
    target = ADVISOR / "Data"
    if "## Sources and attribution" not in (ADVISOR / "DATA_SOURCES.md").read_text(encoding="utf-8"):
        raise ValueError("Missing attribution")
    original = {p.name: p.read_bytes() for p in target.glob("*.lua")}
    current, version, count, before = inventory(target)
    with tempfile.TemporaryDirectory(dir=WORK, prefix="fs2-talents-") as temp:
        stage = Path(temp) / "Data"
        stage.mkdir()
        env = dict(os.environ, FS2_SOURCE_CACHE=temp, FS2_CATALOG=str(stage))
        for name in ("prepare_talent_sources.py", "build_talent_catalog.py"):
            subprocess.run([sys.executable, "-B", str(WORK / name)], env=env, check=True)
        report = json.loads((Path(temp)/"catalog-report.json").read_text())
        if report["excluded"]:
            raise ValueError("Incomplete allocations. Review source coverage before updating.")
        new, latest, total, after = inventory(stage)
        if int(latest.split("-")[0]) < int(version.split("-")[0]):
            raise ValueError("Refusing a catalog downgrade")
        if current.items() - new.items() or total < count:
            raise ValueError("Lost guides or nodes. Review source changes manually.")
        if before.keys() != after.keys() or any(
            old["nodes"].keys() - after[name]["nodes"].keys() for name, old in before.items()
        ):
            raise ValueError("Lost classes or talent nodes. Review source changes manually.")
        subprocess.run(["lua5.1", str(WORK / "validate_talents.lua")], env=env, check=True)
        print("Validated FS2 catalog", latest, total, "nodes", len(new), "builds")
        changed = sorted(name for name in before if before[name] != after[name])
        if original != {p.name: p.read_bytes() for p in target.glob("*.lua")}:
            raise RuntimeError("Talent files changed during the refresh")
        written = []
        try:
            for name in changed:
                path = target / name
                if path.read_bytes() != original[name]:
                    raise RuntimeError("Concurrent edit: " + name)
                written.append(path)
                path.write_bytes((stage / name).read_bytes())
        except Exception:
            for path in written:
                path.write_bytes(original[path.name])
            raise
        return changed


def main():
    changed = refresh()
    message = ("Changed talent catalogs: " + ", ".join(changed) if changed else
               "No talent changes. Verification dates alone do not open a pull request.")
    print(message)
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as stream:
            print("changed=" + ("true" if changed else "false"), file=stream)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as stream:
            print(message, file=stream)


if __name__ == "__main__":
    main()

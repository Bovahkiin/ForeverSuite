"""Synthetic-only checks of the offline recovery flow and packaged login."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

from migrate_settings import prepare
sys.path.insert(0, str(Path(__file__).parent / "Overhaul"))
from check_package import load_before_login


def reject(callback):
    try:
        callback()
    except ValueError:
        return
    raise AssertionError("Unsafe migration accepted")


with TemporaryDirectory() as tmp:
    root = Path(tmp)
    def run(folder, scope, *args, ok=True):
        command = [sys.executable, "-B", str(Path(__file__).with_name("migrate_settings.py")),
                   scope, str(folder), *args]
        test = subprocess.run(command, capture_output=True, text=True)
        assert (test.returncode == 0) == ok, test.stderr
        return test.stdout

    current = b'ForeverSuiteDB={["schemaVersion"]=4,["profiles"]={["current"]="Original"},["tag"]="current"}\nForeverSuiteStock={["Alt"]={["count"]=7}}\nForeverSuiteHub={["schemaVersion"]=2,["marker"]="old"}'
    test = b'ForeverSuiteBetaDB={["schemaVersion"]=4,["tag"]="test",["note"]="ForeverSuiteBetaDB",["items"]={1, -- [1]\n2,}}\nForeverSuiteBetaHub={["schemaVersion"]=2,["marker"]="new"}'
    (root/"current.lua").write_bytes(current)
    run(root,"account",ok=False)
    assert "No output" in run(root,"account","--wow-closed")
    run(root,"account","--wow-closed","--prepare",ok=False)
    assert not (root/"review").exists()
    (root/"test.lua").write_bytes(test)
    flags = ("--wow-closed","--prepare")
    run(root,"account",*flags,ok=False)
    run(root,"account",*flags,"--keep","DB","--take","DB","--keep","Hub",ok=False)
    assert not (root/"review").exists()
    choices = (*flags, "--keep","DB","--take","Hub")
    assert "Verified" in run(root,"account",*choices)
    assert "Nothing changed" in run(root,"account",*choices)
    run(root,"account",*flags,"--take","DB","--take","Hub",ok=False)
    out = root/"review"
    for name, expected in [("current.lua",current),("test.lua",test)]:
        assert (root/name).read_bytes()==expected==(out/("backup-"+name)).read_bytes()
    account = (out/"ForeverSuite.lua").read_text()
    assert '"current"' in account and '"new"' in account and 'ForeverSuiteStock' in account
    print("PASS: CLI consent, existing account, conflict choices, immutable backups and repeat run")

    only = root/"only"
    only.mkdir()
    (only/"test.lua").write_bytes(test)
    run(only,"account",*flags)
    assert '["note"]="ForeverSuiteBetaDB"' in (only/"review/ForeverSuite.lua").read_text()
    valid = root/"escaped"
    valid.mkdir()
    raw = (r'ForeverSuiteBetaDB={["schemaVersion"]=4,["extras"]={["Mêlée"]="世界",'
           r'["quote\"\\"]="\195\169",["\104ello"]="\255",["x"]=1.2e-3,'
           r'[true]="bool",[1]="number",["1"]="string"}}').encode()
    (valid/"test.lua").write_bytes(raw)
    assert "Verified" in run(valid,"account",*flags)
    migrated = (valid/"review/ForeverSuite.lua").read_bytes()
    assert migrated == raw.replace(b"ForeverSuiteBetaDB=", b"ForeverSuiteDB = ")+b"\n"
    lua = load_before_login()
    lua.execute(migrated.decode())
    assert lua.eval('ForeverSuiteDB.extras["Mêlée"]') == "世界"
    assert lua.eval(r'ForeverSuiteDB.extras["quote\"\\"]') == "é"
    assert lua.eval('string.byte(ForeverSuiteDB.extras.hello)') == 255
    assert lua.eval('ForeverSuiteDB.extras[true] == "bool" and ForeverSuiteDB.extras[1] == "number" '
                    'and ForeverSuiteDB.extras["1"] == "string"')

    empty = root/"empty"
    empty.mkdir()
    (empty/"test.lua").write_bytes(b'ForeverSuiteBetaDB={}')
    assert "No saved data" in run(empty,"account",*flags)
    assert not (empty/"review").exists()
    print("PASS: test-only and empty inputs, literal strings remain unchanged")

    for i,raw in enumerate([
        br'ForeverSuiteBetaDB={["profiles"]={["saved"]={["X"]={["schema\086ersion"]=5}}}}',
        br'ForeverSuiteBetaDB={["extras"]={["hello"]=1,["\104ello"]=2}}',
        br'ForeverSuiteBetaDB={["extras"]={["a\nb"]=1,["a\010b"]=2}}',
        r'ForeverSuiteBetaDB={["extras"]={["é"]=1,["\195\169"]=2}}'.encode(),
        b'ForeverSuiteBetaDB={[1]="first",[1.0]="second"}',
        b'ForeverSuiteBetaDB={[01]="first","second"}',
        b'ForeverSuiteBetaDB={[1e0]="first",[1]="second"}',
        b'ForeverSuiteBetaDB={[-0]="first",[0]="second"}',
        b'ForeverSuiteBetaDB={[1e9999]="overflow"}',
        b'ForeverSuiteBetaDB={["x"]=-1e9999}',
        br'ForeverSuiteBetaDB={["note"]="\999"}',
        br'ForeverSuiteBetaDB={["extras"]={["\256"]=1}}',
        b'ForeverSuiteBetaDB={["schemaVersion"]=5}',
        b'ForeverSuiteBetaDB={["profiles"]={["saved"]={["X"]={["schemaVersion"]=5}}}}',
        b'ForeverSuiteBetaHub={["schemaVersion"]=3}',
        b'ForeverSuiteBetaDB={["x"]=os.execute("bad")}',
        b'ForeverSuiteBetaStock={["schemaVersion"]=2}', b'ForeverSuiteBetaDB={',
        b'ForeverSuiteBetaDB={} ForeverSuiteBetaDB={}', b'ForeverSuiteBetaGuideDB={}']):
        (empty/"test.lua").write_bytes(raw)
        reject(lambda:prepare(empty,"account",apply=True))
    (empty/"current.lua").write_bytes(b'ForeverSuiteDB={["schemaVersion"]=5}')
    (empty/"test.lua").write_bytes(test)
    reject(lambda:prepare(empty,"account",apply=True))
    assert not (empty/"review").exists()
    print("PASS: Lua 5.1 keys, escapes, schema checks, wrong scopes and executable input")

    for i in (1,2):
        folder = root/str(i)
        folder.mkdir()
        (folder/"current.lua").write_text('ForeverSuiteGuideDB={["mode"]="explore"}')
        (folder/"test.lua").write_text('ForeverSuiteBetaGuideDB={["done"]={['+str(i)+']=true}}')
        run(folder,"character",*flags,ok=False)
        run(folder,"character",*flags,"--take","GuideDB")
        guide = (folder/"review/ForeverSuite.lua").read_text()
        # Only the fixed synthetic fixtures created above enter the simulator.
        lua = load_before_login()
        lua.execute(account+"\n"+guide)
        lua.execute("""
            local F=ForeverSuite
            F.Style.events:GetScript("OnEvent")(F.Style.events,"ADDON_LOADED","ForeverSuite")
            F.events:GetScript("OnEvent")(F.events,"ADDON_LOADED","ForeverSuite")
            Drain()
            assert(F.db.profiles.current=="Original" and F.db.tag=="current")
            assert(ForeverSuiteStock.Alt.count==7 and ForeverSuiteHub.marker=="new")
            assert(#(F.runtimeErrors or {})==0)
        """)
        assert lua.eval(f"ForeverSuiteGuideDB.done[{i}] and not ForeverSuiteGuideDB.done[{3-i}]")
    print("PASS: separate per-character guides and mixed account survive packaged ADDON_LOADED")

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
    empty = root/"empty"
    empty.mkdir()
    (empty/"test.lua").write_bytes(b'ForeverSuiteBetaDB={}')
    assert "No saved data" in run(empty,"account",*flags)
    assert not (empty/"review").exists()
    print("PASS: test-only and empty inputs, literal strings remain unchanged")

    for i,raw in enumerate([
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
    print("PASS: newer schemas, wrong scopes, duplicate assignments and executable input refused")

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

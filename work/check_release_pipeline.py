"""Local release-contract tests. Never contact GitHub, CurseForge or Discord."""
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
from unittest import mock
import urllib.error
import yaml

import build_github_release as release
from update_data import inventory, ADVISOR, WORK, refresh

root = WORK.parent
paths = root / ".github/workflows"
flows = {}
for name in ("ci", "release", "update-data", "discord-release", "curseforge-release"):
    text = (paths / (name+".yml")).read_text(encoding="utf-8")
    flow = yaml.load(text, Loader=yaml.BaseLoader)
    flows[name] = flow
    assert "workflow_dispatch" in flow["on"]
    assert "work/check_vendor.py" not in text
    for job in flow["jobs"].values():
        for step in job.get("steps", []):
            if "run" not in step:
                continue
            script = step["run"]
            bash = shutil.which("bash") if os.name != "nt" else r"C:\Program Files\Git\bin\bash.exe"
            if bash and Path(bash).exists():
                subprocess.run([bash, "-n"], input=script.encode(), check=True)
            if "python3 - <<'PY'" in script:
                compile(script.partition("<<'PY'\n")[2].rsplit("\nPY",1)[0], name, "exec")
    if name in ("ci", "release", "update-data"):
        assert "python -B work/build_github_release.py" in text
    else:
        assert flow["on"]["release"]["types"] == ["published"]
        assert "!github.event.release.prerelease" in text
        assert "workflow_call" in flow["on"]

assert flows["ci"]["jobs"]["tests"]["strategy"]["matrix"]["shard"] == ["A", "B"]
jobs = flows["release"]["jobs"]
assert "default_branch" in jobs["release"]["if"]
assert flows["release"]["on"]["workflow_dispatch"]["inputs"]["publish"]["default"] == "false"
for key, secret in [("discord","DISCORD_RELEASE_WEBHOOK"), ("curseforge","CURSEFORGE_API_TOKEN")]:
    job = jobs[key]
    assert "inputs.publish" in job["if"] and "prerelease == 'false'" in job["if"]
    assert secret in job["secrets"] and secret in flows[key+"-release"]["on"]["workflow_call"]["secrets"]
release_script = jobs["release"]["steps"][-1]["run"]
assert "--prerelease" not in release_script and '--latest=false' not in release_script
for guard in ('"$PRERELEASE" != "false"', '"$TAG" != "v$VERSION"', "--draft", "matching-refs/tags", "gh release view"):
    assert guard in release_script
assert "1807261/upload-file" in flows["curseforge-release"]["jobs"]["publish"]["steps"][0]["run"]
assert 'release.get("prerelease", True)' in flows["discord-release"]["jobs"]["discord-release"]["steps"][0]["run"]
update = flows["update-data"]
assert update["on"]["schedule"][0]["cron"] == "0 6 1 * *"
assert "default_branch" in update["jobs"]["update"]["if"]
pr = update["jobs"]["update"]["steps"][-1]["with"]
assert pr["branch"] == "update/talent-data"
assert pr["add-paths"].splitlines() == [str(ADVISOR.relative_to(root).as_posix()) + "/" + x for x in ("Data","DATA_SOURCES.md")]
print("PASS: five FS2 workflows, triggers, paths, draft and prerelease guards")

release.metadata()
for bad in ("1.0.30", "2.0.0-beta.1"):
    with mock.patch.object(release.build, "VERSION", bad):
        try:
            release.metadata()
        except ValueError:
            continue
        raise AssertionError("Invalid stable release allowed: " + bad)

ids, version, nodes = inventory(ADVISOR/"Data")
baseline = json.loads((WORK / "talent_ids.json").read_text())
assert len(baseline) == 76 and baseline.items() <= ids.items()
print("PASS: all 76 v1.0.30 guide IDs still match their allocations", version, nodes)

# Exercise the real orchestrator and fetcher. A failed request must abort before
# the generator or any source writes, even if a previous local cache exists.
seen = []
def simulate(command, env, check):
    seen.append(Path(command[-1]).name)
    assert seen == ["prepare_talent_sources.py"]
    with mock.patch.dict(os.environ, env):
        runpy.run_path(command[-1], run_name="__main__")

error = urllib.error.HTTPError("https://example.invalid",503,"Unavailable",{},None)
with mock.patch("urllib.request.urlopen", side_effect=error), mock.patch("subprocess.run", simulate):
    try:
        refresh()
    except urllib.error.HTTPError as exc:
        assert exc.code == 503
    else:
        raise AssertionError("503 must stop the update")
assert seen == ["prepare_talent_sources.py"]
print("PASS: HTTP 503 aborts before generation or publication")

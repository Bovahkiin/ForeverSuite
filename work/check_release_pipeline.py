"""Local release-contract tests. Never contact GitHub, CurseForge or Discord."""
import hashlib
import io
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
from unittest import mock
import urllib.error
import zipfile
import yaml

import build_github_release as release
from update_data import inventory, ADVISOR, WORK, refresh
from check_talent_update import check_refresh

root = WORK.parent
paths = root / ".github/workflows"
flows = {}
embedded = {}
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
                embedded[name] = compile(script.partition("<<'PY'\n")[2].rsplit("\nPY",1)[0], name, "exec")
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
steps = update["jobs"]["update"]["steps"]
assert any(s.get("id") == "refresh" and "work/update_data.py" in s["run"] for s in steps[:-1])
assert steps[-1]["if"] == "steps.refresh.outputs.changed == 'true'"
assert all(command in steps[-2]["run"] for command in (
    "work/check_release_pipeline.py", "work/check_removed_features.py --strict",
    "luacheck work/Overhaul/Interface/AddOns", "work/build_github_release.py\n"))
pr = steps[-1]["with"]
assert pr["branch"] == "update/talent-data"
assert pr["add-paths"] == (ADVISOR.relative_to(root) / "Data/*.lua").as_posix()
print("PASS: five FS2 workflows, triggers, paths, draft and prerelease guards")

# Run the embedded workflow code with synthetic release assets and no external I/O.
fixture_version = release.build.VERSION
fixture_zip = f"ForeverSuite-{fixture_version}-forever.zip"
fixture_sha = Path(fixture_zip).with_suffix(".sha256").name
discord_env = dict(DISCORD_WEBHOOK_URL="https://example.invalid/webhook", GITHUB_TOKEN="fixture",
                   GITHUB_REPOSITORY="example/ForeverSuite", GITHUB_EVENT_NAME="release", GITHUB_EVENT_PATH="event.json")


def check_discord(assets, valid=False):
    event = {"release": dict(tag_name="v" + fixture_version, draft=False, prerelease=False,
                             html_url="https://example.invalid/release", assets=assets)}
    with mock.patch.dict(os.environ, discord_env, clear=True), \
            mock.patch.object(Path, "read_text", return_value=json.dumps(event)), \
            mock.patch("urllib.request.urlopen") as send, mock.patch("builtins.print"):
        try:
            exec(embedded["discord-release"], {})
        except SystemExit as exc:
            assert not valid and exc.code
            send.assert_not_called()
            return
        assert valid, "An invalid release reached the Discord webhook"
        send.assert_called_once()
        payload = json.loads(send.call_args.args[0].data)
        mention = fixture_version.endswith(".0")
        assert payload["content"] == ("@everyone" if mention else "")
        assert payload["allowed_mentions"]["parse"] == (["everyone"] if mention else [])
        link = payload["embeds"][0]["fields"][1]["value"]
        assert link == f"[{fixture_zip}](https://example.invalid/{fixture_zip})"


def asset(name):
    return dict(name=name, state="uploaded", browser_download_url="https://example.invalid/" + name)


package_asset = asset(fixture_zip)
check_discord([asset("preview.zip"), asset(fixture_sha), package_asset], valid=True)
for invalid in ([], [asset(fixture_sha)], [asset("preview.zip")], [package_asset, package_asset],
                [dict(package_asset, state="starter")], [dict(package_asset, browser_download_url="")]):
    check_discord(invalid)
print("PASS: Discord only announces the single uploaded ZIP for the exact tag")


cf_script = flows["curseforge-release"]["jobs"]["publish"]["steps"][0]["run"]
assert '--pattern "$zip" --pattern "${zip%.zip}.sha256"' in cf_script
assert cf_script.index("python3 -") < cf_script.index("curl ")
assert 'echo "::error::CurseForge upload failed with HTTP $http_code."' in cf_script
packs = ["ForeverSuite" + suffix for suffix in release.build.PACKS]


def check_curseforge(folders, valid=False, wrong_version=None, bad_digest=False, wrong_name=False):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        for folder in folders:
            version = "1.0.30" if folder == wrong_version else fixture_version
            archive.writestr(f"{folder}/{folder}.toc", f"## Version: {version}\n")
    data = buffer.getvalue()
    digest = "0" * 64 if bad_digest else hashlib.sha256(data).hexdigest()
    filename = "preview.zip" if wrong_name else fixture_zip
    files = {Path(fixture_zip): data, Path(fixture_sha): f"{digest}  {filename}\n".encode()}
    env = dict(PACKAGE_PATH=fixture_zip, RELEASE_VERSION=fixture_version)
    with mock.patch.dict(os.environ, env, clear=True), \
            mock.patch.object(Path, "read_bytes", autospec=True, side_effect=files.__getitem__):
        try:
            exec(embedded["curseforge-release"], {})
        except SystemExit as exc:
            assert not valid and exc.code
            return
        assert valid, "Invalid CurseForge package passed validation"


check_curseforge(packs, valid=True)
check_curseforge(packs, bad_digest=True)
check_curseforge(packs, wrong_name=True)
check_curseforge(packs[:-1])
check_curseforge(packs + ["Unexpected"])
for pack in packs:
    check_curseforge(packs, wrong_version=pack)
print("PASS: CurseForge verifies the checksum, exact package roots and all four TOC versions")

release.metadata()
for bad in ("1.0.30", "2.0.0-beta.1"):
    with mock.patch.object(release.build, "VERSION", bad):
        try:
            release.metadata()
        except ValueError:
            continue
        raise AssertionError("Invalid stable release allowed: " + bad)

ids, version, nodes, _ = inventory(ADVISOR/"Data")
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

check_refresh()

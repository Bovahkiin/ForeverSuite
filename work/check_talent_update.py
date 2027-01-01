"""Exercise the talent updater in a temporary copy with offline source fixtures."""
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
from unittest import mock

import update_data


def check_refresh():
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        advisor = root / "TalentAdvisor"
        target = advisor / "Data"
        shutil.copytree(update_data.ADVISOR / "Data", target)
        notes = advisor / "DATA_SOURCES.md"
        attribution = b"## Sources and attribution\nHandwritten credits\n"
        notes.write_bytes(attribution)
        output = root / "result"
        summary = root / "summary"

        def files():
            return {p.name: p.read_bytes() for p in target.glob("*.lua")}

        def run(change=None, excluded=False):
            def simulate(command, env, check):
                if Path(command[-1]).name != "build_talent_catalog.py":
                    return
                stage = Path(env["FS2_CATALOG"])
                for name, data in files().items():
                    # PR #11 changed dates and the position of string keys.
                    data = re.sub(rb'\["checked"\]="[^"]*"', b'["checked"]="2099-01-01"', data)
                    data = re.sub(rb'\["updated"\]="[^"]*"', b'["updated"]="2098-12-31"', data)
                    data = re.sub(rb'(\["class"\]="[A-Z]+"),(\["classID"\]=\d+)', rb'\2,\1', data)
                    (stage / name).write_bytes(data)
                if change:
                    change(stage)
                report = {"excluded": ["missing allocation"] if excluded else []}
                (stage.parent / "catalog-report.json").write_text(json.dumps(report))

            output.write_bytes(b"")
            with mock.patch.object(update_data, "ADVISOR", advisor), \
                    mock.patch("subprocess.run", side_effect=simulate), \
                    mock.patch.dict(os.environ, GITHUB_OUTPUT=str(output), GITHUB_STEP_SUMMARY=str(summary)), \
                    redirect_stdout(io.StringIO()):
                update_data.main()
            assert notes.read_bytes() == attribution
            return output.read_text().strip()

        original = files()
        assert run() == "changed=false" and files() == original
        assert "No talent changes" in summary.read_text()

        def change_priority(stage):
            path = stage / "DRUID.lua"
            data = path.read_bytes()
            updated = data.replace(b'["priority"]={', b'["priority"]={"Fixture priority",', 1)
            assert updated != data
            path.write_bytes(updated)

        assert run(change_priority) == "changed=true"
        changed = files()
        assert [name for name in original if changed[name] != original[name]] == ["DRUID.lua"]
        assert run() == "changed=false" and files() == changed

        for change, excluded in ((lambda stage: (stage / "MAGE.lua").unlink(), False),
                                 (change_priority, True)):
            try:
                run(change, excluded)
            except ValueError as exc:
                assert "Incomplete" in str(exc)
            else:
                raise AssertionError("Incomplete talent data must stop the update")
            assert files() == changed and not output.read_bytes()
        assert notes.read_bytes() == attribution
    print("PASS: talent refresh ignores date and field order changes, stages one real change once and rejects incomplete data")


if __name__ == "__main__":
    check_refresh()

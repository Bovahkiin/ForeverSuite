"""Refresh the talent data: fetch the public sources, rebuild the catalog, update the notes.

Run from the repository root:  python3 work/update_data.py
Needs network access. The scheduled workflow runs it and opens a pull request for review.
"""
import datetime, json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def run(script):
    subprocess.run([sys.executable, str(ROOT / 'work' / script)], check=True)

run('prepare_talent_sources.py')
run('build_talent_catalog.py')

version = json.loads((ROOT / 'work/talent-research/icy-index.json').read_text(encoding='utf-8'))['latest']
today = datetime.date.today().isoformat()
notes = ROOT / 'Modules/TalentAdvisor/DATA_SOURCES.md'
text = notes.read_text(encoding='utf-8')
text = re.sub(r'Checked on \*\*\d{4}-\d{2}-\d{2}\*\*', f'Checked on **{today}**', text, count=1)
text = re.sub(r'talent catalog version \*\*[^*]+\*\*', f'talent catalog version **{version}**', text, count=1)
notes.write_text(text, encoding='utf-8')
print('Talent data refreshed:', today, 'catalog', version)

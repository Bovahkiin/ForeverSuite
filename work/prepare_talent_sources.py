"""Cache public Forever talent facts and guide build codes, never runtime web access."""
import json,re,urllib.request,os
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
ROOT=Path(__file__).resolve().parents[1]
OUT=Path(os.environ["FS2_SOURCE_CACHE"])
BASE='https://www.icy-veins.com'
CLASSES=('warrior','paladin','hunter','rogue','priest','shaman','mage','warlock','druid')
def fetch(url,name):
    path=OUT/name
    if path.parent.resolve()!=OUT.resolve() or not re.fullmatch(r"[A-Za-z0-9._-]+",name):
        raise ValueError("Invalid talent resource name")
    req=urllib.request.Request(url,headers={'User-Agent':'ForeverSuite-development'})
    with urllib.request.urlopen(req,timeout=40) as response:
        data=response.read()
        if response.status!=200 or not data.strip():
            raise ValueError("Incomplete talent resource: "+url)
    text=data.decode("utf8")
    if name.endswith(".json"):
        json.loads(text)
    path.write_bytes(data)
    return text

if __name__!="__main__":
    raise RuntimeError("Run via work/update_data.py")
index=json.loads(fetch('https://static.icy-veins.com/r2/icydb/wowf/talents/index.json','icy-index.json'))
if index.get("product")!="wowf" or not re.fullmatch(r"\d+-[a-f0-9]+",index["latest"]):
    raise ValueError("Unexpected product or talent version")
latest=index['latest']; print('Current talent version',latest,flush=True)
links=set()
for slug in CLASSES:
    fetch(f'https://static.icy-veins.com/r2/icydb/wowf/talents/{latest}/{slug}.json',f'icy-{slug}.json')
    page=fetch(f'{BASE}/wow-forever/{slug}-class-overview/',f'overview-{slug}.html')
    for path in re.findall(r'href=[\"\'](?:https?:)?(?://www.icy-veins.com)?(/wow-forever/[^\"\'?#]+)[\"\']',page):
        path=path.rstrip('/')
        if path.endswith('-leveling'): links.add(path)
        if path.endswith('-pve-guide'):
            links.add(path[:-6]+'-spec-builds-talents')
            links.add(path[:-6]+'-stat-priority')
def guide(path):
    slug=path.rsplit('/',1)[1]
    text=fetch(BASE+path,'guide-'+slug+'.html')
    print(slug,len(text),flush=True)
    return slug,text
with ThreadPoolExecutor(max_workers=4) as pool: pages=list(pool.map(guide,sorted(links)))
versions=set()
for slug,text in pages:
    for className,version in re.findall(r'data-talentcalculator-class="([a-z]+)"[\s\S]*?data-talentcalculator-pointsurl="[^\"]+~(\d+-[a-f0-9]+)"',text):
        versions.add((className,version))
for cls,version in sorted(versions):
    fetch(f'https://static.icy-veins.com/r2/icydb/wowf/talents/{version}/{cls}.json',f'data-{cls}-{version}.json')
print('Pages',len(pages),'historical class versions',len(versions),flush=True)

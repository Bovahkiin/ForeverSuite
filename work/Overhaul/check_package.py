"""Offline stable checks. Run build.py first. These checks never load a game installation."""

import re
import sys
import zipfile

import build

sys.path.insert(0, str(build.HERE.parent / "python-packages"))
from lupa.lua51 import LuaRuntime


def load_pack(lua, suffix=""):
    name = "ForeverSuite" + suffix
    folder = build.STAGE / name
    toc = (folder / (name + ".toc")).read_text(encoding="utf-8")
    assert "## Version: " + build.VERSION + "\n" in toc
    assert "## Title: " + build.TITLE + build.PACKS[suffix] + "\n" in toc
    if suffix:
        assert "## Dependencies: ForeverSuite\n" in toc and "## LoadOnDemand: 1" in toc
    else:
        assert "## OptionalDeps: ForeverSuite," not in toc and "## SavedVariablesPerCharacter: ForeverSuiteGuideDB" in toc
        assert "## SavedVariables: ForeverSuiteDB, ForeverSuiteStock, ForeverSuiteHub\n" in toc
        assert r"Interface\AddOns\ForeverSuite\Assets" in toc
    load = lua.eval("function(s,n) local f,e=loadstring(s,n); assert(f,e); return f end")
    namespace = lua.table()
    for entry in toc.splitlines():
        if not entry or entry.startswith("#"):
            continue
        chunk = (folder / entry).read_text(encoding="utf-8")
        assert not re.search(r"ForeverSuite" + "Beta|/fs" + "beta" + r"|2[.]0\s+b\s*e\s*t\s*a\b", chunk, re.I), entry
        load(chunk, "@" + entry)(name, namespace)
    return namespace


def load_before_login(extra=""):
    """Load FS2 with optional preview instrumentation, before ADDON_LOADED."""
    stub = (build.HERE / "simulator.lua").read_text(encoding="utf-8")
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().packageVersion = build.VERSION
    lua.execute('C_AddOns = {GetAddOnMetadata = function(name, key) if key == "Version" then return packageVersion end end}')
    lua.execute(stub + "\n" + extra)
    load_pack(lua)
    return lua


def load_package():
    """Initialize the packaged addon in the existing WoW API simulator."""
    lua = load_before_login()
    lua.execute("""
        local FS = assert(ForeverSuite)
        FS.Style.events:GetScript("OnEvent")(FS.Style.events, "ADDON_LOADED", "ForeverSuite")
        FS.events:GetScript("OnEvent")(FS.events, "ADDON_LOADED", "ForeverSuite")
        Drain()
        assert(FS.initialized and FS.version==packageVersion and FS.name=="ForeverSuite")
        assert(#(FS.runtimeErrors or {})==0, table.concat(FS.runtimeErrors or {}, " | "))
        assert(ForeverSuiteDB and ForeverSuiteHub and FS.db==ForeverSuiteDB)
        assert(SLASH_FOREVERSUITE1=="/fs" and SLASH_FOREVERSUITE2==nil)
        assert(type(SlashCmdList.FOREVERSUITE)=="function")
    """)
    return lua


def check_upgrade():
    lua = load_before_login()
    lua.execute("""
        local FS=ForeverSuite
        ForeverSuiteDB={schemaVersion=4,profiles={current="Main",saved={},lastAddonVersion="1.0.30"},
            extras={checklists={Raid={[123]=5}}},vendor={alwaysKeep={[654]=true}}}
        ForeverSuiteHub={schemaVersion=2,characters={},auditMarker="hub"}
        ForeverSuiteStock={auditMarker={count=4}}
        ForeverSuiteGuideDB={done={[42]=true},mode="explore"}
        local prior={marker=17}
        _G["ForeverSuite".."BetaDB"]=prior
        FS.Style.events:GetScript("OnEvent")(FS.Style.events,"ADDON_LOADED","ForeverSuite")
        FS.events:GetScript("OnEvent")(FS.events,"ADDON_LOADED","ForeverSuite")
        Drain()
        assert(FS.db.profiles.current=="Main" and FS.db.extras.checklists.Raid[123]==5 and FS.db.vendor.alwaysKeep[654])
        assert(ForeverSuiteHub.auditMarker=="hub" and ForeverSuiteStock.auditMarker.count==4)
        assert(ForeverSuiteGuideDB.done[42] and ForeverSuiteGuideDB.mode=="explore")
        assert(_G["ForeverSuite".."BetaDB"]==prior and prior.marker==17)
        assert(#(FS.runtimeErrors or {})==0)
    """)
    print("PASS: existing account, stock, hub and character guide survive 1.0.30 upgrade")


def check_exchange(lua):
    lua.execute("local FS=ForeverSuite; assert(not FS.GearCatalog and not FS.ProfessionCatalog and not FS.GatheringCatalog)")
    for suffix in ("_GearData", "_ProfessionData"):
        load_pack(lua, suffix)
    lua.execute("""
        local FS=ForeverSuite
        assert(FS.GearCatalog and FS.ProfessionCatalog and FS.GatheringCatalog)
        local gear,prof=FS.GearCatalog,FS.ProfessionCatalog
        assert(gear.build==prof.build)
        local items,links,recipes,trainers=0,0,0,0
        local counts={Boss=0,Vendor=0,Quest=0}
        local known={}
        for _,s in ipairs(gear.sources) do
            local key=s[1]..":"..s[5]
            assert(not known[key],key)
            known[key]=true
        end
        for id,row in pairs(gear.items) do
            assert(id>0 and row[1]>=0 and type(row[2])=="number" and #row[3]>0)
            items=items+1
            local seen={}
            for _,index in ipairs(row[3]) do
                local source=assert(gear.sources[index],id)
                assert(not seen[index],id)
                seen[index]=true
                counts[source[1]]=counts[source[1]]+1
                links=links+1
            end
        end
        for _ in pairs(prof.trainers) do trainers=trainers+1 end
        for _,skill in pairs(prof.professions) do
            for _,step in pairs(skill.ranks) do
                for _,id in ipairs(step[4]) do assert(prof.trainers[id],id) end
            end
            for _,recipe in ipairs(skill.recipes) do
                recipes=recipes+1
                for _,id in ipairs(recipe[9]) do assert(prof.trainers[id],id) end
            end
        end
        -- The old 6,147 count included 95 duplicate translations of the same links.
        assert(items>=3577 and links>=6052 and recipes>=2433 and trainers>=175)
        assert(counts.Boss>=774 and counts.Vendor>=2922 and counts.Quest>=2356)
        assert(prof.trainers[5502][1]=="Shylamiir")
        local names={}
        for _,s in ipairs(gear.sources) do
            if s[1]=="Boss" and s[5]==2791 then assert(s[3]=="The Vault") end
            if s[1]=="Vendor" then names[s[5]]=s[2] end
        end
        assert(known["Boss:2791"] and names[227]=="Mabel Solaj" and names[4175]=="Vinasia")
        -- Check resolved sources, since their numeric indices change on regeneration.
        local function hasSource(id,kind,entity)
            for _,index in ipairs(gear.items[id][3]) do
                local source=gear.sources[index]
                if source[1]==kind and (not entity or source[5]==entity) then return true end
            end
            return false
        end
        for _,id in ipairs({3230,6340,6604,9473,9639,9805,9815,273637}) do
            assert(hasSource(id,"Boss"),id)
        end
        assert(hasSource(10282,"Boss",2791))
        assert(hasSource(2117,"Vendor",836))
        assert(hasSource(273637,"Boss",2750))
        assert(prof.trainers[5566][1]=="Tannysa" and prof.trainers[5566][2]==1453)
        for tier=1,4 do
            local found=false
            for _,npc in ipairs(prof.professions[182].ranks[tier][4]) do
                if npc==5566 then found=true end
            end
            assert(found,tier)
        end
        local route=FS.modules.Professions:BuildProfessionRoute(393,225,300)
        local steps={}
        for _,r in ipairs(route.rows) do steps[r.text:match("^%d+") or "train"]=r.text end
        assert(steps["225"]:find("Feralas") and steps["250"]:find("255") and steps["280"]:find("Un'Goro"))
        print("PASS: unique item sources and English WoW Forever boss, vendor and trainer names")
    print("PASS: optional catalogs load on demand, source and trainer references resolve, Skinning route transitions match")
        local p=FS.modules.Profiles
        local code=assert(p:PreparePublicPreset("Eclipse",FS.version))
        assert(code:match("^FS1:") and p:ValidPublicPreset(FS.Extensions:Decode(code)))
        local post=assert(FS.Community:ThemePost(FS.Community.catalog[1]))
        assert(post:find("^ForeverSuiteTheme ") and FS.Community:ReadTheme(post))
    """)
    print("PASS: Companion data, Discord theme and FS1 preset exchange.")


def check_hud(lua):
    lua.execute("""
        ResetTest()
        local FS=ForeverSuite
        local H=FS.HUD
        local U=FS.modules.UnitFrames
        local p=assert(U.frames.player)
        assert(p.fsEclipseUnit and p.health:GetHeight()==23 and p.power:GetHeight()==13)
        assert(p.health.barTexture==H.eclipseArt.."Status.png" and H.eclipseArt:find("ForeverSuite",1,true))
        assert(p:GetAttribute("type1")=="target" and p:GetAttribute("type2")=="togglemenu")
        local health,maximum,secret=UnitHealth,UnitHealthMax,issecretvalue
        UnitHealth=function()return 7500 end; UnitHealthMax=function() return 10000 end
        U:RefreshUnit("player")
        assert(p.percent:GetText()=="75%",p.percent:GetText())
        FS.db.unitFrames.healthText="Missing"; U:RefreshUnit("player","UNIT_HEALTH")
        assert(p.percent:GetText()=="" and p.value:GetText():sub(1,1)=="-")
        local marker={}
        issecretvalue=function(v) return v==marker end
        UnitHealth=function() return marker end
        UnitHealthMax=function() return marker end
        FS.db.unitFrames.healthText="Default"
        TEST.combat=true
        U:RefreshUnit("player","UNIT_HEALTH")
        assert(p.health.value==marker and p.value:GetText()=="")
        TEST.combat=false
        UnitHealth,UnitHealthMax,issecretvalue=health,maximum,secret
        local n=FS.modules.Nameplates
        local d=FS.db.nameplates
        local f=n:CreateCanvas(UIParent)
        n:StyleCanvas(f,d); n:Paint(f,"target",true,0,d,true)
        assert(f.targetMark:IsShown())
        n:Paint(f,"target",false,0,d,true)
        assert(not f.targetMark:IsShown())
        local preview=FS.LayoutPresets:CreatePreview(UIParent)
        assert(preview.parts["Unit:player"].height==66)
        FS.LayoutPresets:Preview(preview,"Layout 1",1)
        assert(FS.Style.mapRim.fsAsset==H.eclipseArt.."Orbit.png")
        Minimap.SetMaskTexture=function(self,v) self.mask=v end
        FS.db.map.minimapStyle="Dark Fantasy"
        FS.Style:ApplyMinimapFrame(true)
        assert(FS.Style.mapRim.fsAsset==H.eclipseArt.."Square.png")
        FS.Style:ApplyMinimapFrame(false); assert(not FS.Style.mapRim:IsShown())
        local B=FS.modules.Bags
        TEST.data[1]={quality=0,price=10}; AddItem(1,1,3)
        B:ShowWindow(); assert(B.window.storageHeader.title and B.window.cells[1])
        local A=FS.modules.ActionBars
        for _,style in ipairs(A.styles) do
            FS.db.actionBars.style=style; A:ApplyAppearance()
            local s=assert(A.buttons[ActionButton1])
            assert(s.border.styleTexture.texture==H.eclipseArt.."Tile-"..A.art[style]..".png")
            assert(ActionButton1:GetAttribute("action")==1)
        end
        assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {},' | '))
    """)
    print("PASS: Unit bars, restricted health, target marker, layout preview, minimap modes, bags and action bindings.")


def check_catalog_provenance():
    import json
    from tempfile import TemporaryDirectory
    from pathlib import Path
    sys.path.insert(0, str(build.HERE.parent))
    from catalog_sources import BUILDS, english_name, read_export

    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        version = BUILDS[-1]
        dataset = "creature_details.enUS"
        path = folder / f"{version}-{dataset}.json"
        correct = dict(product="wowf", dataset="creature_details", clientBuild=version,
                       license="CC BY 4.0", locale="enUS")
        path.write_text(json.dumps({"meta": correct}))
        assert read_export(folder, version, dataset)["meta"] == correct
        for key, wrong in (("product","wow"), ("clientBuild","1.0"), ("dataset","quests"),
                           ("locale","koKR"), ("license","unknown")):
            path.write_text(json.dumps({"meta": {**correct, key: wrong}}))
            try:
                read_export(folder, version, dataset)
            except ValueError:
                continue
            raise AssertionError(f"Accepted wrong {key} for {dataset}")
    try:
        english_name({}, 1, "vendor")
    except ValueError:
        pass
    else:
        raise AssertionError("A missing English vendor name must stop generation")
    print("PASS: only matching WoW Forever exports and English names pass catalog validation")


def check_asset_filter():
    from tempfile import TemporaryDirectory
    from unittest.mock import patch
    from pathlib import Path

    with TemporaryDirectory() as tmp:
        base = Path(tmp).resolve()
        src = base / "source" / "ForeverSuite"
        allowed = {"Assets/Icon.png", "Assets/Fonts/Test.ttf", *build.FONT_NOTICES}
        private = {"Assets/.env", "Assets/Custom/description.md", "Assets/SavedVariables/synthetic.txt",
                   "Assets/Backup/synthetic.png", "Assets/unknown.txt", "Fonts/WTF/test.ttf",
                   "Assets/Menu/savedvariables/hidden.blp", "Assets/.local/hidden.png"}
        for name in allowed | private | {"Core/Init.lua"}:
            file = src / name
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_bytes(b"")
        (src / "ForeverSuite.toc").write_text("## Version: " + build.VERSION + "\nCore/Init.lua\n")
        with patch.object(build, "SOURCE", src.parent):
            dest = build.prepare(base / "out", "")
        staged = {p.relative_to(dest).as_posix() for p in dest.rglob("*") if p.is_file()}
        assert staged == allowed | {"Core/Init.lua", "ForeverSuite.toc"}, staged
    print("PASS: private files, backups and non-asset documents stay out of packages")


def check_archive():
    staged = {path.relative_to(build.STAGE).as_posix(): path for suffix in build.PACKS
              for path in (build.STAGE / ("ForeverSuite" + suffix)).rglob("*") if path.is_file()}
    for asset in ("Status", "Moon", "Seal", "Orbit", "Square", "Pointer", "Tile-Dock", "Tile-Floating",
                  "Tile-Gold", "Tile-Minimal", "Tray-Dock", "Tray-Minimal"):
        assert f"ForeverSuite/Assets/EclipseHUD/{asset}.png" in staged
    with zipfile.ZipFile(build.ARCHIVE) as archive:
        assert len(staged) == len(archive.namelist()) and set(staged) == set(archive.namelist())
        for name, path in staged.items():
            assert archive.read(name) == path.read_bytes(), name
    print(f"PASS: ZIP and stage match across {len(staged)} files.")


if __name__ == "__main__":
    check_asset_filter()
    check_catalog_provenance()
    check_archive()
    check_upgrade()
    account_test = (build.HERE / "tests_accountupgrade.lua").read_text(encoding="utf-8")
    for case, setup in (
        ("legacy account without profiles", "version=3"),
        ("unversioned account", "version=nil"),
        ("malformed profile manager", "version=3;manager=false"),
        ("malformed saved collection", "version=3;manager={saved=7,current=false}"),
        ("existing profile manager", "version=3;normal=true;manager={current='Main',saved={Main={}}}"),
        ("current account without profiles", "version=4"),
    ):
        load_before_login().execute(setup + "\n" + account_test)
        print("PASS: account login/logout, recovery and profile privacy -", case)
    runtime = load_package()
    print("PASS: Lua 5.1 stable startup, saved settings and /fs registration.")
    check_exchange(runtime)
    check_hud(runtime)

"""Run after build.py. Test only the isolated, packaged stable in the Lua 5.1 simulator."""
import build
from check_package import load_package, load_before_login, load_pack

load_before_login().execute((build.HERE / "tests_modulestartup.lua").read_text(encoding="utf-8"))

load_before_login().execute((build.HERE / "tests_upgrade.lua").read_text(encoding="utf-8"))

for module in ("spellicons", "units", "bars", "perfux", "micromenu", "plates", "platecycle", "plateinstaller", "plateproviders",
               "searchperf", "raidperf", "gearperf", "bagperf", "altprogress", "craftstock",
               "groups", "map", "gatherroutes", "routepreview", "chat", "auras", "meter", "hudfix", "privacyfix", "guideescape",
               "moduleactions", "moduleworld", "modulepanels", "modulematrix", "modulehandoff", "moduleintegrations", "idleextras", "background",
               "conflictflags", "conflictwindows", "firstconflicts", "conflictmodules", "wowupconflicts", "providerlabels",
               "disabledproviders", "disabledconflicts", "characterflags", "setupconflicts",
               "gearembed", "talentembed", "characterembed", "storageembed", "libraryroutes",
               "automationadapter", "trackeradapter", "tooltipadapter", "featureswitches",
               "quests", "questrefresh", "guidepreview", "guideroutes", "guideactivities", "guidetravel", "guidecatalog", "guide",
               "guidetracking", "guidedialogue", "guideauto", "dailynpc", "dailyfinder", "weeklyfinder", "xp", "swing", "feed",
               "storage", "sidebar", "bank", "transfer", "bankmoney", "bankbagslot", "banktabs",
               "guildbank", "guildtransfer",
               "ledger", "guildmoney", "guildicons", "guildtabs", "character", "characterkeys",
               "characterpages", "characterdata", "charactersets", "records", "standing", "tooltips",
               "paneltalents", "panelprofessions", "panelguild", "panelwardrobe", "panelspells", "panelcollections", "panelroutes",
               "workspace", "settingsindex", "startplaying", "overviewmodes", "quicklinks", "advancedforms", "modulemodes", "toolmodes", "dashboardmodes", "profilemodes",
               "profiles", "profiledata", "audit", "capacity", "tradingpanels", "explorepanels", "socialpanels",
               "plannerpanels", "macroicons", "finderpanels", "auctionpanel", "services", "windowlinks",
               "clockpanel", "sockets", "stablepanel", "addonlist", "channelpanel", "charter"):
    lua = load_package()
    if module in {"guidecatalog","guideauto"}:
        load_pack(lua,"_GuideData")
    elif module in {"gatherroutes", "routepreview"}:
        load_pack(lua,"_ProfessionData")
    elif module=="guide":
        lua.globals().LoadGuidePack = lambda: load_pack(lua,"_GuideData")
    source = (build.HERE / ("tests_" + module + ".lua")).read_text(encoding="utf-8")
    run = lua.eval("function(code,name) return assert(loadstring(code,name))() end")
    setup = "" if module=="libraryroutes" else "FS:ShowConfig()"
    run("ResetTest(); local FS=ForeverSuite; " + setup + "\n" + source, "@tests_" + module + ".lua")
    lua.execute("""
        local FS=ForeverSuite
        assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {},' | '))
    """)

local f=FS.window
local W=FS.Workspace
local A=FS.modules.ActionBars
local P=FS.GamePanels
FS:ShowWorkspacePage("library")
f.advancedMode:Click()
local groups={}
for i=3,#f.library.filters do
    assert(f.library.filters[i]:IsShown())
    f.library.filters[i]:Click()
    for _,tool in ipairs(f.library.matches) do
        assert(not groups[tool.id])
        groups[tool.id]=f.libraryFilter
    end
end
for _,tool in ipairs(W.tools) do assert(groups[tool.id],tool.id) end
assert(groups.spellbook=="Combat" and groups.talenttree=="Combat" and groups.roster=="Social")
assert(groups.professionbook=="World" and groups.collections=="World" and groups.Bank=="Gear")
f.library.filters[1]:Click()
f.basicMode:Click()
local oldName=UnitName
UnitName=function(unit,...) if unit=="player" then return "Wwwwwwwwwwww" end;return oldName(unit,...) end
local title=f.home.greeting
title.GetUnboundedStringWidth=function() return 510 end
FS:ShowWorkspacePage("tools")
assert(select(2,title:GetFont())==24)
UnitName=oldName
title.GetUnboundedStringWidth=nil
FS:RefreshConfig()
assert(select(2,title:GetFont())==30)
print("PASS: tool categories and long character name fit")

local function checkSettings()
    assert(f:IsShown() and f.section=="settings" and not f.embeddedPage and f.gameWindows:IsShown() and f.scrollOffset==0)
end
FS:ShowGameWindowSettings()
checkSettings()
f.gameWindows:Click()
assert(FS.db.extras.nativeWindows==false and not A.panelButtons.Spellbook:IsShown())
local count=0
for i,tool in ipairs(W.tools) do
    if tool.panel then
        count=count+1
        FS:ShowWorkspacePage("allTools")
        assert(not f.gameWindows:IsShown())
        FS:ScrollConfig(68+math.floor((i-1)/2)*104)
        local b=f.library.rows[(i-1)%16+1]
        assert(b.tool==tool and b.summary:GetText():find("Disabled"))
        b:Click()
        checkSettings()
        assert(not P.active and not FS.db.extras.nativeWindows)
    end
end
assert(count>=5)
FS:ShowWorkspacePage("tools")
SlashCmdList.FOREVERSUITEBETA("spellbook")
checkSettings()
FS:ShowWorkspacePage("modules")
local found
for _,entry in ipairs(FS.Beginner:FindSettings("FS2 game windows")) do
    if entry.row and entry.row.key=="nativeWindows" then found=true;entry.run() end
end
assert(found)
checkSettings()
assert(FS.Extensions:Undo())
assert(P:Enabled("Spellbook") and A.panelButtons.Spellbook:IsShown())
for _,name in ipairs({"Guild","Professions","Workbench"}) do
    FS:SetModuleEnabled(name,false)
    FS:ShowWorkspacePage("library")
    for _,tool in ipairs(W.tools) do
        if tool.panel==name or name=="Workbench" and tool.id=="journal" then
            W:OpenTool(tool)
            local settings=FS.Beginner.moduleWindow
            assert(f.embeddedPage==settings and settings.owner==name,name)
        end
    end
    FS:SetModuleEnabled(name,true)
end
FS.modules.Guild:Data().styleWindow=false
FS:ShowWorkspacePage("tools")
SlashCmdList.FOREVERSUITEBETA("roster")
assert(f.embeddedPage==FS.Beginner.moduleWindow and f.embeddedPage.owner=="Guild")
FS.modules.Guild:Data().styleWindow=true
TEST.combat=true; SlashCmdList.FOREVERSUITEBETA("roster");assert(not P.active)
TEST.combat=false; SlashCmdList.FOREVERSUITEBETA("roster");assert(P.active==P.views.Guild)
P.active:Close()
print("PASS: disabled windows, modules, search, undo, combat and alternate shortcut paths")

local function pass()
    FS:ShowConfig(); Drain()
    for _,name in ipairs(FS.window.moduleOrder) do
        FS:ShowWorkspacePage("modules")
        local card=FS.window.cards[name]
        local old=FS:IsModuleEnabled(name)
        card.toggle:Click(); Drain()
        assert(FS:IsModuleEnabled(name)~=old,name)
        card.card:Click(); Drain()
        FS:ShowWorkspacePage("modules")
        card.toggle:Click(); Drain()
        assert(FS:IsModuleEnabled(name)==old,name)
    end
    for _,cmd in ipairs({"","tools","status","diag","afk settings","theme","memory","backups","notifications","quick","search",
        "search item:999999","themes","guildprofiles","guild","stats","history","gearcheck","tooltips","dungeons","alts","compare",
        "recap","inventory","assistant","plates","bis","farm","visibility","dynamic","monitor","perf","lootfeed runs","lootfeed history",
        "lootfeed settings","lootfeed","talents","help","tour","addons","errors","setup","spellbook","talenttree","professions","collections","roster",
        "worldmap","questlog","contacts","friends","achievements","journal","calendar","macros","groups","pvp","gamemenu","channels","clock","addonlist","dashboard","widgets"}) do
        SlashCmdList.FOREVERSUITEBETA(cmd); Drain()
    end
end
pass(); pass()
local before=#TEST.frames
pass()
assert(#TEST.frames==before)
print("PASS: module toggles and slash commands reuse frames after warm-up")

local FS=ForeverSuiteBeta
local saved={setup={completed=true,betaIntroduced=true}}
for name,m in FS:EachModule() do
    if name~="Workbench" and m.key then saved[m.key]={enabled=false} end
end
ForeverSuiteBetaDB=saved
local external={Auctionator=true,CraftJournal=true,["DBM-Core"]=true,ForeverFishing=true,ForeverDungeonJournal=true,
    GSE=true,GSE_Actionbar=true,OpenMap=true,Platynator=true,Ronin=true,RXPGuides=true}
C_AddOns.DoesAddOnExist=function(name) return external[name]==true end
C_AddOns.IsAddOnLoaded=C_AddOns.DoesAddOnExist
C_AddOns.GetAddOnEnableState=function(name) return external[name] and 2 or 0 end
local changes=0
local function changed() changes=changes+1 end
C_AddOns.EnableAddOn=changed; C_AddOns.DisableAddOn=changed
C_CVar={GetCVar=function() return "1" end, SetCVar=changed}
OpenMapAPI={major=1, IsStitched=function() return false end, RegisterCallback=changed}
local arrow=CreateFrame("Frame",nil,UIParent)
local profile={disableArrow=false}
local rxp={settings={profile=profile},arrowFrame=arrow,DrawArrow=changed}
LibStub=setmetatable({},{__call=function() return {GetAddon=function(_,name) if name=="RXPGuides" then return rxp end end} end})
MainMenuExpBar=CreateFrame("Frame",nil,UIParent); MainMenuExpBar:SetAlpha(.57)
MinimapBorder=Minimap:CreateTexture(); MinimapBorder:SetAlpha(.66)
local button=CreateFrame("Button","ThirdPartyMinimapButton",Minimap)
button:SetSize(28,28); button:SetPoint("TOPLEFT",Minimap,"TOPLEFT",15,15)
local function fire(f,ev,...)
    f:GetScript("OnEvent")(f,ev,...)
end
fire(FS.Style.events,"ADDON_LOADED","ForeverSuiteBeta")
fire(FS.events,"ADDON_LOADED","ForeverSuiteBeta")
Drain()
fire(FS.Style.events,"PLAYER_ENTERING_WORLD"); fire(FS.WindowManager.events,"PLAYER_ENTERING_WORLD")
fire(FS.Compatibility.events,"PLAYER_ENTERING_WORLD")
Drain()
FS:ShowConfig(); Drain()
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {},' | '))
assert(not next(FS.modules.UnitFrames.frames),"Disabled unit frames allocated during login")
assert(not FS.Style.events:GetScript("OnUpdate"),"Unneeded style ticker at login")
for _,name in ipairs(FS.window.moduleOrder) do
    local m=FS.modules[name]
    assert(not FS:IsModuleEnabled(name) and not FS.window.cards[name].displayedEnabled,name)
    assert(not (m.window and m.window:IsShown()),name)
    if m.ticker then
        for event,v in pairs(m.events.events) do assert(not v or event=="PLAYER_REGEN_ENABLED",name.." "..event) end
        assert(not m.events:GetScript("OnUpdate"),name)
    end
end
assert(MainMenuExpBar:GetAlpha()==.57 and MinimapBorder:GetAlpha()==.66)
assert(button:GetParent()==Minimap and not profile.disableArrow)
assert(changes==0,changes)
print("PASS: cold start with every module switched off and external addons detected")

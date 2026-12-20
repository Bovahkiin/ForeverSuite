local _,FS=...
local P={names={"Layout 1","Minimal","Advanced","PvP","Questing","Immersive","Compact","Classic","Keep current"}}; FS.LayoutPresets=P
P.labels={["Layout 1"]="Standard",["Keep current"]="Keep my layout"}
P.descriptions={
    ["Layout 1"]="Balanced: player and target above centered bars, a smaller pet frame below player, chat left, minimap and quests right.",
    Compact="Player and target close to the centered bars, with more open space around the character.",
    Classic="Player and target near the upper-left corner, with navigation and quests on the right.",
    Minimal="Smaller frames and bars for compact screens.",
    Advanced="Separate positions for party, raid, focus, buffs and the quest tracker.",
    PvP="Player, target and focus close to the action bars, with buff reminders nearby.",
    Questing="Quest tracker, map and navigation grouped for leveling.",
    Immersive="Small frames around the edges leave more space around your character.",
    ["Keep current"]="Keep all current positions and sizes.",
}
local function copy(value)
    if type(value)~="table" then return value end
    local out={}; for k,v in pairs(value) do out[k]=copy(v) end; return out
end
function P:Valid(name) return self.descriptions[name]~=nil end
function P:Plan(name,w,h)
    if not self:Valid(name) or name=="Keep current" or not FS.Tools:Number(w) or not FS.Tools:Number(h) or w<640 or h<360 then return end
    local s=math.max(.6,math.min(1,w/2133.3333,h/1200)); local frames={}
    local function at(id,x,y,scale) frames[id]={x=w*x,y=h*y,scale=math.max(.6,math.min(1.4,s*(scale or 1)))} end
    at("Unit:player",-.164,.357); at("Unit:target",.164,.357); at("Unit:pet",-.18,.294,.75)
    at("Unit:focus",.164,.42,.85); at("UnitGroup:party",-.39,.50,.85); at("UnitGroup:raid",-.28,.59,.8)
    at("Minimap",.417,.825); at("QuestTracker",.397,.45)
    at("Clock",.417,.66,1.4); at("Waypoint",0,.82,1.1); at("ExperienceBar",0,.982,1.4)
    at("GearButton",.285,.107); at("AddonButtons",.34,.89); at("MainMenu",.35,.018); at("BagsBar",.14,.019)
    at("DamageMeterSessionWindow1",-.405,.94); at("DamageMeter",-.405,.94)
    if name=="Compact" or name=="Minimal" then
        at("Unit:player",-.10,.27,.85); at("Unit:target",.10,.27,.85); at("Unit:pet",-.115,.22,.65)
        at("Unit:focus",.10,.33,.75); at("QuestTracker",.41,.48,.85); at("Minimap",.43,.855,.85)
        at("Clock",.43,.717); at("Waypoint",0,.87)
        if name=="Minimal" then
            at("UnitGroup:party",-.43,.52,.68); at("UnitGroup:raid",-.40,.62,.68)
            at("QuestTracker",.425,.47,.74); at("Minimap",.445,.875,.75)
        end
    elseif name=="Classic" then
        at("Unit:player",-.36,.91); at("Unit:target",-.20,.91); at("Unit:pet",-.375,.85,.75)
        at("Unit:focus",-.20,.85,.85); at("UnitGroup:party",-.40,.67,.85)
    elseif name=="Advanced" then
        at("UnitGroup:party",-.37,.57,.95); at("UnitGroup:raid",-.28,.69,.95)
        at("Unit:focus",.165,.50); at("BuffReminder",0,.53); at("QuestTracker",.41,.46)
    elseif name=="PvP" then
        at("Unit:player",-.14,.42); at("Unit:target",.14,.42); at("Unit:pet",-.15,.35,.75)
        at("Unit:focus",.18,.54,.9); at("BuffReminder",0,.47); at("QuestTracker",.43,.46,.7)
    elseif name=="Questing" then
        at("QuestTracker",.39,.51,1.05); at("Minimap",.43,.84,.95)
        at("Waypoint",.14,.72,1.2); at("Clock",.43,.67,1.15)
    elseif name=="Immersive" then
        at("Unit:player",-.32,.31,.7); at("Unit:target",.32,.31,.7); at("Unit:pet",-.32,.24,.6)
        at("Unit:focus",.33,.39,.7); at("Minimap",.443,.881,.7); at("QuestTracker",.436,.48,.72)
        at("Clock",.443,.73,.8); at("Waypoint",0,.88,.8)
    end
    local bars={MultiBarRight={.489,.30},MultiBarLeft={.463,.30}}
    local native={}; for id,p in pairs(bars) do native[id]={x=p[1]*w,y=p[2]*h} end
    local base=(name=="Layout 1" and .136 or .08)*h; local gap=math.max(44,50*s)
    for id,row in pairs({MainActionBar=2,MainMenuBar=2,MultiBarBottomLeft=1,MultiBarBottomRight=0,PetActionBar=3,StanceBar=4}) do native[id]={x=id=="PetActionBar" and -.043*w or 0,y=base+row*gap} end
    if name~="Classic" then
        local y=math.max(frames["Unit:player"].y,native.PetActionBar.y+100)
        frames["Unit:player"].y=y; frames["Unit:target"].y=y; frames["Unit:pet"].y=y-78*s
    end
    local menu=FS.Layout.targets.MainMenu; local bags=FS.Layout.targets.BagsBar
    local mw=menu and menu.frame:GetWidth() or 570; local bw=bags and bags.frame:GetWidth() or 320; local pad=12*s
    frames.MainMenu.x=w/2-pad-mw*s/2; frames.BagsBar.x=w/2-pad*2-mw*s-bw*s/2
    native.ChatFrame1={x=-.39*w,y=.215*h}
    local meter=_G.DamageMeterSessionWindow1
    local meterHeight=meter and meter.GetHeight and meter:GetHeight()*(meter.GetScale and meter:GetScale() or 1) or 140*s
    local menuHeight=(menu and menu.frame:GetHeight() or 42)*(frames.MainMenu.scale or s)
    local meterY=frames.MainMenu.y+menuHeight/2+meterHeight/2+12*s
    native.DamageMeterSessionWindow1={x=frames.MainMenu.x,y=meterY}; native.DamageMeter=native.DamageMeterSessionWindow1
    return {frames=frames,native=native,width=w,height=h}
end
function P:NativeAvailable()
    return C_EditMode and type(C_EditMode.GetLayouts)=="function" and type(C_EditMode.SaveLayouts)=="function" and type(C_EditMode.SetActiveLayout)=="function"
        and Enum and Enum.EditModeLayoutType and FS.Tools:Number(Enum.EditModeLayoutType.Preset) and FS.Tools:Number(Enum.EditModeLayoutType.Character)
        and EditModePresetLayoutManager and type(EditModePresetLayoutManager.GetCopyOfPresetLayouts)=="function"
end
function P:BuildNative(name,plan)
    if not self:NativeAvailable() then return nil,"The game's layout system is unavailable. Use Keep current or disable game-bar layout." end
    local ok,raw=pcall(C_EditMode.GetLayouts)
    if not ok or type(raw)~="table" or type(raw.layouts)~="table" then return nil,"The game layout is not ready yet. Try again after loading." end
    local info=copy(raw); local presetType=Enum.EditModeLayoutType.Preset; local characterType=Enum.EditModeLayoutType.Character
    local presets=EditModePresetLayoutManager:GetCopyOfPresetLayouts()
    if type(presets)~="table" or not presets[1] or type(presets[1].systems)~="table" then return nil,"The game's default layout is not ready yet." end
    if not info.layouts[1] or info.layouts[1].layoutType~=presetType then
        local combined=copy(presets); for _,v in ipairs(info.layouts) do combined[#combined+1]=v end; info.layouts=combined
    end
    local previous=copy(info); local label="ForeverSuite "..name; local index; local count=0
    for i,v in ipairs(info.layouts) do
        if v.layoutType==characterType then count=count+1; if v.layoutName==label then index=i end end
    end
    local maximum=Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
    if not index and count>=maximum then return nil,"No free character game-layout slot. Free a slot or disable game-bar layout." end
    local layout=copy(presets[1]); layout.layoutName=label; layout.layoutType=characterType
    local matched=0
    for id,position in pairs(plan.native) do
        local frame=_G[id]
        if frame and FS.Tools:Number(frame.system) then
            for _,system in ipairs(layout.systems) do
                if system.system==frame.system and system.systemIndex==frame.systemIndex then
                    system.anchorInfo={point="CENTER",relativeTo="UIParent",relativePoint="BOTTOM",offsetX=position.x,offsetY=position.y}
                    system.isInDefaultPosition=false; matched=matched+1; break
                end
            end
        end
    end
    if matched==0 then return nil,"Game bars are not ready yet. Try again after loading or disable game-bar layout." end
    index=index or #info.layouts+1; info.layouts[index]=layout; info.activeLayout=index
    return {info=info,previous=previous,index=index,name=label}
end
function P:Prepare(name,native)
    if name=="Keep current" then return {keep=true} end
    local plan=self:Plan(name,UIParent:GetWidth(),UIParent:GetHeight())
    if not plan then return nil,"Choose a valid layout on a screen of at least 640 by 360 UI units." end
    if native then local data,reason=self:BuildNative(name,plan); if not data then return nil,reason end; plan.game=data end
    return plan
end
function P:Commit(name,plan)
    if not plan or InCombatLockdown() or FS.modules.Vendor.busy then return false end
    if plan.keep then return true end
    if plan.game then
        local g=plan.game; local ok,result=pcall(C_EditMode.SaveLayouts,g.info)
        if not ok or result==false then FS:Print("Could not save the game layout; no addon positions were changed."); return false end
        ok,result=pcall(C_EditMode.SetActiveLayout,g.index)
        if not ok or result==false then
            local restored,value=pcall(C_EditMode.SaveLayouts,g.previous)
            local active,activated=pcall(C_EditMode.SetActiveLayout,g.previous.activeLayout)
            if restored and value~=false and active and activated~=false then FS:Print("Could not activate the game layout; the previous layout was restored.")
            else FS.db.layout.previousNative=g.previous; FS:Print("Game layout activation failed. A copy of the previous game layout was retained in your profile data.") end
            return false
        end
    end
    local profiles=FS.modules.Profiles
    if profiles.Backup then profiles:Backup(FS.db.profiles.current,profiles:Snapshot(),"Before layout preset") end
    local db=FS.db.layout; db.previousPreset={frames=copy(db.frames),preset=db.preset,native=plan.game and plan.game.previous or nil}
    for id,p in pairs(plan.frames) do db.frames[id]=copy(p) end
    db.preset=name; db.nativePreset=plan.game and plan.game.name or nil
    FS.Layout:Collect()
    for id in pairs(plan.frames) do FS.Layout:ConstrainSaved(id) end
    FS.Layout:ApplyAll(); return true
end
-- The canvas is a visual mock-up of the actual ForeverSuite frames, without
-- copying live chat, character names, or game content into the setup screen.
local function previewText(parent,value,x,y,width,height,size,color,justify)
    local region=parent:CreateFontString(nil,"OVERLAY")
    region:SetFont(FS.font,size or 9,"OUTLINE"); region:SetText(value)
    region:SetTextColor(unpack(color or {.9,.93,.98,1})); region:SetJustifyH(justify or "LEFT")
    region:SetPoint("TOPLEFT",x,-y); region:SetWidth(width); region:SetHeight(height or (size or 9)+3)
    return region
end
local function previewRect(parent,x,y,width,height,color,layer)
    local region=parent:CreateTexture(nil,layer or "ARTWORK")
    region:SetColorTexture(unpack(color)); region:SetPoint("TOPLEFT",x,-y); region:SetSize(width,height)
    return region
end
local function previewIcon(parent,x,y,size,path,color)
    local region=parent:CreateTexture(nil,"ARTWORK")
    if path then region:SetTexture(path) else region:SetTexture("Interface\\Buttons\\WHITE8X8") end
    region:SetPoint("TOPLEFT",x,-y); region:SetSize(size,size)
    if color then region:SetVertexColor(unpack(color)) end
    return region
end
local function previewBar(parent,x,y,width,height,percent,color)
    previewRect(parent,x,y,width,height,{.025,.035,.05,1},"BACKGROUND")
    return previewRect(parent,x+1,y+1,math.max(1,(width-2)*(percent or 1)),height-2,color,"ARTWORK")
end
local function previewTitle(frame,title,width,accent,size)
    size=size or 8
    frame.label=previewText(frame,title,6,2,width-12,size+5,size,accent)
end
local function stylePreviewPart(frame,accent)
    FS.HUD:Skin(frame); frame:EnableMouse(false)
    frame:SetBackdropColor(.018,.027,.04,.96)
    frame:SetBackdropBorderColor(accent[1],accent[2],accent[3],.95)
    frame.rail=frame:CreateTexture(nil,"OVERLAY")
    frame.rail:SetColorTexture(accent[1],accent[2],accent[3],.9); frame.rail:SetWidth(2)
    frame.rail:SetPoint("TOPLEFT",1,-15); frame.rail:SetPoint("BOTTOMLEFT",1,1)
end
local function unitPreview(frame,title,accent,health,class)
    previewTitle(frame,title,frame:GetWidth(),accent)
    previewIcon(frame,7,20,30,"Interface\\Icons\\INV_Misc_QuestionMark")
    previewText(frame,class or "Level 40 Mage",42,19,frame:GetWidth()-50,12,8,{.72,.8,.9,1})
    previewBar(frame,42,35,frame:GetWidth()-50,9,health,{.16,.72,.37,1})
    previewText(frame,"100%",frame:GetWidth()-43,33,36,12,7,{1,1,1,1},"RIGHT")
    previewBar(frame,42,48,frame:GetWidth()-50,5,.72,{.16,.42,.9,1})
end
local function groupPreview(frame,title,accent,rows)
    previewTitle(frame,title,frame:GetWidth(),accent)
    local rowHeight=(frame:GetHeight()-16)/rows
    for i=1,rows do
        local top=15+(i-1)*rowHeight
        previewText(frame,(i==1 and "Lerhick" or "Ally "..i),6,top+1,frame:GetWidth()-12,10,7,{.88,.92,.98,1})
        previewBar(frame,6,top+11,frame:GetWidth()-12,5,(.7+i%3*.08),{.18,.7,.38,1})
    end
end
local function minimapPreview(frame,title,accent)
    previewTitle(frame,title,frame:GetWidth(),accent)
    local width,height=frame:GetWidth()-4,frame:GetHeight()-19
    previewRect(frame,2,16,width,height,{.24,.29,.2,1},"BACKGROUND")
    -- Terrain patches and roads create a map-like view even when the preview
    -- runs without a map texture loaded by the game client.
    for i=1,7 do
        local patch=previewRect(frame,4+(i*37)%(math.max(8,width-34)),20+(i*29)%(math.max(8,height-30)),24+(i%3)*8,15+(i%2)*9,
            i%2==0 and {.42,.38,.23,.55} or {.17,.34,.22,.62},"ARTWORK")
        if patch.SetRotation then patch:SetRotation((i%3-1)*.35) end
    end
    for i=1,3 do
        local road=previewRect(frame,8+i*26,24+i*17,math.max(12,width*.55),2,{.76,.64,.39,.78},"ARTWORK")
        if road.SetRotation then road:SetRotation(i*.32) end
    end
    previewIcon(frame,width*.57, height*.48,14,"Interface\\Minimap\\MinimapArrow",{1,.88,.25,1})
    previewIcon(frame,width*.28, height*.28,10,"Interface\\Buttons\\WHITE8X8",{.25,.78,1,1})
    previewIcon(frame,width*.74, height*.72,9,"Interface\\Buttons\\WHITE8X8",{1,.36,.19,1})
end
local function questPreview(frame,title,accent)
    previewTitle(frame,title,frame:GetWidth(),accent,18)
    previewText(frame,"[14] Ride to Orgrimmar",7,29,frame:GetWidth()-14,14,10,{1,.8,.12,1})
    previewText(frame,"• Buy a wind rider from Devrak",12,49,frame:GetWidth()-19,14,9,{.9,.92,.96,1})
    previewText(frame,"• Bring the message to Thrall",12,67,frame:GetWidth()-19,14,9,{.9,.92,.96,1})
    previewText(frame,"[15] Beasts of Thunder Ridge",7,91,frame:GetWidth()-14,14,10,{1,.8,.12,1})
    previewText(frame,"• 5/5 Rough Lizard Hide",12,111,frame:GetWidth()-19,14,9,{.28,.88,.48,1})
    previewBar(frame,12,132,frame:GetWidth()-24,4,.78,{.18,.72,.38,1})
end
local function chatPreview(frame,title,accent)
    previewTitle(frame,title,frame:GetWidth(),accent)
    local lines={
        {{"[Guild] ",.36,.74,.98},{"Ready for the run?",.95,.95,.98}},
        {{"[Loot Totem] ",.95,.67,.25},{"yep, on my way",.9,.93,.98}},
        {{"[Hersen Loos] ",.95,.48,.72},{"meet at the inn",.9,.93,.98}},
        {{"[System] ",.98,.83,.18},{"You receive 2 Silver",.9,.93,.98}},
    }
    for i,line in ipairs(lines) do
        local region=frame:CreateFontString(nil,"OVERLAY"); region:SetFont(FS.font,8,"OUTLINE")
        region:SetPoint("TOPLEFT",7,-18-(i-1)*14); region:SetWidth(frame:GetWidth()-14); region:SetHeight(12)
        region:SetJustifyH("LEFT"); region:SetTextColor(line[1][2],line[1][3],line[1][4],1)
        region:SetText(line[1][1]..line[2][1])
    end
    previewRect(frame,5,frame:GetHeight()-12,frame:GetWidth()-10,7,{.03,.04,.06,1},"ARTWORK")
    previewText(frame,"Type a message…",9,frame:GetHeight()-12,frame:GetWidth()-18,8,6,{.54,.63,.72,1})
end
local function meterPreview(frame,title,accent)
    previewTitle(frame,"DAMAGE DONE",frame:GetWidth(),accent)
    previewText(frame,"1. Loot Totem",8,19,frame:GetWidth()-16,13,9,{.94,.96,1,1})
    previewText(frame,"31   (0.0)",frame:GetWidth()-92,19,82,13,8,{1,.83,.2,1},"RIGHT")
    previewBar(frame,8,36,frame:GetWidth()-16,6,.78,accent)
    previewText(frame,"2. Hersen Loos",8,48,frame:GetWidth()-16,13,8,{.87,.9,.96,1})
    previewBar(frame,8,64,frame:GetWidth()-16,5,.46,{.42,.58,.82,1})
end
local function actionBarPreview(frame,title,accent,menu)
    previewTitle(frame,title,frame:GetWidth(),accent)
    local icons={"Ability_Warrior_BattleShout","Spell_Nature_Lightning","Ability_Shaman_Stormstrike","Ability_Rogue_Sprint",
        "Spell_Nature_HealingWaveGreater","Ability_Hunter_AimedShot","Spell_Fire_FlameBolt","Spell_Shadow_ShadowBolt",
        "Spell_Holy_FlashHeal","Spell_Frost_FrostBolt","Ability_Druid_CatForm","INV_Misc_QuestionMark"}
    local count=menu and 13 or 12; local gap=2; local top=menu and 5 or 14
    local size=math.max(10,math.min(menu and 34 or 42,(frame:GetWidth()-(count+1)*gap)/count))
    for i=1,count do
        local x=gap+(i-1)*(size+gap)
        local slot=CreateFrame("Frame",nil,frame,"BackdropTemplate"); FS.HUD:Skin(slot); slot:EnableMouse(false)
        slot:SetSize(size,size); slot:SetPoint("TOPLEFT",x,-top); slot:SetBackdropColor(.035,.045,.06,1)
        slot:SetBackdropBorderColor(.5,.4,.24,.9)
        previewIcon(slot,2,2,size-4,"Interface\\Icons\\"..icons[(i-1)%#icons+1])
        if not menu then previewText(slot,tostring(i%10),size-11,1,10,10,6,{1,1,1,1},"RIGHT") end
    end
end
local function gameMenuPreview(frame,accent)
    previewRect(frame,4,8,frame:GetWidth()-8,frame:GetHeight()-16,{.035,.045,.06,1},"BACKGROUND")
    previewTitle(frame,"Game Menu Bar",frame:GetWidth(),accent,22)
    frame.label:ClearAllPoints(); frame.label:SetPoint("CENTER")
    frame.label:SetJustifyH("CENTER")
end
local function bagsPreview(frame,title,accent)
    previewTitle(frame,title,frame:GetWidth(),accent)
    local icons={"INV_Misc_Bag_10_Black","INV_Misc_Bag_08","INV_Misc_Bag_09","INV_Misc_Bag_10_Black","INV_Misc_Bag_08","INV_Misc_Bag_09"}
    local size=math.min(36,(frame:GetWidth()-14)/#icons-3)
    for i,path in ipairs(icons) do
        local x=5+(i-1)*(size+2)
        previewRect(frame,x,16,size,size,{.035,.045,.06,1},"BACKGROUND")
        previewIcon(frame,x+2,18,size-4,"Interface\\Icons\\"..path)
    end
end
local function xpPreview(frame,title,accent)
    previewTitle(frame,title,frame:GetWidth(),accent)
    previewBar(frame,4,18,frame:GetWidth()-8,8,.68,{.22,.72,.95,1})
    previewText(frame,"Level 40  •  68%",4,28,frame:GetWidth()-8,11,7,{.95,.96,1,1},"CENTER")
end
local function waypointPreview(frame,title,accent,theme)
    previewTitle(frame,title,frame:GetWidth(),accent)
    previewIcon(frame,8,20,26,FS.Themes:Asset(theme or FS.Themes:Current() or 1,"Arrow"))
    previewText(frame,"Quest destination",40,19,frame:GetWidth()-46,12,8,{.96,.97,1,1})
    previewText(frame,"150 yd  •  NE",40,32,frame:GetWidth()-46,11,7,accent)
end
local function simplePreview(frame,title,accent,kind,theme)
    previewTitle(frame,title,frame:GetWidth(),accent)
    if kind=="buffs" then
        for i=1,3 do
            previewIcon(frame,6+(i-1)*31,17,25,"Interface\\Icons\\"..({"Spell_Nature_Regeneration","Spell_Holy_MindVision","Ability_Warrior_BattleShout"})[i])
            previewText(frame,(60-i*12).."s",7+(i-1)*31,40,25,9,6,{1,.85,.2,1},"CENTER")
        end
    elseif kind=="clock" then
        previewText(frame,"01:24",5,17,frame:GetWidth()-10,20,13,{1,.88,.55,1},"CENTER")
    elseif kind=="gear" then
        previewIcon(frame,6,17,26,"Interface\\Icons\\INV_Chest_Cloth_17")
        previewText(frame,"Gear  98%",38,20,frame:GetWidth()-42,14,9,{.9,.94,.98,1})
    elseif kind=="addons" then
        for i=1,4 do previewIcon(frame,6+(i-1)*30,18,22,"Interface\\Icons\\INV_Misc_Gear_01",{.58+i*.08,.78,.95,1}) end
    end
end
function P:CreatePreview(parent)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate"); FS.HUD:Skin(f); f:SetSize(712,400); f:EnableMouse(false); f:SetClipsChildren(true); f.parts={}
    local items={
        {"Player","Unit:player",282,68,"unitPlayer"},{"Target","Unit:target",282,68,"unitTarget"},
        {"Pet","Unit:pet",220,58,"unitPet"},{"Focus","Unit:focus",220,58,"unitFocus"},
        {"Party","UnitGroup:party",190,100,"party"},{"Raid","UnitGroup:raid",170,190,"raid"},
        {"Map","Minimap",256,256,"minimap"},{"Quests","QuestTracker",300,240,"quests"},
        {"Chat","ChatFrame1",410,210,"chat"},{"Meter","DamageMeterSessionWindow1",405,140,"meter"},
        {"Main menu","MainMenu",570,42,"menu"},{"Bags","BagsBar",320,42,"bags"},
        {"XP","ExperienceBar",790,30,"xp"},{"Buffs","BuffReminder",246,52,"buffs"},
        {"Waypoint","Waypoint",250,50,"waypoint"},{"Action bar","MainActionBar",560,56,"actions"},
        {"Bar 2","MultiBarBottomLeft",560,54,"actions2"},{"Bar 3","MultiBarBottomRight",560,54,"actions3"},
        {"Clock","Clock",145,34,"clock"},{"Addons","AddonButtons",140,44,"addons"},
        {"Gear","GearButton",150,42,"gear"},
    }
    for _,item in ipairs(items) do
        local b=CreateFrame("Frame",nil,f,"BackdropTemplate"); b:SetSize(item[3],item[4]); stylePreviewPart(b,{.12,.72,.86})
        local visual=CreateFrame("Frame",nil,b); visual:SetSize(item[3],item[4]); visual:SetPoint("CENTER"); visual:EnableMouse(false); visual:SetClipsChildren(true)
        b.visual=visual
        if item[5]=="unitPlayer" then unitPreview(visual,"Player",{.12,.72,.86},.86,"Level 40 Mage")
        elseif item[5]=="unitTarget" then unitPreview(visual,"Target",{.92,.34,.3},.63,"Level 41 Ogre")
        elseif item[5]=="unitPet" then unitPreview(visual,"Pet",{.4,.78,.48},.76,"Raven  •  Happy")
        elseif item[5]=="unitFocus" then unitPreview(visual,"Focus",{.56,.63,.9},.71,"Enemy  •  Focus")
        elseif item[5]=="party" then groupPreview(visual,"Party",{.12,.72,.86},4)
        elseif item[5]=="raid" then groupPreview(visual,"Raid group",{.12,.72,.86},8)
        elseif item[5]=="minimap" then minimapPreview(visual,"Minimap",{.12,.72,.86})
        elseif item[5]=="quests" then questPreview(visual,"Quest Objectives",{.95,.72,.22})
        elseif item[5]=="chat" then chatPreview(visual,"General  |  Combat Log",{.12,.72,.86})
        elseif item[5]=="meter" then meterPreview(visual,"Meter",{.12,.72,.86})
        elseif item[5]=="menu" then gameMenuPreview(visual,{.85,.65,.3})
        elseif item[5]=="bags" then bagsPreview(visual,"",{.85,.65,.3})
        elseif item[5]=="xp" then xpPreview(visual,"Experience",{.12,.72,.86})
        elseif item[5]=="buffs" then simplePreview(visual,"Buff reminders",{.15,.82,.57},"buffs")
        elseif item[5]=="waypoint" then waypointPreview(visual,"Navigation",{.12,.72,.86})
        elseif item[5]=="actions" then actionBarPreview(visual,"",{.12,.72,.86},false)
        elseif item[5]=="actions2" then actionBarPreview(visual,"",{.3,.68,.94},false)
        elseif item[5]=="actions3" then actionBarPreview(visual,"",{.8,.56,.27},false)
        elseif item[5]=="clock" then simplePreview(visual,"",{.95,.72,.3},"clock")
        elseif item[5]=="addons" then simplePreview(visual,"",{.12,.72,.86},"addons")
        elseif item[5]=="gear" then simplePreview(visual,"",{.95,.72,.3},"gear") end
        b.label=visual.label
        f.parts[item[2]]={frame=b,width=item[3],height=item[4],kind=item[5]}
    end
    f.notice=FS.HUD:Label(f,"Choose a layout to preview how your ForeverSuite frames will be arranged.",40,-160,632)
    f.notice:SetJustifyH("CENTER"); f.notice:SetTextColor(.82,.88,.95,1); f:Hide(); return f
end
function P:CurrentPlan(width,height)
    local plan=self:Plan("Layout 1",width,height)
    if not plan then return nil end
    local saved=FS.db.layout.frames or {}
    local aliases={ChatFrame1="Chat"}
    local function currentPosition(id,frame)
        if saved[id] then return copy(saved[id]) end
        if aliases[id] and saved[aliases[id]] then return copy(saved[aliases[id]]) end
        if not frame or not frame.GetCenter then return end
        local x,y=frame:GetCenter()
        local ratio=frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
        if not FS.Tools:Number(x) or not FS.Tools:Number(y) then return end
        return {x=x*ratio-UIParent:GetWidth()/2,y=y*ratio,scale=frame:GetScale()}
    end
    for id in pairs(plan.frames) do
        local target=FS.Layout.targets[id]
        local position=currentPosition(id,target and target.frame)
        if position then plan.frames[id]=position end
    end
    for id in pairs(plan.native) do
        local target=FS.Layout.targets[id]
        local position=currentPosition(id,target and target.frame or _G[id])
        if position then plan.native[id]=position end
    end
    return plan
end
function P:Preview(frame,name,theme,barScale)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local plan=name=="Keep current" and self:CurrentPlan(w,h) or self:Plan(name,w,h)
    local height=712*math.max(.40,math.min(.70,h/w)); frame:SetHeight(height)
    local inset=10; local areaWidth=frame:GetWidth()-inset*2; local areaHeight=height-inset*2
    local accent={FS.Themes:Accent(theme)}
    frame.notice:SetShown(not plan)
    for id,item in pairs(frame.parts) do
        local p=plan and (plan.frames[id] or plan.native[id]); local b=item.frame; b:SetShown(p~=nil)
        if p then
            local ratio=712/w; local scale=p.scale or math.max(.6,math.min(1,w/2133.3333,h/1200))
            local chosenScale=(id=="MainActionBar" or id=="MultiBarBottomLeft" or id=="MultiBarBottomRight") and (barScale or 1) or 1
            local boxWidth=math.min(areaWidth,math.max(6,item.width*scale*ratio*chosenScale))
            local boxHeight=math.min(areaHeight,math.max(5,item.height*scale*ratio*chosenScale))
            b:SetSize(boxWidth,boxHeight)
            b.visual:SetSize(item.width,item.height); b.visual:SetScale(scale*ratio*chosenScale)
            b.visual:ClearAllPoints(); b.visual:SetPoint("CENTER")
            local centerX=inset+(p.x+w/2)/w*areaWidth
            local centerY=inset+p.y/h*areaHeight
            centerX=math.max(inset+boxWidth/2,math.min(frame:GetWidth()-inset-boxWidth/2,centerX))
            centerY=math.max(inset+boxHeight/2,math.min(height-inset-boxHeight/2,centerY))
            b:ClearAllPoints(); b:SetPoint("CENTER",frame,"BOTTOMLEFT",centerX,centerY)
            if b.label then b.label:SetTextColor(.9,.93,.98,1) end
            if b.rail then b.rail:SetColorTexture(accent[1],accent[2],accent[3],.9) end
            b:SetBackdropBorderColor(accent[1],accent[2],accent[3],.95)
        end
    end
end
function P:PreviewSettings(frame,incoming,maxHeight)
    if not frame or type(incoming)~="table" then return false end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local presetName=type(incoming.layout)=="table" and incoming.layout.preset
    local plan=(presetName and self:Valid(presetName) and presetName~="Keep current")
        and self:Plan(presetName,w,h) or self:Plan("Layout 1",w,h)
    if not plan then return false end
    local saved=type(incoming.layout)=="table" and type(incoming.layout.frames)=="table" and incoming.layout.frames or nil
    if saved then
        local aliases={ChatFrame1="Chat"}
        for id in pairs(plan.frames) do
            if type(saved[id])=="table" and FS.Tools:Number(saved[id].x) and FS.Tools:Number(saved[id].y) then
                plan.frames[id]=copy(saved[id])
            end
        end
        for id in pairs(plan.native) do
            local src=saved[id] or (aliases[id] and saved[aliases[id]])
            if type(src)=="table" and FS.Tools:Number(src.x) and FS.Tools:Number(src.y) then
                plan.native[id]=copy(src)
            end
        end
    end
    local uf=type(incoming.unitFrames)=="table" and incoming.unitFrames or nil
    if uf then
        local ufScale=FS.Tools:Number(uf.scale) and uf.scale or 1
        for _,pair in ipairs({{"Unit:player","player"},{"Unit:target","target"},{"Unit:pet","pet"},
            {"Unit:focus","focus"},{"UnitGroup:party","party"},{"UnitGroup:raid","raid"}}) do
            local id,key=pair[1],pair[2]
            if not (saved and saved[id]) and type(uf[key])=="table" and FS.Tools:Number(uf[key].x) and FS.Tools:Number(uf[key].y) then
                plan.frames[id]={x=uf[key].x,y=uf[key].y,scale=ufScale}
            end
        end
    end
    local theme=FS.Themes:Current()
    local themeName=type(incoming.appearance)=="table" and incoming.appearance.theme
    if type(themeName)=="string" then
        for i,name in ipairs(FS.Themes.names) do if name==themeName then theme=i; break end end
    end
    local barScale=type(incoming.actionBars)=="table" and FS.Tools:Number(incoming.actionBars.scale) and incoming.actionBars.scale or 1
    local canvasWidth=frame:GetWidth()
    if not FS.Tools:Number(canvasWidth) or canvasWidth<100 then canvasWidth=712 end
    local height=canvasWidth*math.max(.34,math.min(.56,h/math.max(1,w)))
    if FS.Tools:Number(maxHeight) and maxHeight>100 then height=math.min(height,maxHeight) end
    frame:SetHeight(height)
    local inset=10; local areaWidth=canvasWidth-inset*2; local areaHeight=height-inset*2
    local accent={FS.Themes:Accent(theme)}
    frame.notice:SetShown(false)
    for id,item in pairs(frame.parts) do
        local p=plan.frames[id] or plan.native[id]; local b=item.frame; b:SetShown(p~=nil)
        if p then
            local ratio=math.min(canvasWidth/w,height/h)
            local scale=p.scale or math.max(.6,math.min(1,w/2133.3333,h/1200))
            local chosenScale=(id=="MainActionBar" or id=="MultiBarBottomLeft" or id=="MultiBarBottomRight") and barScale or 1
            local boxWidth=math.min(areaWidth,math.max(6,item.width*scale*ratio*chosenScale))
            local boxHeight=math.min(areaHeight,math.max(5,item.height*scale*ratio*chosenScale))
            b:SetSize(boxWidth,boxHeight)
            b.visual:SetSize(item.width,item.height); b.visual:SetScale(scale*ratio*chosenScale)
            b.visual:ClearAllPoints(); b.visual:SetPoint("CENTER")
            local centerX=inset+(p.x+w/2)/w*areaWidth
            local centerY=inset+p.y/h*areaHeight
            centerX=math.max(inset+boxWidth/2,math.min(canvasWidth-inset-boxWidth/2,centerX))
            centerY=math.max(inset+boxHeight/2,math.min(height-inset-boxHeight/2,centerY))
            b:ClearAllPoints(); b:SetPoint("CENTER",frame,"BOTTOMLEFT",centerX,centerY)
            if b.label then b.label:SetTextColor(.9,.93,.98,1) end
            if b.rail then b.rail:SetColorTexture(accent[1],accent[2],accent[3],.9) end
            b:SetBackdropBorderColor(accent[1],accent[2],accent[3],.95)
        end
    end
    return true
end

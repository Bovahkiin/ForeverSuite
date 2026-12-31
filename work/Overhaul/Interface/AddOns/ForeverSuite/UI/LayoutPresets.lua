local _,FS=...
local P={names={"Layout 1","Minimal","Advanced","PvP","Questing","Immersive","Compact","Classic","Keep current"}}; FS.LayoutPresets=P
P.labels={["Layout 1"]="Standard",["Keep current"]="Keep my layout"}
P.descriptions={
    ["Layout 1"]="Balanced: player and target above centered bars, a smaller pet frame below player, chat left, minimap and quests right.",
    Compact="Player and target close to the centered bars, with more open space around the character.",
    Classic="Player and target near the upper-left corner, with navigation and quests on the right.",
    Minimal="Compact unit frames beside the action bars, groups on the left and reminders on the right.",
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
    at("Clock",.417,.66,1.4); at("Waypoint",0,.82,1.1); at("ExperienceBar",0,.968,1.15)
    at("AddonButtons",.34,.89); at("LootFeed",-.40,.865,.84)
    if name=="Minimal" then
        -- Keep the middle clear even when focus, pets and reminders are active.
        local side=math.max(.2125, math.min(.25,310/w))
        at("Unit:player",-side,.17,.92); at("Unit:target",side,.17,.92)
        at("Unit:pet",-side,.10,.83); at("Unit:targettarget",side,.10,.83)
        at("Unit:focus",side,.24,.83)
        at("UnitGroup:party",-.44,.77); at("UnitGroup:raid",-.3675,.77,.92)
        at("LootFeed",-.41,.51,.83); at("ExperienceBar",0,.975,.83)
        at("Minimap",.4275,.88,.83); at("Clock",.4275,.75)
        at("Waypoint",.4275,.70,.83); at("BuffReminder",.4275,.64,.83)
        at("QuestTracker",.38,.39,.83)
    elseif name=="Compact" then
        at("Unit:player",-.10,.27,.85); at("Unit:target",.10,.27,.85); at("Unit:pet",-.115,.22,.65)
        at("Unit:focus",.10,.33,.75); at("QuestTracker",.41,.48,.85); at("Minimap",.43,.855,.85)
        at("Clock",.43,.717); at("Waypoint",0,.87)
    elseif name=="Classic" then
        at("LootFeed",-.40,.40,.80)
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
    frames.SwingTimer={x=0,y=base+4*gap+56*s,scale=s}
    for id,row in pairs({MainActionBar=2,MainMenuBar=2,MultiBarBottomLeft=1,MultiBarBottomRight=0,PetActionBar=3,StanceBar=4}) do native[id]={x=id=="PetActionBar" and -.043*w or 0,y=base+row*gap} end
    if name~="Classic" and name~="Minimal" then
        local y=math.max(frames["Unit:player"].y,native.PetActionBar.y+100)
        frames["Unit:player"].y=y; frames["Unit:target"].y=y; frames["Unit:pet"].y=y-78*s
    end
    local menu=FS.Layout.targets.MainMenu; local bags=FS.Layout.targets.BagsBar
    local mw=menu and menu.frame:GetWidth() or 610; local bw=bags and bags.frame:GetWidth() or 320
    local pad=math.max(12,18*s)
    local menuHeight=(menu and menu.frame:GetHeight() or 36)*s
    local rowY=pad+math.max(menuHeight,(bags and bags.frame:GetHeight() or 42)*s)/2
    frames.MainMenu={x=w/2-pad-mw*s/2,y=rowY,scale=s}
    frames.BagsBar={x=w/2-pad*2-mw*s-bw*s/2,y=rowY,scale=s}
    frames.GearButton={x=frames.BagsBar.x-bw*s/2-pad-58*s,y=rowY,scale=s}
    -- Chat belongs to Edit Mode. Keep the input box clear of the lower edge.
    local cw=ChatFrame1 and ChatFrame1:GetWidth() or 390
    local ch=ChatFrame1 and ChatFrame1:GetHeight() or 180
    native.ChatFrame1={x=-w/2+cw/2+32,y=ch/2+40,scale=1}
    local target=FS.Layout.targets["DamageMeter:1"]
    local meter=target and target.frame or _G.DamageMeterSessionWindow1
    local meterWidth=(meter and meter:GetWidth() or 400)*s
    local meterHeight=(meter and meter:GetHeight() or 180)*s
    local meterX=w/2-pad-meterWidth/2
    local meterY=rowY+menuHeight/2+pad+meterHeight/2
    frames["DamageMeter:1"]={x=meterX,y=meterY,scale=s}
    native.DamageMeterSessionWindow1={x=meterX,y=meterY,scale=s}
    native.DamageMeter=native.DamageMeterSessionWindow1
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
    local previous=copy(info); local label="FS Beta "..name; local index; local count=0
    for i,v in ipairs(info.layouts) do
        if v.layoutType==characterType then count=count+1; if v.layoutName==label then index=i end end
    end
    local maximum=Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
    if not index and count>=maximum then return nil,"No free character game-layout slot. Free a slot or disable game-bar layout." end
    local layout=copy(presets[1]); layout.layoutName=label; layout.layoutType=characterType
    local matched,chatMatched=0,false
    for id,position in pairs(plan.native) do
        local frame=_G[id]
        if frame and FS.Tools:Number(frame.system) then
            for _,system in ipairs(layout.systems) do
                if system.system==frame.system and system.systemIndex==frame.systemIndex then
                    system.anchorInfo={point="CENTER",relativeTo="UIParent",relativePoint="BOTTOM",offsetX=position.x,offsetY=position.y}
                    if id=="ChatFrame1" then chatMatched=true end
                    system.isInDefaultPosition=false; matched=matched+1; break
                end
            end
        end
    end
    if matched==0 then return nil,"Game bars are not ready yet. Try again after loading or disable game-bar layout." end
    index=index or #info.layouts+1; info.layouts[index]=layout; info.activeLayout=index
    return {info=info,previous=previous,index=index,name=label,chatMatched=chatMatched}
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
    if profiles.Backup then profiles:Backup(FS.db.profiles.current,nil,"Before layout preset") end
    local db=FS.db.layout; db.previousPreset={frames=copy(db.frames),links=copy(db.links),viewport=db.viewport,preset=db.preset,native=plan.game and plan.game.previous or nil}
    db.links={}
    db.viewport={width=plan.width,height=plan.height}
    if plan.game and plan.game.chatMatched then db.frames.Chat=nil end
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
local function stylePreviewPart(frame,accent)
    FS.HUD:Skin(frame); frame:EnableMouse(false)
    local p=FS.Themes:Palette()
    frame:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.95)
    frame:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],.9)
end
local function actionBarPreview(frame)
    frame.tiles={}
    local count=12; local gap=3
    local size=math.max(12,math.min(40,(frame:GetWidth()-(count+1)*gap)/count))
    local top=math.max(4,(frame:GetHeight()-size)/2)
    for i=1,count do
        local x=gap+(i-1)*(size+gap)
        local slot=CreateFrame("Frame",nil,frame,"BackdropTemplate"); slot:EnableMouse(false)
        slot:SetSize(size,size); slot:SetPoint("TOPLEFT",x,-top)
        local icon=previewIcon(slot,2,2,size-4,FS.HUDSamples:ActionIcon(i))
        icon:SetTexCoord(.07,.93,.07,.93)
        slot.icon=icon; frame.tiles[i]=slot
        local key=i==10 and "0" or i==11 and "-" or i==12 and "=" or tostring(i)
        previewText(slot,key,size-13,2,11,10,7,{1,1,1,1},"RIGHT")
    end
end
local function gameMenuPreview(frame,accent)
    local names={"Character","Professions","Spells","Talents","Legacy","Quests","Guild","Social","Groups","PVP","Collections","Map","Store","Help","Menu"}
    local count=#names; local gap=4
    local size=math.max(16,math.min(32,(frame:GetWidth()-(count+1)*gap)/count))
    local totalW=count*size+(count-1)*gap
    local startX=math.max(4,(frame:GetWidth()-totalW)/2)
    local top=math.max(4,(frame:GetHeight()-size)/2)
    frame.menuIcons={}
    for i,name in ipairs(names) do
        local icon=frame:CreateTexture(nil,"ARTWORK")
        icon:SetPoint("TOPLEFT",startX+(i-1)*(size+gap),-top); icon:SetSize(size,size)
        FS:SetMenuIcon(icon,name)
        frame.menuIcons[#frame.menuIcons+1]={texture=icon,name=name}
    end
end
local function bagsPreview(frame,title,accent)
    local icons={"INV_Misc_Bag_10_Black","INV_Misc_Bag_08","INV_Misc_Bag_09","INV_Misc_Bag_10_Black","INV_Misc_Bag_08"}
    local gap=4; local size=math.min(30,(frame:GetWidth()-(#icons+1)*gap)/#icons)
    local startX=math.max(4,(frame:GetWidth()-(#icons*size+(#icons-1)*gap))/2)
    local top=math.max(4,(frame:GetHeight()-size)/2)
    for i,path in ipairs(icons) do
        local x=startX+(i-1)*(size+gap)
        previewRect(frame,x,top,size,size,{.08,.10,.14,1},"BACKGROUND")
        previewIcon(frame,x+2,top+2,size-4,"Interface\\Icons\\"..path)
    end
end
function P:PreviewArrow(theme)
    if theme==nil or type(theme)=="table" then theme=FS.Themes:Current() end
    if theme and theme~=0 then return FS.Themes:Asset(theme,"Arrow") end
    return "Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\Arrowhead.png"
end
local function waypointPreview(frame,title,accent,theme)
    frame.waypointIcon=previewIcon(frame,8,10,28,P:PreviewArrow(theme))
    frame.label=previewText(frame,"Quest destination",42,10,frame:GetWidth()-48,13,10,{.96,.97,1,1})
    frame.distance=previewText(frame,"150 yd  •  NE",42,26,frame:GetWidth()-48,12,9,accent)
end
local function simplePreview(frame,title,accent,kind,theme)
    if kind=="gear" then
        frame.label=previewText(frame,"Gear: 88%",6,12,frame:GetWidth()-12,16,10,{.92,.95,.99,1},"CENTER")
    elseif kind=="addons" then
        frame.headerIcons={}
        for i,id in ipairs({"Tracking","Calendar","Addons"}) do
            frame.headerIcons[i]=previewIcon(frame,12+(i-1)*38,10,24,"Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"..id..".png",accent)
        end
    end
end
local samples={quests="QuestTracker",xp="ExperienceBar",swing="SwingTimer",loot="LootFeed",
    chat="Chat",meter="DamageMeter:1",clock="Clock",buffs="BuffReminder",minimap="Minimap"}
function P:CreatePreview(parent)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate"); FS.HUD:Skin(f); f:SetSize(712,400); f:EnableMouse(false); f:SetClipsChildren(true); f.parts={}
    local highlight=FS.Themes:Palette().accent
    local items={
        {"Player","Unit:player",270,66,"unitPlayer"},{"Target","Unit:target",270,66,"unitTarget"},
        {"Pet","Unit:pet",270,66,"unitPet"},{"Focus","Unit:focus",270,66,"unitFocus"},
        {"Party","UnitGroup:party",180,256,"party"},{"Raid","UnitGroup:raid",552,272,"raid"},
        {"Target of target","Unit:targettarget",270,66,"unitTargetTarget"},
        {"Map","Minimap",220,248,"minimap"},{"Quests","QuestTracker",308,352,"quests"},
        {"Chat","ChatFrame1",390,180,"chat"},{"Meter","DamageMeterSessionWindow1",400,180,"meter"},
        {"Main menu","MainMenu",610,36,"menu"},{"Bags","BagsBar",320,42,"bags"},
        {"XP","ExperienceBar",600,32,"xp"},{"Buffs","BuffReminder",260,54,"buffs"},
        {"Waypoint","Waypoint",230,48,"waypoint"},{"Action bar","MainActionBar",520,48,"actions"},
        {"Bar 2","MultiBarBottomLeft",520,48,"actions2"},{"Bar 3","MultiBarBottomRight",520,48,"actions3"},
        {"Clock","Clock",88,28,"clock"},{"Addons","AddonButtons",128,44,"addons"},
        {"Gear","GearButton",116,36,"gear"},{"Loot","LootFeed",360,316,"loot"},
        {FS.L.M_COMBAT_SWING_TIMER,"SwingTimer",240,66,"swing"},
    }
    for _,item in ipairs(items) do
        local b=CreateFrame("Frame",nil,f,"BackdropTemplate"); b:SetSize(item[3],item[4]); stylePreviewPart(b,highlight)
        local visual=CreateFrame("Frame",nil,b); visual:SetSize(item[3],item[4]); visual:SetPoint("CENTER"); visual:EnableMouse(false); visual:SetClipsChildren(true)
        b.visual=visual
        if item[2]:match("^Unit:") or item[2]:match("^UnitGroup:") then
            visual.sampleId=item[2]
        elseif samples[item[5]] then visual.sampleId=samples[item[5]]
        elseif item[5]=="menu" then gameMenuPreview(visual,{.85,.65,.3})
        elseif item[5]=="bags" then bagsPreview(visual,"",{.85,.65,.3})
        elseif item[5]=="waypoint" then waypointPreview(visual,"Navigation",highlight)
        elseif item[5]:match("^actions") then actionBarPreview(visual)
        elseif item[5]=="addons" then simplePreview(visual,"",highlight,"addons")
        elseif item[5]=="gear" then simplePreview(visual,"",{.95,.72,.3},"gear") end
        b.label=visual.label
        f.parts[item[2]]={frame=b,width=item[3],height=item[4],kind=item[5]}
    end
    f.notice=FS.HUD:Label(f,"Choose a layout to preview how your ForeverSuite frames will be arranged.",40,-160,632)
    f.notice:SetJustifyH("CENTER"); f.notice:SetTextColor(.82,.88,.95,1); f:Hide(); return f
end
local function themePreviewPart(b,theme,barStyle,square)
    local p=FS.Themes:Palette(theme)
    local a=p.accent
    b:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.95)
    b:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],.92)
    if b.visual then
        local visual=b.visual
        if visual.sampleId then
            visual.art=visual.art or FS.HUDSamples:Create(visual,visual.sampleId)
            FS.HUDSamples:Paint(visual.art,p,nil,square)
            b.label=visual.art.label
        elseif visual.tiles then
            local bars=FS.modules.ActionBars
            local style=bars.art[barStyle] and barStyle or FS.db.actionBars.style
            for _,slot in ipairs(visual.tiles) do
                bars:StyleTile(slot,style,true,theme)
                bars:StyleIcon(slot.icon,slot,style,true)
            end
        end
        if b.visual.headerIcons then
            for _,icon in ipairs(b.visual.headerIcons) do icon:SetVertexColor(unpack(a)) end
        end
        if b.visual.distance then b.visual.distance:SetTextColor(unpack(a)) end
        if b.visual.waypointIcon then
            b.visual.waypointIcon:SetTexture(P:PreviewArrow(theme))
        end
        if b.visual.menuIcons then
            local idx=theme==false and 0 or theme
            for _,entry in ipairs(b.visual.menuIcons) do FS:SetMenuIcon(entry.texture,entry.name,idx) end
        end
    end
end
local aliases={ChatFrame1="Chat",DamageMeterSessionWindow1="DamageMeter:1"}
function P:CurrentPlan(width,height)
    local plan=self:Plan("Layout 1",width,height)
    if not plan then return nil end
    local saved=FS.Layout:ScreenFrames()
    local function currentPosition(id,frame)
        if aliases[id] and saved[aliases[id]] then return copy(saved[aliases[id]]) end
        if saved[id] then return copy(saved[id]) end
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
local function previewPosition(plan,id)
    if not plan then return end
    local p=plan.frames[id] or plan.native[id]
    -- Party and raid never appear together. Show the raid in a shared slot.
    if id=="UnitGroup:party" and p then
        local raid=plan.frames["UnitGroup:raid"]
        if raid and raid.y==p.y and math.abs(raid.x-p.x)<=276*(raid.scale or 1) then return end
    end
    return p
end
function P:Preview(frame,name,theme,barScale,barStyle)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local plan=name=="Keep current" and self:CurrentPlan(w,h) or self:Plan(name,w,h)
    if plan and name~="Keep current" then
        plan.frames=FS.Layout:FitLayout({frames=plan.frames,viewport={width=w,height=h}},w,h)
        plan.native.DamageMeterSessionWindow1=plan.frames["DamageMeter:1"]
    end
    local height=712*math.max(.40,math.min(.70,h/w)); frame:SetHeight(height)
    local inset=10; local areaWidth=frame:GetWidth()-inset*2; local areaHeight=height-inset*2
    local pal=FS.Themes:Palette(theme)
    frame:SetBackdropColor(pal.sidebar[1]*.75,pal.sidebar[2]*.75,pal.sidebar[3]*.75,.98)
    frame:SetBackdropBorderColor(pal.border[1],pal.border[2],pal.border[3],.95)
    frame.notice:SetShown(not plan)
    for id,item in pairs(frame.parts) do
        local p=previewPosition(plan,id); local b=item.frame; b:SetShown(p~=nil)
        if p then
            local ratio=math.min(areaWidth/w,areaHeight/h); local scale=p.scale or math.max(.6,math.min(1,w/2133.3333,h/1200))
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
            if b.label then b.label:SetTextColor(.92,.95,.99,1) end
            themePreviewPart(b,theme,barStyle)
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
    plan.frames=FS.Layout:FitLayout({frames=plan.frames,viewport={width=w,height=h}},w,h)
    plan.native.DamageMeterSessionWindow1=plan.frames["DamageMeter:1"]
    local saved=type(incoming.layout)=="table" and type(incoming.layout.frames)=="table" and incoming.layout.frames or nil
    if saved then
        saved=FS.Layout:FitLayout(incoming.layout,w,h)
        for id in pairs(frame.parts) do
            if not plan.native[id] and type(saved[id])=="table" and FS.Tools:Number(saved[id].x) and FS.Tools:Number(saved[id].y) then
                plan.frames[id]=copy(saved[id])
            end
        end
        for id in pairs(plan.native) do
            local src=(aliases[id] and saved[aliases[id]]) or saved[id]
            if type(src)=="table" and FS.Tools:Number(src.x) and FS.Tools:Number(src.y) then
                plan.native[id]=copy(src)
            end
        end
    end
    local uf=type(incoming.unitFrames)=="table" and incoming.unitFrames or nil
    if uf then
        local ufScale=FS.Tools:Number(uf.scale) and uf.scale or 1
        for _,pair in ipairs({{"Unit:player","player"},{"Unit:target","target"},{"Unit:pet","pet"},
            {"Unit:focus","focus"},{"Unit:targettarget","targettarget"},{"UnitGroup:party","party"},{"UnitGroup:raid","raid"}}) do
            local id,key=pair[1],pair[2]
            if not (saved and saved[id]) and type(uf[key])=="table" and FS.Tools:Number(uf[key].x) and FS.Tools:Number(uf[key].y) then
                plan.frames[id]={x=uf[key].x,y=uf[key].y,scale=ufScale}
            end
        end
    end
    local theme
    local barStyle=type(incoming.actionBars)=="table" and incoming.actionBars.style
    local themeName=type(incoming.appearance)=="table" and incoming.appearance.theme
    if type(themeName)=="string" then
        if themeName=="Legacy" then theme=false else theme=FS.Themes:Index(themeName) end
    end
    local square
    if type(incoming.map)=="table" and incoming.map.minimapStyle then square=incoming.map.minimapStyle=="Dark Fantasy" end
    local spec=type(incoming.appearance)=="table" and FS.Community:Theme(incoming.appearance.community)
    if spec and spec.base==themeName then theme=FS.Community:Palette(spec) end
    local barScale=type(incoming.actionBars)=="table" and FS.Tools:Number(incoming.actionBars.scale) and incoming.actionBars.scale or 1
    local canvasWidth=frame:GetWidth()
    if not FS.Tools:Number(canvasWidth) or canvasWidth<100 then canvasWidth=712 end
    local height=canvasWidth*math.max(.34,math.min(.56,h/math.max(1,w)))
    if FS.Tools:Number(maxHeight) and maxHeight>100 then height=math.min(height,maxHeight) end
    frame:SetHeight(height)
    local inset=10; local areaWidth=canvasWidth-inset*2; local areaHeight=height-inset*2
    local pal=FS.Themes:Palette(theme)
    frame:SetBackdropColor(pal.sidebar[1]*.75,pal.sidebar[2]*.75,pal.sidebar[3]*.75,.98)
    frame:SetBackdropBorderColor(pal.border[1],pal.border[2],pal.border[3],.95)
    frame.notice:SetShown(false)
    for id,item in pairs(frame.parts) do
        local p=previewPosition(plan,id); local b=item.frame; b:SetShown(p~=nil)
        if p then
            local ratio=math.min(areaWidth/w,areaHeight/h)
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
            if b.label then b.label:SetTextColor(.92,.95,.99,1) end
            themePreviewPart(b,theme,barStyle,square)
        end
    end
    return true
end

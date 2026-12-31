local _,FS=...
local U,H=FS.modules.UnitFrames,FS.HUD
local samples={}; FS.HUDSamples=samples
-- One consistent warrior loadout for the setup and layout examples.
-- Use the client's spell art even when the preview character is another class.
local actions={
    {100,"ability_warrior_charge"},
    {78,"ability_rogue_ambush"},
    {772,"ability_gouge"},
    {1715,"ability_shockwave"},
    {7384,"ability_meleedamage"},
    {7386,"ability_warrior_sunder"},
    {6552,"inv_gauntlets_04"},
    {5308,"inv_sword_48"},
    {1680,"ability_whirlwind"},
    {12294,"ability_warrior_savageblow"},
    {2687,"ability_racial_bloodrage"},
    {6673,"ability_warrior_battleshout"},
}
function samples:ActionIcon(index)
    local action=actions[index]
    if action then return H:SpellTexture(action[1],nil,"Interface\\Icons\\"..action[2]) end
end
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function rect(f,x,y,w,h,layer)
    local t=f:CreateTexture(nil,layer or "ARTWORK")
    t:SetPoint("TOPLEFT",x,-y); t:SetSize(w,h)
    return t
end
local function color(t,c) t:SetColorTexture(c[1],c[2],c[3],1) end
local function text(f,title,x,y,w,h,size,align,overBar)
    local t=f:CreateFontString(nil,"OVERLAY")
    t.fsFixedFont=true
    t:SetPoint("TOPLEFT",x,-y); t:SetSize(w,h)
    t:SetFont(FS.boldFont,size,overBar and "OUTLINE" or "")
    t:SetJustifyH(align or "LEFT")
    if t.SetWordWrap then t:SetWordWrap(false) end
    t:SetText(title)
    return t
end
local function icon(f,name,x,y,size)
    local t=rect(f,x,y,size,size,"OVERLAY")
    t:SetTexture(icons..name..".png")
    return t
end
local function bar(f,x,y,w,h,r,g,b)
    local t=rect(f,x,y,w,h)
    t:SetTexture(H.eclipseBar); t:SetVertexColor(r,g,b,1)
    return t
end
local life={player=.94,target=.86,pet=.82,focus=.76,targettarget=.58}
local titles={player="Player",target="Target",pet="Pet",focus="Focus",targettarget="Target of target"}
local function unit(f,token)
    local hp=life[token]
    local hostile=token=="target" or token=="focus"
    f.surface=rect(f,1,1,268,64,"BACKGROUND")
    f.head=rect(f,1,1,268,22,"BORDER")
    f.badge=rect(f,3,1,25,22)
    f.rail=rect(f,1,1,2,22)
    f.symbol=icon(f,U.unitGlyph[token],8,4,16)
    f.label=text(f,titles[token],34,1,184,22,14)
    f.level=text(f,"60",233,1,32,22,12,"CENTER")
    f.rule=rect(f,231,5,1,13)
    f.hpBG=rect(f,4,24,262,23,"BORDER")
    f.powerBG=rect(f,4,49,262,13,"BORDER")
    if hostile then bar(f,4,24,262*hp,23,.94,.29,.34)
    else bar(f,4,24,262*hp,23,.24,.75,.7) end
    for i=1,3 do
        local h=i==2 and 5 or 3
        rect(f,4+math.floor(262*i/4),47-h,1,h,"OVERLAY"):SetColorTexture(1,1,1,.6)
    end
    text(f,hostile and "48.2K" or "12.4K",10,24,160,23,12,nil,true)
    text(f,math.floor(hp*100+.5).."%",188,24,72,23,14,"RIGHT",true)
    bar(f,4,49,215,13,.16,.44,.88)
    text(f,"8.2K / 10.0K",4,49,262,13,10,"CENTER",true)
end
local function boss(f)
    f.badge=rect(f,0,20,23,23)
    f.symbol=icon(f,"Crown",1,21,21)
    f.rail=rect(f,41,23,156,18,"BACKGROUND")
    f.hpBG=rect(f,43,25,152,14,"BORDER")
    bar(f,43,25,119,14,.91,.26,.32)
    f.label=text(f,"Boss",41,3,140,18,13)
    f.level=text(f,"??",182,3,16,18,12,"RIGHT")
    text(f,"78%",139,24,51,16,11,"RIGHT",true)
    f.pointer=rect(f,24,24,16,16); f.pointer:SetTexture(H.eclipseArt.."Pointer.png")
end
local function group(f,kind)
    local g=U.groupLayouts[kind]
    local raid=kind=="raid"
    f.grid=g; f.cells={}
    for i=1,raid and 40 or 4 do
        local x,y=(i-1)%g.columns*g.stride,math.floor((i-1)/g.columns)*g.step
        local hp=54+((i*17)%47)
        local role=(i-1)%5
        local cell={}
        cell.body=rect(f,x,y,g.width,g.height,"BACKGROUND")
        cell.head=rect(f,x+1,y+1,g.width-2,g.head-1,"BORDER")
        cell.rail=rect(f,x+1,y+1,2,g.head-1)
        cell.role=icon(f,role==0 and "Shield" or role==1 and "Plus" or "Sword",x+5,y+math.floor((g.head-g.role+1)/2),g.role)
        local left=8+g.role
        cell.label=text(f,("Ally %02d"):format(i),x+left,y,g.width-left-g.percentWidth-6,g.head,g.name)
        cell.pct=text(f,raid and tostring(hp) or hp.."%",x+g.width-g.percentWidth-4,y,g.percentWidth,g.head,g.pct,"RIGHT")
        cell.bar=bar(f,x+3,y+g.head+1,(g.width-6)*hp/100,g.hp,role==0 and .76 or .28,role==0 and .52 or .73,role==1 and .45 or .85)
        cell.power=bar(f,x+3,y+g.head+2+g.hp,(g.width-6)*.8,g.power,.16,.44,.88)
        f.cells[i]=cell
    end
end
local panels={
    ExperienceBar={600,32},QuestTracker={308,352},LootFeed={360,316},SwingTimer={240,66},
    Chat={390,180},["DamageMeter:1"]={400,180},Minimap={220,248},Clock={88,28},BuffReminder={260,54},
}
-- Installer, imports and Layout Studio all use this same artwork. Never
-- copy actual messages, aura names or session data into a layout preview.
local function panelArt(f)
    local list={}
    f.paints=list
    local function register(t,key,fn,alpha)
        list[#list+1]={t,key,fn,alpha or 1}
        return t
    end
    local function box(x,y,w,h,key,layer,alpha)
        return register(rect(f,x,y,w,h,layer),key,"SetColorTexture",alpha)
    end
    local function glyph(id,x,y,sz,key)
        return register(icon(f,id,x,y,sz),key or "accent","SetVertexColor")
    end
    local function title(s,x,y,w,h,size,key,align)
        return register(text(f,s,x,y,w,h,size,align),key,"SetTextColor")
    end
    if f.id=="Chat" then
        box(1,1,388,178,"surface","BACKGROUND",.9)
        box(4,4,85,23,"selected"); box(4,26,85,2,"accent")
        title("General",5,4,83,22,12,"secondary","CENTER")
        box(92,4,107,23,"card")
        text(f,"Combat Log",92,4,107,22,12,"CENTER"):SetTextColor(.76,.77,.86)
        box(4,34,2,109,"accent","ARTWORK",.5)
        for i,id in ipairs({"ChatDots","Speaker","Users"}) do
            local y=36+(i-1)*32
            box(12,y,26,26,"card"); glyph(id,17,y+5,16)
        end
        text(f,"[Guild] Mira: Ready for the dungeon?",48,43,329,15,12):SetTextColor(.4,.86,.54)
        text(f,"[Party] Aren: Meet at the entrance.",48,65,329,15,12):SetTextColor(.58,.76,1)
        title("You receive loot: [Arcane Crystal]",48,87,329,15,12,"secondary")
        title("ForeverSuite   •   Layout saved",48,109,329,15,12,"accent")
        box(381,35,3,106,"sidebar"); box(381,108,3,33,"accent","OVERLAY")
        box(5,148,380,26,"slot"); box(5,148,2,26,"accent","OVERLAY")
        text(f,"Type a message…",15,148,363,26,12):SetTextColor(.69,.7,.79)
    elseif f.id=="DamageMeter:1" then
        box(1,1,398,178,"surface","BACKGROUND")
        box(1,1,398,30,"headerTop","BORDER"); box(1,31,398,1,"accent")
        box(4,5,50,21,"sidebar"); title("01:42",4,5,50,21,12,"secondary","CENTER")
        glyph("Chevron",61,9,15):SetTexCoord(0,1,1,1,0,0,1,0)
        text(f,"Damage Done",81,5,152,21,13)
        box(236,5,104,21,"selected"); title("Current",236,5,104,21,12,"accent","CENTER")
        glyph("Sliders",349,9,15); glyph("Minus",375,9,15)
        local rows={
            {"Warrior",1,"51.4K",.72,.51,.34},{"Mage",.89,"45.8K",.2,.62,.85},
            {"Hunter",.76,"39.1K",.43,.67,.26},{"Rogue",.61,"31.4K",.81,.68,.22},
            {"Warlock",.43,"22.1K",.49,.4,.79}}
        for i,r in ipairs(rows) do
            local y=36+(i-1)*28
            box(4,y,392,26,i==2 and "selected" or "card","BORDER")
            bar(f,4,y,392*r[2],26,r[4],r[5],r[6])
            box(4,y,i==2 and 3 or 2,26,i==2 and "secondary" or "accent","OVERLAY")
            text(f,i.."   "..r[1],13,y,239,26,12,nil,true)
            text(f,r[3],257,y,127,26,12,"RIGHT",true)
        end
    elseif f.id=="BuffReminder" then
        box(1,1,258,52,"card","BACKGROUND")
        box(1,1,2,52,"secondary"); box(12,12,30,30,"selected")
        f.buffIcon=rect(f,14,14,26,26,"OVERLAY")
        f.buffIcon:SetTexture(H:SpellTexture(1459,nil,"Interface\\Icons\\Spell_Holy_MagicalSentry"))
        f.buffIcon:SetTexCoord(.07,.93,.07,.93)
        title((FS.L.M_BUFFS_MISSING_BUFF:gsub(":%s*$","")),52,7,196,16,11,"secondary")
        text(f,"Arcane Intellect",52,24,196,20,13)
    end
end
-- Pure artwork, no unit watches or mock events. Reuse it across redraws.
function samples:Create(parent,id,studio)
    local token=id:match("^Unit:(.+)")
    local kind=id:match("^UnitGroup:(.+)")
    if not life[token] and not U.groupLayouts[kind] and id~="boss" and not panels[id] then return end
    local f=CreateFrame("Frame",nil,parent)
    f:EnableMouse(false); f:SetPoint("TOPLEFT")
    f.id=id
    if panels[id] then
        f:SetSize(unpack(panels[id])); panelArt(f)
    elseif kind then
        local g=U.groupLayouts[kind]
        f:SetSize(g.width+(g.columns-1)*g.stride,g.step*(kind=="raid" and 8 or 4))
        group(f,kind)
    elseif token then
        local extra=studio and FS.Layout:CastSpace(id) or 0
        f:SetSize(270,66+extra); unit(f,token)
        if extra>0 then
            f.castBG=rect(f,0,66,270,extra,"BACKGROUND")
            f.cast=bar(f,1,67,156,extra-2,1,1,1)
            f.spell=rect(f,3,68,16,16,"OVERLAY")
            f.spell:SetTexture(H:SpellTexture(116,nil,135846))
            f.spell:SetTexCoord(.07,.93,.07,.93)
            text(f,FS.L.M_NAMEPLATES_FROSTBOLT,25,66,190,extra,12,nil,true)
            f.time=text(f,"1.2s",223,66,42,extra,11,"RIGHT")
        end
    else f:SetSize(200,45); boss(f) end
    return f
end
function samples:Paint(f,p,count,square)
    if f.id=="Minimap" then FS.Style:MinimapSample(f,p,square); return end
    if f.id=="Clock" then FS.Style:ClockSample(f,p); return end
    if f.palette==p and f.count==count then return end
    if f.id=="ExperienceBar" then FS.WindowManager:DrawExperienceSample(f,p)
    elseif f.id=="QuestTracker" then FS.modules.Quests:DrawTrackerSample(f,p)
    elseif f.id=="LootFeed" then FS.modules.LootFeed:DrawFeedSample(f,p)
    elseif f.id=="SwingTimer" then FS.modules.Combat:DrawSwingSamples(f,p)
    elseif f.paints then
        for _,entry in ipairs(f.paints) do
            local t,c=entry[1],p[entry[2]]
            t[entry[3]](t,c[1],c[2],c[3],entry[4])
        end
    elseif f.cells then
        for i,c in ipairs(f.cells) do
            if f.count~=count then
                for _,t in pairs(c) do t:SetShown(not count or i<=count) end
            end
            if f.palette~=p then
                color(c.body,p.surface); color(c.head,p.card); color(c.rail,p.accent)
                c.role:SetVertexColor(unpack(p.accent)); c.pct:SetTextColor(unpack(p.secondary))
            end
        end
        f:SetHeight(f.grid.step*(count or #f.cells)/f.grid.columns)
    else
        local bossSample=f.id=="boss"
        color(f.badge,p.selected); color(f.rail,p.accent); color(f.hpBG,p.button)
        f.level:SetTextColor(unpack(p.secondary))
        f.symbol:SetVertexColor(unpack(bossSample and p.secondary or p.accent))
        if bossSample then
            f.label:SetTextColor(unpack(p.secondary)); f.pointer:SetVertexColor(unpack(p.accent))
        else
            color(f.surface,p.surface); color(f.head,f.id=="Unit:target" and p.headerTop or p.card)
            color(f.rule,p.border); color(f.powerBG,p.sidebar)
            if f.cast then
                color(f.castBG,p.card); f.cast:SetVertexColor(unpack(p.accent))
                f.time:SetTextColor(unpack(p.accent))
            end
        end
    end
    f.palette=p; f.count=count
end

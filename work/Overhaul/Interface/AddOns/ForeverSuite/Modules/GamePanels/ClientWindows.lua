local _,FS=...
local H,T=FS.HUD,FS.Tools
-- These applications depend on a client-owned model scene, secure editor or
-- transaction. Keep the original controls, mouse handlers and warnings intact.
-- Only change decorative art and add a non-interactive Eclipse surround.
local supported={
    TradeFrame={"Trade","Coin"},LegacySystemFrame={"Legacy","Crown"},
    DressUpFrame={"Dressing room","Torso"},
    TransmogFrame={"Transmogrification","Torso"},BlackMarketFrame={"Black market","Scales"},
    TabardFrame={"Guild tabard","Flag","Guild"},
    GuildRenameFrame={"Guild name","Flag","Guild"},
    ItemUpgradeFrame={"Item upgrades","Hammer"},
    ItemInteractionFrame={"Item services","Wand"},InspectRecipeFrame={"Recipe","Book","Professions"},
    ChatConfigFrame={"Chat settings","Chat","Chat"},
}
local states={}
local W={states=states,supported=supported}
FS.ClientWindows=W
local function allowed(frame)
    return H:Safe(frame) and (type(frame)=="table" or type(frame)=="userdata") and frame.GetObjectType and not (frame.IsForbidden and frame:IsForbidden())
        and not (frame.IsProtected and frame:IsProtected())
end
local function build(f,spec)
    local box=CreateFrame("Frame",nil,f,"BackdropTemplate")
    box.fsSuiteStyle=true; box.ignoreInLayout=true
    box:EnableMouse(false); box:SetFrameLevel(math.max(0,f:GetFrameLevel()-1))
    box:SetPoint("TOPLEFT",f,"TOPLEFT",-6,6); box:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",6,-6)
    FS.Eclipse:Surface(box,"window")
    local head=CreateFrame("Frame",nil,box,"BackdropTemplate")
    head:SetPoint("BOTTOMLEFT",box,"TOPLEFT",0,-1); head:SetPoint("BOTTOMRIGHT",box,"TOPRIGHT",0,-1)
    head:SetHeight(38); head:EnableMouse(false); head.ignoreInLayout=true; head.fsSuiteStyle=true
    FS.Eclipse:Surface(head,"card")
    local image=head:CreateTexture(nil,"BACKGROUND",nil,3)
    image:SetPoint("TOPLEFT",1,-1); image:SetPoint("BOTTOMRIGHT",-1,1)
    image:SetTexture("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Header.png")
    image:SetAlpha(.6)
    local icon=FS.Eclipse:Icon(head,spec[2],24); icon:SetPoint("LEFT",11,0)
    local title=FS.GamePanels:Label(head,spec[1],43,9,180,15,16,true)
    title.fsFace=FS.displayFont; FS:ApplyFont(title,15,"")
    local side=box:CreateTexture(nil,"ARTWORK"); side:SetPoint("TOPLEFT",1,-1); side:SetPoint("BOTTOMLEFT",1,1); side:SetWidth(3)
    return {box=box,head=head,image=image,title=title,side=side,hidden={}}
end
local function update(f,s)
    if InCombatLockdown() or not allowed(f) then return end
    local enabled=FS.db and FS.db.extras.nativeWindows~=false and (not s.spec[3] or FS:IsModuleEnabled(s.spec[3]))
    if not enabled then
        local c=s.controls
        if not c then return end
        for part,a in pairs(c.hidden) do
            if allowed(part) and T:Call(part.GetAlpha,part)==0 then part:SetAlpha(a) end
            c.hidden[part]=nil
        end
        c.box:Hide()
        return
    end
    if not f:IsShown() then return end
    local width,height=T:Call(f.GetWidth,f),T:Call(f.GetHeight,f)
    if not T:Number(width) or not T:Number(height) or width<160 or height<90 then return end
    local c=s.controls or build(f,s.spec)
    s.controls=c
    local top=T:Call(f.GetTop,f)
    local room=T:Number(top) and (top+46)*f:GetEffectiveScale()<=UIParent:GetHeight()*UIParent:GetEffectiveScale()
    c.head:SetShown(not not room)
    local dy=math.min(.19,36/width)
    c.image:SetTexCoord(.01,.99,.24-dy,.24+dy)
    c.title:SetWidth(width-46)
    c.side:SetColorTexture(unpack(FS.Themes:Palette().accent))
    for _,field in ipairs({"NineSlice","TitleBg","Bg","BorderArt","BackgroundArt","TopTileStreaks"}) do
        local r=f[field]
        if allowed(r) and (field=="NineSlice" or r:GetObjectType()=="Texture") then
            local alpha=T:Call(r.GetAlpha,r)
            if T:Number(alpha) and alpha>0 then c.hidden[r]=alpha; r:SetAlpha(0) end
        end
    end
    c.box:Show()
end
function W:Refresh(only)
    if InCombatLockdown() then return end
    for name,spec in pairs(supported) do
        local f=_G[name]
        if (not only or only==f) and allowed(f) and f.HookScript then
            local state=states[f]
            if not state then
                state={spec=spec};states[f]=state
                f:HookScript("OnShow",function() update(f,state) end)
                f:HookScript("OnSizeChanged",function() update(f,state) end)
            end
            update(f,state)
        end
    end
end

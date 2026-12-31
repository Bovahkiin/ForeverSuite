local _,FS=...
local P,H,T,B,V=FS.GamePanels,FS.HUD,FS.Tools,FS.modules.Bags,FS.modules.Vendor
local names={"Active pet","Stable 1","Stable 2"}
local keys={"active","slot1","slot2"}
local function number(n) return T:Number(n) and n>=0 and n%1==0 end

-- Forever's Camelot UI has one active slot (ID 1) and two purchasable
-- slots (IDs 2 and 3). Other clients have different slot numbering.
local function available()
    local api=_G.C_StableInfo
    local c=Constants and Constants.PetConsts
    return not not (api and c and c.MAX_STABLE_SLOTS==2
        and (not c.NUM_PET_SLOTS_HUNTER or c.NUM_PET_SLOTS_HUNTER==3)
        and (not c.MAX_SUMMONABLE_HUNTER_PETS or c.MAX_SUMMONABLE_HUNTER_PETS==1)
        and api.IsAtStableMaster and api.GetNumStableSlots and api.GetStablePetInfo and api.SetPetSlot)
end
local function read()
    local api=_G.C_StableInfo
    if not available() or T:Call(api.IsAtStableMaster)~=true then return end
    local owned=T:Call(api.GetNumStableSlots)
    if not number(owned) or owned>2 then return end
    local state={owned=owned,pets={},money=T:Call(_G.GetMoney)}
    if owned<2 then
        local cost=T:Call(api.GetNextStableSlotCost)
        if not api.BuyStableSlot or not number(cost) or cost>100000000000 or not number(state.money) then return end
        state.price=cost
    end
    for i=1,owned+1 do
        -- An unreadable slot is not an empty slot.
        local ok,info=pcall(api.GetStablePetInfo,i)
        if not ok or not H:Safe(info) then return end
        if info~=nil then
            -- GetStablePetInfo uses the one-based UI index. The persistent pet
            -- number, not the current position or a user-editable name, identifies it.
            if type(info)~="table" or not number(info.petNumber) or T:Text(info.name)=="" then return end
            state.pets[i]={id=info.petNumber,name=info.name,icon=number(info.icon) and info.icon or 132161,
                level=number(info.level) and info.level or nil,family=T:Text(info.familyName),loyalty=T:Text(info.loyaltyName),
                display=number(info.displayID) and info.displayID>0 and info.displayID or nil,
                happiness=number(info.happinessLevel) and info.happinessLevel or nil,
                xp=number(info.experience) and info.experience or 0,required=number(info.experienceNeeded) and info.experienceNeeded or 0,
                abilities=H:Safe(info.petAbilities) and info.petAbilities or nil}
        end
    end
    return state
end
local function accept(f)
    return f==_G.PetStableFrame and read()~=nil
end
local function same(a,b)
    if not a or not b then return a==b end
    return a.id==b.id and a.name==b.name and a.family==b.family and a.display==b.display
end
local function valid(request,state)
    local before=request.before
    if not state or request.session~=P.service or state.owned~=before.owned then return false end
    if request.buy then return state.price==before.price and state.money>=state.price end
    local a,b=request.from,request.to
    return same(before.pets[a],state.pets[a]) and same(before.pets[b],state.pets[b])
end
local function pages(v)
    local state=read()
    v.stableState=state
    local tabs={}
    for i=1,3 do
        local pet=state and state.pets[i]
        local title=pet and pet.name or state and i>state.owned+1 and "Locked" or "Empty"
        tabs[i]={key=keys[i],index=i,title=names[i].."   ·   "..title,icon=pet and pet.icon or "Pet"}
    end
    return tabs
end
local function active(v)
    return v:IsShown() and P:HasSession("Stable") and not InCombatLockdown()
end
local function submit(v)
    local s=v.stable
    local request=s.pending
    if not request or not active(v) or s.busy then return end
    s.pending=nil
    if not valid(request,read()) then
        s.notice="The pets, available slots or price changed. Review before confirming."
        v:Render(); return
    end
    -- Never retry a purchase or swap. Wait for the changed server state.
    s.busy=request
    local api=_G.C_StableInfo
    local ok,result
    if request.buy then ok,result=pcall(api.BuyStableSlot)
    else ok,result=pcall(api.SetPetSlot,request.from,request.to) end
    if not ok or not H:Safe(result) or result==false then
        s.busy=nil
        if active(v) then P:Native(v) end
        return
    end
    if not active(v) then return end
    v:Render()
    if s.busy==request then
        C_Timer.After(6,function()
            if s.busy==request and active(v) then
                s.busy=nil; s.notice="Check your stable before trying again. WoW has not confirmed the change."
                v:Refresh()
            end
        end)
    end
end
local function prepare(v,button)
    local s=v.stable
    if not active(v) or s.busy or s.pending or not button:IsShown() or not button:IsEnabled() then return end
    local state=v.stableState
    local r={before=state,session=P.service,buy=button.buy,from=button.from,to=button.to}
    if not state or not valid(r,read()) then
        s.notice="Your stable changed. Review the current slots."; v:Render(); return
    end
    if r.buy then
        r.question="Buy stable slot "..(state.owned+1).." for "..V:Money(state.price).."?"
    else
        local pet,other=state.pets[r.from],state.pets[r.to]
        r.question=other and ("Swap "..pet.name.." and "..other.name.."?") or ("Move "..pet.name.." to "..names[r.to].."?")
    end
    s.notice=nil; s.pending=r; v:Render()
end
local function panel(host,x,width)
    local f=CreateFrame("Frame",nil,host,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-12); f:SetSize(width,339); B:StorageSkin(f,"section")
    return f
end
local function create(v,host)
    local s={actions={}}; v.stable=s
    local left=panel(host,12,342)
    local right=panel(host,366,502)
    s.art=left:CreateTexture(nil,"ARTWORK"); s.art:SetSize(94,94); s.art:SetPoint("CENTER")
    s.model=CreateFrame("PlayerModel",nil,left)
    s.model:SetSize(316,282); s.model:SetPoint("TOPLEFT",13,-8); s.model:EnableMouse(false)
    local function rotate(delta)
        s.facing=s.facing+delta; T:Call(s.model.SetFacing,s.model,s.facing)
    end
    s.left=P:Button(left,"<",12,296,42,function() rotate(-.45) end)
    s.right=P:Button(left,">",288,296,42,function() rotate(.45) end)
    s.slot=P:Label(left,"",58,302,226,14,16,true); s.slot:SetJustifyH("CENTER")
    s.title=P:Label(right,"",18,16,466,21,24,true)
    s.sub=P:Label(right,"",18,53,466,14,16)
    s.detail=P:Label(right,"",18,92,466,14,16)
    s.detail:SetHeight(162); s.detail:SetWordWrap(true); s.detail:SetJustifyV("TOP")
    s.xp=P:Label(right,"",18,267,466,14,16)
    s.bar=CreateFrame("StatusBar",nil,right,"BackdropTemplate"); B:StorageSkin(s.bar,"slot")
    s.bar:SetPoint("TOPLEFT",18,-298); s.bar:SetSize(466,14)
    s.bar:SetStatusBarTexture(H.eclipseBar); s.bar:SetMinMaxValues(0,1)
    s.status=P:Label(host,"",16,356,848,14,16,true)
    s.status:SetHeight(47); s.status:SetWordWrap(true); s.status:SetJustifyH("CENTER")
    for i=1,2 do
        s.actions[i]=P:Button(host,"",12+(i-1)*288,416,280,function(b) prepare(v,b) end)
    end
    s.confirm=P:Button(host,"Confirm",152,416,280,function() submit(v) end)
    s.cancel=P:Button(host,"Cancel",448,416,280,function() s.pending=nil; v:Render() end)
    return s
end
local function info(pet,index)
    local items={}
    local function line(title,value)
        if T:Text(value)~="" then items[#items+1]=title.."    "..value end
    end
    line("Loyalty",pet.loyalty)
    line("Happiness",({"Unhappy","Content","Happy"})[pet.happiness])
    local foods=T:Call(_G.C_StableInfo.GetStablePetFoodTypes,index)
    if type(foods)=="table" then
        local list={}
        for _,food in ipairs(foods) do if T:Text(food)~="" then list[#list+1]=food end end
        line("Diet",table.concat(list,", "))
    end
    if type(pet.abilities)=="table" then
        local list={}
        for _,id in ipairs(pet.abilities) do
            local name=T:Text(T:Call(C_Spell and C_Spell.GetSpellName or _G.GetSpellInfo,id))
            if name~="" then list[#list+1]=name end
        end
        line("Abilities",table.concat(list,", "))
    end
    return table.concat(items,"\n\n")
end
local function display(s,state,index)
    local pet=state.pets[index]
    local locked=index>state.owned+1
    s.slot:SetText(names[index])
    s.title:SetText(pet and pet.name or locked and "Locked stable slot" or "Empty slot")
    local palette=FS.Themes:Palette()
    s.sub:SetTextColor(unpack(palette.secondary))
    s.sub:SetText(pet and (pet.family..(pet.level and "   ·   Level "..pet.level or "")) or names[index])
    local text=locked and ("Unlock stable slot "..(state.owned+1).." next for "..V:Money(state.price)..".")
        or index==1 and "Choose a stabled pet below to make it active." or "Choose a pet below to move it here."
    if not locked and not next(state.pets) then text="You have no pets in the stable. Tame a pet to get started." end
    s.detail:SetText(pet and info(pet,index) or text)
    local xp=pet and pet.required>0
    s.xp:SetShown(not not xp); s.bar:SetShown(not not xp)
    if xp then
        s.xp:SetText("Experience    "..pet.xp.." / "..pet.required)
        s.bar:SetStatusBarColor(unpack(palette.accent)); s.bar:SetValue(math.min(1,pet.xp/pet.required))
    end
    local displayID=pet and pet.display
    if displayID~=s.displayID then
        s.displayID=displayID; s.facing=.25
        T:Call(s.model.ClearModel,s.model)
        s.hasModel=displayID and s.model.SetDisplayInfo and pcall(s.model.SetDisplayInfo,s.model,displayID)
        if s.hasModel then T:Call(s.model.SetFacing,s.model,s.facing) end
    end
    s.model:SetShown(not not s.hasModel); s.left:SetShown(not not s.hasModel); s.right:SetShown(not not s.hasModel)
    s.art:SetShown(not s.hasModel)
    if pet then FS:ClearMenuIcon(s.art); s.art:SetTexture(pet.icon)
    else FS:SetMenuIcon(s.art,locked and "Keys" or "Pet") end
end
local function render(v,host,page)
    local state=v.stableState
    if not state then
        if active(v) and not P.entering then P:Native(v) end
        return
    end
    local s=v.stable or create(v,host)
    local i=page.index
    if s.selected~=i then s.selected=i; s.pending=nil; s.notice=nil end
    if s.pending and not valid(s.pending,state) then
        s.pending=nil; s.notice="Your stable changed. Review the current slots."
    end
    local request=s.busy
    -- Money and stable updates can arrive separately. A balance change alone
    -- must not unlock another purchase while the original one is in flight.
    if request then
        local before=request.before
        if state.owned~=before.owned or (not request.buy and same(before.pets[request.from],state.pets[request.to])
            and same(before.pets[request.to],state.pets[request.from])) then
            s.busy=nil; s.notice=nil
        end
    end
    v.badge:SetText(state.owned.." / 2 slots unlocked")
    v.subtitle:SetText("Stable master"..(number(state.money) and "   ·   "..V:Money(state.money) or ""))
    display(s,state,i)
    local count=0
    local function action(label,from,to,buy)
        count=count+1
        local b=s.actions[count]; b.from=from; b.to=to; b.buy=buy
        b:SetEnabled(not buy or state.money>=state.price)
        b:SetText(label); b:Show()
    end
    if not s.pending and not s.busy then
        if i<=state.owned+1 then
            for other=1,state.owned+1 do
                local a,b=state.pets[i],state.pets[other]
                if other~=i and (a or b) then
                    if a then action((b and "Swap with " or "Move to ")..names[other],i,other)
                    else action("Move "..b.name.." here",other,i) end
                end
            end
        end
        if state.price then action("Buy slot "..(state.owned+1).."   ·   "..V:Money(state.price),nil,nil,true) end
    end
    for n=count+1,#s.actions do s.actions[n]:Hide() end
    for n=1,count do
        local b=s.actions[n]
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",444-count*144+(n-1)*288,-416)
    end
    s.confirm:SetShown(s.pending~=nil); s.cancel:SetShown(s.pending~=nil)
    s.status:SetText(s.pending and s.pending.question or s.busy and "Waiting for stable update…" or s.notice
        or state.price and state.money<state.price and "Not enough money for the next stable slot."
        or "Select a slot to inspect a pet or move it to another slot.")
end
P:Register("Stable",{
    title="Pet Stable",icon="Pet",pages=pages,available=available,accept=accept,custom=render,
    events={"PET_STABLE_UPDATE","PET_INFO_UPDATE","UNIT_PET","PLAYER_MONEY","UNIT_NAME_UPDATE"},
    event=function(_,event,unit)
        if event=="UNIT_PET" then return unit=="player" end
        if event=="UNIT_NAME_UPDATE" then return unit=="pet" end
    end,
    leave=function(v)
        v.stableState=nil
        local s=v.stable
        if not s then return end
        s.pending=nil; s.busy=nil; s.selected=nil; s.notice=nil
        s.displayID=nil; s.hasModel=nil
        T:Call(s.model.ClearModel,s.model); s.model:Hide()
    end,
})

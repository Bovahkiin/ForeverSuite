local _,FS=...
local P,T,V,H,B=FS.GamePanels,FS.Tools,FS.modules.Vendor,FS.HUD,FS.modules.Bags
local pages={{key="gems",title="Gems and sockets",icon="Gem",summary="Preview gems before changing your equipment."}}
local changed="The item or its gems changed. Review the current sockets again."
local colors={Red={1,.49,.5},Yellow={1,.83,.3},Blue={.51,.7,1},Prismatic={.7,.6,1},Meta={.68,.94,.87}}
local required={"GetNumSockets","GetSocketItemInfo","GetSocketTypes","GetExistingSocketInfo",
    "GetNewSocketInfo","ClickSocketButton","AcceptSockets"}
local function api(name)
    if _G.C_ItemSocketInfo then return _G.C_ItemSocketInfo[name] end
    return _G[name]
end
local function available()
    for _,key in ipairs(required) do if type(api(key))~="function" then return false end end
    return true
end
-- An empty socket and an unreadable result must stay distinct. Never allow
-- an unavailable existing gem to silently become an empty slot on review.
local function gem(i,kind)
    local ok,name,icon,match=pcall(api("Get"..kind.."SocketInfo"),i)
    if not ok or not H:Safe(name) or not H:Safe(icon) or not H:Safe(match) then return end
    local link
    local fn=api("Get"..kind.."SocketLink")
    if fn then
        ok,link=pcall(fn,i)
        if not ok or not H:Safe(link) or (link~=nil and T:Text(link)=="") then return end
    end
    if not name and not icon and not link then return {} end
    if T:Text(name)=="" or not icon or (type(icon)~="string" and not T:Number(icon)) then return end
    return {name=name,icon=icon,link=link,match=match==true or match==1}
end
local function flag(name)
    local value=T:Call(api(name))
    if value==false or value==0 then return false end
    if value==true or value==1 then return true end
end
local function snapshot()
    if api("GetCurrUIType") and T:Call(api("GetCurrUIType"))~=0 then return end
    local count=T:Call(api("GetNumSockets"))
    if not T:Number(count) or count<1 or count>3 or count%1~=0 then return end
    local name,icon,quality=T:Call(api("GetSocketItemInfo"))
    if T:Text(name)=="" or not icon or not T:Number(quality) or (type(icon)~="string" and not T:Number(icon)) then return end
    local state={name=name,icon=icon,quality=quality,slots={},proposed=0,replaced=0}
    local tooltip=T:Call(_G.C_TooltipInfo and _G.C_TooltipInfo.GetSocketedItem)
    if type(tooltip)=="table" then
        if not H:Safe(tooltip.hyperlink) or not H:Safe(tooltip.guid) then return end
        state.link=T:Text(tooltip.hyperlink); state.guid=T:Text(tooltip.guid)
    end
    for i=1,count do
        local old,new=gem(i,"Existing"),gem(i,"New")
        local kind=T:Text(T:Call(api("GetSocketTypes"),i))
        if not old or not new or kind=="" then return end
        state.slots[i]={kind=kind,old=old,new=new}
        if new.name then
            state.proposed=state.proposed+1
            if old.name then state.replaced=state.replaced+1 end
        end
    end
    -- Let the client handle confirmations for refundable or temporarily
    -- tradeable items and any build without the corresponding safety checks.
    state.refundable=flag("GetSocketItemRefundable")
    state.tradeable=flag("GetSocketItemBoundTradeable")
    state.bound=flag("HasBoundGemProposed")
    state.native=state.refundable~=false or state.tradeable==nil or (state.tradeable and state.bound~=false)
    state.stamp=T:Call(FS.Extensions.Encode,FS.Extensions,state)
    if state.stamp then return state end
end
local function ready(s)
    return s.v:IsShown() and P:HasSession("Sockets") and P:Enabled("Sockets") and not InCombatLockdown()
        and not s.wait and not s.pending and not V.busy and not T:Call(_G.SpellIsTargeting)
        and not T:Call(_G.InRepairMode)
end
local function unchanged(s,original)
    if not ready(s) or not original then return false end
    local now=snapshot()
    if not now or original.stamp~=now.stamp then
        s.notice:SetText(changed); s.v:Refresh(); return false
    end
    return true
end
local function request(s,method,...)
    local ok,result=pcall(api(method),...)
    if not ok or not H:Safe(result) or result==false then
        s.notice:SetText("Use game controls to finish socketing.")
        return false
    end
    return true
end
local function stage(s,index)
    if not unchanged(s,s.state) or not s.state.slots[index] then return false end
    if not request(s,"ClickSocketButton",index) then return false end
    s.dirty=true; s.focus=index; s.v:Refresh()
    return true
end
local function slotClick(s,i,mouse)
    if not ready(s) or not s.state then return end
    local slot=s.state.slots[i]
    if not slot then return end
    if T:Call(_G.IsModifiedClick) then
        T:Call(_G.HandleModifiedItemClick,slot.new.link or slot.old.link); return
    end
    if CursorHasItem() then
        if not stage(s,i) and ready(s) and not snapshot() then P:Native(s.v) end
    elseif mouse=="RightButton" and slot.new.name then
        if stage(s,i) and CursorHasItem() then ClearCursor() end
    else
        s.focus=i; s.v:Render()
    end
end
local function choose(s,item)
    if not unchanged(s,s.state) or CursorHasItem() or not s.state.slots[s.focus] then return end
    local live=V:ReadItem(item.bag,item.slot,true)
    if not live or live.pending or live.locked or live.id~=item.id or live.guid~=item.guid
        or live.count~=item.count or live.bagLink~=item.bagLink or live.classID~=3 then
        s.notice:SetText("That gem moved or is locked. Choose it again.")
        s.dirty=true; s.v:Refresh(); return
    end
    if not C_Container.PickupContainerItem then P:Native(s.v); return end
    local ok=pcall(C_Container.PickupContainerItem,item.bag,item.slot)
    if not ok or not CursorHasItem() then s.notice:SetText("Could not pick up this gem."); return end
    local kind,id=T:Call(_G.GetCursorInfo)
    if kind=="item" and id==item.id then stage(s,s.focus) end
    -- We acquired this cursor item. Restore it on a rejected drop or swap.
    if CursorHasItem() then ClearCursor() end
    s.dirty=true; s.v:Refresh()
end
local function review(s)
    local original=s.state
    if not unchanged(s,original) or original.proposed==0 or CursorHasItem() then return end
    local text={original.name}
    if original.replaced>0 then text[#text+1]="Replacing a gem permanently destroys the original." end
    for i,slot in ipairs(original.slots) do
        if slot.new.name then text[#text+1]=i..". "..(slot.old.name or "Empty").." → "..slot.new.name end
    end
    if original.native then text[#text+1]="Review binding, refund and trade restrictions in WoW." end
    local session=P.service
    s:ask(table.concat(text,"\n"),original.native and "Review in WoW" or "Apply gems",function()
        if session~=P.service or not unchanged(s,original) or CursorHasItem() then return end
        if original.native then P:Native(s.v); return end
        s.wait=true; s.apply:SetEnabled(false); s.notice:SetText("Waiting for socket confirmation…")
        if not request(s,"AcceptSockets") then s.wait=nil; P:Native(s.v) end
    end)
end
local function tooltip(b)
    local slot=b.slot
    if not slot then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    if slot.new.name then T:Call(GameTooltip.SetSocketGem,GameTooltip,b.index)
    elseif slot.old.name then T:Call(GameTooltip.SetExistingSocketGem,GameTooltip,b.index)
    else GameTooltip:AddLine(slot.kind.." socket"); GameTooltip:Show() end
end
local function create(v)
    local s=P:TradeList(v,choose)
    local d=s.detail
    s.dirty=true; s.focus=1; s.slots={}
    s.item=P:Button(d,"",14,12,60,function() end); s.item:SetHeight(60)
    s.icon=s.item:CreateTexture(nil,"ARTWORK"); s.icon:SetSize(52,52); s.icon:SetPoint("CENTER")
    s.item:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); T:Call(GameTooltip.SetSocketedItem,GameTooltip)
    end)
    s.item:SetScript("OnLeave",function() GameTooltip:Hide() end)
    s.title=P:Label(d,"",88,18,376,17,18,true)
    s.summary=P:Label(d,"",88,47,376,14,15)
    for i=1,3 do
        local b=P:Button(d,"",14,86+(i-1)*76,450,function(btn,mouse) slotClick(s,btn.index,mouse) end)
        b:SetHeight(70); b.index=i; s.slots[i]=b
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnReceiveDrag",function(btn) if CursorHasItem() then slotClick(s,btn.index) end end)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart",function(btn)
            if btn.slot and btn.slot.new.name and not CursorHasItem() then stage(s,btn.index) end
        end)
        b:SetScript("OnEnter",tooltip); b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(48,48); b.icon:SetPoint("LEFT",10,0)
        b.kind=P:Label(b,"",70,5,367,12,13,true)
        b.name=P:Label(b,"",70,25,368,14,15,true)
        b.detail=P:Label(b,"",70,47,368,12,13)
    end
    s.hint=P:Label(d,"",14,320,449,13,14)
    s.cancelButton=P:Button(d,"Cancel",14,358,146,function() v:Close() end)
    s.apply=P:Button(d,"Review gems",170,358,294,function() review(s) end)
    H:SetHelp(s.search,"Filter the gems currently in your bags.")
    return s
end
local function inventory(s)
    local rows,loading={},{}
    for _,item in ipairs(V:Snapshot(true)) do
        if item.pending then loading[item.id]=true
        elseif item.classID==3 then
            item.title=item.name
            item.sub="× "..item.count.."   ·   Bag "..item.bag.."   ·   Slot "..item.slot..(item.locked and "   ·   Locked" or "")
            rows[#rows+1]=item
        end
    end
    s.data=rows; s.loading=loading; s.dirty=nil; s:list()
end
local function render(v)
    local s=v.sockets or create(v); v.sockets=s
    local current=snapshot()
    if not current then s:cancel(); s.state=nil; P:Native(v); return end
    if s.state and s.state.stamp~=current.stamp then
        s:cancel()
        if current.name~=s.state.name or current.guid~=s.state.guid then s.focus=1 end
    end
    s.state=current; s.focus=math.min(s.focus,#current.slots)
    if s.dirty or not s.data then inventory(s) end
    s.icon:SetTexture(current.icon); s.title:SetText(current.name)
    s.summary:SetText((#current.slots==1 and "1 socket" or #current.slots.." sockets")..
        "   ·   "..current.proposed.." pending   ·   "..current.replaced.." to replace")
    for i,b in ipairs(s.slots) do
        local slot=current.slots[i]
        b.slot=slot; b:SetShown(not not slot)
        if slot then
            local shown=slot.new.name and slot.new or slot.old
            b.icon:SetTexture(shown.icon or ("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\Gem.png"))
            b.kind:SetText(i.."   ·   "..slot.kind.." socket"..(shown.name and (shown.match and "   ·   Color match" or "   ·   Different color") or ""))
            b.kind:SetTextColor(unpack(colors[slot.kind] or FS.Themes:Palette().secondary))
            b.name:SetText(shown.name or "Empty")
            b.detail:SetText(slot.new.name and (slot.old.name and "Replaces "..slot.old.name or "Pending") or
                (slot.old.name and "Installed" or "Choose a gem or drop it here"))
            b:SetEnabled(not s.wait)
            B:StorageHighlight(b,s.focus==i)
        end
    end
    s.hint:SetText(current.proposed>0 and "Right-click a socket to undo a pending gem." or "Select a socket, then choose a gem from your bags.")
    s.apply:SetEnabled(not s.wait and current.proposed>0)
    if not s.wait and s.notice:GetText()=="" then
        s.notice:SetText(#s.data==0 and "No loose gems found. Drag a gem from your bags to a socket." or
            "Changes stay in preview until you confirm. Replacing a gem destroys it.")
    end
end
local function event(v,key,id)
    local s=v.sockets
    if not s then return end
    if key=="SOCKET_INFO_UPDATE" then
        s:cancel(); s.dirty=true; if not s.wait then s.notice:SetText("") end
    elseif key=="SOCKET_INFO_BIND_CONFIRM" or key=="SOCKET_INFO_REFUNDABLE_CONFIRM" then
        s:cancel(); P:Native(v); return false
    elseif key=="SOCKET_INFO_ACCEPT" then s:cancel(); s.wait=true
    elseif key=="SOCKET_INFO_FAILURE" or key=="SOCKET_INFO_SUCCESS" then
        s:cancel(); s.wait=nil; s.dirty=true
        s.notice:SetText(key=="SOCKET_INFO_SUCCESS" and "Gems applied." or "Socketing failed. Check your gems and try again.")
    elseif key=="GET_ITEM_INFO_RECEIVED" then
        if not s.loading or not T:Number(id) or not s.loading[id] then return false end
        s.dirty=true
    elseif key=="BAG_UPDATE_DELAYED" then s.dirty=true end
end
P:Register("Sockets",{owner="Gear",title="Item Socketing",icon="Gem",available=available,
    accept=function() return snapshot()~=nil end,pages=function() return pages end,custom=render,event=event,
    events={"SOCKET_INFO_UPDATE","SOCKET_INFO_BIND_CONFIRM","SOCKET_INFO_REFUNDABLE_CONFIRM","SOCKET_INFO_ACCEPT",
        "SOCKET_INFO_SUCCESS","SOCKET_INFO_FAILURE","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED"},
    leave=function(v)
        local s=v.sockets
        if s then
            s:reset(); s.state=nil; s.dirty=true; s.loading=nil; s.focus=1; s.wait=nil
            for _,b in ipairs(s.slots) do b.slot=nil end
        end
    end})

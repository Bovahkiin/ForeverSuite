local _,FS=...
local G,T,M,Q=FS.Guide,FS.Tools,FS.modules.Map,FS.modules.Quests

local function valid(map,x,y)
    return T:Number(map) and map>0 and map%1==0 and T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1
end
local function point(ctx,step)
    if not step then return end
    if valid(step.map,step.x,step.y) then return step.map,step.x,step.y end
    if not T:Number(step.questID) then return end
    local map,x,y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,step.questID)
    if valid(map,x,y) then return map,x,y end
    if ctx.map then
        x,y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypointForMap,step.questID,ctx.map)
        if valid(ctx.map,x,y) then return ctx.map,x,y end
    end
end
local function world(map,x,y)
    local pos=T:Call(CreateVector2D,x,y)
    if not pos then return end
    local continent,v=T:Call(C_Map and C_Map.GetWorldPosFromMapPos,map,pos)
    if not v or not T:Number(continent) then return end
    local a,b=T:Call(v.GetXY,v)
    if T:Number(a) and T:Number(b) then return continent,a,b end
end
local function size(ctx,map)
    -- A context covers a single route calculation, never a saved profile.
    local cache=ctx.guideMapSizes
    if not cache then cache={}; ctx.guideMapSizes=cache end
    if cache[map]==nil then
        local w,h=Q:MapSize(map)
        cache[map]=w and {w,h} or false
    end
    if cache[map] then return unpack(cache[map]) end
end
local function distance(ctx,map,x,y)
    if not valid(ctx.map,ctx.x,ctx.y) then return end
    if ctx.map==map then
        local w,h=size(ctx,map)
        if w then return math.sqrt(((ctx.x-x)*w)^2+((ctx.y-y)*h)^2) end
    end
    local a,u,v=world(ctx.map,ctx.x,ctx.y)
    local b,s,t=world(map,x,y)
    if a and a==b then return math.sqrt((u-s)^2+(v-t)^2) end
end
local function nearest(ctx,map,x,y)
    local taxi=_G.C_TaxiMap
    if not taxi or not taxi.GetTaxiNodesForMap then return end
    local w,h=size(ctx,map)
    if not w then return end
    local cache=ctx.guideTaxi
    if not cache then cache={}; ctx.guideTaxi=cache end
    if cache[map]==nil then cache[map]=T:Call(taxi.GetTaxiNodesForMap,map) or false end
    local nodes=cache[map]
    if type(nodes)~="table" then return end
    local faction=ctx.faction=="Horde" and 1 or ctx.faction=="Alliance" and 2
    local closest,best
    for i=1,math.min(80,#nodes) do
        local node=nodes[i]
        if FS.HUD:Safe(node) and type(node)=="table" and FS.HUD:Safe(node.isUndiscovered) and node.isUndiscovered==false
            and T:Number(node.faction) and (node.faction==0 or node.faction==faction) and T:Number(node.nodeID)
            and T:Text(node.name)~="" and FS.HUD:Safe(node.position) and node.position then
            local u,v=T:Call(node.position.GetXY,node.position)
            if valid(map,u,v) then
                local d=((u-x)*w)^2+((v-y)*h)^2
                if not best or d<best then closest,best=node,d end
            end
        end
    end
    if closest then return closest,math.sqrt(best) end
end
local function town(node)
    return node.name:match("^[^,]+") or node.name
end
local function hearth(dest,walk)
    if not dest or walk>500 then return end
    local bind=T:Text(T:Call(_G.GetBindLocation))
    if bind=="" or bind~=town(dest) then return end
    local count=T:Call(C_Item and C_Item.GetItemCount or GetItemCount,6948,false)
    if not T:Number(count) or count<1 then return end
    local start,duration,on=T:Call(C_Item and C_Item.GetItemCooldown or C_Container and C_Container.GetItemCooldown or _G.GetItemCooldown,6948)
    if (on==1 or on==true) and T:Number(start) and T:Number(duration) and start+duration<=GetTime() then
        return "Hearthstone to "..bind.." · "..math.floor(walk+.5).." yd from there"
    end
end

function G:TravelHint(ctx,step)
    if InCombatLockdown() then return end
    local map,x,y=point(ctx,step)
    if not map then return end
    local info=T:Call(C_Map and C_Map.GetMapInfo,map)
    local zone=type(info)=="table" and T:Text(info.name) or ""
    local label=(zone~="" and zone.." · " or "")..(step.approx and "~" or "")..("%.1f, %.1f"):format(x*100,y*100)
    if T:Call(_G.UnitOnTaxi,"player") then return "In flight · "..label end
    local yards=distance(ctx,map,x,y)
    if yards and yards<=(FS.db.map.arrival or 20) then return "At the destination · "..label end
    if (yards and yards>1000) or (not yards and map~=ctx.map) then
        local dest,walk=nearest(ctx,map,x,y)
        local home=hearth(dest,walk)
        if home then return home end
        -- Learned nodes alone do not prove a connection. Recommend checking
        -- only where both maps share a world and walking is substantially shorter.
        if dest and yards then
            local start,approach=nearest(ctx,ctx.map,ctx.x,ctx.y)
            if start and start.nodeID~=dest.nodeID and approach+walk<yards*.55 then
                return "Check flights · "..town(start).." to "..town(dest).." · "..math.floor(walk+.5).." yd left"
            end
        end
    end
    if not yards then return label end
    return (yards<1000 and math.floor(yards+.5).." yd" or ("%.1fk yd"):format(yards/1000)).." · "..label
end

local function same(pin,map,x,y)
    return pin and pin.map==map and math.abs(pin.x-x)<.00001 and math.abs(pin.y-y)<.00001
end
function G:StopNavigation()
    local target=self.guidePin
    self.guidePin=nil
    -- The map creates a fresh table for each click. Even a new manual pin
    -- at exactly the same coordinates belongs to the player.
    if not target or M.manualTarget~=target or FS.Extensions.queueActive or FS.Extensions.gathering then return end
    M.manualTarget=nil
    M.explicitNavigation=nil
    if same(M.ownedWaypoint,target.map,target.x,target.y) then M:ReleaseNativeWaypoint() end
    if not InCombatLockdown() then M:UpdateNavigation() end
end

function G:Navigate(ctx,step,manual)
    if InCombatLockdown() then return false,"Navigation resumes after combat." end
    local map,x,y=point(ctx,step)
    local function decline(message)
        if not manual then self:StopNavigation() end
        return false,message
    end
    if not map then return decline("No waypoint is available for this step.") end
    local C=FS.Compatibility
    local selected=C:Data().waypoints
    if selected and selected~="ForeverSuite" and selected~=C.waypointFallback then
        local provider=C:Known("waypoints",selected)
        return decline("Navigation is managed by "..(provider and provider.label or "another addon")..".")
    end
    if not FS:IsModuleEnabled("Map") or not M:Data().navigation then return decline("FS2 navigation is off.") end
    if not selected and C:NeedsChoice("waypoints") then return decline("Choose your waypoint addon first.") end
    if FS.Extensions.queueActive or FS.Extensions.gathering then return decline("A route is already running.") end
    local key=step.pinKey or step.key or step.questID or step.title
    if self.guidePin and M.manualTarget~=self.guidePin then
        self.dismissedStep=self.guidePin.guideKey
        self.guidePin=nil
    end
    if M.manualTarget and M.manualTarget~=self.guidePin then return false,"A manual waypoint is active." end
    if not manual and self.dismissedStep and self.dismissedStep==key then return false,"This waypoint was dismissed." end
    if not manual and M.questID and Q.focusID==M.questID and step.questID~=M.questID then
        return decline("A different quest is focused.")
    end
    local native=M:ReadNativeWaypoint()
    if native and not same(M.ownedWaypoint,native.map,native.x,native.y) then
        return decline("Your world map pin is active.")
    end
    if not native and T:Call(C_Map and C_Map.HasUserWaypoint)==true then return decline("Your world map pin is active.") end
    self.dismissedStep=nil
    if not same(self.guidePin,map,x,y) or self.guidePin.guideKey~=key then
        M:SetNavigation({map=map,x=x,y=y,name=step.title})
        self.guidePin=M.manualTarget
        if not self.guidePin then return false,"Could not start navigation." end
        self.guidePin.guideKey=key
    end
    return true,"Following "..T:Text(step.title).."."
end

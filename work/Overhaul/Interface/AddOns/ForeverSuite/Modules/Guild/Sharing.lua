local _,FS=...
local C,T=FS.Community,FS.Tools
local prefix="FS_GUILD1"
local function tr(key,...) return FS:Tr("MARKET_"..key,...) end
local function permitted(key)
    return key and FS.Extensions:Allowed() and key==FS.GuildTools:Identity()
end
local function transport()
    return C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
end

-- Keep the event registered only while the recipient is looking at the
-- sharing panel. Closing it clears any pending fragments and received code.
function C:Listen(key)
    self.fragments={}
    self.received=nil
    self.listening=nil
    if self.receiver then self.receiver:UnregisterEvent("CHAT_MSG_ADDON") end
    if not permitted(key) then return false end
    local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    if not self.registered and register then
        local ok,result=pcall(register,prefix)
        self.registered=ok and result~=false
    end
    if not self.registered then return false end
    if not self.receiver then
        self.receiver=CreateFrame("Frame")
        self.receiver:SetScript("OnEvent",function(_,_,tag,body,channel,sender)
            if tag==prefix and channel=="GUILD" then C:Receive(sender,body) end
        end)
    end
    if not FS:RegisterClientEvent(self.receiver,"CHAT_MSG_ADDON") then return false end
    self.listening=key
    return true
end
function C:Receive(sender,body)
    if not permitted(self.listening) or self.received or not self.guildPanel or not self.guildPanel:IsShown() then return end
    sender,body=T:Text(sender),T:Text(body)
    if #sender<1 or #sender>128 or sender:find("[|%c]") or #body>240 then return end
    local id,index,total,chunk=body:match("^(%d+):(%d+):(%d+):(.+)$")
    index,total=tonumber(index),tonumber(total)
    if not id or #id>12 or index<1 or index>total or total>60 or #chunk>200 then return end
    local now=GetTime()
    local state=self.fragments[sender]
    if index==1 then
        local n=0
        for name,transfer in pairs(self.fragments) do
            if now-transfer.time>40 then self.fragments[name]=nil else n=n+1 end
        end
        if n>=8 and not state then return end
        state={id=id,total=total,time=now}
        self.fragments[sender]=state
    end
    if not state or now-state.time>40 or state.id~=id or state.total~=total or index~=#state+1 then return end
    state[index]=chunk
    if index==total then
        self.fragments[sender]=nil
        local code=table.concat(state)
        if self:ReadGuild(code) then
            self.received={sender=sender,code=code}
            self.guildPanel:Update(tr("RECEIVED",sender))
        end
    end
end
function C:SendGuild(key,code,done)
    local send=transport()
    if self.sending or not permitted(key) or not send or not self:ReadGuild(code) then return false,tr("UNAVAILABLE") end
    local total=math.ceil(#code/200)
    self.serial=((self.serial or math.floor(GetTime()*1000))%1000000000)+1
    local serial=self.serial
    self.sending=serial
    local function finish(success)
        self.sending=nil
        done(success and tr("SENT") or tr("STOPPED"))
    end
    local function sendNext(i)
        if not permitted(key) or self.sending~=serial then finish(false); return end
        local body=serial..":"..i..":"..total..":"..code:sub((i-1)*200+1,i*200)
        local ok,result=pcall(send,prefix,body,"GUILD")
        local results=Enum and Enum.SendAddonMessageResult
        if not ok or result==false or results and type(result)=="number" and result~=results.Success then finish(false)
        elseif i==total then finish(true)
        else C_Timer.After(.35,function() sendNext(i+1) end) end
    end
    sendNext(1)
    return true
end

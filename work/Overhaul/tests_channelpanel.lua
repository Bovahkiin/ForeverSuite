local P=FS.GamePanels
local v=P.views.Channels
local saved={GetNumDisplayChannels,GetChannelDisplayInfo,GetChannelName,JoinPermanentChannel,LeaveChannelByName,C_ChatInfo,DEFAULT_CHAT_FRAME,ChatFrame_SendTell,issecretvalue}
local secret={}
issecretvalue=function(value) return value==secret end
local joined,left,whisper
local name="Silverleaf"
GetNumDisplayChannels=function() return 4 end
GetChannelDisplayInfo=function(i)
    if i==1 then return "Channels",true end
    if i==2 then return name,false,false,5,3,true end
    if i==3 then return secret,false,false,6,2,true end
    return "Trade",false,false,2,15,true
end
GetChannelName=function(n) return n==name and 5 or n=="Trade" and 2 or 0 end
C_ChatInfo={GetChannelRosterInfo=function(i,k)
    assert(i==2)
    if k==1 then return "Lyra",true,false end
    if k==2 then return "Aelora",false,true end
    return secret
end}
ChatFrame_SendTell=function(recipient) whisper=recipient end
DEFAULT_CHAT_FRAME={GetID=function() return 7 end}
JoinPermanentChannel=function(n,password,id,active)
    assert(id==7 and active==1 and password=="")
    joined=n
    return false,n
end
LeaveChannelByName=function(n) left=n end
assert(P:Show("Channels"))
local c=v.catalog
assert(#c.data==2 and c.selected.number==5)
Click(c.extra); assert(v.page.key=="members" and #c.data==2)
assert(c.selected.sub=="Owner")
c.search:SetText("ael"); c.search.scripts.OnTextChanged(c.search)
assert(#c.filtered==1 and c.selected.sub=="Moderator")
Click(c.main); assert(whisper=="Aelora")
v:Select("channels")
Click(c.main); assert(c.confirm and not left)
assert(v.def.event(v,"CHANNEL_COUNT_UPDATE")==false)
Click(c.extra); assert(not c.confirm and not left)
Click(c.main); name="Replacement"; Click(c.main); assert(not left)
Click(c.main); Click(c.main); assert(left=="Replacement")
Click(v.join)
local d=v.dialog
d.input:SetText("Trade"); Click(d.ok); assert(not d.pending and not joined)
d.input:SetText("Raiding"); Click(d.ok); assert(not joined and d.pending)
Click(d.cancel); assert(not joined and not d:IsShown())
Click(v.join); d.input:SetText("Raiding"); Click(d.ok)
d.input:SetText("Groups"); d.input.scripts.OnTextChanged(d.input)
Click(d.ok); assert(not joined)
Click(d.ok); assert(joined=="Groups" and not d:IsShown())
v:Close(); assert(not c.data and not v.channel and not d.pending)
GetNumDisplayChannels=nil
assert(not P:Enabled("Channels"))
GetNumDisplayChannels,GetChannelDisplayInfo,GetChannelName,JoinPermanentChannel,LeaveChannelByName,C_ChatInfo,DEFAULT_CHAT_FRAME,ChatFrame_SendTell,issecretvalue=unpack(saved,1,9)
print("PASS: text channel search, member roles, restricted entries, whisper draft, stale channel and join/leave confirmation")

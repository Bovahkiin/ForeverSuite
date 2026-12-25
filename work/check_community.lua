-- TEST: Theme creator previews colors without installing, round-trips Discord posts and restores base artwork
ResetTest()
local FS=ForeverSuite
local C,E,P=FS.Community,FS.Extensions,FS.modules.Profiles
SlashCmdList.FOREVERSUITE("themes")
local f=C.gallery
assert(f:IsShown() and #C.catalog>=4 and f.preview:IsShown())
local original=FS.db.appearance.theme
f.create:Click()
local form=E.form
for i,value in ipairs({"Lunar Bloom","Creator","3","112233","FDFDFD","667788"}) do form.edits[i]:SetText(value) end
form.save:Click(); assert(form:IsShown())
form.edits[4]:SetText("FF88DD"); form.edits[5]:SetText("101020"); form.save:Click()
assert(f.selected.name=="Lunar Bloom" and FS.db.appearance.theme==original and not next(C:Library()))
local post=assert(C:ThemePost(f.selected))
assert(C:ReadTheme(post).author=="Creator" and C:ReadTheme(post:gsub(string.char(10),string.char(13,10))))
assert(not C:ReadTheme(post.."!") and not C:ReadTheme(P:Export()))
local bad=E.Copy(f.selected); bad.path="other"; assert(not C:Theme(bad))
bad.path=nil; bad.author="@everyone"; assert(not C:Theme(bad))
f.share:Click(); assert(E.dialog.edit:GetText()==post and E.dialog.readOnly)
E.dialog.cancel:Click()
f.import:Click(); E.dialog.edit:SetText(post); E.dialog.preview:Click(); E.dialog.apply:Click()
assert(f.selected.author=="Creator" and FS.db.appearance.theme==original)
f.save:Click(); assert(next(C:Library()))
f.search:SetText("lunar"); f.search.scripts.OnTextChanged()
assert(f.rows[1].entry.name=="Lunar Bloom" and not f.rows[2].entry)
TEST.combat=true; assert(not C:Install(f.selected)); TEST.combat=false
f.install:Click()
assert(FS.db.appearance.community.name=="Lunar Bloom" and FS.Themes:Current()==3)
assert(FS.Themes:Accent()==1 and FS.Themes:Palette().surface[1]==16/255)
assert(FS.Themes:Palette(3).accent[1]~=1 and FS.db.profiles.backups[1])
local exported=assert(E:Decode(P:Export())).settings
assert(not exported.profiles and not exported.themes and exported.appearance.community.name=="Lunar Bloom")
f.remove:Click(); assert(not next(C:Library()) and FS.db.appearance.community)
FS:ShowThemePicker(); FS.themePicker.cards[1]:Click()
assert(not FS.db.appearance.community and not FS.Themes.custom)
f.search:SetText(""); f.selected=nil
FS.window:Hide()

-- TEST: Guild sections are opt-in, scrubbed and imported into a separate profile with fresh local preferences
local f,FS,G,W,key=GuildFixture()
local C,E,P=FS.Community,FS.Extensions,FS.modules.Profiles
FS.db.extras.guildNotes.Secret="private note"
FS.db.layout.frames["Private Frame"]={x=98,y=5,scale=1}
FS.db.layout.frames.Chat={x=-100,y=90,scale=.8}
FS.db.actionBars.mouseover=true; FS.db.chat.timestamps=true
FS.db.bags.customCategories={"Personal stuff"}
FS.db.loot.history={{name="private history"}}
assert(P:Save("Private Profile"))
assert(P:Save("Destination"))
FS.db.chat.timestamps=false; FS.db.actionBars.mouseover=false
FS.db.layout.frames.Chat.x=45
local selected={}
assert(not C:GuildCode("Private Profile",selected))
for _,k in ipairs(C.sections) do selected[k]=true end
local code=assert(C:GuildCode("Private Profile",selected))
for _,s in ipairs({"Private","private","Personal","guildNotes","enabled","keywords","author","profiles","history","captureChat","turnIn"}) do assert(not code:find(s,1,true),s) end
local sections=assert(C:ReadGuild(code))
for _,k in ipairs(C.sections) do assert(sections[k],k) end
local review=assert(C:ReviewGuild(code))
assert(#review.sections>=3 and not next(review.selected))
review.selected.actionBars=true
assert(not C:ApplyGuild(review,"Private Profile"))
FS.db.actionBars.x=24
assert(C:ApplyGuild(review,"Shared Raid"))
assert(FS.db.actionBars.mouseover and FS.db.actionBars.x==24 and not FS.db.chat.timestamps)
assert(FS.db.extras.guildNotes.Secret=="private note" and FS.db.layout.frames.Chat.x==45)
assert(FS.db.profiles.current=="Shared Raid" and FS.db.profiles.saved.Destination)
local nextReview=assert(C:ReviewGuild(code))
nextReview.selected.layout=true
assert(C:ApplyGuild(nextReview,"Shared Layout"))
assert(FS.db.layout.frames.Chat.x==-100 and FS.db.layout.frames["Private Frame"])
local edited=E:Decode(code)
edited.sections.chat.inject=true; assert(not C:ReadGuild(E:Encode(edited)))
edited.sections.chat.inject=nil; edited.sections.actionBars.scale=999; assert(not C:ReadGuild(E:Encode(edited)))
assert(not C:ReadGuild(P:Export()) and not C:ReadGuild(code..code))
local other=assert(C:ReviewGuild(code)); other.selected.chat=true
f.guild="Changed"; assert(not C:ApplyGuild(other,"Other"))
assert(not FS.db.profiles.saved.Other)
f:restore()

-- TEST: Confirmed guild transport is bounded, interruptible and requires explicit incoming review
local f,FS,G,W,key=GuildFixture()
local C,E=FS.Community,FS.Extensions
local old=C_ChatInfo
local sent={}
C_ChatInfo={RegisterAddonMessagePrefix=function(p) return p=="FS_GUILD1" end,
    SendAddonMessage=function(tag,body,channel) assert(#body<=240 and tag=="FS_GUILD1" and channel=="GUILD"); sent[#sent+1]=body end}
SlashCmdList.FOREVERSUITE("guildprofiles")
local panel=C.guildPanel
assert(C.listening==key and not panel.send:IsEnabled())
for _,b in pairs(panel.buttons) do b:Click() end
panel.send:Click()
assert(E.form:IsShown() and #sent==0)
E.form.edits[1]:SetText("NO"); E.form.save:Click()
assert(E.form:IsShown() and #sent==0)
E.form.edits[1]:SetText("SEND"); E.form.save:Click(); Drain()
assert(#sent>1 and not C.sending and C.listening==key)
local event=C.receiver.scripts.OnEvent
local function receive(i,sender,channel)
    event(C.receiver,"CHAT_MSG_ADDON","FS_GUILD1",sent[i],channel or "GUILD",sender or "Alice-Realm")
end
receive(1,nil,"PARTY"); receive(2); assert(not C.received)
for i=1,#sent-1 do receive(i) end
receive(#sent,"Other"); assert(not C.received)
receive(#sent); assert(C.received and panel.review:IsEnabled())
FS.db.chat.timestamps=not FS.db.chat.timestamps
panel.destination:SetText("New import")
panel.review:Click()
assert(not C.listening and E.dialog.candidate and not E.dialog.apply:IsEnabled())
E.dialog.selectAll:Click(); E.dialog.apply:Click()
assert(FS.db.profiles.current=="New import" and not FS.db.chat.timestamps)
local code=assert(C:GuildCode("New import",panel.sections))
local n=#sent; local done
assert(C:SendGuild(key,code,function(msg) done=msg end))
TEST.combat=true; Drain(); TEST.combat=false
assert(#sent==n+1 and not C.sending and done==FS:Tr("MARKET_STOPPED"))
panel:Hide(); assert(not C.listening and not C.received and not next(C.fragments))
C_ChatInfo=old; C.registered=nil; C.guildPanel.sections={}
f:restore()

-- TEST: Versioned plugin tools register after startup with isolated errors and removable event listeners
ResetTest()
local FS=ForeverSuite
local api=assert(FS:GetAPI(1))
assert(not FS:GetAPI(2) and api.version==1 and api:IsEnabled("Guild") and not api:IsEnabled("Unknown"))
local state=api:State(); assert(state.ready and state.version==FS.version and state.theme==FS.db.appearance.theme)
state.profile="Other"; assert(api:State().profile~="Other")
local hits=0
api:On("ready",function() hits=hits+1 end)
assert(hits==1 and not api:On("unknown",function() end))
local errors=FS.runtimeErrors; FS.runtimeErrors={}
local remove=api:On("module",function() error("Example failure") end)
local good=api:On("module",function(name,on) assert(name=="QoL" and not on); hits=hits+1 end)
FS:SetModuleEnabled("QoL",false)
assert(hits==2 and #FS.runtimeErrors==1)
remove(); good(); FS:SetModuleEnabled("QoL",true)
assert(hits==2 and #FS.runtimeErrors==1)
FS.runtimeErrors=errors
FS:ShowWorkspacePage("tools")
assert(not api:RegisterTool("bad id","Tool","Help",function() end))
assert(api:RegisterTool("Example.Tool","Example","Tool help",function() hits=hits+1 end))
assert(not api:RegisterTool("Example.Tool","Example","Repeated",function() end))
local tools=FS.Workspace.tools
local tool=tools[#tools]
assert(tool.id=="plugin.Example.Tool")
TEST.combat=true; tool.open(); TEST.combat=false; tool.open()
assert(hits==3)
local spec={name="Frost",author="Test",base="Void Forge",accent="BBCCFF",surface="151525",border="7997BD"}
assert(api:RegisterTheme(spec) and not api:RegisterTheme(spec))
spec.name="Changed"; local catalog=FS.Community.catalog
assert(catalog[#catalog].name=="Frost")
table.remove(tools); table.remove(FS.Plugins.tools); table.remove(catalog)
FS.window:Hide()

-- TEST: Optional vendor stack prices use bag data and group-only reminders avoid redundant roster scans
ResetTest()
local FS=ForeverSuite
local Q,B=FS.modules.QoL,FS.modules.Buffs
local item={count=4,maxStack=20,price=50}
local line
local tip={AddLine=function(_,s) line=s end}
Q:StackPrices(tip,item); assert(not line)
Q:Data().stackPrices=true; Q:StackPrices(tip,item)
assert(line:find("0g 0s 50c",1,true) and line:find("0g 2s 0c",1,true) and line:find("0g 10s 0c",1,true))
line=nil; item.noValue=true; Q:StackPrices(tip,item)
item.noValue=nil; item.price=nil; Q:StackPrices(tip,item); assert(not line)
local raid,group,scan=IsInRaid,IsInGroup,B.ScanAuras
local inRaid,inGroup,calls=false,false,0
IsInRaid=function() return inRaid end
IsInGroup=function() return inGroup end
B.ScanAuras=function() calls=calls+1; return {} end
B:Data().reminders={[111]=true}; B:Data().reminderGroup="Group"; B:Apply()
assert(calls==0)
inGroup=true; B:Event("GROUP_ROSTER_UPDATE")
assert(calls==1 and B.reminder:IsShown())
for i=1,20 do B:Event("GROUP_ROSTER_UPDATE") end
assert(calls==1)
B:Data().reminderGroup="Raid"; B:Apply(); assert(not B.reminder:IsShown())
inRaid=true; B:Event("GROUP_ROSTER_UPDATE"); assert(B.reminder:IsShown() and calls==2)
B:Data().hideReminderCombat=true; TEST.combat=true; B:Event("PLAYER_REGEN_DISABLED"); TEST.combat=false
assert(not B.reminder:IsShown())
IsInRaid,IsInGroup,B.ScanAuras=raid,group,scan
B:Data().reminderGroup="Always"; B:Data().reminders={}; B:Apply()

-- TEST: Module locale keys translate live labels without changing view IDs or shareable settings
ResetTest()
local FS=ForeverSuite
FS:RegisterLocale("sample",{M_QOL_EXPERIENCE="Test XP ",OPTION_Raid="Test raid",["OPTION_Guild Tools"]="Guild sample"})
FS.db.language="sample"; FS:SelectLocale()
assert(FS:OptionText("Raid")=="Test raid" and FS:OptionText("Group")=="Group")
assert(FS.L.M_QOL_EXPERIENCE=="Test XP " and FS.L.M_GUILD_WHISPER=="Whisper")
local W=FS.modules.Workbench
W:Choose("Guild Tools")
assert(W.window.heading:GetText()=="Guild sample" and W:Data().view=="Guild Tools")
FS.db.language="enUS"; FS:SelectLocale()
FS.locales.sample=nil
W.window:Hide()

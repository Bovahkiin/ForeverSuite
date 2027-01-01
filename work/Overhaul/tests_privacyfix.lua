local P,E=FS.modules.Profiles,FS.Extensions
local manager=FS.db.profiles
local function checked(settings)
    return P:ReviewImport(E:Encode({format=1,settings=settings}))
end

-- A user can fill the last free slot while a preview is open.
local lists=FS.db.extras.checklists
for i=1,19 do lists["Local"..i]={[1]=i} end
local payload=assert(E:Decode(P:Export()))
payload.settings.extras.checklists={AAA={[101]=2}}
local review=assert(checked(payload.settings))
review.selected.extras=true
lists.Local20={[1]=20}
local current,backups=manager.current,#(manager.backups or {})
local ok,message=P:ImportSelected("Overflow",review)
assert(not ok and message and message:find("checklists",1,true),"Import evicted an existing checklist")
assert(manager.current==current and not manager.saved.Overflow and #(manager.backups or {})==backups)
for i=1,20 do assert(lists["Local"..i][1]==i) end
assert(not lists.AAA)
lists.Local20=nil
assert(P:ImportSelected("Merged",review))
assert(FS.db.extras.checklists.AAA[101]==2 and FS.db.extras.checklists.Local19[1]==19)
local stops={{map=42,x=.5,y=.4,name="Test"}}
for i=1,30 do assert(E:SaveRoute("Local"..i,stops)) end
assert(not P:Import("Full routes",{extras={routes={AAA=stops}}}))
assert(manager.current=="Merged" and not FS.db.extras.routes.AAA)
for i=1,30 do assert(FS.db.extras.routes["Local"..i][1].map==42) end
print("PASS: direct and previewed imports respect personal list capacity before switching, backing up or trimming")

local data=FS.db.extras
data.keywords={"Private-Example"}
data.keywordsEnabled=true
FS.db.vendor.history={{date="Today",text="Original transaction"}}
local encode,decode=E.Encode,E.Decode
local encodes,decodes=0,0
E.Encode=function(...) encodes=encodes+1;return encode(...) end
E.Decode=function(...) decodes=decodes+1;return decode(...) end
local preset=assert(P:ExportCommunity("Name","","","1"))
E.Encode,E.Decode=encode,decode
assert(encodes==1 and decodes==0)
local oversized={}
for i=1,10001 do oversized[i]=true end
assert(not pcall(E.Encode,E,oversized),"The encoder must respect the decoder's table size limit")
for _,code in ipairs({P:Export(),preset}) do
    assert(not code:find("Private-Example",1,true) and not code:find("Original transaction",1,true))
    local settings=assert(E:Decode(code)).settings
    local extra=settings.extras
    assert(not extra.keywords and extra.captureChat==nil and extra.trackGroups==nil and extra.showPrivateNotes==nil)
    assert(extra.checklists.AAA[101]==2 and extra.routes.Local1)
end
local incoming=assert(E:Decode(P:Export())).settings
incoming.extras.keywords={"Foreign"}
incoming.extras.keywordsEnabled=false
incoming.extras.captureChat=true
incoming.extras.trackGroups=true
incoming.extras.showPrivateNotes=true
incoming.vendor.history={{date="Yesterday",text="Foreign transaction"}}
assert(not checked(incoming),"Private-only changes should not appear in the preview")
incoming.extras.palette="High contrast"
review=assert(checked(incoming))
review.selected.extras=true
data.keywords[1]="Edited locally"
assert(P:ImportSelected("Reviewed",review))
data=FS.db.extras
assert(data.palette=="High contrast" and data.keywordsEnabled and data.keywords[1]=="Edited locally")
assert(not data.captureChat and not data.trackGroups and not data.showPrivateNotes)
data.trackGroups=true
assert(P:Import("Direct",{vendor=incoming.vendor}))
assert(FS.db.vendor.history[1].text=="Original transaction" and FS.db.extras.trackGroups)
assert(FS.db.extras.keywords[1]=="Edited locally")
local legacy=assert(checked({welcome=not FS.db.welcome}))
assert(#legacy.sections==1 and legacy.sections[1].key=="welcome")
assert(P:Load("Reviewed") and FS.db.extras.trackGroups,"Local profiles should retain their own choices")
print("PASS: single-pass community export, local chat filters, privacy choices and transaction history across old and new imports")

local C,identity=FS.Community,FS.GuildTools.Identity
FS.GuildTools.Identity=function() return "TestGuild-TestRealm" end
local guildCode=assert(C:GuildCode(manager.current,{layout=true,actionBars=true,chat=true,extras=true}))
local publicCode=assert(P:PreparePublicPreset("Local","1"))
assert(P:ValidPublicPreset(E:Decode(publicCode)) and C:ReadGuild(guildCode))
assert(not publicCode:find("Edited locally",1,true) and not guildCode:find("Edited locally",1,true))
local changed=assert(E:Decode(guildCode))
changed.sections.extras={captureChat=true}
assert(not C:ReadGuild(E:Encode(changed)))
local menu=FS.db.actionBars.menu
FS.db.actionBars.menu=not menu
local shared=assert(C:ReviewGuild(guildCode))
shared.selected.actionBars=true
FS.GuildTools.Identity=function() return "AnotherGuild-TestRealm" end
assert(not C:ApplyGuild(shared,"Guild copy"))
FS.GuildTools.Identity=function() return "TestGuild-TestRealm" end
assert(C:ApplyGuild(shared,"Guild copy"))
FS.GuildTools.Identity=identity
assert(FS.db.actionBars.menu==menu and FS.db.extras.keywords[1]=="Edited locally")
print("PASS: public HUD, guild allowlist, stale membership rejection and scoped application")

manager.communityPresets={bad={name=99,author=true,code="invalid"},normal={name="example",code=preset}}
local entries=P:CommunityPresetNames()
assert(#entries==2 and manager.communityPresets.normal.code==preset)
assert(type(manager.communityPresets.bad.name)=="string" and manager.communityPresets.bad.author=="")
assert(manager.communityPresets.normal.version=="")
local api=FS:GetAPI(1)
local remove=api:On("theme",function() error("ExampleMember-ExampleRealm") end)
FS.Plugins:Emit("theme")
remove()
local event=FS.events:GetScript("OnEvent")
event(FS.events,"ADDON_ACTION_BLOCKED","ExampleAddon","SetPoint")
event(FS.events,"ADDON_ACTION_FORBIDDEN","ExampleAddon","SetPoint(Synthetic-Player)")
assert(FS.runtimeErrors[#FS.runtimeErrors]:find("Synthetic-Player",1,true))
assert(FS.runtimeErrors[1]:find("ExampleMember-ExampleRealm",1,true))
for _,report in ipairs({FS:SupportReport(),table.concat(FS:DiagnosticLines(),"\n")}) do
    assert(report:find("PLUGIN_ERROR",1,true) and not report:find("ExampleMember-ExampleRealm",1,true))
    assert(report:find("ExampleAddon",1,true) and report:find("SetPoint",1,true))
    assert(report:find("ADDON_ACTION_FORBIDDEN",1,true) and not report:find("Synthetic-Player",1,true))
end
FS.runtimeErrors=nil
print("PASS: malformed preset metadata does not block the library and support reports keep free-form error details local")

-- Chat filters run once per visible chat frame. A missing line ID must not
-- retain a whisper when only keyword alerts are enabled.
local W,options=E.workbench,FS.db.extras
local alerts,originalAlert=0,E.Alert
E.Alert=function(_,kind) if kind=="Keyword" then alerts=alerts+1 end end
options.keywords,options.keywordsEnabled,options.captureChat={"Example"},true,false
E:UpdateFilters()
local function whisper(sender,text,line)
    E.filter(nil,"CHAT_MSG_WHISPER",text,sender,nil,nil,nil,nil,nil,nil,nil,nil,line)
    local key=tostring(E.lastChatKey)
    assert(not key:find(sender,1,true) and not key:find(text,1,true),"Private chat retained in duplicate key")
end
local who,text="ExampleSender","Example message"
whisper(who,text); whisper(who,text)
assert(alerts==1 and #E.chat==0)
whisper(who,"Example messagF"); whisper("ExampleSendeR",text)
assert(alerts==3 and #E.chat==0)
options.keywordsEnabled=false; E:UpdateFilters()
assert(E.lastChatKey==nil)
W:Data().view="Chat history"
W:Perform(1)
whisper(who,text); whisper(who,text)
assert(#E.chat==1)
whisper(who,text,42); whisper(who,text,42); whisper(who,text,43)
assert(#E.chat==3)
W:Perform(3)
assert(#E.chat==0 and E.lastChatKey==nil)
whisper(who,text,43)
assert(#E.chat==1)
options.keywordsEnabled=true
W:Perform(1)
assert(not options.captureChat and E.lastChatKey==nil)
E.Alert=originalAlert
print("PASS: missing chat IDs deduplicate without retaining private text, clear and stop reset the key")

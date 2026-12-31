local P=FS.GamePanels
local v,m=P.views.Calendar,P.views.Macros
local saved={C_Calendar,C_DateAndTime,GetNumMacros,GetMacroInfo,CreateMacro,EditMacro,DeleteMacro,PickupMacro,Constants,issecretvalue}
local secret={}
issecretvalue=function(value) return value==secret end
local ctx,reply,identity,stale=nil,nil,123,false
local opened=0
C_DateAndTime={GetCurrentCalendarTime=function() return {year=2026,month=12,monthDay=26} end}
C_Calendar={
    OpenCalendar=function() opened=opened+1 end,
    GetMonthInfo=function(offset)
        if offset==0 then return {year=2026,month=12,numDays=31,firstWeekday=3} end
        if offset==1 then return {year=2027,month=1,numDays=31,firstWeekday=6} end
    end,
    GetNumPendingInvites=function() return 1 end,
    GetNumDayEvents=function(offset,day)
        if offset~=0 then return 0 end
        return day==26 and 6 or day==25 and 1 or 0
    end,
    GetDayEvent=function(offset,day,i)
        if day==25 then return {calendarType="HOLIDAY",title="Festival",startTime={hour=10,minute=0}} end
        if i==2 then return {eventID=202,title="Guild",calendarType="GUILD_EVENT",inviteStatus=7,inviteType=1} end
        if i==3 then return {eventID=203,title="Confirmed",calendarType="PLAYER",inviteStatus=3} end
        if i==6 then return {title=secret,calendarType="PLAYER"} end
        return {eventID=identity+i,title="Raid "..i,calendarType="PLAYER",inviteStatus=0,modStatus=i==5 and "CREATOR" or "",
                startTime={hour=19,minute=30},invitedBy="Leader",isLocked=i==4}
    end,
    GetHolidayInfo=function() return {description="Free food for everyone."} end,
    ContextMenuSelectEvent=function(offset,day,i) ctx={offsetMonths=offset,monthDay=day,eventIndex=stale and i+1 or i} end,
    ContextMenuGetEventIndex=function() return ctx end,
    ContextMenuInviteAvailable=function() reply="accepted" end,
    ContextMenuInviteTentative=function() reply="tentative" end,
    ContextMenuInviteDecline=function() reply="declined" end,
    ContextMenuEventSignUp=function() reply="signup" end,
}
assert(P:Show("Calendar"))
local c=v.calendar
assert(opened==1 and c.offset==0 and c.day==26 and #c.events[26]==5)
assert(c.cells[28].rail:IsShown() and c.rows[1]:GetText():find("19:30") and c.actions[1]:IsShown())
Click(c.actions[1]); assert(c.confirm==1 and not reply)
Click(c.cancel); assert(not reply and not c.confirm)
Click(c.actions[1]); identity=456; Click(c.confirmButton); assert(not reply)
v:Render()
stale=true; Click(c.actions[1]); Click(c.confirmButton); assert(not reply)
stale=false; Click(c.actions[2]); Click(c.confirmButton); assert(reply=="tentative" and ctx.eventIndex==1)
Click(c.rows[2]); assert(c.actions[1]:GetText()=="Sign up" and not c.actions[2]:IsShown())
Click(c.actions[1]); assert(reply=="tentative")
Click(c.confirmButton); assert(reply=="signup" and ctx.eventIndex==2)
Click(c.rows[3]); assert(not c.actions[1]:IsShown())
Click(c.rows[4]); assert(not c.actions[2]:IsShown())
Click(c.after); assert(c.first==5 and not c.actions[1]:IsShown())
v:Select("invites"); assert(#c.events[26]==4)
v:Select("resets"); assert(c.day==25 and c.description:GetText():find("Free food"))
Click(c.next); assert(c.month.year==2027 and c.month.month==1 and not c.selected)
Click(c.today); assert(c.month.year==2026)
v:Select("month")
local frames=#TEST.frames
for i=1,5 do v:Render() end
assert(#TEST.frames==frames and not c.confirm)
v:Close()
assert(not next(c.events))
print("PASS: real calendar months, holidays, invitations, stale responses, creator and locked event filtering")

Constants={MacroConsts={MAX_ACCOUNT_MACROS=3,MAX_CHARACTER_MACROS=2,MAX_MACRO_LENGTH=255}}
local records={{"Alert",134400,"/wave"},{"Dance",134401,"/dance"},[4]={"Character",134402,"/hello"}}
local writes,deletes,drag=0,0
GetNumMacros=function() return records[2] and 2 or 1,records[5] and 2 or 1 end
GetMacroInfo=function(i) if records[i] then return unpack(records[i]) end end
EditMacro=function(id,name,icon,body)
    writes=writes+1
    records[id]={name or records[id][1],icon or records[id][2],body}; return id
end
CreateMacro=function(name,icon,body,personal)
    assert(personal)
    writes=writes+1; records[5]={name,icon,body}; return 5
end
DeleteMacro=function(id) deletes=deletes+1; records[id]=nil end
PickupMacro=function(id) drag=id end
assert(P:Show("Macros"))
local e=m.macros
local function input(box,text)
    box:SetText(text); box.scripts.OnTextChanged(box,true)
end
assert(e.draft.original.id==1 and #e.rows==2 and e.body:GetText()=="/wave")
e.buttons[1].scripts.OnDragStart(e.buttons[1]); assert(drag==1)
input(e.search,"Dan"); assert(e.buttons[1].macro.id==2 and not e.buttons[2]:IsShown())
input(e.search,""); Click(e.buttons[2]); assert(e.draft.original.id==2)
input(e.body,"/wave\n/dance")
Click(e.save); assert(e.confirm=="save" and writes==0)
input(e.body,"/dance\n/wave"); assert(not e.confirm)
Click(e.save); records[2][1]="External"
Click(e.save); assert(writes==0 and records[2][1]=="External")
Click(e.cancel); assert(e.name:GetText()=="External")
input(e.name,"Dancing"); Click(e.save); Click(e.save)
assert(writes==1 and records[2][1]=="Dancing")
Click(e.remove); Click(e.cancel); assert(not e.confirm and deletes==0)
Click(e.remove); Click(e.remove); assert(deletes==1 and #e.rows==1)
m:Select("character")
assert(e.draft.original.id==4 and e.total==1)
Click(e.new); input(e.name,"Greeting"); input(e.body,"/hello")
m:Render(); assert(e.name:GetText()=="Greeting")
m:Select("account"); m:Select("character"); assert(e.body:GetText()=="/hello" and not e.draft.original)
GetMacroIcons=function(list) list[1]=135940 end
Click(e.icon); assert(e.popup:IsShown())
Click(e.picker.tabIcons.cells[2]); assert(not e.popup:IsShown() and e.draft.icon==135940)
Click(e.save); TEST.combat=true; Click(e.save); TEST.combat=false; assert(writes==1)
Click(e.save); assert(writes==2 and records[5][1]=="Greeting" and e.draft.original.id==5)
m:Close()
C_Calendar=nil; GetMacroInfo=nil
assert(not P:Enabled("Macros") and not P:Enabled("Calendar"))
C_Calendar,C_DateAndTime,GetNumMacros,GetMacroInfo,CreateMacro,EditMacro,DeleteMacro,PickupMacro,Constants,issecretvalue=unpack(saved,1,10)
print("PASS: account and character macro indices, drafts, icon picker, stale indices, explicit saves, deletion and drag")

local _,FS=...
local T=FS.Tools
local Q=T:Module("QoL","qol",FS.L.M_QOL_LEVELING_QOL,FS.L.M_QOL_LEVEL_PROGRESS_INVITE_TOOLS_AND_OPTIONAL,{autoDismount=false,showXP=true,showToNext=true,showRested=true,showQuestTip=true},{"PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","UI_ERROR_MESSAGE"})
Q.options={{key="autoDismount",label=FS.L.M_QOL_DISMOUNT_AFTER_A_MOUNTED_ACTION_ERROR},{key="showXP",label=FS.L.M_QOL_SHOW_EXPERIENCE_SUMMARY},{key="showToNext",label=FS.L.M_QOL_SHOW_EXPERIENCE_TO_NEXT_LEVEL},{key="showRested",label=FS.L.M_QOL_SHOW_RESTED_EXPERIENCE},{key="showQuestTip",label=FS.L.M_QOL_SHOW_QUEST_SETTINGS_REMINDER}}
FS.defaults.qol.stackPrices=false
Q.options[#Q.options+1]={key="stackPrices",label=FS.L.M_QOL_SHOW_VENDOR_PRICES_BY_STACK_IN,
    help=FS.L.M_QOL_COMPARE_ONE_ITEM_THE_CURRENT_STACK}
function Q:StackPrices(tooltip,row)
    if not self:Data().stackPrices or FS.Compatibility.featureOff.stack or not FS:IsModuleEnabled(self.name) or row.stock or row.empty or row.noValue then return end
    local price,count,limit=row.price,row.count,row.maxStack
    if not T:Number(price) or price<=0 or not T:Number(count) or count<1 or not T:Number(limit) or limit<=1 or count>limit then return end
    local V=FS.modules.Vendor
    tooltip:AddLine(FS:Tr("QOL_STACK_PRICE",V:Money(price),count,V:Money(price*count),limit,V:Money(price*limit)),.95,.8,.42,true)
end
function Q:WantsEvent(event,shown)
    if event=="UI_ERROR_MESSAGE" then return self:Data().autoDismount end
    -- The experience bar and leveling session maintain their own subscriptions.
    return shown
end
function Q:Event(event,code,text)
    if event~="UI_ERROR_MESSAGE" or not self:Data().autoDismount or InCombatLockdown() then return end
    if T:Text(text)~="" and (text==ERR_ATTACK_MOUNTED or text==ERR_NOT_WHILE_MOUNTED) then
        if T:Call(IsMounted) and not T:Call(IsFlying) then T:Call(Dismount) end
    end
end
function Q:Build()
    self.rows={}; local xp,maximum,rested=T:Call(UnitXP,"player"),T:Call(UnitXPMax,"player"),T:Call(GetXPExhaustion)
    if T:Number(xp) and T:Number(maximum) and maximum>0 then
        if self:Data().showXP then self.rows[#self.rows+1]={text=FS.L.M_QOL_EXPERIENCE..xp.." / "..maximum.." ("..math.floor(xp/maximum*100).."%)"} end
        if self:Data().showToNext then self.rows[#self.rows+1]={text=FS.L.M_QOL_TO_NEXT_LEVEL..(maximum-xp)} end
    elseif self:Data().showXP or self:Data().showToNext then self.rows[#self.rows+1]={text=FS.L.M_QOL_EXPERIENCE_PROGRESS_IS_UNAVAILABLE_OR_YOU} end
    if self:Data().showRested then self.rows[#self.rows+1]={text=FS.L.M_QOL_RESTED_EXPERIENCE..(T:Number(rested) and rested or 0)} end
    if self:Data().showQuestTip then self.rows[#self.rows+1]={text=FS.L.M_QOL_QUEST_CONVENIENCE_OPTIONS_ARE_IN_THE} end
    self.status=FS.L.M_QOL_INVITES_ARE_SENT_ONLY_WHEN_YOU
end
Q.actions={{label=FS.L.M_QOL_INVITE,run=function(_,text) text=T:Text(text):match("^%s*(.-)%s*$"); if text~="" and #text<=80 and not InCombatLockdown() then T:Call(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit,text) end end},{label=FS.L.M_QOL_DISMOUNT,run=function() if not InCombatLockdown() and not T:Call(IsFlying) then T:Call(Dismount) end end},{label=FS.L.M_QOL_QUESTS,run=function() FS.modules.Quests:ShowWindow() end}}

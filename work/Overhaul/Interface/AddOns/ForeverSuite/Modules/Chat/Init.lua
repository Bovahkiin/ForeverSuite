local _,FS=...
local T=FS.Tools
local C=T:Module("Chat","chat",FS.L.M_CHAT_CHAT,FS.L.M_CHAT_CUSTOMIZE_CHAT_PANELS_BUTTONS_TABS_INPUT,
    {styleWindow=true,styleTabs=true,styleInput=true,styleButtons=true,fontSize=14,outline=false,backgroundOpacity=.85,borderColor="Theme",timestamps=false,timestampFormat="24h",fade=false,fadeDelay=120,historyLines=512},
    {"UPDATE_CHAT_WINDOWS","UPDATE_FLOATING_CHAT_WINDOWS","PLAYER_ENTERING_WORLD"})
C.options={{key="styleWindow",label=FS.L.M_CHAT_STYLE_CHAT_PANELS},{key="styleTabs",label=FS.L.M_CHAT_STYLE_CHAT_TABS},{key="styleInput",label=FS.L.M_CHAT_STYLE_MESSAGE_INPUT},
    {key="styleButtons",label=FS.L.M_CHAT_STYLE_CHAT_BUTTONS},
    {key="fontSize",label=FS.L.M_CHAT_TEXT_SIZE,values={12,13,14,16,18}}, {key="outline",label=FS.L.M_CHAT_OUTLINED_TEXT},
    {key="backgroundOpacity",label=FS.L.M_CHAT_BACKGROUND_OPACITY,values={.55,.7,.85,.95,1},format=function(v) return math.floor(v*100+.5).."%" end},
    {key="borderColor",label=FS.L.M_CHAT_BORDER_COLOR,values={"Theme","Cyan","Gold","Violet","Blue","Green","None"}},
    {key="timestamps",label=FS.L.M_CHAT_CHAT_TIMESTAMPS},{key="timestampFormat",label=FS.L.M_CHAT_TIMESTAMP_FORMAT,values={"24h","24h + seconds","12h"}},
    {key="fade",label=FS.L.M_CHAT_FADE_OLDER_MESSAGES},{key="fadeDelay",label=FS.L.M_CHAT_FADE_DELAY,values={30,60,120,300},format=function(v) return v.."s" end},
    {key="historyLines",label=FS.L.M_CHAT_MESSAGE_HISTORY,values={128,256,512,1024}}}
C.colors={Cyan={.12,.72,.86},Gold={.95,.68,.24},Violet={.65,.45,.95},Blue={.22,.52,1},Green={.2,.8,.65},None={0,0,0}}
local normalize=C.NormalizeSettings
function C:NormalizeSettings()
    local data=self:Data()
    if not data.themeBorderInitialized then
        if data.borderColor=="Cyan" then data.borderColor="Theme" end
        data.themeBorderInitialized=true
    end
    normalize(self)
end
function C:ThemeColor()
    return {FS.Themes:Color(.12,.72,.86,nil,.85)}
end
C.original={}
local function frameOption(frame,state,key,get,set,enabled,desired)
    local current=T:Call(get,frame)
    if current==nil then return end
    local owned=state[key]
    if not enabled then
        if owned and current==owned.applied and current~=owned.previous then T:Call(set,frame,owned.previous) end
    elseif current~=desired then
        if not owned or current~=owned.applied then owned={previous=current}; state[key]=owned end
        owned.applied=desired
        T:Call(set,frame,desired)
    end
end
function C:FrameOptions(frame,enabled)
    local state=self.original[frame]
    if not state then
        if not enabled then return end
        state={}; self.original[frame]=state
    end
    local data=self:Data()
    -- Theme changes must not rebuild the scrolling history or restart message fades.
    frameOption(frame,state,"fading",frame.GetFading,frame.SetFading,enabled,data.fade)
    frameOption(frame,state,"delay",frame.GetTimeVisible,frame.SetTimeVisible,enabled,data.fadeDelay)
    frameOption(frame,state,"history",frame.GetMaxLines,frame.SetMaxLines,enabled,data.historyLines)
    if not enabled then self.original[frame]=nil end
end
function C:Event(event)
    if not FS.Style then return end
    if event=="PLAYER_REGEN_ENABLED" and self.pendingChat then FS.Style:Chat()
    elseif event=="UPDATE_CHAT_WINDOWS" or event=="UPDATE_FLOATING_CHAT_WINDOWS" then FS.Style:RefreshChatTabs() end
end
local formats={["24h"]="%H:%M",["24h + seconds"]="%H:%M:%S",["12h"]="%I:%M %p"}
function C:ApplyTimestamps(enabled)
    if InCombatLockdown() then return end
    local current=T:Call(C_CVar and C_CVar.GetCVar or GetCVar,"showTimestamps")
    local write=C_CVar and C_CVar.SetCVar or SetCVar
    if not enabled then
        if self.originalTimestamp~=nil and current==self.appliedTimestamp and current~=self.originalTimestamp then
            T:Call(write,"showTimestamps",self.originalTimestamp)
        end
        self.originalTimestamp,self.appliedTimestamp=nil,nil
        return
    end
    local desired=self:Data().timestamps and formats[self:Data().timestampFormat] or "none"
    if current~=nil and current~=desired and write then
        if current~=self.appliedTimestamp then self.originalTimestamp=current end
        self.appliedTimestamp=desired
        T:Call(write,"showTimestamps",desired)
    end
end
function C:Apply()
    if InCombatLockdown() then return end
    self:ApplyTimestamps(true)
    if FS.Style then FS.Style:Chat() end
end
local base=C.SettingsChanged
function C:SettingsChanged()
    base(self)
    if not InCombatLockdown() and not FS:IsModuleEnabled(self.name) then
        self:ApplyTimestamps(false)
        if FS.Style then FS.Style:Chat() end
    end
end
function C:ShowWindow()
    if InCombatLockdown() then FS:Print(FS.L.M_CHAT_LEAVE_COMBAT_TO_OPEN_CHAT_SETTINGS); return end
    FS.Beginner:ShowModule(self.name)
end
C.settingsHint=FS.L.M_CHAT_CHANGES_APPLY_TO_ALL_CHAT_WINDOWS
C.openLabel=FS.L.M_CHAT_START_TYPING_IN_CHAT
function C:settingsAction()
    local frame=DEFAULT_CHAT_FRAME or ChatFrame1
    local name=T:Text(frame and T:Call(frame.GetName,frame))
    local input=T:Call(ChatEdit_GetActiveWindow) or (frame and (frame.editBox or frame.EditBox)) or (name~="" and _G[name.."EditBox"]) or ChatFrame1EditBox
    if not input then FS:Print(FS.L.M_CHAT_CHAT_INPUT_IS_NOT_AVAILABLE_YET); return end
    FS:CloseSettingsScreens()
    if FS.window then FS.window:Hide() end
    if type(ChatEdit_ActivateChat)=="function" then local ok=pcall(ChatEdit_ActivateChat,input); if ok then return end end
    T:Call(input.Show,input); T:Call(input.SetFocus,input)
end

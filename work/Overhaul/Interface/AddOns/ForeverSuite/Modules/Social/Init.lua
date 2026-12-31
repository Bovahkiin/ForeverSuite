local _,FS=...
local T=FS.Tools
local S=T:Module("Social","social",FS.L.M_SOCIAL_SOCIAL,FS.L.M_SOCIAL_CUSTOMIZE_CONTACTS_AND_YOUR_SEARCHABLE_FRIENDS,
    {styleContacts=true,onlineOnly=false,onlineFirst=true,sortByName=true,showLevel=true,showClass=true,showZone=true,showNotes=false},
    {"FRIENDLIST_UPDATE","PLAYER_ENTERING_WORLD"})
S.options={{key="styleContacts",label=FS.L.M_SOCIAL_STYLE_CONTACTS_WINDOW},{key="onlineOnly",label=FS.L.M_SOCIAL_ONLINE_FRIENDS_ONLY},{key="onlineFirst",label=FS.L.M_SOCIAL_ONLINE_FRIENDS_FIRST},{key="sortByName",label=FS.L.M_SOCIAL_SORT_NAMES_ALPHABETICALLY},{key="showLevel",label=FS.L.M_SOCIAL_SHOW_LEVEL},{key="showClass",label=FS.L.M_SOCIAL_SHOW_CLASS},{key="showZone",label=FS.L.M_SOCIAL_SHOW_ZONE},{key="showNotes",label=FS.L.M_SOCIAL_SHOW_FRIEND_NOTES}}
function T:PlayerCaption(info,data)
    local parts={info.name,info.online and FS.L.WORD_ONLINE or FS.L.WORD_OFFLINE}
    if data.showRank and T:Text(info.rank)~="" then parts[#parts+1]=info.rank end
    if data.showLevel and T:Number(info.level) then parts[#parts+1]="Lv "..info.level end
    if data.showClass and T:Text(info.class)~="" then parts[#parts+1]=info.class end
    if data.showZone and T:Text(info.zone)~="" then parts[#parts+1]=info.zone end
    if data.showNotes and T:Text(info.note)~="" then parts[#parts+1]=info.note end
    return table.concat(parts," | ")
end
function T:SortPlayers(rows,data)
    table.sort(rows,function(a,b)
        if data.onlineFirst and a.online~=b.online then return a.online end
        if data.sortByName and a.name:lower()~=b.name:lower() then return a.name:lower()<b.name:lower() end
        return a.index<b.index
    end)
end
function S:WantsEvent(_,shown) return shown end
function S:Build()
    self.rows={}; local F=C_FriendList; local data=self:Data()
    for i=1,(T:Call(F and F.GetNumFriends) or T:Call(GetNumFriends) or 0) do
        local info=T:Call(F and F.GetFriendInfoByIndex,i)
        if not info then local name,level,class,area,connected,status,note=T:Call(GetFriendInfo,i); info=name and {name=name,level=level,className=class,connected=connected,area=area,notes=note} end
        if info and T:Text(info.name)~="" then
            local online=FS.HUD:Safe(info.connected) and info.connected==true
            if not data.onlineOnly or online then
                local row={index=i,name=T:Text(info.name),online=online,level=info.level,class=info.className or info.class,zone=info.area,note=info.notes or info.note}
                row.text=T:PlayerCaption(row,data); self.rows[#self.rows+1]=row
            end
        end
    end
    T:SortPlayers(self.rows,data); self.status=#self.rows..FS.L.M_SOCIAL_FRIENDS_SELECT_A_FRIEND_WHISPER_PREPARES
end
local base=S.SettingsChanged
function S:SettingsChanged() base(self); FS.GamePanels:Sync(); if FS.NativeWindows then FS.NativeWindows:Refresh() end end
S.actions={{label=FS.L.M_SOCIAL_WHISPER,run=function(self) if self.selected and self.selected.name then T:Call(ChatFrame_SendTell,self.selected.name) end end},{label=FS.L.M_SOCIAL_CONTACTS,run=function() if not FS.GamePanels:Show('Contacts') then T:Call(ToggleFriendsFrame) end end},{label=FS.L.M_SOCIAL_REFRESH,run=function() T:Call(C_FriendList and C_FriendList.ShowFriends or ShowFriends) end}}

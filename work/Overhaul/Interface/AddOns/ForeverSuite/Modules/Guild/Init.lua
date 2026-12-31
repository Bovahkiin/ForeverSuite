local _,FS=...
local T=FS.Tools
local G=T:Module("Guild","guild",FS.L.M_GUILD_GUILD,FS.L.M_GUILD_CUSTOMIZE_GUILD_COMMUNITIES_AND_YOUR_SEARCHABLE,
    {styleWindow=true,onlineOnly=false,onlineFirst=true,sortByName=true,showRank=true,showLevel=true,showClass=true,showZone=true,showNotes=false},
    {"GUILD_ROSTER_UPDATE","PLAYER_GUILD_UPDATE","PLAYER_ENTERING_WORLD"})
G.options={{key="styleWindow",label=FS.L.M_GUILD_STYLE_GUILD_COMMUNITIES},{key="onlineOnly",label=FS.L.M_GUILD_ONLINE_MEMBERS_ONLY},{key="onlineFirst",label=FS.L.M_GUILD_ONLINE_MEMBERS_FIRST},{key="sortByName",label=FS.L.M_GUILD_SORT_NAMES_ALPHABETICALLY},{key="showRank",label=FS.L.M_GUILD_SHOW_GUILD_RANK},{key="showLevel",label=FS.L.M_GUILD_SHOW_LEVEL},{key="showClass",label=FS.L.M_GUILD_SHOW_CLASS},{key="showZone",label=FS.L.M_GUILD_SHOW_ZONE},{key="showNotes",label=FS.L.M_GUILD_SHOW_PUBLIC_MEMBER_NOTES}}
function G:WantsEvent(_,shown) return shown end
function G:Build()
    self.rows={}; local data=self:Data()
    for i=1,(T:Call(GetNumGuildMembers) or 0) do
        local name,rank,_,level,class,zone,note,officerNote,online=T:Call(GetGuildRosterInfo,i)
        if T:Text(name)~="" then
            online=FS.HUD:Safe(online) and online==true
            if not data.onlineOnly or online then
                local row={index=i,name=name,rank=rank,level=level,class=class,zone=zone,note=note,online=online}
                row.text=T:PlayerCaption(row,data); self.rows[#self.rows+1]=row
            end
        end
    end
    T:SortPlayers(self.rows,data)
    local name=T:Call(GetGuildInfo,"player")
    self.status=name and name.." | "..#self.rows..FS.L.M_GUILD_MEMBERS_SHOWN_WHISPER_PREPARES_YOUR_MESSAGE or FS.L.M_GUILD_JOIN_A_GUILD_TO_SEE_ITS
end
local base=G.SettingsChanged
function G:SettingsChanged() base(self); FS.GamePanels:Sync(); if FS.NativeWindows then FS.NativeWindows:Refresh() end end
G.actions={{label=FS.L.M_GUILD_WHISPER,run=function(self) if self.selected and self.selected.name then T:Call(ChatFrame_SendTell,self.selected.name) end end},{label=FS.L.M_GUILD_GUILD_WINDOW,run=function() if not FS.GamePanels:Show('Guild') then T:Call(ToggleGuildFrame) end end},{label=FS.L.M_GUILD_REFRESH,run=function() T:Call(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster) end}}

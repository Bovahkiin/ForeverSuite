local _,FS=...
FS.patchNotes={
    {version="1.0.20",lines={
        "The replacement bank now offers bank-slot purchases when supported by the client, with the cost shown and the game's confirmation required.",
        "Quartermaster shows Bags and Bank together; other layouts switch panes with the header buttons.",
    }},
    {version="1.0.19",lines={
        "Community presets can be previewed, selectively applied, backed up and kept in your local Profile Center library.",
        "Guided Setup now previews supported navigation and nameplate addon choices before applying your setup.",
    }},
    {version="1.0.18",lines={
        "Personal lists such as guild favorites, notes, wishlists and routes now stay with your character when you switch profiles.",
        "Importing a profile merges its personal lists into yours instead of replacing them. Use /fs restore lists to add back lists from the upgrade.",
    }},
}
function FS:ShowUpdateNotesOnLogin()
    local seen=self.db.patchLog
    if not seen.showOnLoad or seen.lastSeenVersion==self.version then return false end
    if not self:ShowPatchLog(false,true) then return false end
    seen.lastSeenVersion=self.version
    return true
end

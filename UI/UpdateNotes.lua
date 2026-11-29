local _,FS=...
FS.patchNotes={
    {version="1.0.16",lines={
        "Vault categories now leave room for item details and page controls.",
        "See the new ForeverSuite previews on our project pages.",
    }},
}
function FS:ShowUpdateNotesOnLogin()
    local seen=self.db.patchLog
    if not seen.showOnLoad or seen.lastSeenVersion==self.version then return false end
    if not self:ShowPatchLog(false,true) then return false end
    seen.lastSeenVersion=self.version
    return true
end

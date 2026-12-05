local _,FS=...
FS.patchNotes={
    {version="1.0.17",lines={
        "Smaller download: runtime textures are now compressed PNGs, about 84 percent smaller, with no visual change.",
        "Faster offline checks before each release.",
    }},
}
function FS:ShowUpdateNotesOnLogin()
    local seen=self.db.patchLog
    if not seen.showOnLoad or seen.lastSeenVersion==self.version then return false end
    if not self:ShowPatchLog(false,true) then return false end
    seen.lastSeenVersion=self.version
    return true
end

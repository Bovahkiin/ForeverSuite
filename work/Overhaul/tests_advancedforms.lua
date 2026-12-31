local center=FS.window
local function checkControls(panel,where)
    local boxes={}
    for _,c in ipairs({panel:GetChildren()}) do
        local kind=c:GetObjectType()
        if c:IsShown() and (kind=="Button" or kind=="CheckButton" or kind=="EditBox") then
            local caption=c:GetText() or ""
            if kind=="Button" then
                assert(caption:find("%S") and c:GetScript("OnClick"),where.." blank or inactive button")
            end
            -- The simulator keeps both short and full SetPoint signatures.
            local p={c:GetPoint()}
            assert(p[1]=="TOPLEFT" and (#p==3 or p[2]==panel and p[3]=="TOPLEFT"),where.." anchor "..caption)
            local x,y,w,h=p[#p-1],-p[#p],c:GetWidth(),c:GetHeight()
            assert(x>=0 and y>=0 and w>0 and h>0 and x+w<=panel:GetWidth() and y+h<=panel:GetHeight(),
                where.." outside panel: "..caption)
            for _,b in ipairs(boxes) do
                assert(x>=b.right or x+w<=b.x or y>=b.bottom or y+h<=b.y,
                    where.." overlap: "..caption.." / "..b.caption)
            end
            boxes[#boxes+1]={x=x,y=y,right=x+w,bottom=y+h,caption=caption}
        end
    end
    assert(#boxes>=2,where.." missing controls")
end

local function checkShared(panel,name)
    local vendor=name=="Vendor"
    assert(panel.module==name and panel.advanced==true and (not panel.more or not panel.more:IsShown()))
    assert(panel.save:IsShown() and panel.mode:IsShown()==vendor and panel.source:IsShown()==vendor)
    assert(panel.color:IsShown()==not vendor and panel.intensity:IsShown()==not vendor)
    for _,key in ipairs({"repairLimit","restockBudget","moneyReserve"}) do
        assert(panel.fields[key]:IsShown()==vendor and panel.fieldLabels[key]:IsShown()==vendor,key)
    end
    local count=0
    for _,entry in ipairs(panel.toggles) do
        local bagOption=entry.key:match("^bags%.") or entry.key:match("^glow%.")
        local wanted=vendor==(not bagOption)
        assert(entry.control:IsShown()==wanted,name.." toggle "..entry.key)
        if wanted then count=count+1 end
    end
    assert(count>0)
end

local custom={
    Gear={"indicator","warn","threshold"},
    UnitFrames={"focus","pet","party","raid","targettarget","healthText","powerText","dispel","autoRaidSize"},
    ActionBars={"move","barStyle","menu","mouseover","fade","quickBind"},
    Nameplates={"enemies","friendlyPlayers","friendlyNPCs","provider","designer"},
    Loot={"clear"},
}
local function verify(name)
    FS:ShowWorkspacePage("modules")
    FS:ConfigureModule(name)
    local f=assert(center.embeddedPage,name)
    assert(f.fsSettingsName==name and f:IsShown() and f:GetParent()==center.bodyContent,name)
    local back=assert(f.back or f.fsForm and f.fsForm.back,name)
    if f.fsForm then
        assert(f.fsForm.back==back and select(2,back:GetPoint())==632,name.." lost the header back button")
    end
    local pages=f.optionPages or 1
    local seen={}
    for page=1,pages do
        if page>1 then f.nextOptions:Click() end
        local where=name.." page "..page
        assert((f.optionsPage or 1)==page and back:IsShown(),where)
        checkControls(f,where)
        if name=="Bags" or name=="Vendor" then checkShared(f,name) end
        for _,id in ipairs(custom[name] or {}) do assert(f[id]:IsShown(),where.." "..id) end
        if f.open then
            assert(f.open:IsShown(),where)
            for _,o in ipairs(FS.modules[name].options) do
                if f[o.key]:IsShown() then
                    assert(not seen[o.key],where.." repeated option "..o.key)
                    seen[o.key]=true
                end
            end
        end
    end
    if f.open then
        for _,o in ipairs(FS.modules[name].options) do assert(seen[o.key],name.." missing option "..o.key) end
    end
    for page=pages,2,-1 do
        f.previousOptions:Click()
        assert(f.optionsPage==page-1,name)
    end
    back:Click()
    assert(not center.embeddedPage and center.section=="modules",name)
end

assert(#center.moduleOrder==26)
for _,name in ipairs(center.moduleOrder) do verify(name) end
-- Reopen both halves of the shared form to catch state from the other module.
verify("Bags")
verify("Vendor")
print("PASS: 26 advanced forms, page navigation, visible controls, collision checks and separate bag/vendor fields")

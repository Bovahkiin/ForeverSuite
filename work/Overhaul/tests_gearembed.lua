local center,G,W=FS.window,FS.modules.GearAdvisor,FS.Workspace
local saved={x=12,y=342,scale=.82}
FS.db.layout.frames["Tool:GearAdvisor"]=saved
FS:ShowWorkspacePage("library")
local function open()
    W:OpenTool(W.byID.gear)
    assert(center:IsShown() and G.window and G.window:IsShown() and center.embeddedPage==G.window)
    return G.window
end
local panel=open()
local function embedded()
    FS.Layout:Apply("Tool:GearAdvisor")
    assert(center:IsShown() and center.embeddedPage==panel and panel:IsShown())
    assert(panel.fsEmbeddedInConfig and panel:GetParent()==center.bodyContent and panel:GetScale()==1)
    assert(panel:GetWidth()<=center.contentWidth and center.bodyContent:GetHeight()>=panel:GetHeight())
    assert(saved.x==12 and saved.y==342 and saved.scale==.82)
end
embedded()
G:ChooseAdvisorView("Weights")
embedded()
assert(panel.input:IsShown() and panel.actionButtons[2]:IsShown() and panel.next:IsShown())
panel.next:Click()
assert(G.page==2)
panel.search:SetText("Agility"); panel.search.scripts.OnTextChanged(panel.search)
assert(G.page==1 and panel.visibleRows==1)
panel.cells[1]:Click()
panel.input:SetText("3.5"); panel.input.scripts.OnTextChanged(panel.input)
panel.actionButtons[2]:Click()
assert(G:Data().weights.Agility==3.5)
embedded()
panel.control:Click()
assert(center:IsShown() and center.workspacePage=="library" and not center.embeddedPage and not panel:IsShown())
assert(open()==panel)
embedded()
print("PASS: Gear Advisor stays in Control Center for filtering, paging, editing weights and returning to the library")

-- Both editors remain inside the center when opened from its Gear Advisor.
panel.actionButtons[3]:Click()
local dialog=FS.Extensions.dialog
assert(center:IsShown() and center.embeddedPage==dialog and dialog:GetParent()==center.bodyContent)
assert(dialog:IsShown() and not dialog.readOnly)
dialog.edit:SetText("Agility=4")
dialog.preview:Click(); dialog.apply:Click()
assert(G:Data().weights.Agility==4)
embedded()
G:ChooseAdvisorView("Class guide")
assert(not panel.input:IsShown() and not panel.actionButtons[2]:IsShown())
panel.cells[1]:Click()
assert(center:IsShown() and center.embeddedPage==dialog and dialog:IsShown() and dialog.readOnly)
dialog.cancel:Click()
embedded()
panel.actionButtons[5]:Click()
assert(G:Data().view=="Gear check")
embedded()
panel.dismiss:Click()
assert(center:IsShown() and not center.embeddedPage and not panel:IsShown())
FS:ShowWorkspacePage("tools")
center.quickLinks[4]:Click()
embedded()
panel.actionButtons[4]:Click()
assert(center:IsShown() and center.embeddedPage==FS.modules.Workbench.window and FS.modules.Workbench:Data().view=="Gear Planner")
FS:ConfigureModule("GearAdvisor")
G.settings.open:Click()
embedded()
center:Hide()
SlashCmdList.FOREVERSUITEBETA("gearcheck")
assert(not center:IsShown() and panel:IsShown() and panel:GetParent()==UIParent and not panel.fsEmbeddedInConfig)
FS.Layout:Apply("Tool:GearAdvisor")
assert(panel:GetScale()==saved.scale)
panel.actionButtons[3]:Click()
assert(dialog:IsShown() and dialog:GetParent()==UIParent and not center:IsShown())
dialog.cancel:Click()
assert(not center:IsShown() and panel:IsShown() and panel:GetParent()==UIParent)
panel.dismiss:Click()
assert(not panel:IsShown() and not center:IsShown())
local host=CreateFrame("Frame",nil,UIParent)
host:SetSize(550,550); host:SetPoint("CENTER"); host:Show()
assert(FS.Context:Open(host,"GearAdvisor"))
assert(panel.fsContextHost==host and panel:IsShown() and not panel.fsEmbeddedInConfig)
host:Hide()
assert(not panel.fsContextHost and not panel:IsShown())
FS:ShowWorkspacePage("library")
assert(open()==panel)
embedded()
center:Hide()
assert(not center.embeddedPage and not panel:IsShown())
print("PASS: Gear Advisor dialogs, standalone commands and attached game tools reuse the same panel and return to their source")

-- A settings page can hand off to a live tool. Leaving it restores the
-- library position and the original frame for HUD or slash-command access.
FS:ShowWorkspacePage("allTools")
FS:ScrollConfig(130)
local offset=center.scrollOffset
assert(offset>0)
local function checkPage(page)
    assert(center:IsShown() and center.embeddedPage==page and page:GetParent()==center.bodyContent)
    assert(page:GetWidth()*page:GetScale()<=center.contentWidth+.01 and page:IsShown())
end
for _,name in ipairs({"Gear","Nameplates"}) do
    local module=FS.modules[name]
    FS:OpenModule(name)
    local page=module.window
    checkPage(page)
    local button=page.back or page.close
    button:Click()
    assert(center:IsShown() and not center.embeddedPage and center.scrollOffset==offset)
    assert(not page:IsShown() and not page.fsEmbeddedInConfig and page:GetParent()==UIParent)
end
for _,id in ipairs({"history","dungeonLoot","waypoints","planner","prep","farming","progress","assistant","talents","gear"}) do
    local tool=W.byID[id]
    W:OpenTool(tool)
    local page=FS.modules[tool.view and "Workbench" or tool.owner].window
    checkPage(page)
    page.control:Click()
    assert(center:IsShown() and not center.embeddedPage and center.scrollOffset==offset,id)
end
assert(panel:GetWidth()==660)
print("PASS: designer, durability, history, planners, loot and advisors preserve the library scroll position and restore standalone frames")

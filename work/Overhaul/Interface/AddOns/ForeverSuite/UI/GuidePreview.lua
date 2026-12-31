local _,FS=...
-- Shared visual primitives for the two original concepts and the live guide.
function FS:GuideWidgets()
    local assets="Interface\\AddOns\\"..self.name.."\\Assets\\"
    local palette=self.Themes:Palette()
    local paper,muted,green={.95,.94,1},{.72,.72,.82},{.42,.88,.68}
    local gold,purple=palette.secondary,palette.accent
    local white="Interface\\Buttons\\WHITE8X8"
    local backdrop={bgFile=white,edgeFile=white,edgeSize=1}
    local function place(f,x,y,w,h)
        f:SetPoint("TOPLEFT",x,-y); f:SetSize(w,h); return f
    end
    local function paint(f,fill,edge)
        f:SetBackdropColor(fill[1],fill[2],fill[3],1)
        f:SetBackdropBorderColor(edge[1],edge[2],edge[3],1)
    end
    local function box(p,x,y,w,h,fill,kind)
        local f=place(CreateFrame(kind or "Frame",nil,p,"BackdropTemplate"),x,y,w,h)
        f.fsThemeTransparent=true; f:SetBackdrop(backdrop)
        paint(f,fill or palette.card,palette.border)
        return f
    end
    local function line(p,x,y,w,h,c)
        local t=place(p:CreateTexture(nil,"ARTWORK"),x,y,w,h)
        t:SetColorTexture(c[1],c[2],c[3],1)
        return t
    end
    local function art(p,x,y,w,h,alpha)
        local t=place(p:CreateTexture(nil,"BACKGROUND",nil,3),x,y,w,h)
        t:SetTexture(assets.."Eclipse\\Header.png")
        local v=h/w
        if v<.4 then t:SetTexCoord(0,1,.25-v,.25+v) else t:SetTexCoord(.21,.98,0,1) end
        t:SetAlpha(alpha)
    end
    local function icon(p,key,x,y,s)
        local t=place(p:CreateTexture(nil,"ARTWORK"),x,y,s,s)
        t:SetTexture(assets..(key=="Seal" and "EclipseHUD\\Seal" or "Eclipse\\Icons\\"..key)..".png")
        return t
    end
    local function text(p,s,x,y,w,h,size,color,face,align)
        local t=place(p:CreateFontString(nil,"OVERLAY","ForeverSuiteFontNormal"),x,y,w,h)
        t.fsFixedFont=true
        t:SetFont(face or FS.font,size,"")
        t:SetJustifyH(align or "LEFT"); t:SetJustifyV("MIDDLE")
        t:SetTextColor(unpack(color or paper)); t:SetText(s)
        return t
    end
    local function button(p,s,x,y,w,h,fn,primary)
        local f=box(p,x,y,w,h,primary and purple or palette.button,"Button")
        if primary then paint(f,purple,purple) end
        if s then f.caption=text(f,s,4,0,w-8,h,13,primary and palette.surface or paper,FS.boldFont,"CENTER") end
        FS.Widgets:ClickOnce(f,fn,{noFlash=true})
        return f
    end
    local function window(id,w,h,customEscape)
        local f=CreateFrame("Frame",id,UIParent,"BackdropTemplate")
        f.fsThemeTransparent=true; f:SetBackdrop(backdrop); paint(f,palette.surface,palette.border)
        f:SetSize(w,h); f:Hide(); f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:EnableMouse(true)
        f:SetClampedToScreen(true); f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(b) if not b.fsEmbeddedInConfig then b:StartMoving() end end)
        f:SetScript("OnDragStop",function(b) b:StopMovingOrSizing() end)
        local x=button(f,nil,w-39,11,28,28,function() f:Hide() end)
        icon(x,"Close",6,6,16)
        if not customEscape then UISpecialFrames[#UISpecialFrames+1]=id end
        return f
    end
    return palette,paper,muted,green,gold,purple,box,line,art,icon,text,button,window,paint,assets
end
local preview
function FS:ShowGuideConcept(mode)
    if InCombatLockdown() then self:Print(self.Text.leaveCombat); return end
    if preview then return preview(mode) end
    local palette,paper,muted,green,gold,purple,box,line,art,icon,text,button,window,paint,assets=self:GuideWidgets()
    -- Fixed example matching the character and objectives in the FS screenshot.
    local steps={
        {"The Crossroads","Home","Prepare","Start at the inn","Set your hearthstone at the inn.\nCheck your bags before leaving.","Ready",1,"At the inn","Crossroads"},
        {"Raptor Thieves","Crossed","Collect","Raptor Heads","Hunt raptors east of the Crossroads.\nCollect 10 more heads before leaving.","2 / 12",2/12,"124 yd  ·  E","Raptor grounds"},
        {"The Disruption Ends","Shield","Defeat","Razormane Geomancers","Clear the Razormane camp. Watch for\npatrols as you approach the tents.","0 / 8",0,"701 yd  ·  NE","Razormane camp"},
        {"The Zhevra","Paw","Collect","Zhevra Hooves","Hunt zhevras along the road back.\nCollect four hooves before returning.","0 / 4",0,"747 yd  ·  S","Zhevra plains"},
        {"Back to Gazrog","Scroll","Turn in","Return to the Crossroads","Bring the heads back to Gazrog.\nTurn in nearby quests on the way.","Gazrog",0,"The Crossroads","Turn-ins"},
    }
    local current=2
    local a=window("ForeverSuiteGuidePreviewStep",348,356)
    local b=window("ForeverSuiteGuidePreviewRoute",984,624)
    a:SetPoint("RIGHT",UIParent,"RIGHT",-38,12)
    b:SetPoint("CENTER")
    local bold=FS.boldFont
    local selectStep
    art(a,1,1,346,64,.55)
    line(a,1,1,3,64,purple); icon(a,"Seal",12,12,40)
    text(a,"Leveling Guide",60,7,231,28,19,paper,FS.displayFont)
    text(a,"FS2    /    THE BARRENS    /    PREVIEW",61,34,228,20,10,gold,bold)
    local card=box(a,10,75,328,168,palette.card)
    line(card,1,1,3,166,purple)
    local ai=icon(card,"Crossed",13,13,31)
    local aiStep=text(card,"",54,9,175,16,10,purple,bold)
    local aiTitle=text(card,"",54,25,253,23,16,paper,bold)
    local distance=text(card,"",205,8,109,17,11,gold,bold,"RIGHT")
    local aiTip=text(card,"",15,54,300,42,13,muted)
    line(card,15,104,298,1,palette.border)
    local aiCount=text(card,"",15,111,215,22,12,paper,bold)
    local aiNum=text(card,"",226,111,87,22,13,gold,bold,"RIGHT")
    line(card,15,141,298,6,palette.border)
    local aiBar=line(card,15,141,1,6,purple)
    local upcoming=box(a,10,251,328,50,palette.sidebar)
    local nextIcon=icon(upcoming,"Shield",13,12,26)
    local nextHint=text(upcoming,"UP NEXT",50,5,220,16,10,gold,bold)
    local nextTitle=text(upcoming,"",50,21,266,21,13,paper,bold)
    a.back=button(a,"Back",10,310,75,35,function() selectStep(current-1) end)
    a.forward=button(a,"Next",92,310,75,35,function() selectStep(current+1) end)
    a.planner=button(a,"Open route",174,310,164,35,function() preview("b") end,true)

    art(b,1,1,982,92,.62); line(b,1,1,3,92,purple)
    icon(b,"Seal",19,15,60)
    text(b,"Route Planner",92,13,425,36,25,paper,FS.displayFont)
    text(b,"Leveling Guide    /    Horde    /    The Barrens",93,49,500,24,13,gold,bold)
    text(b,"FS2    /    PREVIEW",800,16,129,20,11,paper,bold,"RIGHT")
    text(b,"Level 14  ·  Hunter",739,44,190,24,14,paper,bold,"RIGHT")
    local left=box(b,14,106,210,503,palette.sidebar)
    text(left,"Your journey",15,12,180,28,16,paper,bold)
    text(left,"Open world   /   Solo",16,42,180,18,12,muted)
    line(left,15,73,180,1,palette.border)
    local zones={
        {"Mulgore","Levels 1–10","Check"},{"The Barrens","Levels 10–20","Compass"},
        {"Stonetalon","Levels 20–25","Mount"},{"Ashenvale","Levels 25–30","Tree"},
    }
    for i,z in ipairs(zones) do
        local y=86+(i-1)*65
        local row=box(left,9,y,192,59,i==2 and palette.selected or palette.card)
        if i==2 then paint(row,palette.selected,purple); line(row,1,1,3,57,purple) end
        icon(row,z[3],12,16,26)
        text(row,z[1],47,7,140,21,13,i==2 and purple or paper,bold)
        text(row,z[2],47,29,140,19,11,i==1 and green or muted)
    end
    line(left,15,360,180,1,palette.border)
    text(left,"NEXT LEVEL",16,376,118,20,11,gold,bold)
    text(left,"49%",135,376,60,20,13,paper,bold,"RIGHT")
    line(left,16,404,178,7,palette.border); line(left,16,404,87,7,purple)
    text(left,"6,333  /  12,900 XP",16,422,180,22,13,paper,bold)
    text(left,"3,652 rested XP",16,450,180,20,12,muted)
    local chart=box(b,235,106,431,503,palette.card)
    text(chart,"The Crossroads",16,12,240,28,17,paper,bold)
    text(chart,"5 stops",285,13,129,25,13,gold,bold,"RIGHT")
    text(chart,"Route overview",17,42,390,19,12,muted)
    local map=box(chart,12,74,407,332,palette.surface)
    art(map,1,1,405,330,.27)
    -- A schematic, not geographic coordinates or a navigation target.
    local path={{64,175,-51,28},{179,98,-72,-44},{327,71,-72,-44},{296,228,-72,28},{112,268,-72,27}}
    local chips,rows={},{}
    for i=2,#path do
        local from,to=path[i-1],path[i]
        local dx,dy=to[1]-from[1],to[2]-from[2]
        local dots=math.floor(math.sqrt(dx*dx+dy*dy)/10)
        for k=2,dots-2 do
            line(map,math.floor(from[1]+dx*k/dots)-1,math.floor(from[2]+dy*k/dots)-1,3,3,i==2 and gold or muted)
        end
    end
    for i,pt in ipairs(path) do
        local marker=button(map,tostring(i),pt[1]-17,pt[2]-17,34,34,function() selectStep(i) end)
        chips[i]=marker
        text(map,steps[i][9],pt[1]+pt[3],pt[2]+pt[4],i==1 and 104 or 144,19,12,paper,bold,"CENTER")
    end
    icon(chart,"Compass",16,432,33)
    local mapStop=text(chart,"",61,419,347,25,15,paper,bold)
    local mapInfo=text(chart,"",61,448,347,33,12,gold)
    local route=box(b,677,106,293,503,palette.sidebar)
    text(route,"Route steps",14,12,175,28,16,paper,bold)
    local count=text(route,"",185,12,92,28,13,purple,bold,"RIGHT")
    b.stops=rows
    for i,step in ipairs(steps) do
        local row=button(route,nil,10,52+(i-1)*52,273,46,function() selectStep(i) end)
        rows[i]=row
        icon(row,i==1 and "Check" or step[2],10,10,25)
        row.title=text(row,step[1],45,5,221,19,13,paper,bold)
        text(row,step[3].."   ·   "..step[6],45,24,218,16,11,i==1 and green or muted)
    end
    local tip=box(route,10,320,273,119,palette.card)
    local target=text(tip,"",12,10,250,21,13,gold,bold)
    local tipText=text(tip,"",12,34,250,52,12,muted)
    line(tip,12,97,248,5,palette.border)
    local progress=line(tip,12,97,1,5,purple)
    b.compact=button(route,"Show step card",10,451,273,40,function() preview("a") end,true)
    selectStep=function(i)
        current=math.max(1,math.min(#steps,i))
        local s=steps[current]
        local following=steps[current+1] or steps[1]
        ai:SetTexture(assets.."Eclipse\\Icons\\"..s[2]..".png")
        nextIcon:SetTexture(assets.."Eclipse\\Icons\\"..following[2]..".png")
        aiStep:SetText("STEP "..current.." / "..#steps.."    ·    "..s[3]:upper())
        aiTitle:SetText(s[1]); distance:SetText(s[8])
        aiTip:SetText(s[5]); aiCount:SetText(s[4]); aiNum:SetText(s[6])
        nextHint:SetText(current<#steps and "UP NEXT" or "REVIEW ROUTE")
        nextTitle:SetText(following[1])
        a.back:SetEnabled(current>1); a.forward:SetEnabled(current<#steps)
        a.back:SetAlpha(current>1 and 1 or .45); a.forward:SetAlpha(current<#steps and 1 or .45)
        for j,r in ipairs(rows) do
            local selected=j==current
            paint(r,selected and palette.selected or palette.card,selected and purple or palette.border)
            r.title:SetTextColor(unpack(selected and purple or paper))
            paint(chips[j],selected and purple or palette.surface,selected and purple or j==1 and green or gold)
            chips[j].caption:SetTextColor(unpack(selected and palette.surface or paper))
        end
        count:SetText(current.." / "..#steps)
        mapStop:SetText(s[9]); mapInfo:SetText(s[8].."    ·    "..s[3])
        target:SetText(s[4]); tipText:SetText(s[5])
        aiBar:SetShown(s[7]>0); aiBar:SetWidth(math.max(1,298*s[7]))
        progress:SetShown(s[7]>0); progress:SetWidth(math.max(1,248*s[7]))
        a.step=current; b.step=current
    end
    preview=function(which)
        local active=which=="b" and b or a
        a:Hide(); b:Hide()
        active:SetScale(math.min(1,(UIParent:GetWidth()-20)/active:GetWidth(),(UIParent:GetHeight()-20)/active:GetHeight()))
        active:Show(); return active
    end
    selectStep(2)
    return preview(mode)
end

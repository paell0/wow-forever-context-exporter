local _, NS = ...
local windows, returnToReport, switching = {}, false, false

function NS.ToolsAllowed()
    if InCombatLockdown and InCombatLockdown() then
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(NS.L("ForeverContext: leave combat to use these tools.")) end
        return false
    end
    return true
end

function NS.CloseAuxiliaryWindows()
    returnToReport = false
    for _, frame in ipairs(windows) do if frame:IsShown() then frame:Hide() end end
end

function NS.ShowToolWindow(frame)
    if not NS.ToolsAllowed() then return end
    returnToReport = NS.SuspendReportWindow() or returnToReport
    switching = true
    for _, other in ipairs(windows) do if other ~= frame and other:IsShown() then other:Hide() end end
    switching = false
    frame:Show()
end

function NS.ToolLabel(parent, text, x, y, width)
    local font = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    font:SetPoint("TOPLEFT", x, y)
    font:SetWidth(width or 700)
    font:SetJustifyH("LEFT")
    NS.SetText(font,text)
    return font
end

function NS.ToolButton(parent, text, x, y, width, action)
    local widget = NS.Control(parent)
    widget:SetPoint("TOPLEFT", x, y)
    widget:SetSize(width, 26)
    NS.SetText(widget,text)
    widget:SetScript("OnClick", action)
    return widget
end

function NS.ToolEdit(parent, name, x, y, width, maxLetters)
    local edit = CreateFrame("EditBox", name, parent, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", x, y)
    edit:SetSize(width, 25)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(maxLetters or 240)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    parent:HookScript("OnHide", function() edit:ClearFocus() end)
    return edit
end

function NS.ToolCheck(parent, text, x, y, checked, action)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", x, y)
    check:SetChecked(checked == true)
    check.Text:SetJustifyH("LEFT")
    check.Text:SetWidth(math.max(80,parent:GetWidth()-x-65))
    NS.SetText(check.Text,text)
    check:SetScript("OnClick", function(self) action(self:GetChecked() and true or false) end)
    return check
end

function NS.ToolTextArea(parent, name, x, y, width, height, maxLetters)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", x-6, y+6)
    panel:SetSize(width+32, height+12)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    panel:SetBackdropColor(0.015,0.02,0.03,1)
    local scroll = CreateFrame("ScrollFrame", name .. "Scroll", parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", x, y)
    scroll:SetSize(width, height)
    local edit = CreateFrame("EditBox", name, scroll)
    edit.foreverPlainText=true
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(width-10)
    edit:SetHeight(height)
    edit:SetMaxLetters(maxLetters or 40000)
    scroll:SetScrollChild(edit)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnCursorChanged", function(_,_,y,_,h)
        local top, cursor = scroll:GetVerticalScroll(), -y
        if cursor < top then scroll:SetVerticalScroll(math.max(0,cursor))
        elseif cursor+h > top+scroll:GetHeight() then scroll:SetVerticalScroll(math.max(0,cursor+h-scroll:GetHeight())) end
    end)
    parent:HookScript("OnHide", function() edit:ClearFocus() end)
    edit.panel=panel
    return edit, scroll
end

function NS.ScaleToolWindow(frame)
    NS.LayoutPage(frame)
end

function NS.ResizeToolWindow(frame,height)
    frame:SetHeight(height)
    if frame:IsShown() then NS.ScaleToolWindow(frame) end
end

function NS.CreateToolWindow(name, title, subtitle, height)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(760, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    NS.StyleWindow(frame)
    local landscape=frame:CreateTexture(nil,"ARTWORK")
    landscape:SetPoint("TOPRIGHT",-1,-1)
    landscape:SetSize(304,40)
    landscape:SetTexture("Interface\\AddOns\\ForeverContext\\Dusk")
    frame.title=NS.ToolLabel(frame, "|cffffd46a" .. title .. "|r", 20,-12,500)
    frame.title:SetFontObject(GameFontNormalLarge)
    frame.subtitle=NS.ToolLabel(frame, subtitle, 20,-45)
    frame.close=CreateFrame("Button",nil,frame,"UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT",-5,-5)
    frame:SetScript("OnHide",function(self)
        self:SetScript("OnUpdate",nil)
        if returnToReport and not switching then returnToReport=false; NS.RestoreReportWindow() end
    end)
    local key=name:match("^ForeverContext(.-)Window$")
    NS.Dock(frame,key)
    windows[#windows+1]=frame
    UISpecialFrames=UISpecialFrames or {}
    table.insert(UISpecialFrames,name)
    return frame
end

local toolsWindow
function NS.OpenToolsWindow()
    if not NS.ToolsAllowed() then return end
    if not toolsWindow then
        local frame=NS.CreateToolWindow("ForeverContextToolsWindow", "ForeverContext — More tools",
            "These tools are optional. To ask for advice, you only need to prepare and copy your report.", 640)
        toolsWindow=frame
        frame.actions,frame.descriptions={},{}
        local choices={
            {"compare", "Compare two items", "Drag in two items. Prepare a report so your AI can help you choose one.", "OpenComparisonWindow"},
            {"plan", "Use an AI plan", "Paste a plan from your AI, check its tasks and track them as you play.", "OpenPlanWindow"},
            {"bags", "See items in my bags", "Look through your carried items. Choose items to compare or tell the AI which ones to keep.", "OpenBagWindow"},
            {"keep", "Tell the AI what to keep", "List items you want to keep and why. This guides the AI; it does not lock items in game.", "OpenKeepWindow"},
            {"sources", "Note an item's origin", "Optional notes: record where an item comes from. This is not a search for all possible drops.", "OpenSourcesWindow"},
            {"loadouts", "Save a talent build", "Save your current talents for an activity and ask the AI to compare builds. Nothing is applied automatically.", "OpenLoadoutsWindow"},
        }
        for index,row in ipairs(choices) do
            local action=row[4]
            local y=-95-(index-1)*76
            frame.actions[row[1]]=NS.ToolButton(frame,row[2],20,y,245,function() NS[action]() end)
            frame.descriptions[row[1]]=NS.ToolLabel(frame,row[3],285,y,440)
        end
        frame.done=NS.ToolButton(frame,"Back",20,-580,200,function() frame:Hide() end)
    end
    NS.ShowToolWindow(toolsWindow)
end

local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent",function() NS.CloseAuxiliaryWindows() end)

-- The rail and the active page share a movable anchor. Changing pages never
-- reparents an edit box or lets a suspended report receive keyboard input.
local workspace
local routes={
    {"Home","Home","OpenReport"},
    {"Plan","Progress","OpenPlanWindow"},
    {"Comparison","Compare items","OpenComparisonWindow"},
    {"Bags","Bags","OpenBagWindow"},
    {"Keep","Protected items","OpenKeepWindow"},
    {"Sources","Item origins","OpenSourcesWindow"},
    {"Loadouts","Talent builds","OpenLoadoutsWindow"},
    {"Options","Settings","OpenPreferencesWindow"},
}

local function makeWorkspace()
    local root=CreateFrame("Frame","ForeverContextWorkspace",UIParent)
    root:Hide()
    -- Keep navigation in the same place when the content changes height.
    root:SetPoint("TOPLEFT",UIParent,"TOPLEFT",math.max(20,(UIParent:GetWidth()-1004)/2),
        -math.max(20,(UIParent:GetHeight()-812)/2))
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    local rail=CreateFrame("Frame",nil,root,"BackdropTemplate")
    rail:SetPoint("TOPLEFT",0,0)
    rail:SetPoint("BOTTOMLEFT",0,0)
    rail:SetWidth(184)
    NS.StyleWindow(rail)
    rail:EnableMouse(true)
    rail:RegisterForDrag("LeftButton")
    rail:SetScript("OnDragStart",function() root:StartMoving() end)
    rail:SetScript("OnDragStop",function() root:StopMovingOrSizing() end)
    local logo=rail:CreateTexture(nil,"ARTWORK")
    logo:SetPoint("TOPLEFT",1,-1)
    logo:SetSize(182,61)
    logo:SetTexture("Interface\\AddOns\\ForeverContext\\Dusk")
    logo:SetTexCoord(.53,.91,0,1)
    root.links={}
    for i,route in ipairs(routes) do
        local key,action=route[1],route[3]
        local link=NS.ToolButton(rail,route[2],8,-70-(i-1)*42,168,function()
            if root.active==key and key~="Home" then return end
            if key=="Home" then NS.OpenReport("overview") else NS[action]() end
        end)
        link:SetHeight(36)
        root.links[key]=link
    end
    return root
end

function NS.LayoutPage(page)
    if not workspace or not page:IsShown() then return end
    local width,height=page:GetWidth()+184,math.max(412,page:GetHeight())
    local scale=math.min(1,(UIParent:GetWidth()-40)/width,(UIParent:GetHeight()-40)/height)
    workspace:SetScale(scale)
    workspace:SetSize(width,height)
    page:SetScale(scale)
    workspace:SetFrameStrata(page:GetFrameStrata())
    workspace.active=page.route
    workspace.current=page
    for key,link in pairs(workspace.links) do
        link.fcActive=key==page.route
        NS.PaintControl(link)
    end
    workspace:Show()
end

function NS.Dock(page,key)
    if not workspace then workspace=makeWorkspace() end
    page.route=key
    page:ClearAllPoints()
    page:SetClampedToScreen(false)
    page:SetPoint("TOPLEFT",workspace,"TOPLEFT",184,0)
    page:SetScript("OnDragStart",function() workspace:StartMoving() end)
    page:SetScript("OnDragStop",function() workspace:StopMovingOrSizing() end)
    if key~="Home" then page:HookScript("OnShow",NS.LayoutPage) end
    page:HookScript("OnHide",function()
        if workspace.current==page then workspace.current=nil; workspace:Hide() end
    end)
end

local qualityHex={[0]="aaaaaa","ffffff","1eff00","559dff","bb79ff","ffac45","e6cc80","71d5ff"}
function NS.ItemTile(parent,x,y,size,click)
    local tile=NS.ToolButton(parent,"",x,y,size,click)
    tile:SetHeight(size)
    tile.icon=tile:CreateTexture(nil,"ARTWORK")
    tile.icon:SetPoint("TOPLEFT",3,-3)
    tile.icon:SetSize(size-6,size-6)
    tile.icon:SetTexCoord(.06,.94,.06,.94)
    tile.count=tile:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    tile.count:SetPoint("BOTTOMRIGHT",-4,4)
    tile.badge=tile:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    tile.badge:SetPoint("TOPLEFT",4,-4)
    tile:HookScript("OnEnter",function(self)
        local row=self.row
        if not row or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        if row.bag and GameTooltip.SetBagItem then NS.SafeCall(GameTooltip.SetBagItem,GameTooltip,row.bag,row.slot)
        elseif row.reference and GameTooltip.SetHyperlink then NS.SafeCall(GameTooltip.SetHyperlink,GameTooltip,row.reference)
        else GameTooltip:AddLine(row.name or "?"); GameTooltip:Show() end
    end)
    tile:HookScript("OnLeave",function(self) if GameTooltip and (not GameTooltip.IsOwned or GameTooltip:IsOwned(self)) then GameTooltip:Hide() end end)
    tile:HookScript("OnHide",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return tile
end

function NS.DrawTile(tile,row,selected,badge)
    tile.row=row
    if not row then tile:Hide(); return end
    tile.icon:SetTexture(row.icon or 134400)
    tile.count:SetText(row.count and row.count>1 and tostring(row.count) or "")
    tile.badge:SetText(badge or "")
    tile.fcActive=selected
    tile.qualityHex=qualityHex[row.quality] or "8197ad"
    NS.PaintControl(tile)
    tile:Show()
end

function NS.ItemView(reference)
    if not reference then return end
    local name,_,quality,level,_,kind,_,_,loc,icon=NS.SafeCall(C_Item and C_Item.GetItemInfo or GetItemInfo,reference)
    local id=NS.ItemID(reference)
    return {reference=reference,itemID=id,name=NS.Clean(name,"ID "..tostring(id or "?")),
        quality=NS.ReadNumber(quality),level=NS.ReadNumber(level),icon=NS.ReadNumber(icon),
        kind=NS.Clean(kind,""),equipLoc=NS.Clean(loc,"")}
end

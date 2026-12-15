local _, NS = ...
local window, elapsed, tries, lastPending, lastWarnings
local MAX_TRIES, RETRY_SECONDS = 8, 0.5

local function say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff65d9ffForeverContext:|r " .. NS.L(text)) end
end

local function inCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown()
end

local function settings()
    return NS.CharacterSettings()
end

local function saveOptions()
    local db = settings()
    db.goal = window.goal:GetText()
    db.includeName = window.nameCheck:GetChecked() and true or false
    db.extended = window.extraCheck:GetChecked() and true or false
end

local function planChanged()
    return window.progressVersion ~= NS.ProgressVersion()
end

local reveal
local function showStaleReportStatus()
    window.text:ClearFocus()
    window.select:Disable()
    window.disclosure:Disable()
    reveal(false)
    NS.SetText(window.status,"Context changed. Click 1. Prepare text to update the report before copying.")
end

local function fit(frame)
    local height=frame.expanded and 812 or 524
    frame:SetHeight(height)
    if NS.LayoutPage then NS.LayoutPage(frame) else frame:SetScale(math.min(1,(UIParent:GetWidth()-40)/820,(UIParent:GetHeight()-40)/height)) end
end

reveal=function(expanded)
    window.expanded=expanded
    if expanded then
        window.panel:Show()
        window.copyHelp:Show()
        window.nameCheck:Show()
        if NS.ProfileValue(settings(),NS.PlayerFields[1])=="Standard" then window.extraCheck:Show()
        else window.extraCheck:Hide() end
    else
        window.text:ClearFocus()
        window.panel:Hide()
        window.copyHelp:Hide()
        window.nameCheck:Hide()
        window.extraCheck:Hide()
    end
    NS.BindText(window.disclosure,function()
        local label=NS.L(expanded and "Hide report" or "View report")
        local privacy=window.nameCheck:GetChecked() and ("   /   " .. NS.L("Include character name")) or ""
        local size=string.format("%.1f",#(window.report or "")/1000)
        if NS.GetLanguage()=="esES" then size=size:gsub("%.",",") end
        return (expanded and "-   " or "+   ") .. label .. "     " .. size .. " kB" .. privacy
    end)
    fit(window)
end

local function selectReport()
    if not window or not window.report or window.report == "" then return end
    if planChanged() then showStaleReportStatus(); return end
    reveal(true)
    window.text:SetFocus()
    window.text:HighlightText(0, -1)
    window.scroll:SetVerticalScroll(0)
    NS.SetText(window.status,"All selected. Press Ctrl+C, then paste into your AI with Ctrl+V.")
end

local function readyStatus()
    if lastPending>0 then
        NS.SetText(window.status,"Report ready with pending data. Read its warnings; click 1. Prepare text to try again.")
    elseif lastWarnings>0 then
        NS.SetText(window.status,"Report ready with warnings. Read them, then click 2. Select text and press Ctrl+C.")
    else
        NS.SetText(window.status,"Report ready. Select text, then press Ctrl+C.")
    end
end

local function finish()
    window.loading = false
    window:SetScript("OnUpdate", nil)
    window.generate:Enable()
    window.select:Enable()
    window.disclosure:Enable()
    NS.CommitExport(window.snapshot)
    if window.selectAfterLoad and lastPending==0 and lastWarnings==0 then
        selectReport()
    else
        readyStatus()
    end
    window.selectAfterLoad=false
end

local function description(frame,db)
    if db.mode=="compare" then
        local function candidate(slot)
            local ref=NS.CharacterState().candidates[slot]
            if not ref then return NS.L("No item selected.") end
            local name=NS.SafeCall(C_Item and C_Item.GetItemInfo or GetItemInfo,ref)
            return NS.Clean(name,"ID " .. tostring(NS.ItemID(ref) or "?"))
        end
        NS.SetText(frame.description,"{1}","A    "..candidate("A").."     /     B    "..candidate("B"))
        if frame.itemA then
            local pair=NS.CharacterState().candidates
            NS.DrawTile(frame.itemA,NS.ItemView(pair.A),false,"A")
            NS.DrawTile(frame.itemB,NS.ItemView(pair.B),false,"B")
        end
        frame.editItems:Show()
    else
        if frame.itemA then frame.itemA:Hide(); frame.itemB:Hide() end
        frame.editItems:Hide()
        local format=NS.ProfileValue(db,NS.PlayerFields[1])
        NS.SetText(frame.description,format=="Quick" and "Up to three priorities for your character."
            or format=="Full" and "Extra details from your enabled categories."
            or "Uses your selected report details.")
    end
end

local refreshHeader
local function collect()
    if inCombat() then
        window.loading = false
        NS.SetText(window.status,"Leave combat, then click Generate.")
        window:SetScript("OnUpdate", nil)
        window.generate:Enable()
        window.select:Enable()
        return false
    end
    saveOptions()
    local db = settings()
    if window.summary then
        local summary=NS.ProfileSummary(db)
        NS.BindText(window.summary,function() return summary end)
    end
    refreshHeader(window)
    description(window,db)
    local report, pending, warnings, snapshot = NS.BuildExport(db)
    window.progressVersion = NS.ProgressVersion()
    window.snapshot = snapshot
    window.report = report
    NS.SetPlainText(window.text,report)
    window.text:SetCursorPosition(0)
    window.scroll:SetVerticalScroll(0)
    lastPending, lastWarnings = pending, warnings
    reveal(window.expanded==true)
    return true
end

local function generate(selectAfterLoad)
    if inCombat() then say("Leave combat to generate the report."); return end
    window.disclosure:Disable()
    window.selectAfterLoad=selectAfterLoad==true
    window.goal:ClearFocus()
    window.text:ClearFocus()
    window.generate:Disable()
    window.select:Disable()
    window.loading = true
    tries, elapsed = 1, 0
    if not collect() then return end
    if lastPending == 0 then finish(); return end
    NS.SetText(window.status,"Loading item and talent data…")
    window:SetScript("OnUpdate", function(self, delta)
        elapsed = elapsed + delta
        if elapsed < RETRY_SECONDS then return end
        elapsed = 0
        tries = tries + 1
        if not collect() then return end
        if lastPending == 0 or tries >= MAX_TRIES then finish() end
    end)
end

local surface="Interface\\Buttons\\WHITE8X8"
local border={bgFile=surface,edgeFile=surface,edgeSize=1}
function NS.StyleWindow(frame)
    frame:SetBackdrop(border)
    frame:SetBackdropColor(.039,.078,.129,.99)
    frame:SetBackdropBorderColor(.57,.45,.28,1)
end

function NS.PaintControl(widget)
    local hover=widget.fcHover
    local disabled=widget.IsEnabled and not widget:IsEnabled()
    if widget.marker then
        if widget.fcActive and not disabled then widget.marker:Show() else widget.marker:Hide() end
    end
    if disabled then
        widget:SetBackdropColor(.07,.09,.12,1)
        widget:SetBackdropBorderColor(.23,.27,.31,1)
    elseif widget.qualityHex then
        local hex=widget.qualityHex
        widget:SetBackdropColor(.06,.08,.12,1)
        if widget.fcActive or hover then widget:SetBackdropBorderColor(1,.83,.44,1)
        else widget:SetBackdropBorderColor(tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,1) end
    elseif widget.fcPrimary then
        widget:SetBackdropColor(hover and 1 or .96,hover and .86 or .79,hover and .64 or .51,1)
        widget:SetBackdropBorderColor(1,.86,.61,1)
    elseif widget.fcPressed then
        widget:SetBackdropColor(.21,.26,.30,1)
        widget:SetBackdropBorderColor(.98,.85,.58,1)
    elseif widget.fcActive then
        widget:SetBackdropColor(hover and .32 or .21,.16,.11,1)
        widget:SetBackdropBorderColor(.91,.70,.38,1)
    else
        widget:SetBackdropColor(hover and .14 or .08,hover and .23 or .14,hover and .31 or .20,1)
        widget:SetBackdropBorderColor(hover and .69 or .40,hover and .78 or .49,hover and .85 or .56,1)
    end
end

function NS.Control(parent)
    local widget=CreateFrame("Button",nil,parent,"BackdropTemplate")
    widget:SetBackdrop(border)
    if widget.SetNormalFontObject then
        widget:SetNormalFontObject(GameFontHighlight)
        widget:SetDisabledFontObject(GameFontDisable)
        widget:SetHighlightFontObject(GameFontNormal)
    end
    widget:HookScript("OnMouseDown",function(self) self.fcPressed=true; NS.PaintControl(self) end)
    widget:HookScript("OnMouseUp",function(self) self.fcPressed=false; NS.PaintControl(self) end)
    widget:HookScript("OnDisable",function(self) self.fcPressed=false; NS.PaintControl(self) end)
    widget:HookScript("OnEnable",NS.PaintControl)
    widget:HookScript("OnEnter",function(self) self.fcHover=true; NS.PaintControl(self) end)
    widget:HookScript("OnLeave",function(self) self.fcHover=false; self.fcPressed=false; NS.PaintControl(self) end)
    widget:HookScript("OnHide",function(self) self.fcHover=false; self.fcPressed=false; NS.PaintControl(self) end)
    NS.PaintControl(widget)
    return widget
end

local function selectionMark(widget)
    local mark=CreateFrame("Frame",nil,widget,"BackdropTemplate")
    mark:SetSize(40,3)
    mark:SetPoint("BOTTOM",widget,"BOTTOM",0,1)
    mark:SetBackdrop({bgFile=surface})
    mark:SetBackdropColor(.98,.79,.48,1)
    mark:Hide()
    widget.marker=mark
end

local function header(frame)
    local art=frame:CreateTexture(nil,"ARTWORK")
    art:SetPoint("TOPLEFT",1,-1)
    art:SetSize(818,103)
    art:SetTexture("Interface\\AddOns\\ForeverContext\\Dusk")
    frame.art=art
    local track=CreateFrame("Frame",nil,frame,"BackdropTemplate")
    track:SetPoint("TOPLEFT",21,-79)
    track:SetSize(236,5)
    track:SetBackdrop({bgFile=surface})
    track:SetBackdropColor(.15,.23,.30,1)
    frame.track=track
    local fill=CreateFrame("Frame",nil,track,"BackdropTemplate")
    fill:SetPoint("TOPLEFT",0,0)
    fill:SetHeight(5)
    fill:SetBackdrop({bgFile=surface})
    fill:SetBackdropColor(.97,.73,.38,1)
    frame.fill=fill
    frame.xp=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    frame.xp:SetPoint("TOPLEFT",268,-75)
end

refreshHeader=function(frame)
    local call,clean,num=NS.SafeCall,NS.Clean,NS.ReadNumber
    local class=clean(call(UnitClass,"player"),"?")
    local level=clean(call(UnitLevel,"player"),"?")
    local zone=clean(call(GetRealZoneText),"")
    frame.subtitle:SetText("|cffffd491"..class.."  "..level.."|r    "..zone)
    local value,cap=num(call(UnitXP,"player")),num(call(UnitXPMax,"player"))
    if value and cap and cap>0 and value>=0 then
        local fraction=math.min(1,value/cap)
        frame.track:Show()
        if fraction>0 then frame.fill:SetWidth(236*fraction); frame.fill:Show() else frame.fill:Hide() end
        frame.xp:SetText(math.floor(fraction*100) .. "% XP")
    else
        frame.track:Hide()
        frame.xp:SetText("")
    end
end


local function button(parent, label, width, point, relative, relativePoint, x, y, click)
    local widget = NS.Control(parent)
    widget:SetSize(width, 32)
    widget:SetPoint(point, relative, relativePoint, x, y)
    NS.SetText(widget,label)
    widget:SetScript("OnClick", click)
    return widget
end

local function createWindow()
    local db = settings()
    local frame = CreateFrame("Frame", "ForeverContextWindow", UIParent, "BackdropTemplate")
    window = frame
    frame:Hide()
    frame:SetSize(820, 524)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    NS.StyleWindow(frame)
    header(frame)
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    if frame.title.GetFont then
        local path,_,flags=frame.title:GetFont()
        if path then frame.title:SetFont(path,24,flags) end
    end
    frame.title:SetPoint("TOPLEFT", 20, -17)
    NS.SetText(frame.title,"|cffffd491ForeverContext|r")
    frame.subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.subtitle:SetPoint("TOPLEFT", 20, -48)
    frame.subtitle:SetWidth(430)
    frame.subtitle:SetJustifyH("LEFT")
    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", -5, -5)

    frame.goalLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.goalLabel:SetPoint("TOPLEFT", 20, -120)
    NS.SetText(frame.goalLabel,"Your goal (optional):")
    frame.goal = CreateFrame("EditBox", nil, frame, "BackdropTemplate")
    frame.goal:SetBackdrop(border)
    frame.goal:SetBackdropColor(.035,.06,.09,1)
    frame.goal:SetBackdropBorderColor(.40,.49,.56,1)
    frame.goal:SetTextInsets(10,10,0,0)
    frame.goal:SetFontObject(GameFontHighlight)
    frame.goal:SetScript("OnEditFocusGained",function(self) self:SetBackdropBorderColor(1,.83,.53,1) end)
    frame.goal:SetSize(448, 32)
    frame.goal:SetPoint("TOPLEFT", 176, -112)
    frame.goal:SetAutoFocus(false)
    frame.goal:SetMaxLetters(500)
    frame.goal:SetText(type(db.goal) == "string" and db.goal or "")
    frame.goal:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.goal:SetScript("OnEnterPressed", function() generate(true) end)
    frame.goal:SetScript("OnTabPressed",function()
        if frame.select:IsEnabled() then selectReport() else generate(true) end
    end)
    frame.goal:SetScript("OnTextChanged", function(_,userInput)
        if userInput then
            frame:SetScript("OnUpdate",nil)
            frame.loading=false
            frame.generate:Enable()
            showStaleReportStatus()
        end
    end)
    frame.goal:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(.40,.49,.56,1); settings().goal = self:GetText() end)

    frame.nameCheck = CreateFrame("CheckButton", "ForeverContextNameCheck", frame, "UICheckButtonTemplate")
    frame.nameCheck:SetPoint("TOPLEFT", 16, -405)
    frame.nameCheck:SetChecked(db.includeName and true or false)
    NS.SetText(frame.nameCheck.Text,"Include character name")
    frame.nameCheck:SetScript("OnClick", function(self) settings().includeName = self:GetChecked() and true or false; generate() end)
    frame.extraCheck = CreateFrame("CheckButton", "ForeverContextExtraCheck", frame, "UICheckButtonTemplate")
    frame.nameCheck.Text:SetWidth(244)
    frame.extraCheck:SetPoint("TOPLEFT", 340, -405)
    frame.extraCheck.Text:SetWidth(288)
    frame.extraCheck:SetChecked(db.extended)
    NS.SetText(frame.extraCheck.Text,"Include extra details for this question")
    frame.extraCheck:SetScript("OnClick", function(self) settings().extended = self:GetChecked() and true or false; generate() end)

    frame.profile = button(frame, "My profile", 148, "TOPRIGHT", frame, "TOPRIGHT", -20, -112, function() NS.OpenPlayerProfile() end)
    frame.panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    frame.summary=frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    frame.summary:SetPoint("TOPLEFT",20,-208)
    frame.summary:SetWidth(780)
    frame.summary:SetJustifyH("LEFT")
    frame.formats={}
    for i,format in ipairs({"Quick","Standard","Full"}) do
        local key=format
        local widget=button(frame,"",252,"TOPLEFT",frame,"TOPLEFT",20+(i-1)*264,-236,function()
            local options=settings()
            if type(options.profile)~="table" then options.profile={} end
            options.profile.format=key
            NS.TouchAdvice()
            NS.OpenReport()
        end)
        selectionMark(widget)
        frame.formats[key]=widget
    end
    frame.question=frame:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    frame.question:SetPoint("TOPLEFT",20,-288)
    frame.question:SetWidth(780)
    frame.question:SetJustifyH("LEFT")
    frame.description=frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    frame.description:SetPoint("TOPLEFT",20,-321)
    frame.description:SetWidth(480)
    frame.description:SetJustifyH("LEFT")
    if NS.ItemTile then
        frame.itemA=NS.ItemTile(frame,512,-310,38,NS.OpenComparisonWindow)
        frame.itemB=NS.ItemTile(frame,558,-310,38,NS.OpenComparisonWindow)
    end
    frame.editItems=button(frame,"Change items",188,"TOPRIGHT",frame,"TOPRIGHT",-20,-312,NS.OpenComparisonWindow)
    frame.disclosure=button(frame,"",780,"TOPLEFT",frame,"TOPLEFT",20,-360,function()
        reveal(not frame.expanded)
        if not frame.expanded and not frame.loading and frame.select:IsEnabled() then
            readyStatus()
        end
    end)
    frame.disclosure:SetHeight(40)
    frame.panel:SetPoint("TOPLEFT", 20, -444)
    frame.panel:SetPoint("BOTTOMRIGHT", -20, 124)
    frame.panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    frame.panel:SetBackdropColor(0.022, 0.045, 0.078, 1)
    -- Keep client frame, template, and method identifiers unchanged when translating labels.
    -- Anchor points do not propagate visibility. Keep the scrollbar inside the fold.
    frame.scroll = CreateFrame("ScrollFrame", "ForeverContextScroll", frame.panel, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", frame.panel, "TOPLEFT", 10, -10)
    frame.scroll:SetPoint("BOTTOMRIGHT", frame.panel, "BOTTOMRIGHT", -30, 10)
    frame.text = CreateFrame("EditBox", "ForeverContextExportText", frame.scroll)
    frame.text:SetMultiLine(true)
    frame.text:SetAutoFocus(false)
    frame.text:SetFontObject(ChatFontNormal)
    frame.text:SetWidth(730)
    frame.text:SetHeight(400)
    frame.text:SetMaxLetters(0)
    frame.text:SetTextInsets(0, 0, 0, 0)
    frame.scroll:SetScrollChild(frame.text)
    frame.text:SetScript("OnTabPressed",function()
        frame.text:ClearFocus()
        frame.goal:SetFocus()
    end)
    frame.text:SetScript("OnEscapePressed", function() frame:Hide() end)
    frame.text:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.report and NS.GetPlainText(self) ~= frame.report then
            NS.SetPlainText(self,frame.report)
            self:SetCursorPosition(0)
        end
    end)
    frame.text:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local top = frame.scroll:GetVerticalScroll()
        local cursor = -y
        local visible = frame.scroll:GetHeight()
        if cursor < top then frame.scroll:SetVerticalScroll(math.max(0, cursor))
        elseif cursor + height > top + visible then frame.scroll:SetVerticalScroll(math.max(0, cursor + height - visible)) end
    end)
    frame.copyHelp = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.copyHelp:SetPoint("BOTTOMLEFT", 20, 94)
    frame.copyHelp:SetWidth(770)
    frame.copyHelp:SetJustifyH("LEFT")
    NS.SetText(frame.copyHelp,"Choose a question. When selected, press Ctrl+C and paste into your AI with Ctrl+V.")
    frame.tools = button(frame, "More tools", 168, "BOTTOMLEFT", frame, "BOTTOMLEFT", 20, 20, function() NS.OpenToolsWindow() end)
    frame.options = button(frame, "Settings", 144, "BOTTOMLEFT", frame, "BOTTOMLEFT", 200, 20, function() NS.OpenPreferencesWindow() end)
    frame.generate = button(frame, "1. Prepare text", 188, "BOTTOMLEFT", frame, "BOTTOMLEFT", 400, 20, generate)
    frame.select = button(frame, "2. Select text", 200, "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -20, 20, selectReport)
    frame.select.fcPrimary=true
    local text=frame.select:GetFontString()
    if text and text.SetTextColor then
        local function ink()
            if text.SetShadowOffset then text:SetShadowOffset(0,0) end
            if text.SetShadowColor then text:SetShadowColor(0,0,0,0) end
            if frame.select:IsEnabled() then text:SetTextColor(.07,.10,.14)
            else text:SetTextColor(.64,.69,.74) end
        end
        ink()
        frame.select:HookScript("OnEnter",ink)
        frame.select:HookScript("OnLeave",ink)
        frame.select:HookScript("OnEnable",ink)
        frame.select:HookScript("OnDisable",ink)
    end
    NS.PaintControl(frame.select)
    for _,control in ipairs({frame.tools,frame.options,frame.generate,frame.select}) do control:SetHeight(40) end
    frame.modes = {}
    for index, key in ipairs({"overview", "talents", "gear", "session", "review"}) do
        local modeKey = key
        frame.modes[key] = button(frame, NS.ModeLabels[key], 148, "TOPLEFT", frame, "TOPLEFT", 20 + (index - 1) * 158, -160, function()
            NS.OpenReport(modeKey)
        end)
        selectionMark(frame.modes[key])
    end
    frame.status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.status:SetPoint("BOTTOMLEFT", 20, 70)
    frame.status:SetWidth(780)
    frame.status:SetJustifyH("LEFT")
    NS.SetText(frame.status,"")
    frame:SetScript("OnHide", function(self)
        self:SetScript("OnUpdate", nil)
        if self.loading then
            self.loading = false
            self.generate:Enable()
            self.select:Enable()
            self.disclosure:Enable()
            NS.SetText(self.status,"Loading paused. Click 1. Prepare text to finish loading missing data.")
        end
        self.goal:ClearFocus()
        self.text:ClearFocus()
    end)
    frame:SetScript("OnShow",fit)
    if NS.Dock then
        NS.Dock(frame,"Home")
        frame.tools:Hide()
        frame.options:Hide()
        frame.shortcut=button(frame,"Bags",168,"BOTTOMLEFT",frame,"BOTTOMLEFT",20,20,NS.OpenBagWindow)
        frame.shortcut:SetHeight(40)
        frame.quickCompare=button(frame,"Compare items",168,"BOTTOMLEFT",frame,"BOTTOMLEFT",200,20,NS.OpenComparisonWindow)
        frame.quickCompare:SetHeight(40)
    end
    UISpecialFrames = UISpecialFrames or {}
    table.insert(UISpecialFrames, "ForeverContextWindow")
end

local questions={
    overview="What should I do next?",
    talents="Where should I spend my points?",
    gear="What gear should I upgrade first?",
    session="How should I spend my next session?",
    review="How is my plan going?"
}

local function open()
    if inCombat() then say("Leave combat to export your character."); return end
    if NS.CloseAuxiliaryWindows then NS.CloseAuxiliaryWindows() end
    if not window then createWindow() end
    local db = settings()
    window.goal:SetText(type(db.goal) == "string" and db.goal or "")
    window.nameCheck:SetChecked(db.includeName == true)
    window.extraCheck:SetChecked(db.extended ~= false)
    local format=NS.ProfileValue(db,NS.PlayerFields[1])
    for key,widget in pairs(window.formats) do
        widget.fcActive=format==key
        NS.PaintControl(widget)
        local label=key
        NS.BindText(widget,function()
            local text=NS.L(label)
            return format==label and "|cffffd46a" .. text .. "|r" or text
        end)
    end
    window.expanded=false
    for key, widget in pairs(window.modes) do
        widget.fcActive=(db.mode or "overview")==key
        NS.PaintControl(widget)
        local modeKey=key
        NS.BindText(widget,function()
            local text=NS.L(NS.ModeLabels[modeKey])
            return (db.mode == modeKey or not db.mode and modeKey == "overview") and "|cffffd46a" .. text .. "|r" or text
        end)
    end
    NS.SetText(window.question,questions[db.mode] or NS.ModeLabels[db.mode] or questions.overview)
    reveal(false)
    window:Show()
    generate()
end

function NS.OpenReport(mode)
    if window and window:IsShown() then
        saveOptions()
    end
    if mode and NS.ModeLabels[mode] then settings().mode = mode end
    open()
end

-- Auxiliary windows temporarily replace the report. Returning must not generate
-- a new snapshot or let an item-cache retry steal focus from the active editor.
function NS.SuspendReportWindow()
    if not window or not window:IsShown() then return false end
    saveOptions()
    window:Hide()
    return true
end

function NS.RestoreReportWindow()
    if window and not inCombat() then
        window:Show()
        if planChanged() then showStaleReportStatus() end
    end
end

function NS.ToggleWindow()
    if window and window:IsShown() then window:Hide() else open() end
end

SLASH_FOREVER_CONTEXT1 = "/fcontext"
SLASH_FOREVER_CONTEXT2 = "/forevercontext"
SLASH_FOREVER_CONTEXT3 = "/pjia"
SlashCmdList["FOREVER_CONTEXT"] = function(message)
    message = (message or ""):lower():match("^%s*(.-)%s*$")
    if message == "help" then
        say("/fcontext opens the report. Tools: /fcontext options, /fcontext bags, /fcontext keep, /fcontext sources, /fcontext loadouts, /fcontext plan, /fcontext compare. Reports: /fcontext talents, /fcontext gear, /fcontext session, /fcontext review. Language: /fcontext language. Copy with Ctrl+C.")
    elseif message == "minimap" then
        NS.ToggleMinimap()
    elseif message == "profile" then NS.OpenPlayerProfile()
    elseif message == "plan" then
        NS.OpenPlanWindow()
    elseif message == "compare" then
        NS.OpenComparisonWindow()
    elseif message == "options" then NS.OpenPreferencesWindow()
    elseif message == "tools" then NS.OpenToolsWindow()
    elseif message == "language" then NS.OpenLanguageWindow()
    elseif message:match("^language%s+") then
        local ok,errorMessage=NS.SetLanguage(message:match("^language%s+(.+)$"))
        say(ok and NS.L("Language updated.") or errorMessage)
    elseif message == "bags" then NS.OpenBagWindow()
    elseif message == "keep" then NS.OpenKeepWindow()
    elseif message == "sources" then NS.OpenSourcesWindow()
    elseif message == "loadouts" then NS.OpenLoadoutsWindow()
    elseif NS.ModeLabels[message] then
        NS.OpenReport(message)
    else
        open()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        settings()
        say("Ready. Click the minimap button or type /fcontext to export your character.")
    elseif event == "PLAYER_REGEN_DISABLED" and window and window:IsShown() then
        window:Hide()
        say("Window closed on entering combat. Open it again with /fcontext afterward.")
    end
end)

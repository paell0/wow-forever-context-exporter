local _, NS = ...
local planWindow, comparisonWindow
local PAGE_SIZE = 6
local allowed, showPopup = NS.ToolsAllowed, NS.ShowToolWindow
local label, button, popup = NS.ToolLabel, NS.ToolButton, NS.CreateToolWindow

local function renderPlan()
    if not planWindow then return end
    local state = NS.CharacterState()
    local plan = planWindow.preview or state.plan
    local tasks = plan and plan.tasks or {}
    local snapshot = NS.CaptureSnapshot(tasks)
    local completed, unknown = 0, 0
    for _, task in ipairs(tasks) do
        local status = NS.EvaluateTask(task, snapshot)
        if status == "DONE" then completed = completed + 1 elseif status == "UNKNOWN" then unknown = unknown + 1 end
    end
    if #tasks>0 then
        planWindow.track:Show()
        if completed>0 then
            planWindow.fill:SetWidth(712*completed/#tasks)
            planWindow.fill:Show()
        else planWindow.fill:Hide() end
    else planWindow.track:Hide() end
    local pages = math.max(1, math.ceil(#tasks / PAGE_SIZE))
    planWindow.page = math.min(planWindow.page or 1, pages)
    for index, row in ipairs(planWindow.rows) do
        local taskIndex = (planWindow.page - 1) * PAGE_SIZE + index
        local task = tasks[taskIndex]
        if task then
            local status, detail = NS.EvaluateTask(task, snapshot)
            row.index = taskIndex
            row.check:SetChecked(status == "DONE")
            if task.kind == "MANUAL" and not planWindow.preview then row.check:Enable() else row.check:Disable() end
            local color = status == "DONE" and "|cff65d993" or status == "UNKNOWN" and "|cffaaaaaa" or "|cffffd46a"
            NS.BindText(row.text,function() return color .. "[" .. NS.L(status) .. "]|r " .. NS.Clean(task.label) .. "\n" .. NS.L(detail) end)
            row.check:Show(); row.text:Show()
        else
            row.check:Hide(); row.text:Hide()
        end
    end
    if planWindow.preview then
        NS.SetText(planWindow.status,"DRAFT: {1} tasks to check. Click Use this plan only after reviewing them.",#tasks)
        planWindow.accept:Enable()
    elseif plan then
        NS.SetText(planWindow.status,"ACTIVE: {1}/{2} tasks done; {3} unknown. Only manual tasks need a checkbox.",completed,#tasks,unknown)
        planWindow.accept:Disable()
    else
        NS.SetText(planWindow.status,"No plan yet. Paste an AI reply above, or click Try an example.")
        planWindow.accept:Disable()
    end
    NS.SetText(planWindow.pages,"Page {1}/{2}",planWindow.page,pages)
    if #tasks>PAGE_SIZE then planWindow.previous:Show(); planWindow.next:Show(); planWindow.pages:Show()
    else planWindow.previous:Hide(); planWindow.next:Hide(); planWindow.pages:Hide() end
    if #tasks>0 then planWindow.refresh:Show() else planWindow.refresh:Hide() end
    if state.plan and not planWindow.preview then planWindow.clear:Show(); planWindow.review:Show()
    else planWindow.clear:Hide(); planWindow.review:Hide() end
    local reference=state.plan and (state.plan.reviewedBuild or (state.plan.baseline and state.plan.baseline.build))
    if state.plan and not planWindow.preview and reference~=NS.ClientStamp().build then planWindow.reviewBuild:Show()
    else planWindow.reviewBuild:Hide() end
    local f=planWindow
    local compact=plan and not f.preview and not f.editing
    for _,widget in ipairs({f.inputPanel,f.scroll,f.instructions,f.previewButton,f.accept,f.example}) do
        if compact then widget:Hide() else widget:Show() end
    end
    if plan and not f.preview then f.toggle:Show() else f.toggle:Hide() end
    NS.SetText(f.toggle,compact and "Show plan editor" or "Hide plan editor")
    local shift=compact and 160 or 0
    local function move(widget,x,y)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT",x,y+shift)
    end
    move(f.status,20,-289)
    move(f.track,20,-316)
    for i,row in ipairs(f.rows) do
        move(row.check,20,-332-(i-1)*41)
        move(row.text,58,-335-(i-1)*41)
    end
    move(f.previous,20,-600)
    move(f.next,130,-600)
    move(f.refresh,240,-600)
    move(f.pages,370,-609)
    move(f.review,560,-600)
    move(f.clear,20,-650)
    move(f.reviewBuild,255,-650)
    if compact then
        f.input:ClearFocus()
        NS.SetText(f.subtitle,"{1}",NS.Clean(plan.title,NS.L("Progress")))
        f.toggle:ClearAllPoints()
        f.toggle:SetPoint("TOPLEFT",20,-80)
    else
        NS.SetText(f.subtitle,"Ask your AI for a plan using your report. Paste its reply, check the tasks, then choose whether to use them.")
        f.toggle:ClearAllPoints()
        f.toggle:SetPoint("TOPLEFT",520,-74)
    end
    NS.ResizeToolWindow(f,#tasks>0 and 730-shift or 412)
end

local function makePlanWindow()
    local frame = popup("ForeverContextPlanWindow", "ForeverContext — Use an AI plan", "Ask your AI for a plan using your report. Paste its reply, check the tasks, then choose whether to use them.", 730)
    planWindow = frame
    frame.toggle=button(frame,"Show plan editor",20,-80,206,function()
        frame.editing=not frame.editing
        renderPlan()
        if frame.editing then frame.input:SetFocus() end
    end)
    frame.instructions=label(frame, "1. Paste the AI reply here (or just its plan block).", 20, -78,486)
    frame.inputPanel=CreateFrame("Frame",nil,frame,"BackdropTemplate")
    frame.inputPanel:SetPoint("TOPLEFT",18,-104)
    frame.inputPanel:SetSize(720,136)
    frame.inputPanel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    frame.inputPanel:SetBackdropColor(0.015,0.02,0.03,1)
    frame.scroll = CreateFrame("ScrollFrame", "ForeverContextPlanScroll", frame, "UIPanelScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", 20, -106)
    frame.scroll:SetSize(690, 128)
    frame.input = CreateFrame("EditBox", "ForeverContextPlanInput", frame.scroll)
    frame.input:SetTextInsets(6,6,6,6)
    frame.input:SetMultiLine(true)
    frame.input:SetAutoFocus(false)
    frame.input:SetFontObject(ChatFontNormal)
    frame.input:SetWidth(675)
    frame.input:SetHeight(140)
    frame.input:SetMaxLetters(24000)
    frame.scroll:SetScrollChild(frame.input)
    frame.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.input:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local top, cursor, visible = frame.scroll:GetVerticalScroll(), -y, frame.scroll:GetHeight()
        if cursor < top then frame.scroll:SetVerticalScroll(math.max(0, cursor))
        elseif cursor + height > top + visible then frame.scroll:SetVerticalScroll(math.max(0, cursor + height - visible)) end
    end)
    frame.input:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            NS.CharacterState().draftText = NS.GetPlainText(self)
            local hadPreview = frame.preview ~= nil
            frame.preview = nil
            -- Only discard rendered preview rows once. Typing must not query
            -- every equipment slot and talent node on each keystroke.
            if hadPreview then renderPlan() end
            frame.accept:Disable()
            NS.SetText(frame.status,"Text changed. Click 2. Check the plan again. Your saved plan has not changed.")
        end
    end)
    frame.previewButton = button(frame, "2. Check the plan", 20, -250, 190, function()
        frame.input:ClearFocus()
        frame.editing=true
        local draft=NS.GetPlainText(frame.input)
        if draft=="" then draft=(frame.input:GetText() or ""):gsub("||","|") end
        local plan, errorMessage = NS.ParsePlanReply(draft)
        frame.preview, frame.page = plan, 1
        renderPlan()
        if not plan then NS.SetText(frame.status,errorMessage) end
    end)
    frame.accept = button(frame, "3. Use this plan", 220, -250, 190, function()
        if not allowed() then return end
        local ok, message = NS.AcceptPlan(frame.preview)
        if not ok then NS.SetText(frame.status,message); return end
        frame.preview = nil
        frame.editing=false
        renderPlan()
    end)
    frame.example = button(frame, "Try an example", 420, -250, 210, function()
        local level = NS.ReadNumber(NS.SafeCall(UnitLevel, "player")) or 1
        local text = "FCPLAN/1\nTITLE|"..NS.L("My next session").."\nLEVEL|" .. (level + 1) .. "|" .. NS.L("Gain one level").."\nMANUAL|"..NS.L("Review my next talent point")
        NS.SetPlainText(frame.input,text)
        NS.CharacterState().draftText = text
        frame.input:ClearFocus()
        frame.scroll:SetVerticalScroll(0)
        frame.editing=true
        frame.preview=NS.ParsePlan(text)
        frame.page=1
        renderPlan()
    end)
    frame.clear = button(frame, "Remove this plan", 20, -650, 220, function()
        if not allowed() then return end
        NS.ClearPlan()
        frame.preview = nil
        renderPlan()
    end)
    frame.status = label(frame, "", 20, -289, 710)
    frame.track=CreateFrame("Frame",nil,frame,"BackdropTemplate")
    frame.track:SetPoint("TOPLEFT",20,-316)
    frame.track:SetSize(712,5)
    frame.track:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    frame.track:SetBackdropColor(.15,.23,.30,1)
    frame.fill=CreateFrame("Frame",nil,frame.track,"BackdropTemplate")
    frame.fill:SetPoint("TOPLEFT",0,0)
    frame.fill:SetHeight(5)
    frame.fill:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    frame.fill:SetBackdropColor(.40,.85,.58,1)
    frame.rows = {}
    for index = 1, PAGE_SIZE do
        local row = {}
        row.check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
        row.check:SetPoint("TOPLEFT", 20, -332 - (index-1)*41)
        row.check.Text:SetText("")
        row.text = label(frame, "", 58, -335 - (index-1)*41, 665)
        row.check:SetScript("OnClick", function(self)
            if not frame.preview then NS.MarkManualTask(row.index, self:GetChecked() == true); renderPlan() end
        end)
        frame.rows[index] = row
    end
    frame.previous = button(frame, "Previous", 20, -600, 100, function() frame.page = math.max(1, frame.page-1); renderPlan() end)
    frame.next = button(frame, "Next", 130, -600, 100, function() frame.page = frame.page+1; renderPlan() end)
    frame.refresh = button(frame, "Refresh", 240, -600, 110, renderPlan)
    frame.review = button(frame, "Review with AI", 560, -600, 175, function() NS.OpenReport("review") end)
    frame.reviewBuild = button(frame, "Mark build reviewed", 255, -650, 260, function()
        if not allowed() then return end
        local ok, message = NS.ReviewPlanForBuild()
        NS.SetText(frame.status,ok and "Plan marked reviewed for this client build. Original reference preserved." or message)
    end)
    frame.help=label(frame,"Automatic tasks update as you play. Tick manual tasks yourself. No talents or items are changed by a plan.",20,0,710)
    frame.help:ClearAllPoints()
    frame.help:SetPoint("BOTTOMLEFT",20,22)
    frame.pages = label(frame, "", 370, -609, 165)
    frame:HookScript("OnHide", function(self) self:SetScript("OnUpdate", nil); self.input:ClearFocus() end)
end

function NS.OpenPlanWindow()
    if not allowed() then return end
    if not planWindow then makePlanWindow() end
    planWindow.preview, planWindow.page, planWindow.editing = nil, 1, false
    NS.SetPlainText(planWindow.input,NS.CharacterState().draftText or "")
    showPopup(planWindow)
    renderPlan()
end

local function showCandidateName(widget, reference)
    if not reference then NS.SetText(widget,"No item selected."); return end
    local name = C_Item and NS.SafeCall(C_Item.GetItemInfo, reference)
    if type(name)=="string" then NS.SetText(widget,"{1}",NS.Clean(name))
    else NS.SetText(widget,"Item data loads when generating the comparison report.") end
end

local function comparisonStats(frame,a,b)
    local function stats(ref)
        return ref and NS.ReadTable(NS.SafeCall(C_Item and C_Item.GetItemStats or GetItemStats,ref))
    end
    local left,right=stats(a),stats(b)
    local rows,keys={},{}
    for key in pairs(left or {}) do if type(key)=="string" then keys[key]=true end end
    for key in pairs(right or {}) do if type(key)=="string" then keys[key]=true end end
    if a and b then
        for key in pairs(keys) do
            local x,y=NS.ReadNumber(left and left[key]),NS.ReadNumber(right and right[key])
            if x or y then
                local delta=x and y and string.format("%+.2f",y-x) or "?"
                local name=NS.Clean(_G[key],key:gsub("^ITEM_MOD_",""):gsub("_SHORT$",""):gsub("_"," "))
                rows[#rows+1]=name.."    A "..tostring(x or "?").."    B "..tostring(y or "?").."    (B - A) "..delta
            end
        end
        table.sort(rows)
    end
    frame.statLines=rows
    frame.statPage=math.max(1,math.min(frame.statPage or 1,math.ceil(#rows/4)))
    local start=(frame.statPage-1)*4+1
    if #rows>0 then NS.SetText(frame.stats,"{1}",table.concat(rows,"\n",start,math.min(start+3,#rows)))
    else NS.SetText(frame.stats,a and b and "No comparable stats available." or "") end
    if #rows>4 then frame.more:Show() else frame.more:Hide() end
end


local function refreshComparison()
    local frame=comparisonWindow
    if not frame or not frame.compare then return end
    local a=NS.NormalizeItem(frame.inputs.A:GetText())
    local b=NS.NormalizeItem(frame.inputs.B:GetText())
    NS.DrawTile(frame.icons.A,NS.ItemView(a))
    NS.DrawTile(frame.icons.B,NS.ItemView(b))
    frame.statPage=1
    comparisonStats(frame,a,b)
    if a and b then
        frame.compare:Enable()
        NS.SetText(frame.guide,"Ready. Prepare the comparison, then copy the report to your AI.")
    else
        frame.compare:Disable()
        NS.SetText(frame.guide,not a and "Start with the first item. Open your bags and drag it onto 1. First item." or "Now add the second item. Drag it onto 2. Second item.")
    end
end

local function makeComparisonWindow()
    local frame = popup("ForeverContextComparisonWindow", "ForeverContext — Compare two items", "Which item should you use? Add two items and prepare a report to ask your AI.", 552)
    comparisonWindow = frame
    frame.instructions=label(frame,"Open your bags. Drag an item onto each numbered button, or paste an item link in each field. Nothing is equipped.",20,-85,710)
    frame.inputs, frame.names, frame.icons = {}, {}, {}
    for index, key in ipairs({"A", "B"}) do
        local slot = key
        local y = -145 - (index-1)*100
        local input = CreateFrame("EditBox", "ForeverContextCandidate" .. slot, frame, "InputBoxTemplate")
        input:SetPoint("TOPLEFT", 236, y)
        input:SetSize(492, 26)
        input:SetAutoFocus(false)
        input:SetMaxLetters(2048)
        input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        frame.inputs[slot] = input
        frame.names[slot] = label(frame, "", 236, y-35, 492)
        local function save(value)
            local reference, message = NS.SetCandidate(slot, value)
            if reference then
                input:SetText(reference)
                input:ClearFocus()
                showCandidateName(frame.names[slot],reference)
                NS.SetText(frame.status,"")
            else NS.SetText(frame.status,message) end
            return reference
        end
        local function receive()
            if not allowed() then return end
            local reference, message = NS.CursorItemReference()
            if not reference then NS.SetText(frame.status,message); input:SetFocus(); return end
            if save(reference) and type(ClearCursor) == "function" then ClearCursor() end
        end
        frame.icons[slot]=NS.ItemTile(frame,170,y,54,receive)
        frame.icons[slot]:SetScript("OnReceiveDrag",receive)
        input:SetScript("OnEnterPressed", function(self) save(self:GetText()) end)
        input:SetScript("OnReceiveDrag", receive)
        input:SetScript("OnTextChanged",function(self)
            local reference,message=NS.NormalizeItem(self:GetText())
            if not reference and self:GetText()~="" then NS.SetText(frame.names[slot],message)
            else showCandidateName(frame.names[slot],reference) end
            if frame.status then NS.SetText(frame.status,"") end
            refreshComparison()
        end)
        local drop = button(frame, index==1 and "1. First item" or "2. Second item", 20, y, 140, receive)
        drop:SetScript("OnReceiveDrag", receive)
        frame["drop" .. slot] = drop
    end
    frame.stats=label(frame,"",20,-330,590)
    frame.more=button(frame,"Next",620,-338,110,function()
        frame.statPage=frame.statPage%math.ceil(#frame.statLines/4)+1
        comparisonStats(frame,NS.NormalizeItem(frame.inputs.A:GetText()),NS.NormalizeItem(frame.inputs.B:GetText()))
    end)
    frame.bags=button(frame,"Bags",520,-490,200,NS.OpenBagWindow)
    frame.guide=label(frame,"",20,-414,710)
    frame.status = label(frame, "", 20, -450, 710)
    frame.compare = button(frame, "3. Prepare comparison", 20, -490, 270, function()
        if not allowed() then return end
        local a, messageA = NS.NormalizeItem(frame.inputs.A:GetText())
        local b, messageB = NS.NormalizeItem(frame.inputs.B:GetText())
        if not a or not b then
            NS.BindText(frame.status,function() return NS.L("Add both candidates. {1}",NS.L(messageA or messageB or "")) end)
            return
        end
        NS.SetCandidate("A", a); NS.SetCandidate("B", b)
        NS.OpenReport("compare")
    end)
    frame.clear = button(frame, "Start again", 305, -490, 200, function()
        local state = NS.CharacterState()
        state.candidates = {}
        NS.TouchAdvice()
        for _, key in ipairs({"A", "B"}) do frame.inputs[key]:SetText(""); NS.SetText(frame.names[key],"") end
        NS.SetText(frame.status,"Candidates cleared.")
    end)
    frame:HookScript("OnHide", function(self) self.inputs.A:ClearFocus(); self.inputs.B:ClearFocus() end)
end

function NS.OpenComparisonWindow()
    if not allowed() then return end
    if not comparisonWindow then makeComparisonWindow() end
    local candidates = NS.CharacterState().candidates
    for _, key in ipairs({"A", "B"}) do
        comparisonWindow.inputs[key]:SetText(candidates[key] or "")
        showCandidateName(comparisonWindow.names[key],candidates[key])
    end
    NS.SetText(comparisonWindow.status,"")
    refreshComparison()
    showPopup(comparisonWindow)
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_REGEN_DISABLED", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY", "TRAIT_CONFIG_UPDATED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        NS.CloseAuxiliaryWindows()
    elseif planWindow and planWindow:IsShown() and not planWindow.preview then
        planWindow:SetScript("OnUpdate", function(self) self:SetScript("OnUpdate", nil); renderPlan() end)
    end
end)

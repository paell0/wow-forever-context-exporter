local _, NS = ...
local label, button, edit, check = NS.ToolLabel, NS.ToolButton, NS.ToolEdit, NS.ToolCheck
local preferences, detailedPreferences, bags, keep, sources, loadouts
local languageWindow

local function dropInto(input, status)
    local reference, message = NS.CursorItemReference()
    if reference then
        input:SetText(reference)
        NS.SafeCall(ClearCursor)
        NS.SetText(status,"Item selected. Review the fields, then save.")
    else NS.SetText(status,message) end
end

local function makePreferences()
    local frame=NS.CreateToolWindow("ForeverContextOptionsWindow", "ForeverContext — Settings",
        "The defaults already include your level, talents, professions and gear. You can leave everything as it is.", 470)
    preferences=frame
    frame.languageLabel=label(frame,"Language",20,-105,170)
    frame.language=button(frame,"",210,-100,510,function() NS.OpenLanguageWindow() end)
    NS.BindText(frame.language,function() return NS.LanguageLabel() end)
    frame.bags=check(frame,"Also include the items in my bags",20,-165,false,function(value) NS.SetModule("bags",value) end)
    frame.bagHelp=label(frame,"Optional. Only carried bags are read; bank, mail and other characters are excluded.",58,-205,655)
    frame.spoilers=check(frame,"Avoid spoilers in AI advice",20,-265,false,function(value) NS.SetSpoilerFree(value) end)
    frame.spoilerHelp=label(frame,"Hides quests and item origins from the report and asks the AI to avoid spoilers. Its replies are not controlled by the addon.",58,-305,655)
    frame.details=button(frame,"Choose report details",20,-365,260,function() NS.OpenDetailedPreferencesWindow() end)
    frame.defaults=button(frame,"Restore defaults",20,-415,240,function()
        local options=NS.AdviceState().options
        options.profile=nil; options.modules={}; options.spoilerFree=false; options.observeSources=true
        NS.TouchAdvice(); NS.OpenPreferencesWindow()
    end)
    frame.report=button(frame,"Prepare text",480,-415,250,function() NS.OpenReport() end)
end

local function makeDetailedPreferences()
    local frame=NS.CreateToolWindow("ForeverContextDetailsWindow", "ForeverContext — Report details",
        "Advanced: turn individual report sections on or off. Your existing choices are kept until you change them.", 610)
    detailedPreferences=frame
    frame.checks={}
    for i,row in ipairs(NS.ModuleDefinitions) do
        local key=row[1]
        frame.checks[key]=check(frame,row[2],20+math.floor((i-1)/8)*370,-85-((i-1)%8)*33,false,function(value) NS.SetModule(key,value) end)
        frame.checks[key].Text:SetWidth(310)
    end
    frame.observe=check(frame,"Record sources from visited merchants / displayed quest rewards",20,-365,true,function(value)
        NS.AdviceState().options.observeSources=value; NS.TouchAdvice()
    end)
    label(frame,"Skills, spells, quests and reputations also follow the report's extra-details switch and purpose.\nThe AI is asked to honor spoiler preferences; its replies cannot be controlled by the addon.",20,-420,710)
    frame.status=label(frame,"",20,-485,710)
    frame.back=button(frame,"Back to settings",20,-555,240,function() NS.OpenPreferencesWindow() end)
end

function NS.OpenPreferencesWindow()
    if not NS.ToolsAllowed() then return end
    if not preferences then makePreferences() end
    local options=NS.AdviceState().options
    preferences.bags:SetChecked(NS.ModuleEnabled(options,"bags"))
    preferences.spoilers:SetChecked(options.spoilerFree==true)
    NS.ShowToolWindow(preferences)
end

function NS.OpenDetailedPreferencesWindow()
    if not NS.ToolsAllowed() then return end
    if not detailedPreferences then makeDetailedPreferences() end
    local options=NS.AdviceState().options
    for key,widget in pairs(detailedPreferences.checks) do widget:SetChecked(NS.ModuleEnabled(options,key)) end
    detailedPreferences.observe:SetChecked(options.observeSources~=false)
    NS.SetText(detailedPreferences.status,"Client build {1}; addon {2}. No automatic internet rule updates.",NS.ClientStamp().build,NS.VERSION)
    NS.ShowToolWindow(detailedPreferences)
end

function NS.OpenLanguageWindow()
    if not NS.ToolsAllowed() then return end
    if not languageWindow then
        local frame=NS.CreateToolWindow("ForeverContextLanguageWindow","ForeverContext — Language",
            "Automatic follows the game language. A manual choice is saved for all your characters.",390)
        languageWindow=frame
        frame.choices={}
        for index,row in ipairs(NS.LocaleOptions) do
            local code,labelText=row[1],row[2]
            local widget=button(frame,labelText,20+((index-1)%2)*365,-85-math.floor((index-1)/2)*43,345,function()
                NS.SetLanguage(code)
                NS.OpenPreferencesWindow()
            end)
            NS.BindText(widget,function()
                local text=code=="auto" and NS.L(labelText) or labelText
                return NS.GetLanguageSetting()==code and "|cff65d993* " .. text .. "|r" or text
            end)
            if code~="auto" then NS.SetWidgetLanguageFont(widget,code) end
            frame.choices[code]=widget
        end
        frame.note=label(frame,"Only addon controls/messages are translated. AI exports stay English; game names keep the client language.",20,-351,710)
    end
    NS.ShowToolWindow(languageWindow)
end

local function matches(text,query)
    local lower=strlower or string.lower
    return lower(text):find(lower(query),1,true)~=nil
end

local function enabled(widget,ok)
    if ok then widget:Enable() else widget:Disable() end
end

local function renderBags(refresh)
    if not bags then return end
    local f=bags
    local old=f.rows and f.rows[f.index]
    if refresh then f.all,f.issues=NS.ReadBags() end
    f.rows={}
    local state=NS.AdviceState()
    local query=f.search:GetText()
    for _,row in ipairs(f.all or {}) do
        local category=f.category
        local included=category==1 or (category==2 and NS.IsBagEquipment(row))
            or (category==3 and row.classID==0) or (category==4 and (row.classID==7 or row.reagent))
        if included and (not f.unprotected:GetChecked() or not state.keepItems[row.itemID])
            and matches(row.name.." "..tostring(row.itemID or ""),query) then
            f.rows[#f.rows+1]=row
            if refresh and old and old.reference==row.reference and old.bag==row.bag and old.slot==row.slot then f.index=#f.rows end
        end
    end
    f.index=math.max(1,math.min(f.index or 1,#f.rows))
    local page=math.floor((f.index-1)/48)
    local selected=f.rows[f.index]
    if f.lastRef~=(selected and selected.reference) then
        local saved=selected and state.keepItems[selected.itemID]
        f.reason:SetText(saved and saved.reason or "")
        f.lastRef=selected and selected.reference
    end
    for i,tile in ipairs(f.tiles) do
        tile.index=page*48+i
        local row=f.rows[tile.index]
        local badge=""
        if row and row.reference then
            if row.reference==state.candidates.A then badge="A" end
            if row.reference==state.candidates.B then badge=badge.."B" end
            if state.keepItems[row.itemID] then badge=badge.."*" end
        end
        NS.DrawTile(tile,row,row==selected,badge)
        if row and row==selected then tile.mark:Show() else tile.mark:Hide() end
    end
    for i,b in ipairs(f.filters) do b.fcActive=i==f.category; NS.PaintControl(b) end
    if selected then
        local detail=selected.name.."    ·    "..selected.kind.." / "..selected.subkind
        if selected.count then detail=detail.."    ×"..selected.count end
        if state.keepItems[selected.itemID] then detail=detail.."    * "..NS.L("Protected items") end
        NS.SetText(f.item,"{1}",detail)
        NS.SetText(f.pages,"Item {1}/{2}",f.index,#f.rows)
    else
        NS.SetText(f.item,"No items match this filter.")
        NS.SetText(f.pages,"0 items")
    end
    enabled(f.previous,page>0)
    enabled(f.next,(page+1)*48<#f.rows)
    for _,b in ipairs({f.keep,f.a,f.b}) do enabled(b,selected and selected.itemID) end
    NS.SetText(f.status,#(f.issues or {})>0 and "Some bag data is unavailable. " or "No items are sold, destroyed, equipped or moved.")
end

local function makeBags()
    local f=NS.CreateToolWindow("ForeverContextBagsWindow","ForeverContext — Carried bags","Select an item, then choose A or B. * marks a protected item.",648)
    bags=f
    f.category=1
    label(f,"Search",20,-84,84)
    f.search=edit(f,"ForeverContextBagSearch",112,-78,244,80)
    f.unprotected=check(f,"Hide kept items / show alternatives",376,-74,false,function() f.index=1; renderBags() end)
    f.filters={}
    for i,key in ipairs({"All","Equipment only","Consumables","Materials"}) do
        local n=i
        f.filters[i]=button(f,key,20+(i-1)*180,-118,172,function() f.category=n; f.index=1; renderBags() end)
    end
    f.tiles={}
    for i=1,48 do
        local tile
        tile=NS.ItemTile(f,20+((i-1)%12)*60,-160-math.floor((i-1)/12)*56,52,function()
            f.index=tile.index; renderBags()
        end)
        tile.mark=tile:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        tile.mark:SetPoint("BOTTOMLEFT",3,2)
        tile.mark:SetText(">")
        f.tiles[i]=tile
    end
    f.previous=button(f,"Previous",20,-392,120,function() f.index=math.max(1,f.index-48); renderBags() end)
    f.next=button(f,"Next",148,-392,120,function() f.index=math.floor((f.index-1)/48)*48+49; renderBags() end)
    f.refresh=button(f,"Refresh bags",276,-392,164,function() renderBags(true) end)
    f.pages=label(f,"",460,-399,270)
    f.item=label(f,"",20,-439,720)
    f.item:SetFontObject(GameFontHighlight)
    label(f,"Reason to keep",20,-481,138)
    f.reason=edit(f,"ForeverContextBagKeepReason",168,-475,560,240)
    f.keep=button(f,"Keep this item",20,-520,180,function()
        local row=f.rows[f.index]
        if not row then return end
        local id,message=NS.KeepItem(row.reference or row.itemID,f.reason:GetText())
        if id then renderBags(); NS.SetText(f.status,"All copies/variants of item {1} marked KEEP.",id) else NS.SetText(f.status,message) end
    end)
    local function candidate(slot)
        local row=f.rows[f.index]
        if not row then return end
        local ref,message=NS.SetCandidate(slot,row.reference or tostring(row.itemID))
        if ref then renderBags(); NS.SetText(f.status,"Candidate {1} selected. Browse another item or open Compare.",slot)
        else NS.SetText(f.status,message) end
    end
    f.a=button(f,"Use as A",212,-520,128,function() candidate("A") end)
    f.b=button(f,"Use as B",352,-520,128,function() candidate("B") end)
    f.compare=button(f,"Open Compare",500,-520,232,NS.OpenComparisonWindow)
    f.status=label(f,"",20,-574,710)
    f.search:SetScript("OnTextChanged",function() f.index=1; renderBags() end)
end

function NS.OpenBagWindow()
    if not NS.ToolsAllowed() then return end
    if not bags then makeBags() end
    renderBags(true)
    NS.ShowToolWindow(bags)
end

local function renderKeep(focusID)
    local ids=NS.SortedIDs(NS.AdviceState().keepItems)
    for i,id in ipairs(ids) do
        if id==focusID then keep.page=math.ceil(i/6) end
    end
    if #ids==0 then keep.empty:Show() else keep.empty:Hide() end
    keep.page=math.max(1,math.min(keep.page or 1,math.max(1,math.ceil(#ids/6))))
    enabled(keep.previous,keep.page>1)
    enabled(keep.next,keep.page*6<#ids)
    for i,row in ipairs(keep.rows) do
        local id=ids[(keep.page-1)*6+i]
        row.id=id
        NS.DrawTile(row.tile,id and NS.ItemView("item:"..id))
        if id then
            NS.SetText(row.text,"{1}",NS.ItemName(id) .. " [" .. id .. "]\n" .. NS.Clean(NS.AdviceState().keepItems[id].reason))
            row.text:Show(); row.remove:Show()
        else row.text:Hide(); row.remove:Hide() end
    end
    NS.ResizeToolWindow(keep,#ids==0 and 412 or math.max(412,340+48*math.min(6,#ids-(keep.page-1)*6)))
    NS.SetText(keep.pages,"{1}/100 protected IDs; page {2}/{3}",#ids,keep.page,math.max(1,math.ceil(#ids/6)))
end

local function makeKeep()
    local frame=NS.CreateToolWindow("ForeverContextKeepWindow","ForeverContext — Items to keep","Drag an item from your bags onto Drop item. Add a reason and save. Your AI will be asked to keep it; nothing is locked in game.",620)
    keep=frame
    label(frame,"Choose an item",20,-85,140)
    frame.item=edit(frame,"ForeverContextKeepItem",170,-80,420,2048)
    frame.drop=button(frame,"Drop item",610,-80,120,function() dropInto(frame.item,frame.status) end)
    frame.drop:SetScript("OnReceiveDrag",function() dropInto(frame.item,frame.status) end)
    label(frame,"Reason",20,-130,140)
    frame.reason=edit(frame,"ForeverContextKeepReason",170,-125,550,240)
    frame.save=button(frame,"Save keep preference",20,-170,190,function()
        local id,message=NS.KeepItem(frame.item:GetText(),frame.reason:GetText())
        if id then renderKeep(id); NS.SetText(frame.status,"Item {1} protected across all its variants.",id) else NS.SetText(frame.status,message) end
    end)
    frame.status=label(frame,"",20,-213,710)
    frame.empty=label(frame,"No protected items yet.",20,-266,700)
    frame.rows={}
    for i=1,6 do
        local row={}
        row.tile=NS.ItemTile(frame,20,-248-(i-1)*48,40,function()
            if row.id then
                frame.item:SetText(tostring(row.id))
                frame.reason:SetText(NS.AdviceState().keepItems[row.id].reason)
            end
        end)
        row.text=label(frame,"",72,-248-(i-1)*48,532)
        row.text:SetHeight(40)
        row.remove=button(frame,"Remove",620,-255-(i-1)*48,110,function() if row.id then NS.RemoveKeepItem(row.id); NS.SetText(frame.status,""); renderKeep() end end)
        frame.rows[i]=row
    end
    frame.previous=button(frame,"Previous",20,-560,100,function() frame.page=math.max(1,frame.page-1); renderKeep() end)
    frame.next=button(frame,"Next",130,-560,100,function() frame.page=frame.page+1; renderKeep() end)
    frame.pages=label(frame,"",260,-568,450)
    for _,control in ipairs({frame.previous,frame.next,frame.pages}) do control:ClearAllPoints() end
    frame.previous:SetPoint("BOTTOMLEFT",20,28)
    frame.next:SetPoint("BOTTOMLEFT",130,28)
    frame.pages:SetPoint("BOTTOMLEFT",260,34)
end

function NS.OpenKeepWindow()
    if not NS.ToolsAllowed() then return end
    if not keep then makeKeep() end
    NS.SetText(keep.status,"")
    renderKeep()
    NS.ShowToolWindow(keep)
end

local function renderSources(focusKey)
    local f=sources
    local query=f.search:GetText()
    f.records={}
    f.nameCache=f.nameCache or {}
    local cache=f.nameCache
    for _,entry in ipairs(NS.SourceRecords()) do
        local r=entry.record
        local id=r.itemID
        if query~="" then cache[id]=cache[id] or NS.ItemName(id) end
        if query=="" or matches(cache[id].." "..id.." "..r.location.." "..NS.L(r.kind),query) then
            f.records[#f.records+1]=entry
            if focusKey==entry.key then f.index=#f.records end
        end
    end
    f.index=math.max(1,math.min(f.index or 1,#f.records))
    local start=math.floor((f.index-1)/5)*5
    for i,control in ipairs(f.list) do
        local entry=f.records[start+i]
        control.index=start+i
        if entry then
            local r=entry.record
            control.fcActive=control.index==f.index
            NS.PaintControl(control)
            NS.SetText(control,"{1}",NS.ItemName(r.itemID).."  ·  "..NS.L(r.kind))
            control:Show()
        else control:Hide() end
    end
    enabled(f.previous,start>0)
    enabled(f.next,start+5<#f.records)
    local selected=f.records[f.index]
    enabled(f.load,selected)
    enabled(f.remove,selected)
    f.scroll:SetVerticalScroll(0)
    if selected then
        local r=selected.record
        NS.BindText(sources.text,function()
            return NS.L("Item {1} — {2}\n{3}\n{4} — {5}\nReference: {6}\nRecorded: {7}; build {8}",r.itemID,NS.ItemName(r.itemID),
                NS.L(NS.SourceStatus(r)),NS.L(r.kind),r.location,NS.Clean(r.reference),r.at,r.build)
        end)
    else NS.SetText(sources.text,"No source record for this item/filter. Unknown origins stay NOT CONFIRMED.\nAdd a dungeon/boss, quest, vendor or profession source with its reference.") end
    sources.text:SetCursorPosition(0)
    NS.SetText(sources.pages,"Record {1}/{2}",#sources.records>0 and sources.index or 0,#sources.records)
end

local function makeSources()
    local frame=NS.CreateToolWindow("ForeverContextSourcesWindow","ForeverContext — Item sources","This is your notebook, not a loot search. Choose an item, click its source type to change it, add a place and save.",660)
    sources=frame
    label(frame,"Choose an item",20,-85,140)
    frame.item=edit(frame,"ForeverContextSourceItem",170,-80,420,2048)
    frame.drop=button(frame,"Drop item",610,-80,120,function() dropInto(frame.item,frame.status); frame.search:SetText(tostring(NS.ItemID(frame.item:GetText()) or "")); renderSources() end)
    frame.drop:SetScript("OnReceiveDrag",function() dropInto(frame.item,frame.status); frame.search:SetText(tostring(NS.ItemID(frame.item:GetText()) or "")); renderSources() end)
    frame.kindIndex=1
    label(frame,"Source type",20,-130,140)
    frame.kind=button(frame,NS.SourceKinds[1],170,-125,140,function()
        frame.kindIndex=frame.kindIndex%#NS.SourceKinds+1; NS.SetText(frame.kind,NS.SourceKinds[frame.kindIndex])
    end)
    label(frame,"Place / boss / recipe",330,-130,200)
    frame.location=edit(frame,"ForeverContextSourceLocation",480,-125,240,160)
    label(frame,"Reference link (optional)",20,-175,140)
    frame.reference=edit(frame,"ForeverContextSourceReference",170,-170,550,500)
    frame.confirmed=check(frame,"I checked this source in Forever on this client build",20,-210,false,function() end)
    frame.save=button(frame,"Save source",20,-255,150,function()
        local key,message=NS.SaveItemSource(frame.item:GetText(),NS.SourceKinds[frame.kindIndex],frame.location:GetText(),frame.reference:GetText(),frame.confirmed:GetChecked())
        if key then frame.confirmed:SetChecked(false); frame.search:SetText(""); renderSources(key); NS.SetText(frame.status,"Source saved with its provenance and client build.") else NS.SetText(frame.status,message) end
    end)
    frame.observe=button(frame,"Observe current offers",180,-255,190,function()
        local total=NS.ObserveMerchantSources()+NS.ObserveQuestSources()
        renderSources(); NS.SetText(frame.status,"{1} offers/rewards read. Open a merchant or quest-reward window first.",total)
    end)
    frame.filter=button(frame,"Filter / refresh",380,-255,150,function()
        local value=frame.item:GetText()
        frame.search:SetText(tostring(NS.ItemID(value) or value))
        frame.index=1
        renderSources()
    end)
    frame.status=label(frame,"",20,-297,710)
    label(frame,"Search",20,-331,86)
    frame.search=edit(frame,"ForeverContextSourceSearch",114,-325,610,100)
    frame.list={}
    for i=1,5 do
        local control
        control=button(frame,"",20,-366-(i-1)*34,300,function()
            frame.index=control.index
            renderSources()
        end)
        frame.list[i]=control
    end
    frame.text,frame.scroll=NS.ToolTextArea(frame,"ForeverContextSourceText",338,-372,366,150,4000)
    frame.search:SetScript("OnTextChanged",function() frame.index=1; renderSources() end)
    frame.previous=button(frame,"Previous",20,-550,100,function() frame.index=math.max(1,frame.index-5); renderSources() end)
    frame.next=button(frame,"Next",130,-550,100,function() frame.index=math.floor((frame.index-1)/5)*5+6; renderSources() end)
    frame.load=button(frame,"Edit selected",240,-550,130,function()
        local selected=frame.records[frame.index]
        if not selected then return end
        local r=selected.record
        frame.item:SetText(tostring(r.itemID)); frame.location:SetText(r.location)
        frame.reference:SetText(r.reference:match("^https://") and r.reference or "")
        frame.confirmed:SetChecked(false)
        for i,kind in ipairs(NS.SourceKinds) do if kind==r.kind then frame.kindIndex=i; NS.SetText(frame.kind,kind) end end
        NS.SetText(frame.status,"Review the source and explicitly check confirmation if you verified it on this build.")
    end)
    frame.remove=button(frame,"Remove selected",380,-550,150,function()
        local selected=frame.records[frame.index]
        if selected then NS.RemoveItemSource(selected.key); renderSources() end
    end)
    frame.export=button(frame,"Review sources with AI",540,-550,190,function() NS.OpenReport("sources") end)
    frame.pages=label(frame,"",20,-605,710)
end

function NS.OpenSourcesWindow()
    if not NS.ToolsAllowed() then return end
    if not sources then makeSources() end
    sources.nameCache={}
    renderSources()
    NS.ShowToolWindow(sources)
end

local function displayProfiles()
    local f=loadouts
    local state=NS.AdviceState()
    local names=NS.TalentProfileNames()
    for i,control in ipairs(f.profiles) do
        local profile=state.talentProfiles[names[i]]
        if profile then
            control.fcActive=names[i]==state.selectedTalentProfile
            NS.PaintControl(control)
            NS.SetText(control,"{1}",profile.name.."\n"..profile.activity)
            control:Show()
        else control:Hide() end
    end
    if #names==0 then f.empty:Show() else f.empty:Hide() end
    NS.ResizeToolWindow(f,math.max(472,448+math.ceil(#names/2)*48))
    enabled(f.previous,#names>0 and (f.index or 1)>1)
    enabled(f.next,#names>0 and (not state.selectedTalentProfile or (f.index or 1)<#names))
    enabled(f.remove,state.selectedTalentProfile)
    enabled(f.copy,state.selectedTalentProfile)
    enabled(f.native,state.selectedTalentProfile and state.talentProfiles[state.selectedTalentProfile] and state.talentProfiles[state.selectedTalentProfile].native)
    NS.SetText(f.pages,"Profile {1}/{2} (maximum 12)",state.selectedTalentProfile and f.index or 0,#names)
end

local function showCode(show)
    local f=loadouts
    f.showingCode=show
    if show then
        NS.ResizeToolWindow(f,740)
        f.previewButton:Show()
        f.import:Show()
        f.empty:Hide()
        for _,control in ipairs(f.profiles) do control:Hide() end
        f.text.panel:Show(); f.scroll:Show()
    else
        f.preview=nil
        f.import:Disable()
        f.previewButton:Hide()
        f.import:Hide()
        f.text:ClearFocus()
        f.text.panel:Hide(); f.scroll:Hide()
        displayProfiles()
    end
    NS.SetText(f.toggle,show and "Talent builds" or "Import / export")
end

local function selectProfile(index)
    local names=NS.TalentProfileNames()
    loadouts.index=math.max(1,math.min(index,#names))
    local name=names[loadouts.index]
    if name then
        NS.SelectTalentProfile(name)
        local profile=NS.AdviceState().talentProfiles[name]
        loadouts.name:SetText(profile.name); loadouts.activity:SetText(profile.activity)
        NS.SetPlainText(loadouts.text,NS.TalentProfileText(profile))
        loadouts.text:SetCursorPosition(0); loadouts.scroll:SetVerticalScroll(0)
        NS.SetText(loadouts.status,"Selected {1}; saved build {2}; current build {3}.",name,profile.build,NS.ClientStamp().build)
    else NS.SetText(loadouts.status,"No saved profiles. Capture your committed build or paste an FCLOADOUT/1 block.") end
    NS.SetText(loadouts.pages,"Profile {1}/{2} (maximum 12)",#names>0 and loadouts.index or 0,#names)
    loadouts.preview=nil
    loadouts.import:Disable()
    showCode(false)
end

local function makeLoadouts()
    local frame=NS.CreateToolWindow("ForeverContextLoadoutsWindow","ForeverContext — Saved talent builds","Give your current talents a name and an activity, then save. Select a saved build to copy it or ask the AI to compare.",740)
    loadouts=frame
    label(frame,"Profile name",20,-85,140)
    frame.name=edit(frame,"ForeverContextProfileName",170,-80,550,80)
    label(frame,"Dungeon / activity",20,-128,140)
    frame.activity=edit(frame,"ForeverContextProfileActivity",170,-123,550,120)
    frame.capture=button(frame,"Save current build",20,-170,170,function()
        local profile,message=NS.CaptureTalentProfile(frame.name:GetText(),frame.activity:GetText())
        if not profile then NS.SetText(frame.status,message); return end
        local ok,errorMessage=NS.SaveTalentProfile(profile)
        if not ok then NS.SetText(frame.status,errorMessage); return end
        local names=NS.TalentProfileNames()
        for i,name in ipairs(names) do if name==profile.name then selectProfile(i) end end
    end)
    frame.previewButton=button(frame,"Preview import",200,-170,150,function()
        showCode(true)
        local profile,message=NS.ParseTalentProfile(NS.GetPlainText(frame.text))
        frame.preview=profile
        if profile then frame.import:Enable(); NS.SetText(frame.status,"DRAFT: {1} for {2}, build {3}. Click Import profile to save.",profile.name,profile.class,profile.build)
        else frame.import:Disable(); NS.SetText(frame.status,message) end
    end)
    frame.import=button(frame,"Import profile",360,-170,150,function()
        if not frame.preview then return end
        local name=frame.preview.name
        local ok,message=NS.SaveTalentProfile(frame.preview)
        if not ok then NS.SetText(frame.status,message); return end
        for i,candidate in ipairs(NS.TalentProfileNames()) do if candidate==name then selectProfile(i) end end
    end)
    frame.import:Disable()
    frame.compare=button(frame,"Compare with AI",555,-170,175,function()
        if frame.preview then NS.SetText(frame.status,"Import this preview to select it before comparing. The saved profile has not been replaced."); return end
        if not NS.AdviceState().selectedTalentProfile then NS.SetText(frame.status,"Select a saved profile with Previous / Next, or save/import one first."); return end
        if not NS.ModuleEnabled(NS.CharacterSettings(),"talents") or not NS.ModuleEnabled(NS.CharacterSettings(),"loadouts") then
            NS.SetText(frame.status,"Enable Current talents and Selected talent profile under Settings > Choose report details to compare."); return
        end
        NS.OpenReport("talents")
    end)
    frame.status=label(frame,"",20,-215,710)
    frame.status:SetHeight(40)
    frame.profiles={}
    for i=1,12 do
        local index=i
        local control=button(frame,"",20+((i-1)%2)*362,-264-math.floor((i-1)/2)*50,352,function() selectProfile(index) end)
        control:SetHeight(44)
        frame.profiles[i]=control
    end
    frame.empty=label(frame,"No saved profiles. Capture your committed build or paste an FCLOADOUT/1 block.",20,-278,700)
    frame.toggle=button(frame,"Import / export",500,-585,226,function()
        showCode(not frame.showingCode)
        if frame.showingCode then frame.text:SetFocus(); frame.text:HighlightText(0,-1) end
    end)
    frame.text,frame.scroll=NS.ToolTextArea(frame,"ForeverContextProfileText",25,-270,680,285,40000)
    frame.text:SetScript("OnTextChanged",function(_,user)
        if user then frame.preview=nil; frame.import:Disable() end
    end)
    frame.copy=button(frame,"Copy profile",20,-585,140,function()
        local state=NS.AdviceState()
        local profile=state.talentProfiles[state.selectedTalentProfile or ""]
        if not profile then NS.SetText(frame.status,"Select a saved profile first."); return end
        frame.preview=nil; frame.import:Disable()
        showCode(true)
        NS.SetPlainText(frame.text,NS.TalentProfileText(profile)); frame.text:SetFocus(); frame.text:HighlightText(0,-1)
        NS.SetText(frame.status,"Profile selected. Press Ctrl+C to share or back up. This is an addon profile, not the game's import code.")
    end)
    frame.native=button(frame,"Copy game code",170,-585,155,function()
        local state=NS.AdviceState()
        local profile=state.talentProfiles[state.selectedTalentProfile or ""]
        if not profile or not profile.native then NS.SetText(frame.status,"No game code available. Capture a current build after opening Talents."); return end
        frame.preview=nil; frame.import:Disable()
        showCode(true)
        NS.SetPlainText(frame.text,profile.native); frame.text:SetFocus(); frame.text:HighlightText(0,-1)
        NS.SetText(frame.status,"Press Ctrl+C. Check class/build compatibility and confirm manually in the game's talent UI.")
    end)
    frame.remove=button(frame,"Remove selected",335,-585,155,function()
        local name=NS.AdviceState().selectedTalentProfile
        if name then NS.RemoveTalentProfile(name); selectProfile(1) end
    end)
    frame.previous=button(frame,"Previous",20,-640,100,function() selectProfile((frame.index or 1)-1) end)
    frame.next=button(frame,"Next",130,-640,100,function() selectProfile(NS.AdviceState().selectedTalentProfile and (frame.index or 1)+1 or 1) end)
    frame.none=button(frame,"Clear selection",240,-640,140,function()
        NS.SelectTalentProfile(nil); showCode(false); NS.SetText(frame.status,"No activity profile will be included in reports until you select one.")
    end)
    frame.pages=label(frame,"",20,-690,710)
    local function footer(control,x,y)
        control:ClearAllPoints()
        control:SetPoint("BOTTOMLEFT",x,y)
    end
    footer(frame.copy,20,129)
    footer(frame.native,170,129)
    footer(frame.remove,335,129)
    footer(frame.toggle,500,129)
    footer(frame.previous,20,74)
    footer(frame.next,130,74)
    footer(frame.none,240,74)
    footer(frame.pages,20,34)
end

function NS.OpenLoadoutsWindow()
    if not NS.ToolsAllowed() then return end
    if not loadouts then makeLoadouts() end
    local names=NS.TalentProfileNames()
    local selected=NS.AdviceState().selectedTalentProfile
    local index=1
    for i,name in ipairs(names) do if name==selected then index=i end end
    -- Merely opening the editor must not select a profile that was explicitly cleared.
    if selected then selectProfile(index)
    else NS.SetText(loadouts.status,"Save your current build or paste a profile, preview it, then import. Use Previous/Next to select a saved profile.") end
    showCode(false)
    NS.ShowToolWindow(loadouts)
end

local events=CreateFrame("Frame")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent",function()
    if bags and bags:IsShown() then bags:SetScript("OnUpdate",function(self) self:SetScript("OnUpdate",nil); renderBags(true) end) end
end)

local playerProfile
function NS.OpenPlayerProfile()
    if not NS.ToolsAllowed() then return end
    if not playerProfile then
        local frame=NS.CreateToolWindow("ForeverContextProfileWindow","My profile",
            "Choose your preferences for this character. Changes apply when you save.",470)
        playerProfile=frame
        frame.fields={}
        frame.previous={}
        frame.nextChoice={}
        for i,field in ipairs(NS.PlayerFields) do
            local row=field
            local y=-84-(i-1)*44
            label(frame,row[2],24,y-10,200)
            local function cycle(step)
                local _,index=NS.ProfileValue(frame.draft,row)
                local value=row[3][(index-1+step)%#row[3]+1]
                frame.draft.profile[row[1]]=value
                NS.SetText(frame.fields[row[1]],value)
            end
            frame.previous[row[1]]=button(frame,"<",232,y,40,function() cycle(-1) end)
            frame.fields[row[1]]=button(frame,"",280,y,400,function(_,mouse)
                cycle(mouse=="RightButton" and -1 or 1)
            end)
            frame.nextChoice[row[1]]=button(frame,">",688,y,40,function() cycle(1) end)
            for _,control in ipairs({frame.previous,frame.fields,frame.nextChoice}) do
                control[row[1]]:SetHeight(36)
            end
            local widget=frame.fields[row[1]]
            if widget.RegisterForClicks then widget:RegisterForClicks("LeftButtonUp","RightButtonUp") end
        end
        label(frame,"Quick omits secondary details. Full adds extra details within your enabled categories.",24,-361,706)
        frame.save=button(frame,"Save and prepare",390,-416,335,function()
            NS.CharacterSettings().profile=frame.draft.profile
            NS.TouchAdvice()
            NS.OpenReport()
        end)
        frame.cancel=button(frame,"Cancel",24,-416,240,function() frame:Hide() end)
        frame.save:SetHeight(36)
        frame.cancel:SetHeight(36)
        frame.save.fcActive=true
        NS.PaintControl(frame.save)
    end
    local frame=playerProfile
    frame.draft={profile={}}
    for _,field in ipairs(NS.PlayerFields) do
        local value=NS.ProfileValue(NS.CharacterSettings(),field)
        frame.draft.profile[field[1]]=value
        NS.SetText(frame.fields[field[1]],value)
    end
    NS.ShowToolWindow(frame)
end

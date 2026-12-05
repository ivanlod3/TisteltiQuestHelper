-- User controls and logical metadata for the native-derived tracker.
-- All frame layout is owned by QuestHelper_NativeTracker and Blizzard.
local _,ns=...
local Q=ns.QuestState and ns.QuestState.API or C_QuestLog
local Engine=ns.NativeTracker
local Zones={}
ns.TrackerZones=Zones
local zoneByID,cacheDirty={},true
local searchQuery,searchCorpus="",{}
local searchButton,searchBox,searchAnchor,searchVisible,searchClosing,resumeSearch
local lastWatchCount
local events=CreateFrame("Frame")
local initialized=false
local function readable(v)
    return (not issecretvalue or not issecretvalue(v)) and v~=nil
        and (type(v)~="table" or not canaccesstable or canaccesstable(v))
end
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and readable(v) then return v end
end
local function unsafe()
    if type(InCombatLockdown)=="function" and safe(InCombatLockdown)~=false then return true end
    local fn=C_Secrets and C_Secrets.ShouldAurasBeSecret
    return type(fn)=="function" and safe(fn)~=false
end
local function option(key)
    return ns.Config and ns.Config.Get and ns.Config.Get(key)==true
end
local function folded()
    if type(TisteltiQuestHelperCharDB) ~= "table" then TisteltiQuestHelperCharDB = {} end
    if type(TisteltiQuestHelperCharDB.trackerFoldedZones) ~= "table" then
        TisteltiQuestHelperCharDB.trackerFoldedZones = {}
    end
    return TisteltiQuestHelperCharDB.trackerFoldedZones
end
local function lower(text)
    if type(text) ~= "string" then return "" end
    text = text:lower()
    local replace = { ["Á"]="á", ["É"]="é", ["Í"]="í", ["Ó"]="ó", ["Ú"]="ú", ["Ñ"]="ñ" }
    for upper, small in pairs(replace) do text = text:gsub(upper, small) end
    return text
end
local function refreshZoneCache()
    if not cacheDirty then return end
    cacheDirty = false
    if ns.Perf then ns.Perf.Count("scan.zones") end
    local result, current = {}, "Otras misiones"
    local count = safe(Q and Q.GetNumQuestLogEntries)
    if type(count) ~= "number" or count < 0 or count > 500 then
        cacheDirty = true
        return
    end
    for i = 1, count do
        local item = safe(Q.GetInfo, i)
        if type(item) ~= "table" or not readable(item.isHeader) or type(item.isHeader)~="boolean" then
            cacheDirty=true
            return
        end
        if item.isHeader then
            if not readable(item.title) or type(item.title)~="string" or item.title=="" then cacheDirty=true;return end
            current=item.title
        elseif readable(item.questID) and type(item.questID)=="number" and item.questID>0 then
            result[item.questID]=current
        else
            cacheDirty=true
            return
        end
    end
    if safe(Q.GetNumQuestLogEntries)~=count then cacheDirty=true;return end
    zoneByID = result
end
local function findZone(id)
    if zoneByID[id] then return zoneByID[id] end
    local index = safe(Q and Q.GetHeaderIndexForQuest, id)
    if type(index) == "number" and index > 0 then
        local entry = safe(Q.GetInfo, index)
        if type(entry) == "table" and readable(entry.title)
            and type(entry.title) == "string" and entry.title ~= "" then
            return entry.title
        end
    end
    return "Otras misiones"
end

local function searchMatches(id, quest)
    local corpus = searchCorpus[id]
    if not corpus then
        -- Unreadable/new quests during restricted states must not disappear.
        if unsafe() then return true end
        local parts = {}
        local title = safe(Q and Q.GetTitleForQuestID, id) or
            (quest and readable(quest.title) and quest.title)
        if type(title) == "string" then parts[#parts + 1] = title end
        local logIndex = safe(Q and Q.GetLogIndexForQuestID, id)
        if type(logIndex) == "number" and logIndex > 0 and type(GetQuestLogQuestText) == "function" then
            local ok, description, logText = pcall(GetQuestLogQuestText, logIndex)
            if ok then
                if readable(description) and type(description) == "string" then
                    parts[#parts + 1] = description
                end
                if readable(logText) and type(logText) == "string" then
                    parts[#parts + 1] = logText
                end
            end
        end
        local objectives = safe(Q and Q.GetQuestObjectives, id)
        if type(objectives) == "table" then
            for _, obj in ipairs(objectives) do
                if type(obj) == "table" and readable(obj.text)
                    and type(obj.text) == "string" then parts[#parts + 1] = obj.text end
            end
        end
        corpus = lower(table.concat(parts, "\n"))
        searchCorpus[id] = corpus
    end
    return searchQuery=="" or corpus:find(searchQuery, 1, true) ~= nil
end

function Zones.HasSearch() return searchQuery~="" end
function Zones.BuildPlan(infos)
    local limited=unsafe()
    local grouped=option("trackerZoneSections")
    local needZone=ns.TrackerSort.NeedsZone()
    if not limited and (grouped or needZone) then
        refreshZoneCache()
    end
    if not limited then
        if option("trackerSearchButton") then
            for _,info in ipairs(infos) do
                if readable(info) and type(info)=="table" and readable(info.quest)
                    and (type(info.quest)=="table" or type(info.quest)=="userdata") then
                    local id=safe(info.quest.GetID,info.quest)
                    if type(id)=="number" then searchMatches(id,info.quest) end
                end
            end
        end
    end
    local folds=folded()
    local function sort(entries,g)
        ns.TrackerSort.Order(entries,g,limited)
    end
    local plan,reason=ns.NativeLayoutPlan.Build(infos,{
        grouped=grouped,needsZone=needZone,searching=searchQuery~="",
        zone=function(id)
            if limited then return zoneByID[id] or "Otras misiones" end
            return findZone(id)
        end,
        matches=searchMatches,order=sort,
        collapsed=function(zone)return folds[zone]==true end,
    })
    return plan,reason
end
function Zones.ToggleZone(zone)
    if not readable(zone) or type(zone)~="string" or zone=="" then return end
    local folds=folded()
    folds[zone]=not folds[zone] or nil
    Engine.Request(true)
end
local function makeSearch()
    if unsafe() or not Engine.GetActive() then return end
    if searchButton then
        searchButton:SetShown(option("trackerSearchButton"))
        return
    end
    if not option("trackerSearchButton") or unsafe() then return end
    local tracker = ns.ActiveTracker()
    local header = tracker and tracker.Header
    local minimize = header and header.MinimizeButton
    if not header or not minimize or not header.Text then return end
    local btn = CreateFrame("Button", nil, header)
    btn:SetSize(20, 20)
    local anchor=searchAnchor and safe(searchAnchor.GetParent,searchAnchor)==header and searchAnchor or minimize
    btn:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(15, 15)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    local ok, field = pcall(CreateFrame, "EditBox", nil, header, "SearchBoxNineSliceTemplate")
    if not ok or not field then btn:Hide(); return end
    field:SetHeight(20)
    field:SetPoint("LEFT", header, "LEFT", 7, 0)
    field:SetPoint("RIGHT", btn, "LEFT", -5, 0)
    field:SetMaxLetters(64)
    field:SetAutoFocus(false)
    field:Hide()
    searchButton, searchBox = btn, field
    local function closeSearch()
        if not Engine.CanPresent() or searchClosing or not searchVisible then return end
        searchClosing = true
        searchVisible = false
        field:ClearFocus()
        field:SetText("")
        field:Hide()
        header.Text:Show()
        searchQuery, searchCorpus = "", {}
        
        searchClosing = false
        Engine.Request(true)
    end
    resumeSearch=function()
        if searchVisible then
            if not option("trackerSearchButton") then closeSearch()
            else field:SetText(searchQuery) end
        end
        makeSearch()
    end
    -- Conservar el manejador de la plantilla: actualiza Buscar, la lupa y
    -- el boton de borrado antes de aplicar nuestro filtro.
    field:HookScript("OnTextChanged", function(self)
        if not Engine.CanPresent() or searchClosing then return end
        local raw=safe(self.GetText,self)
        if type(raw)~="string" then return end
        local value = lower(raw:match("^%s*(.-)%s*$"))
        if value ~= searchQuery then
            searchQuery = value
            
            Engine.Request(true)
        end
        -- El clic en borrar puede quitar el foco antes de vaciar el campo.
        -- En ese orden no llega un segundo OnEditFocusLost.
        if searchVisible and value == "" and not self:HasFocus() then closeSearch() end
    end)
    if field.clearButton then
        field.clearButton:HookScript("OnClick", closeSearch)
    end
    local closeOnClick = false
    field:HookScript("OnEditFocusLost", function()
        if not Engine.CanPresent() then return end
        if searchVisible and (searchQuery == "" or not option("trackerSearchKeepOnBlur")) then
            -- En este cliente el blur precede incluso a OnMouseDown.
            if btn:IsMouseOver() and IsMouseButtonDown("LeftButton") then closeOnClick = true end
            closeSearch()
        end
    end)
    field:SetScript("OnEscapePressed", closeSearch)
    field:SetScript("OnEnterPressed", function(self) if Engine.CanPresent() then self:ClearFocus() end end)
    btn:SetScript("OnMouseDown", function() if Engine.CanPresent() then closeOnClick = closeOnClick or searchVisible end end)
    btn:SetScript("OnClick", function()
        if not Engine.CanPresent() then return end
        -- El blur puede haber cerrado el campo entre MouseDown y Click.
        local shouldClose = closeOnClick or searchVisible
        closeOnClick = false
        if shouldClose then closeSearch() else
            searchVisible = true
            header.Text:Hide()
            field:Show()
            field:SetFocus()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Buscar misiones visibles en el seguimiento")
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        closeOnClick = false
        if GameTooltip then GameTooltip:Hide() end
    end)
end
-- Position the existing magnifier beside independent tracker controls.
-- Only our magnifier is moved; Blizzard's header and minimise button are untouched.
function Zones.PositionSearchBefore(anchor)
    searchAnchor = anchor
    if unsafe() then return end
    local tracker = ns.ActiveTracker()
    local minimize = tracker and tracker.Header and tracker.Header.MinimizeButton
    if searchButton and tracker==Engine.GetActive() and (anchor or minimize) then
        searchButton:ClearAllPoints()
        searchButton:SetPoint("RIGHT", anchor or minimize, "LEFT", -6, 0)
    end
end

local function syncControls()
    if unsafe() then return end
    if ns.TurnInFilter and ns.TurnInFilter.EnsureButton then ns.TurnInFilter.EnsureButton() end
    if Engine.GetActive() then
        if resumeSearch then resumeSearch() else makeSearch() end
    elseif searchButton then
        if searchBox then searchBox:Hide();searchBox:ClearFocus() end
        searchButton:Hide()
        if ns.ActiveTracker() and ns.ActiveTracker().Header then ns.ActiveTracker().Header.Text:Show() end
        searchVisible=false;searchQuery="";searchCorpus={}
    end
    if Engine.GetActive() and Engine.GetActiveProfession() and ns.TrackerAccordion then ns.TrackerAccordion.Initialize(true) end
end
local function recover()
    if unsafe() then return end
    Engine.Recover(option("trackerNativeEngine"))
    syncControls()
end
function Zones.Initialize()
    if initialized then return end
    initialized=true
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
        "QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","QUEST_DATA_LOAD_RESULT","PLAYER_LEVEL_UP","QUEST_WATCH_LIST_CHANGED","QUEST_WATCH_UPDATE","UNIT_QUEST_LOG_CHANGED"}) do
        events:RegisterEvent(event)
    end
    if type(IsLoggedIn)=="function" and safe(IsLoggedIn)==true then recover() end
end
function Zones.RefreshAfterWatchSwap()
    cacheDirty=true
    searchCorpus={}
    local frame=Engine.GetActive()
    if frame then frame.tqhResetScroll=true end
    -- Watch swap already triggers Blizzard's normal dirty event.
end
function Zones.RefreshSettings(key)
    if key=="trackerNativeEngine" then recover();return end
    if key~="trackerSearchButton" and key~="trackerScrollBeta" and key~="trackerZoneSections" and key~="trackerSortMode" then return end
    if key=="trackerSearchButton" then
        if not unsafe() then syncControls() end
    end
    if key=="trackerScrollBeta" and not unsafe() then recover() end
    Engine.Request(true)
end
function Zones.HandlesRecent() return Engine.GetActive()~=nil end
function Zones.GetDiagnosticState()
    local frame=ns.ActiveTracker()
    local active=Engine.GetActive()
    local profession=Engine.GetActiveProfession and Engine.GetActiveProfession()
    local geometry,auxiliary,collapsed={},{},{}
    local native,rows=0,0
    if not unsafe() then lastWatchCount=safe(Q and Q.GetNumQuestWatches) end
    local total=lastWatchCount
    if not unsafe() and frame then
        local contentTop=frame.ContentsFrame and safe(frame.ContentsFrame.GetTop,frame.ContentsFrame)
        local block=frame.firstBlock
        local seen={}
        while readable(block) and not seen[block] and rows<500 do
            seen[block]=true
            rows=rows+1
            if readable(block.id) and type(block.id)=="number" and block.used==true then
                native=native+1
                local top=safe(block.GetTop,block)
                geometry[#geometry+1]={id=block.id,y=type(top)=="number" and type(contentTop)=="number" and contentTop-top or nil,
                    width=safe(block.GetWidth,block),height=safe(block.GetHeight,block)}
            elseif block.used==true then auxiliary[#auxiliary+1]={id=block.id,frame=block} end
            block=block.nextBlock
        end
    end
    for zone,value in pairs(folded()) do if value==true then collapsed[#collapsed+1]=zone end end
    table.sort(collapsed)
    local parent=frame and not unsafe() and frame.parentContainer
    local dirty=parent and parent.dirty
    return {engine=Engine.GetReason(),nativeFallback=active and active.tqhPlanReason,
        professionEngine=Engine.GetProfessionReason and Engine.GetProfessionReason(),
        professionViewport=profession and profession.tqhViewport,
        professionContentHeight=profession and profession.tqhFull,
        native=native,watches=total,rows=rows,index=active and active.tqhScroll and safe(active.tqhScroll.GetVerticalScroll,active.tqhScroll),
        last=nil,key=nil,query=searchQuery,collapsed=collapsed,geometry=geometry,auxiliary=auxiliary,
        viewport=active and active.tqhViewport,contentHeight=active and active.tqhFull,
        questDirty=frame and not unsafe() and safe(frame.IsDirty,frame),
        containerDirty=readable(dirty) and type(dirty)=="boolean" and dirty or nil,
        capacity=not unsafe() and ns.NativeCapacity and ns.NativeCapacity.GetState() or nil}
end
function Zones.Debug()
    local s=Zones.GetDiagnosticState()
    print("|cff73c9ffQuestHelper:|r motor="..tostring(s.engine).." filas="..tostring(s.rows).." nativas="..tostring(s.native)
        .." viewport="..tostring(s.viewport).." contenido="..tostring(s.contentHeight).." plan="..tostring(s.nativeFallback))
end
function Zones.Diagnose() Zones.Debug() end
events:SetScript("OnEvent",function(_,event,unit)
    if event=="UNIT_QUEST_LOG_CHANGED" and (not readable(unit) or unit~="player") then return end
    if event=="QUEST_LOG_UPDATE" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED"
        or event=="QUEST_TURNED_IN" or event=="QUEST_DATA_LOAD_RESULT" or event=="PLAYER_LEVEL_UP"
        or event=="QUEST_WATCH_LIST_CHANGED" or event=="QUEST_WATCH_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED" then
        -- Invalidate metadata only; the native quest module owns scheduling.
        cacheDirty=true
        if not unsafe() then searchCorpus={} end
        return
    end
    if event=="PLAYER_REGEN_DISABLED" then
        -- Keep the current query/fold state intact. No protected UI mutations.
        if searchBox and Engine.CanPresent() and safe(searchBox.IsProtected,searchBox)==false
            and safe(searchBox.HasFocus,searchBox)==true then searchBox:ClearFocus() end
    else
        cacheDirty=true
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then searchCorpus={} end
        recover()
        if event=="PLAYER_REGEN_ENABLED" and ns.RecentQuests and ns.RecentQuests.RepaintRendered then
            ns.RecentQuests.RepaintRendered()
        end
    end
end)

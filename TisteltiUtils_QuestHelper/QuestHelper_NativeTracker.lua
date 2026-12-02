-- WoW Forever 1.60.1 native-derived module. All quest/POI/item frame
-- construction and placement belongs to Blizzard's own layout pipeline.
-- No global mixin replacement and no post-layout movement of quest rows.
local _,ns=...
local Engine={}
ns.NativeTracker=Engine
local active,original,container,created,pending
local activeProfession,originalProfession,createdProfession
local originalEvents,professionEvents={},{}
local reason,professionReason="not-initialized","not-initialized"
local dirtyHooks=setmetatable({}, {__mode="k"})
local function readable(v)
    return (not issecretvalue or not issecretvalue(v)) and v~=nil
        and (type(v)~="table" or not canaccesstable or canaccesstable(v))
end
local function read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and readable(v) then return v end
end
local function num(v)
    return readable(v) and type(v)=="number" and v==v and math.abs(v)<100000
end
local function combat()
    return type(InCombatLockdown)=="function" and read(InCombatLockdown)~=false
end
local function restricted()
    if combat() then return true end
    local fn=C_Secrets and C_Secrets.ShouldAurasBeSecret
    return type(fn)=="function" and read(fn)~=false
end
local function gamepad()
    local fn=InputUtil and InputUtil.IsGamepadUIEnabled
    return type(fn)=="function" and read(fn)~=false
end
local function count(key)
    if ns.Perf then ns.Perf.Count(key) end
end
function Engine.GetActive() return active end
function Engine.GetReason() return reason end
function ns.ActiveTracker() return active or _G.QuestObjectiveTracker end
function Engine.GetActiveProfession() return activeProfession end
function Engine.GetProfessionReason() return professionReason end
function ns.ActiveProfessionTracker() return activeProfession or _G.ProfessionsRecipeTracker end
-- Leave a coherent generation visible if the client locks a dependency.
-- Item existence alone never rejects presentation.
local function canPresent(frame)
    if not frame then return false end
    if not restricted() then return true end
    for _,f in ipairs({frame,frame.tqhScroll,frame.ContentsFrame,frame.parentContainer}) do
        if not readable(f) or read(f.IsProtected,f)~=false then return false end
    end
    local seen={}
    local function clear(f)
        if not readable(f) then return false end
        if seen[f] then return true end
        seen[f]=true
        if read(f.IsProtected,f)~=false then return false end
        if type(f.GetChildren)~="function" then return false end
        local ok,children=pcall(function() return {f:GetChildren()} end)
        if not ok or not readable(children) then return false end
        for _,child in ipairs(children) do if not clear(child) then return false end end
        return true
    end
    if not clear(frame) then return false end
    local groups=frame.usedBlocks
    if not readable(groups) then return false end
    for _,group in pairs(groups) do
        if not readable(group) then return false end
        for _,block in pairs(group) do
            if not readable(block) or read(block.IsProtected,block)~=false then return false end
        end
    end
    local right=frame.usedRightEdgeFrames
    if issecretvalue and issecretvalue(right) then return false end
    if right~=nil then
        if not readable(right) then return false end
        for _,button in pairs(right) do
            if not readable(button) or read(button.IsProtected,button)~=false then return false end
        end
    end
    return true
end
function Engine.CanPresent() return canPresent(active) end
function Engine.CanPresentModule(frame)
    return frame~=nil and (frame==active or frame==activeProfession) and canPresent(frame)
end
local function ownScroll(frame)
    local scroll=CreateFrame("ScrollFrame",nil,frame)
    scroll:SetPoint("TOPLEFT",frame.Header,"BOTTOMLEFT",0,0)
    scroll:SetPoint("TOPRIGHT",frame.Header,"BOTTOMRIGHT",0,0)
    scroll:SetHeight(1)
    local content=frame.ContentsFrame
    content:ClearAllPoints()
    content:SetParent(scroll)
    scroll:SetScrollChild(content)
    content:SetPoint("TOPLEFT",scroll,"TOPLEFT",0,0)
    content:SetSize(math.max(1,frame:GetWidth()-9),1)
    -- Wheel input and click input are independent. Rows and the scroll
    -- surface must not cover an item's native hardware click region.
    for _,surface in ipairs({scroll,content,frame.Header}) do
        if surface.SetMouseClickEnabled and surface~=frame.Header then
            surface:SetMouseClickEnabled(false)
        end
        surface:EnableMouseWheel(true)
        surface:HookScript("OnMouseWheel",function(_,delta) Engine.Scroll(delta,frame) end)
    end
    scroll:Hide()
    frame.tqhScroll=scroll
    return scroll
end
local function reserve(frame,available)
    -- Native container has already allocated preceding modules' heights,
    -- but its reported remaining height excludes neither gaps nor bottom padding.
    local parent=frame.parentContainer
    local result=num(available) and math.max(0,available) or 0
    if not parent then return result end
    local bottom=parent.bottomModulePadding
    local spacing=parent.moduleSpacing
    result=result-(num(bottom) and math.max(0,bottom) or 0)
    spacing=num(spacing) and math.max(0,spacing) or 0
    local modules=parent.modules
    if not readable(modules) or type(modules)~="table" then return math.max(0,result) end
    local after=false
    local profession=ns.ActiveProfessionTracker()
    for _,other in ipairs(modules) do
        if other==frame then after=true
        elseif readable(other) then
            local h=read(other.GetContentsHeight,other)
            local has=read(other.HasContents,other)==true or (num(h) and h>0)
            if other==profession and not restricted() then
                local fn=C_TradeSkillUI and C_TradeSkillUI.GetRecipesTracked
                if type(fn)=="function" then
                    local a,b=read(fn,false),read(fn,true)
                    if type(a)=="table" and type(b)=="table" then
                        frame.tqhRecipePresence=(#a+#b)>0
                    end
                end
            end
            if other==profession and frame.tqhRecipePresence then has=true end
            if has then
                result=result-spacing
                if after and readable(other.hasDisplayPriority) and other.hasDisplayPriority==false then
                    local header=other.headerHeight
                    local collapsed=read(other.IsCollapsed,other)==true
                    local required=collapsed and header or h
                    -- A collapsed current module only needs its header. Do
                    -- not starve it using the peer's old full viewport height.
                    if read(frame.IsCollapsed,frame)==true then required=header end
                    if not num(required) or required<=0 then required=header end
                    -- If both scroll modules temporarily remain expanded
                    -- (e.g. deferred accordion), reserve a bounded peer share.
                    if other==profession and other==activeProfession and not collapsed
                        and read(frame.IsCollapsed,frame)==false and num(header) then
                        required=math.max(header,math.min(required,math.max(0,result-header)/2))
                    end
                    if num(required) then result=result-math.max(0,required) end
                end
            end
        end
    end
    return math.max(0,result)
end
local function setSizeIfChanged(frame,method,get,value)
    if read(frame[get],frame)~=value then
        frame[method](frame,value)
        count("native.owned.geometry")
    end
end
local function sizeContent(frame)
    local scroll,content=frame.tqhScroll,frame.ContentsFrame
    local width=read(scroll.GetWidth,scroll)
    if not num(width) or width<=1 then width=read(frame.GetWidth,frame) end
    if not num(width) or width<=1 then return false end
    setSizeIfChanged(content,"SetWidth","GetWidth",math.max(1,width-9))
    return true
end
local function applyViewport(frame)
    local scroll,content=frame.tqhScroll,frame.ContentsFrame
    local header=frame.headerHeight
    local total=frame.contentsHeight
    local budget=frame.tqhBudget or 0
    if not num(header) or not num(total) then return end
    if budget<header then
        frame.tqhFull,frame.tqhViewport=0,0
        frame.contentsHeight=0
        scroll:Hide()
        return
    end
    local physicalHeader=read(frame.Header.GetHeight,frame.Header)
    if not num(physicalHeader) then physicalHeader=header end
    physicalHeader=math.max(header,physicalHeader)
    local full=math.max(0,total-header)
    local viewport=0
    if frame:IsDisplayable() and not frame:IsCollapsed()
        and not frame.parentContainer:IsCollapsed() then
        viewport=math.min(full,math.max(0,budget-physicalHeader))
    end
    frame.tqhFull=full
    frame.tqhViewport=viewport
    -- The native engine's final linked block chain is already complete here,
    -- including cached animation blocks. Only our scroll viewport is sized.
    frame.contentsHeight=math.min(budget,header+(viewport>0 and physicalHeader-header+viewport or 0))
    if frame:IsDisplayable() and budget>=header and frame.contentsHeight<header then
        frame.contentsHeight=header
    end
    setSizeIfChanged(content,"SetHeight","GetHeight",math.max(1,full))
    setSizeIfChanged(scroll,"SetHeight","GetHeight",math.max(1,viewport))
    if frame.tqhLastFull~=full or frame.tqhLastView~=viewport or frame.tqhLastWidth~=content:GetWidth() then
        scroll:UpdateScrollChildRect()
        frame.tqhLastFull,frame.tqhLastView,frame.tqhLastWidth=full,viewport,content:GetWidth()
    end
    local offset=read(scroll.GetVerticalScroll,scroll) or 0
    local limit=math.max(0,full-viewport)
    if not num(offset) then offset=0 end
    if frame.tqhResetScroll then offset=0;frame.tqhResetScroll=nil end
    local wanted=math.max(0,math.min(limit,offset))
    if read(scroll.GetVerticalScroll,scroll)~=wanted and read(scroll.IsProtected,scroll)==false then
        scroll:SetVerticalScroll(wanted)
    end
    local shown=viewport>0
    if read(scroll.IsShown,scroll)~=shown then scroll:SetShown(shown) end
    if ns.Perf then ns.Perf.Trace(frame.tqhIsQuest and "native.viewport" or "native.profession.viewport",full,viewport,budget) end
end
local function createHeading(frame,zone,collapsed)
    local key="tqh-zone:"..zone
    local row=frame:GetBlock(key,"TisteltiQuestHelperZoneBlockTemplate")
    if not readable(row) then return false end
    -- Forever's manager shares pools by template (not by parent). The
    -- addon-specific XML template prevents synthetic rows from ever being
    -- recycled into a Blizzard quest/profession/other module.
    row.tqhZone=zone
    row.smartNavigationIgnored=true
    row.offsetX=frame.blockOffsetX
    if row.HeaderText and frame.Header and frame.Header.Text then
        local font=read(frame.Header.Text.GetFontObject,frame.Header.Text)
        if font then row.HeaderText:SetFontObject(font) end
    end
    row:SetHeader(zone)
    row.height=math.max(18,row.height or 0)
    if not row.tqhArrow then
        local arrow=row:CreateTexture(nil,"ARTWORK")
        arrow:SetSize(12,12)
        arrow:SetPoint("RIGHT",row.HeaderText,"LEFT",-4,0)
        row.tqhArrow=arrow
        row.OnHeaderClick=function(self,button)
            if button=="LeftButton" and ns.TrackerZones then ns.TrackerZones.ToggleZone(self.tqhZone) end
        end
        row.OnHeaderEnter=function()end
        row.OnHeaderLeave=function()end
    end
    local arrowPath="Interface\\AddOns\\TisteltiUtils_QuestHelper\\media\\Arrow"..(collapsed and "Right" or "Down")..".tga"
    if row.tqhArrowPath~=arrowPath then row.tqhArrow:SetTexture(arrowPath);row.tqhArrowPath=arrowPath end
    if row.tqhArrow and read(row.tqhArrow.IsShown,row.tqhArrow)==false then row.tqhArrow:Show() end
    if row.HeaderButton and read(row.HeaderButton.IsShown,row.HeaderButton)~=true then row.HeaderButton:Show() end
    return frame:LayoutBlock(row)==true
end
local function emptySearch(frame)
    local row=frame:GetBlock("tqh-search-empty","TisteltiQuestHelperZoneBlockTemplate")
    if not readable(row) then return end
    row.tqhZone=nil
    row:SetHeader("Ninguna misión coincide con la búsqueda.")
    if row.tqhArrow then row.tqhArrow:Hide() end
    if row.HeaderButton then row.HeaderButton:Hide() end
    row.height=math.max(18,row.height or 0)
    frame:LayoutBlock(row)
end
local function installMethods(frame,native,isQuest)
    frame.tqhIsQuest=isQuest
    frame.Update=function(self,available,dirtyUpdate)
        if restricted() and not canPresent(self) then
            pending=true
            count("native.layout.deferred.protection")
            return self:GetContentsHeight(),self:IsTruncated()
        end
        local budget=reserve(self,available)
        local width=read(self.GetWidth,self)
        if self.tqhBudget~=budget or self.tqhWidth~=width then dirtyUpdate=false end
        self.tqhBudget,self.tqhWidth=budget,width
        return native.Update(self,available,dirtyUpdate)
    end
    frame.CanFitBlock=function(self,block)
        local budget=self.tqhBudget or 0
        local header=self.headerHeight
        return num(header) and budget>=header
    end
    frame.LayoutContents=function(self)
        sizeContent(self)
        return native.LayoutContents(self)
    end
    frame.EndLayout=function(self)
        -- EndLayout is part of the one native pass, not an external post-hook.
        applyViewport(self)
        native.EndLayout(self)
        if isQuest and ns.RecentQuests and ns.RecentQuests.RepaintRendered then
            ns.RecentQuests.RepaintRendered()
        end
        count(isQuest and "native.layout.complete" or "native.profession.layout.complete")
    end
    if isQuest then
    frame.EnumQuestWatchData=function(self,callback)
        local infos=native.BuildQuestWatchInfos(self)
        local plan,why=ns.TrackerZones.BuildPlan(infos)
        if not plan then
            self.tqhPlanReason=why
            count("native.plan.declined")
            -- Current native data only; never replay saved positions or rows.
            for _,info in ipairs(infos) do if not callback(self,info.quest) then return end end
            return
        end
        self.tqhPlanReason=nil
        if plan.matched==0 and ns.TrackerZones.HasSearch() then emptySearch(self);return end
        ns.NativeLayoutPlan.Emit(plan,function(zone,collapsed)
            return createHeading(self,zone,collapsed)
        end,function(quest)
            return callback(self,quest)
        end)
    end
    end
    -- Do not install input scripts, anchors or click flags on shared native
    -- pooled rows. Wheel handling is confined to our scroll/header/content.
    -- Release owned decoration before the shared native pool can reassign it.
    frame.FreeBlock=function(self,block)
        if ns.RecentQuests and ns.RecentQuests.ReleaseBlock then
            ns.RecentQuests.ReleaseBlock(block)
        end
        return native.FreeBlock(self,block)
    end
    frame.SetCollapsed=function(self,value)
        if restricted() and not canPresent(self) then
            if type(value)=="boolean" and readable(value) then self.tqhPendingCollapsed=value end
            pending=true;return
        end
        self.tqhPendingCollapsed=nil
        native.SetCollapsed(self,value)
        if value and read(self.tqhScroll.IsProtected,self.tqhScroll)==false then self.tqhScroll:Hide() end
    end
end
local function compatible(o,c,m,native,isQuest)
    if not o or not c or not m or not native or type(Mixin)~="function" then return false end
    if read(o.IsProtected,o)~=false or read(c.IsProtected,c)~=false then return false end
    for _,k in ipairs({"Update","LayoutContents","EndLayout","LayoutBlock","SetCollapsed","OnBlockHeaderClick","FreeBlock"}) do
        if type(native[k])~="function" then return false end
    end
    if isQuest and type(native.BuildQuestWatchInfos)~="function" then return false end
    for _,k in ipairs({"SetModuleContainer","GetContainerForModule"}) do if type(m[k])~="function" then return false end end
    for _,k in ipairs({"HasModule","RemoveModule","AddModule"}) do if type(c[k])~="function" then return false end end
    return c:HasModule(o)==true
end
local function create(o,c,native,isQuest)
    local frame=CreateFrame("Frame",nil,c,"ObjectiveTrackerModuleTemplate")
    -- Clone only native mixin definitions, never mutable live frame state.
    Mixin(frame,native)
    frame.usedBlocks={}
    frame.uiOrder=o.uiOrder
    for _,k in ipairs({"leftMargin","headerHeight","blockOffsetX","fromHeaderOffsetY","fromBlockOffsetY","lineSpacing","bottomSpacing","rightEdgeFrameSpacing","hasDisplayPriority","mustFit"}) do
        if readable(o[k]) then frame[k]=o[k] end
    end
    frame:SetWidth(o:GetWidth())
    frame:SetHeader(o.headerText or native.headerText or (isQuest and TRACKER_HEADER_QUESTS or PROFESSIONS_TRACKER_HEADER_PROFESSION))
    -- Preserve the native click method; use the client's secure delegate when
    -- available (do not claim a normal pcall grants protected privileges).
    if type(CreateSecureDelegate)=="function" then
        local delegate=read(CreateSecureDelegate,native.OnBlockHeaderClick)
        if type(delegate)=="function" then frame.OnBlockHeaderClick=delegate end
    end
    frame:Hide()
    ownScroll(frame)
    installMethods(frame,native,isQuest)
    return frame
end
local function restoreEvents(frame,events)
    for _,event in ipairs(events) do frame:RegisterEvent(event) end
end
local function registeredEvents(frame)
    local saved={}
    for _,event in ipairs(frame.events or {}) do
        if frame:IsEventRegistered(event) then saved[#saved+1]=event end
    end
    return saved
end
local function suspendEvents(frame)
    local saved=registeredEvents(frame)
    for _,event in ipairs(saved) do frame:UnregisterEvent(event) end
    return saved
end
-- Same transactional attachment for both modules; the native global frames
-- and all native item/recipe callbacks remain intact.
local function attachModule(o,frame,c)
    local m=ObjectiveTrackerManager
    local saved=registeredEvents(o)
    local ok,err=pcall(function()
        m:SetModuleContainer(frame,c)
        assert(c:HasModule(frame),"manager declined module")
        if frame.init then restoreEvents(frame,frame.events or {}) end
        frame:SetCollapsed(o:IsCollapsed()==true)
        c:RemoveModule(o)
        assert(not c:HasModule(o),"manager did not remove original")
        suspendEvents(o)
        o:Hide()
    end)
    if not ok then
        pcall(c.RemoveModule,c,frame)
        pcall(function() suspendEvents(frame);frame:Hide() end)
        pcall(m.SetModuleContainer,m,o,c)
        pcall(restoreEvents,o,saved)
        if c:HasModule(o) then o:MarkDirty() end
        return nil,tostring(err)
    end
    return saved
end
local function detachModule(o,frame,c,saved)
    local collapsed=frame:IsCollapsed()
    local ok=pcall(function()
        c:RemoveModule(frame)
        suspendEvents(frame)
        frame:Hide()
        ObjectiveTrackerManager:SetModuleContainer(o,c)
        assert(c:HasModule(o),"native restoration rejected")
        restoreEvents(o,saved)
    end)
    if not ok then
        pcall(c.RemoveModule,c,o)
        pcall(suspendEvents,o)
        pcall(function() o:Hide() end)
        pcall(ObjectiveTrackerManager.SetModuleContainer,ObjectiveTrackerManager,frame,c)
        pcall(restoreEvents,frame,frame.events or {})
        return false
    end
    return true,collapsed==true
end
local function forwardNativeEvents(o)
    if dirtyHooks[o] or type(hooksecurefunc)~="function" then return end
    local function replacement()
        if o==original then return active end
        if o==originalProfession then return activeProfession end
    end
    hooksecurefunc(o,"MarkDirty",function()
        local f=replacement()
        if f and f.parentContainer==container then f.isDirty=true end
    end)
    hooksecurefunc(o,"SetCollapsed",function(_,value)
        local f=replacement()
        if f and not restricted() and readable(value) and type(value)=="boolean"
            and f:IsCollapsed()~=value then f:SetCollapsed(value) end
    end)
    dirtyHooks[o]=true
end
local function attachProfession()
    if activeProfession then return true end
    if not active or restricted() then return false end
    local o=_G.ProfessionsRecipeTracker
    if not o then professionReason="native-profession-not-present";return false end
    local m=ObjectiveTrackerManager
    local c=read(m.GetContainerForModule,m,o)
    local native=ProfessionsRecipeTrackerMixin
    if c~=container or not compatible(o,c,m,native,false) then
        professionReason="native-profession-contract-unavailable";return false
    end
    local ok,frame=pcall(function()
        if not createdProfession then createdProfession=create(o,c,native,false) end
        return createdProfession
    end)
    if not ok or not frame then professionReason="profession-module-creation-failed";return false end
    local saved,err=attachModule(o,frame,c)
    if not saved then professionReason="profession-attach-failed:"..tostring(err);return false end
    originalProfession,activeProfession,professionEvents=o,frame,saved
    professionReason="native-derived"
    forwardNativeEvents(o)
    frame:MarkDirty()
    return true
end
function Engine.Attach()
    if restricted() or gamepad() then reason="restricted-or-gamepad";pending=true;return false end
    if active then attachProfession();return true end
    if GetBuildInfo then
        local version,_,_,interface=GetBuildInfo()
        if version~="1.60.1" or interface~=16001 then reason="not-forever-1.60.1";return false end
    end
    local o=_G.QuestObjectiveTracker
    local m=ObjectiveTrackerManager
    local c=o and m and read(m.GetContainerForModule,m,o)
    if not compatible(o,c,m,QuestObjectiveTrackerMixin,true) then reason="native-contract-unavailable";return false end
    if C_AddOns and type(C_AddOns.IsAddOnLoaded)=="function" then
        for _,name in ipairs({"QuestSectionsForever","QuestSections","QuestSectionsPlus","QuestTrackerEnhanced","shupaz_ForeverQuestLog","ForeverQuestPins","MagicQuestTracker","KalielsTracker"}) do
            if read(C_AddOns.IsAddOnLoaded,name)==true then reason="conflicting-tracker:"..name;return false end
        end
    end
    local ok,frame=pcall(function()
        if not created then created=create(o,c,QuestObjectiveTrackerMixin,true) end
        return created
    end)
    if not ok or not frame then reason="module-creation-failed";return false end
    local saved,err=attachModule(o,frame,c)
    if not saved then reason="module-attach-failed:"..tostring(err);return false end
    original,container,active,originalEvents=o,c,frame,saved
    reason="native-derived"
    forwardNativeEvents(o)
    attachProfession()
    frame:MarkDirty()
    return true
end
function Engine.Detach()
    if not active then return true end
    if restricted() then pending=true;return false end
    local hadProfession=activeProfession~=nil
    if hadProfession then
        local ok,collapsed=detachModule(originalProfession,activeProfession,container,professionEvents)
        if not ok then professionReason="profession-detach-failed";return false end
        activeProfession=nil
        originalProfession:SetCollapsed(collapsed)
        originalProfession:MarkDirty()
        professionReason="native-restored"
    end
    local ok,collapsed=detachModule(original,active,container,originalEvents)
    if not ok then
        if hadProfession then attachProfession() end
        reason="module-detach-failed";return false
    end
    active=nil;pending=nil
    original:SetCollapsed(collapsed)
    original:MarkDirty()
    reason="native-restored"
    return true
end
function Engine.Request(resetScroll)
    if not active then return end
    if resetScroll then active.tqhResetScroll=true end
    if not canPresent(active) then pending=true;return end
    active:MarkDirty()
end
function Engine.Scroll(delta,frame)
    frame=frame or active
    if not frame or (frame~=active and frame~=activeProfession) or not num(delta) or delta==0 then return end
    local scroll=frame.tqhScroll
    if read(scroll.IsProtected,scroll)~=false then return end
    if not canPresent(frame) then return end
    local offset=read(scroll.GetVerticalScroll,scroll)
    local full,viewport=frame.tqhFull,frame.tqhViewport
    if not num(offset) or not num(full) or not num(viewport) or viewport<=0 then return end
    local target=math.max(0,math.min(math.max(0,full-viewport),offset-delta*36))
    if target~=offset then scroll:SetVerticalScroll(target);count(frame.tqhIsQuest and "native.scroll" or "native.profession.scroll") end
end
function Engine.Recover(wanted)
    if restricted() then return false end
    if not wanted or gamepad() then return Engine.Detach() end
    local ok=Engine.Attach()
    if ok and pending then
        pending=nil
        for _,frame in pairs({quests=active,professions=activeProfession}) do
            local collapse=frame.tqhPendingCollapsed
            if type(collapse)=="boolean" then frame:SetCollapsed(collapse) end
            frame:MarkDirty()
        end
    end
    return ok
end

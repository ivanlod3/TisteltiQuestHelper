-- WoW Forever independent presentation. All writes below target addon-owned
-- instances, content, pools and container. Blizzard instances are never attached.
local _,ns=...
local Engine={}
Engine.IsIndependent=true
ns.NativeTracker=Engine
local active,container,pending
local activeProfession
local reason,professionReason="not-initialized","not-initialized"
local installed=setmetatable({}, {__mode="k"})
-- Native POI: left bleed 22 (50-unit glow); allow additional pixel rounding.
-- Native item count/hotkey can extend right by 16, glow by 8.
local LEFT_BLEED,RIGHT_BLEED=26,24
local REVIEWED_BUILDS={["71139"]=true,["71309"]=true}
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
function ns.ActiveTracker() return active or TQHOwned_QuestObjectiveTracker or _G.QuestObjectiveTracker end
function Engine.GetActiveProfession() return activeProfession end
function Engine.GetProfessionReason() return professionReason end
function Engine.GetViewInfo(frame)
    local s=frame and installed[frame]
    if not s then return nil end
    return {enabled=s.enabled,stock=s.stock,viewAttached=s.viewAttached,
        leftBleed=LEFT_BLEED,rightBleed=RIGHT_BLEED}
end
function ns.ActiveProfessionTracker() return activeProfession or TQHOwned_ProfessionsRecipeTracker or _G.ProfessionsRecipeTracker end
-- Leave a coherent generation visible if the client locks a dependency.
-- Item existence alone never rejects presentation.
local function canPresent(frame)
    if not frame then return false end
    if not restricted() then return true end
    for _,f in ipairs({frame,frame.ContentsFrame,frame.parentContainer}) do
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
    if frame.tqhScroll and read(frame.tqhScroll.IsProtected,frame.tqhScroll)~=false then return false end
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
local function ownScroll(frame,state)
    local scroll=state.scroll
    if not scroll then
        scroll=CreateFrame("ScrollFrame",nil,frame)
        scroll:SetPoint("TOPLEFT",frame.Header,"BOTTOMLEFT",-LEFT_BLEED,0)
        scroll:SetHeight(1)
        local surface=CreateFrame("Frame",nil,scroll)
        surface:SetPoint("TOPLEFT",scroll,"TOPLEFT",0,0)
        surface:SetSize(1,1)
        scroll:SetScrollChild(surface)
        state.scroll,state.surface=scroll,surface
        for _,owned in ipairs({scroll,surface}) do
            if owned.SetMouseClickEnabled then owned:SetMouseClickEnabled(false) end
            owned:EnableMouseWheel(true)
            owned:HookScript("OnMouseWheel",function(_,delta) Engine.Scroll(delta,frame) end)
        end
    end
    if state.viewAttached then return true end
    local content=frame.ContentsFrame
    local width,height=read(content.GetWidth,content),read(content.GetHeight,content)
    local parent=read(content.GetParent,content)
    local pointCount=read(content.GetNumPoints,content)
    if not num(width) or width<=0 or not num(height) or height<0
        or not parent or not num(pointCount) or pointCount<1 or pointCount>10 then
        error("native content geometry unavailable")
    end
    local points={}
    for i=1,pointCount do
        local p,relative,rp,x,y=content:GetPoint(i)
        if not readable(p) or not readable(relative) or not readable(rp) or not num(x) or not num(y) then
            error("native content anchor unavailable")
        end
        points[i]={p,relative,rp,x,y}
    end
    state.saved={parent=parent,points=points,width=width,height=height}
    -- Mark the rollback record before the first structural write.
    state.viewAttached=true
    content:ClearAllPoints()
    content:SetParent(state.surface)
    content:SetPoint("TOPLEFT",state.surface,"TOPLEFT",LEFT_BLEED,0)
    content:SetSize(math.max(1,state.saved.width),math.max(1,state.saved.height))
    frame.tqhScroll=scroll
    scroll:Hide()
    return true
end
local function restoreScroll(frame,state)
    if not state.viewAttached then return end
    local content,saved=frame.ContentsFrame,state.saved
    state.scroll:SetVerticalScroll(0)
    content:ClearAllPoints()
    content:SetParent(saved.parent)
    content:SetSize(saved.width,saved.height)
    for _,point in ipairs(saved.points) do content:SetPoint(unpack(point)) end
    state.scroll:Hide()
    frame.tqhScroll=nil
    state.viewAttached=false
    frame.tqhFull,frame.tqhViewport,frame.tqhLastFull,frame.tqhLastView,frame.tqhLastWidth=nil,nil,nil,nil,nil
end
local function scrollWanted()
    return ns.Config and ns.Config.Get and ns.Config.Get("trackerScrollBeta")==true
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
    local state=installed[frame]
    if not state or not state.viewAttached then return false end
    local scroll,content=state.scroll,frame.ContentsFrame
    local width=read(frame.GetWidth,frame)
    if not num(width) or width<=1 then return false end
    -- Exact native content width, not viewport width. The extra margins
    -- belong to the clipping surface and cannot alter native wrapping.
    setSizeIfChanged(content,"SetWidth","GetWidth",width)
    setSizeIfChanged(scroll,"SetWidth","GetWidth",width+LEFT_BLEED+RIGHT_BLEED)
    setSizeIfChanged(state.surface,"SetWidth","GetWidth",width+LEFT_BLEED+RIGHT_BLEED)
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
    setSizeIfChanged(installed[frame].surface,"SetHeight","GetHeight",math.max(1,full))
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
-- Use the actual native module header's current color (including skins),
-- not OBJECTIVE_TRACKER_COLOR.Header, which deliberately dims block titles.
local function zoneColor(frame)
    local text=frame.Header and frame.Header.Text
    if text and type(text.GetTextColor)=="function" then
        local ok,r,g,b=pcall(text.GetTextColor,text)
        if ok and num(r) and num(g) and num(b)
            and r>=0 and r<=1 and g>=0 and g<=1 and b>=0 and b<=1 then
            return r,g,b
        end
    end
    if NORMAL_FONT_COLOR and type(NORMAL_FONT_COLOR.GetRGB)=="function" then
        local ok,r,g,b=pcall(NORMAL_FONT_COLOR.GetRGB,NORMAL_FONT_COLOR)
        if ok and num(r) and num(g) and num(b) then return r,g,b end
    end
    return 1,0.82,0
end
-- Layout references from Forever 1.60.1.71139, not screenshot pixels:
-- ObjectiveTrackerQuestPOIBlock:AddPOIButton anchors TOPRIGHT to the
-- title TOPLEFT at -7,+5; POIButtonTemplate supplies 20x20.
-- MenuVariants.CreateSubmenuArrow supplies the native 16x16 arrow.
-- ListHeaderVisualTemplate uses a 4-unit gap between title and control.
local NATIVE_POI_WIDTH,NATIVE_POI_GAP=20,7
local NATIVE_DISCLOSURE_SIZE,NATIVE_CONTROL_GAP=16,4
local function createHeading(frame,zone,collapsed)
    local inset=frame.blockOffsetX
    if not num(inset) then return false end
    local key="tqh-zone:"..zone
    local row=frame:GetBlock(key,"TisteltiQuestHelperZoneBlockTemplate")
    if not readable(row) then return false end
    -- The complete synthetic row starts at the native POI's left edge.
    -- The native AnchorBlock uses block.offsetX before measuring the row.
    -- GetBlock initially anchors it; apply our own block's offset and ask
    -- the native layout to anchor it again only when that offset changes,
    -- within the same pass, before SetHeader or LayoutBlock.
    local left=inset-NATIVE_POI_GAP-NATIVE_POI_WIDTH
    if row.offsetX~=left then
        row.offsetX=left
        frame:AnchorBlock(row)
    end
    row.tqhZone=zone
    row.smartNavigationIgnored=true
    if not row.tqhArrow then
        local arrow=row:CreateTexture(nil,"ARTWORK")
        arrow:SetSize(NATIVE_DISCLOSURE_SIZE,NATIVE_DISCLOSURE_SIZE)
        arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        arrow:SetPoint("TOPLEFT",row,"TOPLEFT",0,0)
        row.tqhArrow=arrow
        -- Title follows the control; the whole zone header is one row.
        row.HeaderText:ClearAllPoints()
        row.HeaderText:SetPoint("TOPLEFT",arrow,"TOPRIGHT",NATIVE_CONTROL_GAP,0)
        row.HeaderText:SetPoint("RIGHT",row,"RIGHT",0,0)
        -- The native header-click dispatcher belongs to the synthetic row.
        -- Its hit region must include its arrow as well as its title.
        if row.HeaderButton then
            row.HeaderButton:ClearAllPoints()
            row.HeaderButton:SetPoint("TOPLEFT",row,"TOPLEFT",0,0)
            row.HeaderButton:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0)
        end
        row.OnHeaderClick=function(self,button)
            if button=="LeftButton" and ns.TrackerZones then ns.TrackerZones.ToggleZone(self.tqhZone) end
        end
        row.OnHeaderEnter=function()end
        row.OnHeaderLeave=function()end
    end
    if row.HeaderText and frame.Header and frame.Header.Text then
        local font=read(frame.Header.Text.GetFontObject,frame.Header.Text)
        if font then row.HeaderText:SetFontObject(font) end
    end
    -- Give only a zone preceded by a quest extra breathing room. The
    -- native inter-block gap remains authoritative; use half that gap as
    -- padding inside the synthetic row, included in its measured height.
    -- First headings and consecutive folded headings need no extra gap.
    local previous=frame.lastBlock
    local previousID=readable(previous) and previous.id
    local gap=frame.fromBlockOffsetY
    local padding=readable(previousID) and type(previousID)=="number"
        and num(gap) and math.max(0,-gap/2) or 0
    if row.tqhTopPadding~=padding then
        row.tqhArrow:SetPoint("TOPLEFT",row,"TOPLEFT",0,-padding)
        if row.HeaderButton then
            row.HeaderButton:SetPoint("TOPLEFT",row.tqhArrow,"TOPLEFT",0,0)
        end
        row.tqhTopPadding=padding
    end
    -- Native SetHeader measures against the actual title anchors and width.
    row:SetHeader(zone)
    local r,g,b=zoneColor(frame)
    row.HeaderText:SetTextColor(r,g,b,1)
    row.height=padding+math.max(NATIVE_DISCLOSURE_SIZE,row.height or 0)
    local angle=collapsed and 0 or 90
    if row.tqhArrowAngle~=angle then
        -- One native texture, same anchors in both states. The native
        -- quarter-turn utility preserves its dimensions and rotates UVs.
        if type(SetClampedTextureRotation)=="function" then
            SetClampedTextureRotation(row.tqhArrow,angle)
        else
            row.tqhArrow:SetRotation(-math.rad(angle))
        end
        row.tqhArrowAngle=angle
    end
    row.tqhArrow:SetVertexColor(r,g,b,1)
    if read(row.tqhArrow.IsShown,row.tqhArrow)==false then row.tqhArrow:Show() end
    if row.HeaderButton and read(row.HeaderButton.IsShown,row.HeaderButton)~=true then row.HeaderButton:Show() end
    return frame:LayoutBlock(row)==true
end
local function emptySearch(frame)
    -- Separate pool so a search message cannot inherit zone geometry.
    local row=frame:GetBlock("tqh-search-empty","TisteltiQuestHelperEmptyBlockTemplate")
    if not readable(row) then return end
    row:SetHeader("Ninguna misión coincide con la búsqueda.")
    if row.HeaderButton then row.HeaderButton:Hide() end
    row.height=math.max(18,row.height or 0)
    frame:LayoutBlock(row)
end
-- Wrap only original instance methods and call the existing method chain.
-- No writes to global mixins, AddBlock, UpdateSingle, native action scripts,
-- event registration or manager membership. A disable leaves inert wrappers
-- rather than deleting hooks that a third party registered after us.
local function installMethods(frame,isQuest)
    local state=installed[frame]
    if state then return state end
    local prev={}
    for _,key in ipairs({"Update","CanFitBlock","LayoutContents","EndLayout","FreeBlock"}) do
        if type(frame[key])~="function" then return nil end
        prev[key]=frame[key]
    end
    if isQuest then
        for _,key in ipairs({"BuildQuestWatchInfos","EnumQuestWatchData"}) do
            if type(frame[key])~="function" then return nil end
            prev[key]=frame[key]
        end
    end
    state={previous=prev,enabled=false,isQuest=isQuest}
    installed[frame]=state
    frame.tqhIsQuest=isQuest
    frame.Update=function(self,available,dirtyUpdate)
        if not state.enabled then return prev.Update(self,available,dirtyUpdate) end
        -- A locked dependency must NOT suspend the native refresh. Delegate
        -- native enumeration/capacity in that pass instead of freezing an item
        -- bound to an obsolete quest-log index. Live security still unproven.
        state.stock=restricted() and not canPresent(self)
        if state.stock then
            pending=true;count("native.presentation.deferred")
            return prev.Update(self,available,dirtyUpdate)
        end
        local budget=reserve(self,available)
        local width=read(self.GetWidth,self)
        if self.tqhBudget~=budget or self.tqhWidth~=width then dirtyUpdate=false end
        self.tqhBudget,self.tqhWidth=budget,width
        return prev.Update(self,available,dirtyUpdate)
    end
    frame.CanFitBlock=function(self,block)
        if not state.enabled or state.stock or not state.viewAttached then
            return prev.CanFitBlock(self,block)
        end
        return num(self.headerHeight) and (self.tqhBudget or 0)>=self.headerHeight
    end
    frame.LayoutContents=function(self)
        if state.enabled and not state.stock and state.viewAttached then sizeContent(self) end
        return prev.LayoutContents(self)
    end
    frame.EndLayout=function(self)
        if state.enabled and not state.stock and state.viewAttached then applyViewport(self) end
        local result=prev.EndLayout(self)
        if state.enabled and not state.stock then
            if isQuest and ns.RecentQuests and ns.RecentQuests.RepaintRendered then
                ns.RecentQuests.RepaintRendered()
            end
            if isQuest and ns.SpokenAdapter then ns.SpokenAdapter.Repaint(self) end
            count(isQuest and "native.layout.complete" or "native.profession.layout.complete")
        end
        return result
    end
    if isQuest then
        -- Build wraps only the enumeration's current call. The original Enum
        -- still executes the render callbacks, so AddBlock and pre/post Enum
        -- hooks observe the real original module and its actual generation.
        frame.BuildQuestWatchInfos=function(self)
            local infos=prev.BuildQuestWatchInfos(self)
            if not state.enabled or state.stock or not state.enumerating then return infos end
            local ok,plan,why=pcall(ns.TrackerZones.BuildPlan,infos)
            if not ok or not plan then
                self.tqhPlanReason=ok and why or "plan-error"
                state.plan=nil
                count("native.plan.declined")
                return infos
            end
            self.tqhPlanReason=nil
            local ordered,byQuest={},{}
            local heading
            for _,row in ipairs(plan.rows) do
                if row.kind=="zone" then heading=row
                else
                    ordered[#ordered+1]=row.entry.info
                    byQuest[row.entry.quest]={row=row,heading=heading}
                    heading=nil
                end
            end
            state.plan={byQuest=byQuest,matched=plan.matched,flat=false}
            return ordered
        end
        frame.EnumQuestWatchData=function(self,callback)
            if not state.enabled or state.stock or state.enumerating then return prev.EnumQuestWatchData(self,callback) end
            state.enumerating=true;state.plan=nil
            local function present(owner,quest)
                local plan=state.plan
                local entry=plan and plan.byQuest[quest]
                if not entry then return callback(owner,quest) end
                if entry.heading and not plan.flat then
                    if not createHeading(owner,entry.heading.zone,entry.heading.collapsed) then plan.flat=true end
                end
                if plan.flat or not entry.row.hidden then return callback(owner,quest) end
                return true
            end
            -- Do not swallow native layout exceptions; reset our context then
            -- propagate. Replaying a partially emitted generation is unsafe.
            local ok,err=pcall(prev.EnumQuestWatchData,self,present)
            local plan=state.plan
            state.enumerating=false;state.plan=nil
            if not ok then error(err,0) end
            if plan and plan.matched==0 and ns.TrackerZones.HasSearch() then emptySearch(self) end
        end
        frame.FreeBlock=function(self,block)
            if state.enabled and ns.RecentQuests and ns.RecentQuests.ReleaseBlock then
                ns.RecentQuests.ReleaseBlock(block)
            end
            return prev.FreeBlock(self,block)
        end
    end
    return state
end
local function compatible(o,c,m,isQuest)
    if not o or not c or not m then return false end
    if read(o.IsProtected,o)~=false or read(c.IsProtected,c)~=false then return false end
    if not o.Header or not o.ContentsFrame then return false end
    for _,k in ipairs({"Update","LayoutContents","EndLayout","LayoutBlock","SetCollapsed","CanFitBlock","FreeBlock"}) do
        if type(o[k])~="function" then return false end
    end
    if isQuest and (type(o.BuildQuestWatchInfos)~="function" or type(o.EnumQuestWatchData)~="function") then return false end
    return read(c.HasModule,c,o)==true and read(m.GetContainerForModule,m,o)==c
end
local function updateView(frame,state)
    if restricted() then pending=true;return end
    local before=state.viewAttached==true
    if scrollWanted() then ownScroll(frame,state) else restoreScroll(frame,state) end
    if before~=(state.viewAttached==true) then frame:MarkDirty() end
end
local function attachOne(o,c,m,isQuest)
    if not compatible(o,c,m,isQuest) then return nil,"native-contract-unavailable" end
    local state=installMethods(o,isQuest)
    if not state then return nil,"method-contract-unavailable" end
    local ok,err=pcall(updateView,o,state)
    if not ok then
        pcall(restoreScroll,o,state)
        return nil,"viewport-failed:"..tostring(err)
    end
    state.enabled=true;state.stock=false
    o:MarkDirty()
    return o,"independent-owned"
end
local function attachProfession()
    if activeProfession then updateView(activeProfession,installed[activeProfession]);return true end
    if not active or restricted() then return false end
    local o=TQHOwned_ProfessionsRecipeTracker
    if not o then professionReason="native-profession-not-present";return false end
    local m=TQHOwned_ObjectiveTrackerManager
    local c=read(m.GetContainerForModule,m,o)
    if c~=container then professionReason="native-profession-other-container";return false end
    activeProfession,professionReason=attachOne(o,c,m,false)
    return activeProfession~=nil
end
function Engine.Attach()
    if restricted() or gamepad() then reason="restricted-or-gamepad";pending=true;return false end
    if active then
        updateView(active,installed[active]);attachProfession();return true
    end
    if GetBuildInfo then
        local version,build,_,interface=GetBuildInfo()
        if version~="1.60.1" or not REVIEWED_BUILDS[tostring(build)] or interface~=16001 then
            reason="unreviewed-forever-build";return false
        end
    end
    if ns.OwnedTracker then ns.OwnedTracker.Ensure() end
    local o=TQHOwned_QuestObjectiveTracker
    local m=TQHOwned_ObjectiveTrackerManager
    local c=o and m and read(m.GetContainerForModule,m,o)
    if not compatible(o,c,m,true) then reason="native-contract-unavailable";return false end
    if C_AddOns and type(C_AddOns.IsAddOnLoaded)=="function" then
        for _,name in ipairs({"QuestSectionsForever","QuestSections","QuestSectionsPlus","QuestTrackerEnhanced","shupaz_ForeverQuestLog","ForeverQuestPins","MagicQuestTracker","KalielsTracker"}) do
            if read(C_AddOns.IsAddOnLoaded,name)==true then reason="conflicting-tracker:"..name;return false end
        end
    end
    container=c
    active,reason=attachOne(o,c,m,true)
    if not active then return false end
    attachProfession()
    if ns.OwnedTracker then ns.OwnedTracker.SetShown(true) end
    return true
end
local function disableOne(frame)
    if not frame then return end
    local state=installed[frame]
    state.enabled=false;state.stock=false
    restoreScroll(frame,state)
    frame:MarkDirty()
end
function Engine.Detach()
    if ns.OwnedTracker then ns.OwnedTracker.SetShown(false) end
    if not active then return true end
    if restricted() then pending=true;return false end
    disableOne(activeProfession)
    disableOne(active)
    activeProfession,active,pending=nil,nil,nil
    reason,professionReason="native-restored-reload-for-clean-methods","native-restored-reload-for-clean-methods"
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
    if not scroll or read(scroll.IsProtected,scroll)~=false then return end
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
            installed[frame].stock=false
            frame:MarkDirty()
        end
    end
    return ok
end

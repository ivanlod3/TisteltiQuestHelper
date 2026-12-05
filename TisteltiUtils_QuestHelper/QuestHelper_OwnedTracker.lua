-- Independent native-derived modules: no Blizzard instance, cache or pool writes.
local _,ns=...
local Owned={}
ns.OwnedTracker=Owned
local root
local function public(value)
    return value~=nil and (not issecretvalue or not issecretvalue(value))
end
function Owned.Ensure()
    if root then return root end
    if InCombatLockdown() then return end
    root=CreateFrame("Frame",nil,UIParent)
    root:SetSize(300,600)
    root:Hide()
    root:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-330,-180)
    root:SetFrameStrata("MEDIUM")
    root:SetClampedToScreen(true)
    root:SetMovable(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart",function(self) self:StartMoving() end)
    root:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    local background=root:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0,0,0,0.65)
    local title=root:CreateFontString(nil,"ARTWORK","GameFontNormal")
    title:SetPoint("TOPLEFT",8,-6);title:SetText("QuestHelper")
    Mixin(root,TQHOwned_ObjectiveTrackerContainerMixin)
    root.modules={};root.topModulePadding=28;root.bottomModulePadding=10;root.moduleSpacing=10
    root.NineSlice=CreateFrame("Frame",nil,root)
    root.NineSlice:SetAllPoints()
    -- This container is not a ManagedFrame, edit-mode system or native module.
    root.UpdateTopPadding=function(self) self.topModulePadding=28 end
    root.IsInDefaultPosition=function() return false end
    root.OnShow=function() end
    local update=root.Update
    root.Update=function(self,...)
        if Owned.enabled then return update(self,...) end
    end
    root:OnLoad()
    local manager=TQHOwned_ObjectiveTrackerManager
    manager.containers[root]=true
    local q,p=TQHOwned_QuestObjectiveTracker,TQHOwned_ProfessionsRecipeTracker
    manager:AssignModulesOrder({q,p})
    manager:SetModuleContainer(q,root)
    manager:SetModuleContainer(p,root)
    root:SetScript("OnSizeChanged",function(self) self:MarkDirty() end)
    root:MarkDirty()
    return root
end
function Owned.SetShown(shown)
    Owned.enabled=shown==true
    if root then
        root:SetShown(Owned.enabled)
        if Owned.enabled then root:MarkDirty() end
    end
end
function Owned.Owns(frame)
    return frame==TQHOwned_QuestObjectiveTracker or frame==TQHOwned_ProfessionsRecipeTracker
end
-- Read-only inspection of native completion never calls its dirty/layout methods.
-- All native updates continue under Blizzard's event handlers and captured callback.

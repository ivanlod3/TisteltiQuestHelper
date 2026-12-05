-- Derived from Forever e52e9b1; addon-owned namespace and pools.
local settings = {
	-- KeyValues
	-- topModulePadding (0)		: padding between top of the container and the first module, affects contents height
	-- bottomModulePadding (10)	: spacing between last module and the background
	-- moduleSpacing (10)	: spacing between modules
	-- headerText ("")		: text for container's header, if it has one

	-- dynamic
	isCollapsed = false,	-- whether the container is collapsed, not showing any modules	
	needsSorting = false,	-- will be set to true whenever a module is added or removed
	init = false,			-- when a container is first added, it will run Init()
	modules = {},			-- table containing all added modules
};

local BASE_TOP_PADDING = 38;

TQHOwned_ObjectiveTrackerContainerMixin = CreateFromMixins(DirtiableMixin, settings);

function TQHOwned_ObjectiveTrackerContainerMixin:OnLoad()
	local dirtyUpdate = true;
	self.topPaddingProviders = {};
	EventRegistry:RegisterCallback("TQHOwned_ObjectiveTrackerContainerMixin.AddTopPaddingProvider", self.AddTopPaddingProvider, self);
	self:SetDirtyMethod(GenerateClosure(self.Update, self, dirtyUpdate));
end

function TQHOwned_ObjectiveTrackerContainerMixin:AddTopPaddingProvider(topPaddingProvider)
	self.topPaddingProviders[topPaddingProvider] = true;
end

function TQHOwned_ObjectiveTrackerContainerMixin:OnSizeChanged()
	self:MarkDirty();
end

function TQHOwned_ObjectiveTrackerContainerMixin:OnShow()
	ManagedFrameMixin.OnShow(self);
	self:UpdateHeight();
end

function TQHOwned_ObjectiveTrackerContainerMixin:OnAdded(backgroundAlpha)
	if not self.init then
		self.init = true;
		self:Init();
	end
	self:SetBackgroundAlpha(backgroundAlpha);
end

function TQHOwned_ObjectiveTrackerContainerMixin:Init()
	if self.Header then
		self.Header.Text:SetText(self.headerText);
	end
end

function TQHOwned_ObjectiveTrackerContainerMixin:GetAvailableHeight()
	return self:GetHeight() - self.topModulePadding;
end

function TQHOwned_ObjectiveTrackerContainerMixin:UpdateTopPadding()
	local y = BASE_TOP_PADDING;
	for topPaddingProvider in pairs(self.topPaddingProviders) do
		y = y + topPaddingProvider:GetTopPadding();
	end
	self.topModulePadding = y;
end

function TQHOwned_ObjectiveTrackerContainerMixin:Update(dirtyUpdate)
	if self.needsSorting then
		table.sort(self.modules, function(lhs, rhs)
			return lhs.uiOrder < rhs.uiOrder;
		end);
		self.needsSorting = false;
	end

	local prevModule = nil;
	local availableHeight = self:GetAvailableHeight();
	local contentsHeight = 0;
	
	self:UpdateTopPadding();

	-- first update the modules with priority
	for i, module in ipairs(self.modules) do
		if module.hasDisplayPriority then
			local heightUsed, isTruncated = module:Update(availableHeight, dirtyUpdate);
			if isTruncated then
				availableHeight = 0;
			elseif heightUsed > 0 then
				availableHeight = availableHeight - heightUsed;
			end
		end
	end

	for i, module in ipairs(self.modules) do
		if not module.hasDisplayPriority then
			module:Update(availableHeight, dirtyUpdate);
		end
		local heightUsed = module:GetContentsHeight();
		if heightUsed > 0 then
			if not module.hasDisplayPriority then
				availableHeight = availableHeight - heightUsed;
			end
			module:ClearAllPoints();
			if prevModule then
				module:SetPoint("TOP", prevModule, "BOTTOM", 0, -self.moduleSpacing);
				module:SetPoint("LEFT", self, "LEFT", module.leftMargin, 0);
				contentsHeight = contentsHeight + heightUsed + self.moduleSpacing;
			else
				module:SetPoint("TOP", 0, -self.topModulePadding);
				module:SetPoint("LEFT", self, "LEFT", module.leftMargin, 0);
				contentsHeight = contentsHeight + heightUsed;
			end
			prevModule = module;
		end
		if module:IsTruncated() then
			availableHeight = 0;
		end
	end

	if prevModule then
		self.NineSlice:SetPoint("BOTTOM", prevModule, "BOTTOM", 0, -self.bottomModulePadding);
		self.NineSlice:Show();
		self:Show();
	else
		if EditModeManagerFrame:IsEditModeActive() then
			self:Show();
		else
			self:Hide();
		end
	end

	if self:IsInDefaultPosition() then
		ManageFramePositions();
	end	
end

function TQHOwned_ObjectiveTrackerContainerMixin:AddModule(module)
	if self:HasModule(module) then
		return;
	end

	table.insert(self.modules, module);
	self.needsSorting = true;
	module:SetContainer(self);
	self:MarkDirty();
end

function TQHOwned_ObjectiveTrackerContainerMixin:RemoveModule(module)
	if self:HasModule(module) then
		tDeleteItem(self.modules, module);
		self.needsSorting = true;
		self:MarkDirty();
	end
end

function TQHOwned_ObjectiveTrackerContainerMixin:RemoveAllModules()
	self.modules = {};
	self:MarkDirty();
end

function TQHOwned_ObjectiveTrackerContainerMixin:HasAnyModules()
	return #self.modules > 0;
end

function TQHOwned_ObjectiveTrackerContainerMixin:HasModule(module)
	return tContains(self.modules, module);
end

function TQHOwned_ObjectiveTrackerContainerMixin:GetHeightToModule(targetModule)
	if not self:HasModule(targetModule) then
		return 0;
	end

	local height = self.topModulePadding;

	for i, module in ipairs(self.modules) do
		if module == targetModule then
			break;
		end
		local moduleHeight = module:GetContentsHeight();
		if moduleHeight > 0 and height > 0 then
			height = height + self.moduleSpacing;
		end
		height = height + moduleHeight;
	end

	return height;
end

function TQHOwned_ObjectiveTrackerContainerMixin:SetBackgroundAlpha(alpha)
	self.NineSlice:SetAlpha(alpha);
end

function TQHOwned_ObjectiveTrackerContainerMixin:ToggleCollapsed()
	self:SetCollapsed(not self:IsCollapsed());
end

function TQHOwned_ObjectiveTrackerContainerMixin:SetCollapsed(collapsed)
	self.isCollapsed = collapsed;
	-- update the header
	self.Header:SetCollapsed(collapsed);
	-- update contents
	self:Update();
end

function TQHOwned_ObjectiveTrackerContainerMixin:IsCollapsed()
	return self.isCollapsed;
end

function TQHOwned_ObjectiveTrackerContainerMixin:UpdateHeight()
	if not self:IsInDefaultPosition() then
		local height = 0;
		for i, module in ipairs(self.modules) do
			if module.mustFit then
				height = height + module:GetContentsHeight();
			end
		end

		local newHeight = math.max(self.editModeHeight or 800, height);
		self:SetHeight(newHeight);
		return;
	end

	local point, relativeTo, relativePoint, offsetX, offsetY = self:GetPoint(1);
	if offsetY then
		local parentHeight = self:GetParent():GetHeight();
		local setHeight = parentHeight + offsetY;
		setHeight = math.max(setHeight, 20);
		self:SetHeight(setHeight);
	end
end

function TQHOwned_ObjectiveTrackerContainerMixin:ForceExpand()
	if self:IsCollapsed() then
		self:ToggleCollapsed();
	else
		-- One of its modules may be requesting this as a result of the module's own ForceExpand
		-- function. If the tracker is already expanded, it needs an immediate update so the module
		-- has the correct layout.
		self:Update();
	end
end

function TQHOwned_ObjectiveTrackerContainerMixin:ForEachModule(callback)
	for i, module in ipairs(self.modules) do
		callback(module);
	end
end

-- *****************************************************************************************************
-- ***** HEADER
-- *****************************************************************************************************

TQHOwned_ObjectiveTrackerContainerHeaderMixin = {};

function TQHOwned_ObjectiveTrackerContainerHeaderMixin:OnLoad()
	self.MinimizeButton:SetScript("OnClick", GenerateClosure(self.OnToggle, self));
	local collapsed = false;
	self:SetCollapsed(collapsed);
end

function TQHOwned_ObjectiveTrackerContainerHeaderMixin:OnToggle()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON);
	-- container is in charge of state
	local container = self:GetParent();
	container:ToggleCollapsed();
end

function TQHOwned_ObjectiveTrackerContainerHeaderMixin:SetCollapsed(collapsed)
	local normalTexture = self.MinimizeButton:GetNormalTexture();
	local pushedTexture = self.MinimizeButton:GetPushedTexture();

	if collapsed then
		normalTexture:SetAtlas("ui-questtrackerbutton-expand-all", true);
		pushedTexture:SetAtlas("ui-questtrackerbutton-expand-all-pressed", true);
	else
		normalTexture:SetAtlas("ui-questtrackerbutton-collapse-all", true);
		pushedTexture:SetAtlas("ui-questtrackerbutton-collapse-all-pressed", true);
	end
end

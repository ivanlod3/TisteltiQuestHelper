-- Derived from Forever e52e9b1; addon-owned namespace and pools.
-- shared pool since there are several modules that can display quests, but a given quest can only appear in a specific module
local g_questPOIButtonPool = CreateFramePool("BUTTON", nil, "TQHOwned_ObjectiveTrackerPOIButtonTemplate");

TQHOwned_ObjectiveTrackerQuestPOIBlockMixin = CreateFromMixins(TQHOwned_ObjectiveTrackerAnimBlockMixin);

-- overrides inherited
function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:OnLayout()
	local module = self.parentModule;
	if self.poiQuestID and (module.showWorldQuests or TQHOwned_ObjectiveTrackerManager:CanShowPOIs(module)) then
		self:AddPOIButton();
	else
		self:CheckAndReleasePOIButton();
	end

	-- this could play anim on POI button so it has to run last
	TQHOwned_ObjectiveTrackerAnimBlockMixin.OnLayout(self);
end

function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:AddPOIButton(questID, isComplete, isSuperTracked, isWorldQuest)
	local style;
	if self.poiIsWorldQuest then
		style = POIButtonUtil.Style.WorldQuest;
	elseif self.poiIsComplete then
		style = POIButtonUtil.Style.QuestComplete;
	else
		style = POIButtonUtil.Style.QuestInProgress;
	end
	local poiButton = self:GetPOIButton(style);
	poiButton:SetPoint("TOPRIGHT", self.HeaderText, "TOPLEFT", -7, 5);
	poiButton:SetPingWorldMap(isWorldQuest);
end

function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:GetPOIButton(style)
	local button = self.poiButton;
	if not button then
		button = g_questPOIButtonPool:Acquire();
		button:SetParent(self);
		button:SetQuestID(self.poiQuestID);
		self.poiButton = button;
		self:SetExtraAddAnimation(button.AddAnim);
	end

	button:SetStyle(style);
	button:SetSelected(self.poiIsSuperTracked);
	button:UpdateButtonStyle();
	button:Show();
	return button;
end

function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:SetPOIInfo(questID, isComplete, isSuperTracked, isWorldQuest)
	self.poiQuestID = questID;
	self.poiIsComplete = isComplete;
	self.poiIsSuperTracked = isSuperTracked;
	self.poiIsWorldQuest = isWorldQuest;
end

-- overrides inherited
function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:Free()
	TQHOwned_ObjectiveTrackerAnimBlockMixin.Free(self);
	self:CheckAndReleasePOIButton();
end

function TQHOwned_ObjectiveTrackerQuestPOIBlockMixin:CheckAndReleasePOIButton()
	if self.poiButton then
		g_questPOIButtonPool:Release(self.poiButton);
		self.poiButton = nil;
		self:SetExtraAddAnimation(nil);
		-- clear out the values with nils
		self:SetPOIInfo();
	end
end
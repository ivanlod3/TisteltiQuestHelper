-- Derived from Forever e52e9b1; addon-owned namespace and pools.
function TQHOwned_QuestObjectiveTrackerMixin:CanShowTimerBar()
	return false;
end

function TQHOwned_QuestObjectiveTrackerMixin:GetQuestTagText(questID)
	return QuestUtilsOverrides.GetQuestTagText(questID);
end

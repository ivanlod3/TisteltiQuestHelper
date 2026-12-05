-- Derived from Forever e52e9b1; addon-owned namespace and pools.
-- *****************************************************************************************************
-- ***** ANIM LINE
-- *****************************************************************************************************

TQHOwned_ObjectiveTrackerAnimLineState = EnumUtil.MakeEnum(
	"Adding",
	"Present",
	"Completing",
	"Completed", 
	"Fading",
	"Faded"
);

TQHOwned_ObjectiveTrackerAnimLineMixin = CreateFromMixins(TQHOwned_ObjectiveTrackerLineMixin);

function TQHOwned_ObjectiveTrackerAnimLineMixin:OnGlowAnimFinished()
	if self.state == TQHOwned_ObjectiveTrackerAnimLineState.Completing then
		self.state = TQHOwned_ObjectiveTrackerAnimLineState.Completed;
		self:UpdateModule();
	elseif self.state == TQHOwned_ObjectiveTrackerAnimLineState.Adding then
		self.state = TQHOwned_ObjectiveTrackerAnimLineState.Present;
	end
end

function TQHOwned_ObjectiveTrackerAnimLineMixin:OnFadeOutAnimFinished()
	self.state = TQHOwned_ObjectiveTrackerAnimLineState.Faded;
	local needsUpdate = true;
	local block = self.parentBlock;
	block:ForEachUsedLine(function(line, objectiveKey)
		if line.state == TQHOwned_ObjectiveTrackerAnimLineState.Fading then
			-- some other line is still fading
			needsUpdate = false;
			return true;
		end
	end);

	if needsUpdate then
		self:UpdateModule();
	end
end

function TQHOwned_ObjectiveTrackerAnimLineMixin:SetState(desiredState)
	-- lines don't often use anims, don't set up OnFinished until needed
	if not self.animsInit then
		self.animsInit = true;
		self.FadeOutAnim:SetScript("OnFinished", GenerateClosure(self.OnFadeOutAnimFinished, self));
		self.GlowAnim:SetScript("OnFinished", GenerateClosure(self.OnGlowAnimFinished, self));
	end

	if desiredState == TQHOwned_ObjectiveTrackerAnimLineState.Present then
		self.Icon:Hide();
	elseif desiredState == TQHOwned_ObjectiveTrackerAnimLineState.Completed then
		if not self.noIcon then
			self.Icon:Show();
		end
	elseif desiredState == TQHOwned_ObjectiveTrackerAnimLineState.Completing then
		if not self.noIcon then
			self.Icon:Show();
			self.CheckAnim:Play();
		end
		self.GlowAnim:Play();
	elseif desiredState == TQHOwned_ObjectiveTrackerAnimLineState.Adding then
		self.GlowAnim:Play();
	elseif desiredState == TQHOwned_ObjectiveTrackerAnimLineState.Fading then
		self.FadeOutAnim:Play();
	else
		self.Icon:Hide();
	end
	self.state = desiredState;
end

function TQHOwned_ObjectiveTrackerAnimLineMixin:SetNoIcon(noIcon)
	self.noIcon = noIcon;
	self.Icon:Hide();
end

function TQHOwned_ObjectiveTrackerAnimLineMixin:OnFree(block)
	if self.state then
		self.state = nil;
		self.noIcon = nil;
		self.Glow:SetAlpha(0);
		self.CheckGlow:SetAlpha(0);
		self.GlowAnim:Stop();
		self.CheckAnim:Stop();
		self.FadeOutAnim:Stop();
		self.FadeInAnim:Stop();
	end
	self.Icon:Hide();
end

-- *****************************************************************************************************
-- ***** ANIM BLOCK
-- *****************************************************************************************************

TQHOwned_ObjectiveTrackerAnimBlockMixin = CreateFromMixins(TQHOwned_ObjectiveTrackerBlockMixin);

function TQHOwned_ObjectiveTrackerAnimBlockMixin:OnLayout()
	if self.parentModule:NeedsFanfare(self.id) then
		self:TryPlayAnim(self.AddAnim);
	end
end
		
function TQHOwned_ObjectiveTrackerAnimBlockMixin:HasActiveAnim()
	return not not self.activeAnim;
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:OnAnimFinished()
	if self.activeAnim ~= self.AddAnim then
		if not TQHOwned_ObjectiveTrackerManager:HasRewardsToastForBlock(self) then
			self.parentModule:RemoveBlockFromCache(self);
			self.parentModule:MarkDirty();
		end
		self:SetAlpha(0);
	end
	self.activeAnim = nil;

	if self.pendingAnim then
		local anim = self.pendingAnim;
		self.pendingAnim = nil;
		self:TryPlayAnim(anim);
	end
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:OnAnimStopped()
	if self.activeAnim == self.AddAnim then
		if self.extraAddAnim then
			self.extraAddAnim:Stop();
		end
	elseif self.activeAnim == self.TurnInAnim then
		self.parentModule:RemoveBlockFromCache(self);
	elseif self.activeAnim == self.RemoveAnim then
		self.parentModule:RemoveBlockFromCache(self);
	end
	self.activeAnim = nil;
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:PlayAddAnimation()
	self.activeAnim = self.AddAnim;
	if not self.AddAnim:GetScript("OnFinished") then
		self.AddAnim:SetScript("OnFinished", GenerateClosure(self.OnAnimFinished, self));
		self.AddAnim:SetScript("OnStop", GenerateClosure(self.OnAnimStopped, self));
	end
	self:ForEachUsedLine(function(line, objectiveKey)
		line.FadeInAnim:Restart();
	end);
	self.AddAnim:Play();
	if self.extraAddAnim then
		self.extraAddAnim:Play();
	end
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:PlayTurnInAnimation()
	self.activeAnim = self.TurnInAnim;
	if not self.TurnInAnim:GetScript("OnFinished") then
		self.TurnInAnim:SetScript("OnFinished", GenerateClosure(self.OnAnimFinished, self));
		self.TurnInAnim:SetScript("OnStop", GenerateClosure(self.OnAnimStopped, self));
	end	
	self.TurnInAnim:Play();
	self.parentModule:AddBlockToCache(self);
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:PlayRemoveAnimation()
	self.activeAnim = self.RemoveAnim;
	if not self.RemoveAnim:GetScript("OnFinished") then
		self.RemoveAnim:SetScript("OnFinished", GenerateClosure(self.OnAnimFinished, self));
		self.RemoveAnim:SetScript("OnStop", GenerateClosure(self.OnAnimStopped, self));
	end	
	self.RemoveAnim:Play();
	self.parentModule:AddBlockToCache(self);
end

-- overrides base
function TQHOwned_ObjectiveTrackerAnimBlockMixin:Free()
	TQHOwned_ObjectiveTrackerBlockMixin.Free(self);
	if self.activeAnim then
		self.activeAnim:Stop();
	end
	self.pendingAnim = nil;
	self:SetAlpha(1);
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:TryPlayAnim(anim, arg)
	if self.activeAnim == anim then
		return;
	end
	
	if anim == self.AddAnim then
		if self.activeAnim then
			self.activeAnim:Stop();
		else
			self:PlayAddAnimation();
		end
	elseif anim == self.TurnInAnim then
		if self.activeAnim == self.RemoveAnim then
			-- this shouldn't happen out of order, but just in case
			self.activeAnim:Stop();
			self:PlayTurnInAnimation();
		elseif self.activeAnim then
			self.pendingAnim = anim;
			self.parentModule:AddBlockToCache(self);
		else
			self:PlayTurnInAnimation();
		end
	elseif anim == self.RemoveAnim then
		local startDelay = arg or 3.5;
		self.RemoveAnim.Alpha:SetStartDelay(startDelay);
		if self.activeAnim == self.TurnInAnim or self.pendingAnim == self.TurnInAnim then
			-- no removing if quest has been turned in
			return;
		elseif self.activeAnim then
			self.pendingAnim = anim;
			self.parentModule:AddBlockToCache(self);
		else
			self:PlayRemoveAnimation();
		end
	end
end

function TQHOwned_ObjectiveTrackerAnimBlockMixin:SetExtraAddAnimation(anim)
	self.extraAddAnim = anim;
end
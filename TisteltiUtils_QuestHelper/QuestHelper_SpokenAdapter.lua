-- Explicit integration with Spoken's public presentation API on owned blocks.
local _,ns=...
local buttons=setmetatable({}, {__mode="k"})
local function dress(block)
    local voice=_G.VoiceOver
    local spoken=voice and voice.Spoken
    local ui=voice and voice.QuestOverlayUI
    if not spoken or not ui or not spoken.DressBoxButton or not ui.BindPlayButton then return end
    local id=block.id
    if type(id)~="number" or id<=0 or (issecretvalue and issecretvalue(id)) then return end
    local b=buttons[block]
    if not block.used or not ui:ShowsTrackerButton(id) then if b then b:Hide() end;return end
    if not b then
        b=CreateFrame("Button",nil,block)
        b:SetSize(14,14)
        spoken:DressBoxButton(b)
        b:SetBox("QuestLog-icon-ticksquare",14,14)
        b.setPlayState=ui.FollowQueue
        b:SetFrameLevel(block:GetFrameLevel()+3)
        buttons[block]=b
    end
    b:ClearAllPoints()
    local edge=block.rightEdgeFrame
    if edge and edge:IsShown() then b:SetPoint("TOPRIGHT",edge,"BOTTOMRIGHT",0,-2)
    else b:SetPoint("TOPRIGHT",block,"TOPRIGHT",0,0) end
    if b.questID~=id then b.soundData=nil end
    ui:BindPlayButton(b,id,C_QuestLog.GetTitleForQuestID(id) or "","QuestHelper independent tracker")
    ui:SetPlayButtonState(b)
    b:Show()
end
ns.SpokenAdapter={Repaint=function(module)
    for _,group in pairs(module.usedBlocks or {}) do
        for _,block in pairs(group) do dress(block) end
    end
end}

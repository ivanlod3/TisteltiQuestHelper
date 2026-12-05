local root=assert(arg[1])
local function mix(...)local t={};for i=1,select('#',...)do for k,v in pairs(select(i,...)or{})do t[k]=v end end;return t end
CreateFromMixins=mix
EnumUtil={MakeEnum=function(...)local t={};for i=1,select('#',...)do t[select(i,...)]=i end;return t end}
TQHOwned_ObjectiveTrackerSlidingMixin={}
local nativeCalls=0
ObjectiveTrackerManager={AcquireFrame=function()nativeCalls=nativeCalls+1;error('native pool accessed')end}
QuestObjectiveTracker={Update=function()end};ProfessionsRecipeTracker={Update=function()end}
local nativeQ,nativeP=QuestObjectiveTracker.Update,ProfessionsRecipeTracker.Update
C_XMLUtil={GetTemplateInfo=function()return {type='Frame'}end}
local collections=0
CreateFramePoolCollection=function()
 collections=collections+1
 local pool={}
 function pool:GetOrCreatePool(kind,parent,template)
  return {Acquire=function()return {owner=parent,SetParent=function(self,p)self.parent=p end},true end}
 end
 function pool:Release(f) f.released=true end
 return pool
end
assert(loadfile(root..'/OwnedTracker/Blizzard_ObjectiveTrackerManager.lua'))()
assert(loadfile(root..'/OwnedTracker/Blizzard_ObjectiveTrackerModule.lua'))()
local module=mix(TQHOwned_ObjectiveTrackerModuleMixin);module.ContentsFrame={}
local frame=module:AcquireFrame('TQHOwned_ObjectiveTrackerBlockTemplate')
assert(frame.parent==module.ContentsFrame and collections==1 and nativeCalls==0)
TQHOwned_ObjectiveTrackerManager:ReleaseFrame(frame);assert(frame.released)
assert(QuestObjectiveTracker.Update==nativeQ and ProfessionsRecipeTracker.Update==nativeP)
-- Explicit Spoken adapter uses the public presentation API on owned rows.
local state={shown=false};local button={}
for _,k in ipairs({'SetSize','SetFrameLevel','ClearAllPoints','SetPoint','SetBox'})do button[k]=function()end end
button.Show=function()state.shown=true end;button.Hide=function()state.shown=false end
CreateFrame=function(_,_,parent)assert(parent.id==42);return button end
C_QuestLog={GetTitleForQuestID=function(id)assert(id==42);return 'Quest' end}
local calls={}
VoiceOver={Spoken={DressBoxButton=function()calls.dress=true end},QuestOverlayUI={
 ShowsTrackerButton=function(_,id)return id==42 end,FollowQueue=function()end,
 BindPlayButton=function(_,b,id)assert(b==button and id==42);b.questID=id;calls.bind=true end,
 SetPlayButtonState=function()calls.state=true end}}
local ns={};assert(loadfile(root..'/QuestHelper_SpokenAdapter.lua'))('addon',ns)
local block={id=42,used=true,GetFrameLevel=function()return 1 end}
local owned={usedBlocks={template={[42]=block}}}
ns.SpokenAdapter.Repaint(owned);assert(state.shown and calls.dress and calls.bind and calls.state)
block.used=false;ns.SpokenAdapter.Repaint(owned);assert(not state.shown)
assert(nativeCalls==0)
print('PASS independent manager/pool and explicit Spoken public adapter; no native manager access')

-- Executes pinned Blizzard source. Checks control flow, NOT WoW's taint VM.
local ref=assert(arg[1])
local function noop() end
local function mix(...)
 local t={};for i=1,select('#',...) do for k,v in pairs(select(i,...) or {}) do t[k]=v end end;return t
end
CreateFromMixins=mix
EnumUtil={MakeEnum=function(...)local t={};for i=1,select('#',...)do t[select(i,...)]=i end;return t end}
Enum={ItemQuality={Common=1,Uncommon=2,Rare=3,Epic=4,Legendary=5},QuestClassification={Campaign=9}}
HelpTip={ButtonStyle={Close=1},Point={BottomEdgeCenter=1}}
EventRegistry={RegisterCallback=noop}
EventUtil={ContinueAfterAllEvents=noop}
ObjectiveTrackerSlidingMixin={EndSlide=noop,IsSliding=function()return false end}
AutoQuestPopupTrackerMixin={AddAutoQuestObjectives=noop}
ObjectiveTrackerAnimLineMixin={}
C_QuestLog={GetNumQuestWatches=function()return 0 end}
C_Scenario={GetInfo=function()return nil,0,0 end}
C_TradeSkillUI={GetRecipesTracked=function()return {} end}
C_GameRules={IsGameRuleActive=function()return false end};Enum.GameRule={}
InputUtil={IsGamepadUIEnabled=function()return false end}
GetMoney=function()return 0 end
IsInJailersTower=function()return false end
IsInInstance=function()return false end
ContinuableContainer={Create=function()return {ContinueOnLoad=function(_,f)f();return true end,Cancel=noop} end}
EditModeManagerFrame={IsEditModeActive=function()return false end}
ManageFramePositions=noop
local trace,queue={},{}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
C_UnitAuras={GetAuraDataByIndex=function(unit,index,filter)
 assert(unit=='player' and index==1 and filter=='MAW');trace[#trace+1]='aura';return nil
end}
for _,name in ipairs({'FunctionUtil','MixinUtil','Blizzard_ObjectiveTrackerModule','Blizzard_ObjectiveTrackerContainer','Blizzard_QuestObjectiveTracker','Blizzard_ProfessionsRecipeTracker','Blizzard_ScenarioObjectiveTracker','Blizzard_MawBuffs','Blizzard_ObjectiveTracker','Blizzard_ObjectiveTrackerManager'}) do
 assert(loadfile(ref..'/'..name..'.lua'))()
end
local function frame(mixin)
 local f=mix(mixin)
 for _,k in ipairs({'SetPoint','ClearAllPoints','Show','Hide','SetHeight','SetShown','SetText','PlayAddAnimation','RegisterEvent','RegisterForTransitions'}) do f[k]=noop end
 f.GetParent=function()return f.parent end
 f.GetHeight=function()return 800 end
 f.IsInDefaultPosition=function()return false end
 return f
end
local c=frame(mix(ObjectiveTrackerContainerMixin,ObjectiveTrackerFrameMixin))
c.topModulePadding=0;c.bottomModulePadding=10;c.moduleSpacing=10
c.Header=frame();c.NineSlice=frame();c.modules={};c:OnLoad()
local function module(mixin,order)
 local m=frame(mixin);m.parentContainer=c;m.uiOrder=order;m.Header=frame();m.Header.Text=frame();m.ContentsFrame=frame();m:OnLoad();return m
end
local q=module(QuestObjectiveTrackerMixin,4)
local p=module(ProfessionsRecipeTrackerMixin,9)
local s=module(ScenarioObjectiveTrackerMixin,1)
s.FixedBlocks={};s.spellFramePool={ReleaseAll=noop};s.StageBlock={ClearWidgetSet=noop}
c.modules={q,p,s};c.needsSorting=true
ObjectiveTrackerFrame=c;QuestObjectiveTracker=q;ProfessionsRecipeTracker=p;ScenarioObjectiveTracker=s
ObjectiveTrackerManager.containers={[c]=true}
local functions={[q.LayoutContents]='quests',[p.LayoutContents]='professions',[s.LayoutContents]='scenario'}
local function observe(event)
 if event=='call' then local name=functions[debug.getinfo(2,'f').func];if name then trace[#trace+1]=name end end
end
local function drain()
 local pending=queue;queue={}
 for _,f in ipairs(pending) do f() end
end
q:OnEvent('QUEST_LOG_UPDATE');p:OnEvent('BAG_UPDATE_DELAYED')
assert(#queue==1 and q.isDirty and p.isDirty and c.dirty,'dirty updates must coalesce')
local saved=c.Update;c.Update=function()error('late replacement must not be used by captured callback')end
-- The callback captured the original frame Update during native OnLoad.
debug.sethook(observe,'c');drain();debug.sethook()
c.Update=saved
assert(table.concat(trace,',')=='scenario,aura,quests,professions',table.concat(trace,','))
assert(c.dirty==nil,'successful callback clears dirty')
print('PASS native captured Update, dirty coalescing, priority sibling and actual Maw aura call')
-- A thrown error is intentionally injected at the external API boundary.
-- This is NOT a model of taint or a reproduced secret-aura failure.
C_UnitAuras.GetAuraDataByIndex=function()error('INJECTED_LAYOUT_FAILURE')end
s:MarkDirty()
local ok,err=pcall(drain)
assert(not ok and tostring(err):find('INJECTED_LAYOUT_FAILURE',1,true))
assert(c.dirty==true,'callback clears dirty only AFTER method returns')
q:MarkDirty();assert(#queue==0,'failed callback leaves dirty latch set; subsequent MarkDirty does not schedule')
print('PASS native exception path: dirty stays true and next MarkDirty does not enqueue')
print('LIMIT: security context, timer provenance, protected actions and secret values require the live client')

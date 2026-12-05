local root, reference=assert(arg[1]),assert(arg[2])
local function nativeRef(name)
 local f=assert(io.open(reference..'/'..name,'r'));local content=f:read('*a');f:close();return content
end
-- Extract the geometry from the pinned native source, not a second copy
-- of the addon's constants or offsets guessed from a screenshot.
local poiWidth,poiHeight=nativeRef('POIButton.xml'):match('name="POIButtonTemplate".-<Size x="(%d+)" y="(%d+)"/>')
poiWidth,poiHeight=assert(tonumber(poiWidth)),assert(tonumber(poiHeight))
local poiX,poiY=nativeRef('Blizzard_ObjectiveTrackerQuestPOIBlock.lua'):match('poiButton:SetPoint%("TOPRIGHT", self.HeaderText, "TOPLEFT", ([-%d]+), ([-%d]+)%)')
poiX,poiY=assert(tonumber(poiX)),assert(tonumber(poiY))
local menuArrow=assert(nativeRef('MenuVariants.lua'):match('function MenuVariants%.CreateSubmenuArrow%(frame%)(.-)\nend'))
local arrowW,arrowH=menuArrow:match('arrow:SetSize%((%d+), (%d+)%)')
arrowW,arrowH=assert(tonumber(arrowW)),assert(tonumber(arrowH))
local arrowTexture=assert(menuArrow:match('arrow:SetTexture%("([^"]+)"%)')):gsub("\\\\","\\")
local nativeGap=math.abs(assert(tonumber(nativeRef('ListTemplates.xml'):match('relativeKey="%$parent.CollapseButton" relativePoint="LEFT" x="([-%d]+)"'))))
local identityContract=arg[3]=="--identity-contract"
local methodIdentityContract=arg[3]=="--method-identity-contract"
local enumerationPrototype=arg[3]=="--enumeration-prototype"
local frames, watchWrites, nativeCalls, combat = {}, 0, 0, false
local function node(kind,parent)
 local n={kind=kind,parent=parent,anchors={},width=240,height=28,shown=true,writes=0,scripts={},clamp={0,0,0,0}}
 function n:GetClampRectInsets()return unpack(self.clamp)end
 function n:SetClampRectInsets(l,r,t,b)self.clamp={l,r,t,b}end
 function n:SetPoint(p,r,rp,x,y)
  self.writes=self.writes+1
  if type(r)=="number" then x,y,r,rp=r,rp,self.parent,p
  elseif r==nil then r,rp,x,y=self.parent,p,0,0 end
  local a={p,r,rp or p,x or 0,y or 0}
  for i,v in ipairs(self.anchors)do if v[1]==p then self.anchors[i]=a;return end end
  self.anchors[#self.anchors+1]=a
 end
 function n:ClearAllPoints()self.writes=self.writes+1;self.anchors={}end
 function n:GetNumPoints()return #self.anchors end
 function n:GetPoint(i)return unpack(self.anchors[i])end
 function n:Anchor(p)for _,a in ipairs(self.anchors)do if a[1]==p then return a end end end
 function n:GetLeft()local a=self:Anchor('LEFT') or self:Anchor('TOPLEFT');return a and a[2]:GetLeft()+a[4] or self.left or 0 end
 function n:GetWidth()
  local a=self:Anchor('RIGHT')
  return a and a[2]:GetLeft()+a[2]:GetWidth()+a[4]-self:GetLeft() or self.width
 end
 function n:GetHeight()return self.height end
 function n:GetEffectiveScale()return (self.parent and self.parent:GetEffectiveScale() or 1)*(self.scale or 1)end
 function n:SetScale(v)self.scale=v end
 function n:EnableMouse(v)self.mouse=v end
 function n:GetChildren()local out={};for _,f in ipairs(frames)do if f.parent==self and f.kind~="text" and f.kind~="font" and f.kind~="texture" then out[#out+1]=f end end;return unpack(out)end
 function n:GetTop()
  local a=self:Anchor('TOP') or self:Anchor('TOPLEFT')
  if a then local top=a[2]:GetTop();if top==nil then return nil end;return top-(a[3]=='BOTTOM' and a[2]:GetHeight() or 0)+a[5] end
  local top=self.top or 0
  if self.clamped then
   -- Screen clamping moves geometry without changing the saved anchor.
   top=math.min(self.parent:GetTop()-self.clamp[3], math.max(top,
       self.parent:GetBottom()+self.height-self.clamp[4]))
  end
  return top
 end
 function n:GetRight()return self:GetLeft()+self:GetWidth()end
 function n:SetWidth(v)self.width=v;self.writes=self.writes+1 end
 function n:SetHeight(v)
  local old=self.height;self.height=v;self.writes=self.writes+1
  if old~=v and self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,self.width,v) end
 end
 function n:SetParent(p)self.parent=p end
 function n:GetParent()return self.parent end
 function n:GetBottom()return self:GetTop()-self:GetHeight()end
 function n:SetSize(w,h)self.width=w;self.height=h end
 function n:GetFont()return 'Fonts/FRIZQT__.TTF',12,''end
 function n:GetFontObject()return {}end
 function n:IsProtected()return self.protected or false end
 function n:SetText(t)self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self)end end
 function n:GetText()return self.text or ''end
 function n:GetStringHeight()return 12 end
 function n:SetScript(k,f)self.scripts[k]=f end
 function n:GetScript(k)return self.scripts[k]end
 function n:RegisterEvent(e)self.registered=self.registered or {};self.registered[e]=true end
 function n:UnregisterEvent(e)if self.registered then self.registered[e]=nil end end
 function n:IsEventRegistered(e)return self.registered and self.registered[e] or false end
 function n:SetAttribute(k,v)
  assert(not (combat and self.protected),'protected attribute write')
  self.attrs=self.attrs or {};self.attrs[k]=v
 end
 function n:GetAttribute(k)return self.attrs and self.attrs[k] end
 function n:SetMouseClickEnabled(v)self.click=v end
 function n:IsMouseClickEnabled()return self.click end
 function n:SetScrollChild(c)self.child=c end
 function n:UpdateScrollChildRect()self.rects=(self.rects or 0)+1 end
 function n:GetVerticalScroll()return self.scroll or 0 end
 function n:SetVerticalScroll(v)self.scroll=v end
 function n:HasFocus()return self.focused or false end
 function n:IsMouseOver()return false end
 function n:SetFocus()self.focused=true end
 function n:ClearFocus()self.focused=false;if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self)end end
 function n:HookScript(k,f)local old=self.scripts[k];self.scripts[k]=function(...)if old then old(...)end;f(...)end end
 function n:EnableMouseWheel(v)self.wheel=v end
 function n:IsMouseWheelEnabled()return self.wheel end
 function n:Show()self.shown=true end
 function n:Hide()self.shown=false end
 function n:IsShown()return self.shown end
 function n:SetShown(v)self.shown=v end
 function n:CreateFontString()return node('font',self)end
 function n:CreateTexture()return node('texture',self)end
 for _,k in ipairs({'RegisterForClicks','SetFont','SetFontObject','SetJustifyH','SetWordWrap','SetNonSpaceWrap','SetMaxLines','SetHitRectInsets','SetTextColor','SetColorTexture','SetVertexColor','SetAtlas','SetTexture','SetAllPoints','SetMaxLetters','SetAutoFocus'})do n[k]=function()end end
 function n:SetTextColor(r,g,b,a)self.textColor={r,g,b,a or 1}end
 function n:GetTextColor()return unpack(self.textColor or {1,.82,0,1})end
 function n:SetVertexColor(r,g,b,a)self.vertexColor={r,g,b,a or 1}end
 function n:SetTexture(texture)self.texture=texture end
 function n:SetRotation(angle)self.rotation=angle end
 frames[#frames+1]=n;return n
end
CreateFrame=function(kind,_,parent,template)
 local f=node(kind,parent)
 if template=='ObjectiveTrackerModuleTemplate' then
  f.Header=node('header',f);f.Header.height=26;f.Header.Text=node('font',f.Header);f.Header.MinimizeButton=node('button',f.Header)
  f.Header.PlayAddAnimation=function()end;f.Header.SetCollapsed=function()end
  f.Header:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
  f.ContentsFrame=node('contents',f)
  f.ContentsFrame:SetPoint("TOPLEFT",f.Header,"BOTTOMLEFT",0,0)
  f.ContentsFrame:SetPoint("RIGHT",f,"RIGHT",0,0)
 elseif template=='SearchBoxNineSliceTemplate' then
  f.clearButton=node('clear',f)
  f.clearButton:SetScript('OnClick',function()f:SetText('');f:ClearFocus()end)
 end
 return f
end
UIParent=node("ui");UIParent.left=0;UIParent.top=1000
InCombatLockdown=function()return combat end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
local function drain()
 local loops=0
 while #queue>0 do local q=queue;queue={};for _,f in ipairs(q)do f()end;loops=loops+1;assert(loops<20,"bucle de actualizacion") end
end
-- Native hooksecurefunc observes the call without replacing its result.
-- Preserve nil and multiple returns; AddBlock returns a capacity boolean.
local function pack(...)return {n=select('#',...),...}end
hooksecurefunc=function(o,k,f)
 local old=o[k]
 o[k]=function(...)
  local result=pack(old(...))
  f(...)
  return unpack(result,1,result.n)
 end
end
GameFontNormal={};NORMAL_FONT_COLOR={GetRGB=function()return 1,.82,0 end}
local function noop()end
CreateFromMixins=function(...)local o={};for i=1,select('#',...)do for k,v in pairs(select(i,...) or {})do o[k]=v end end;return o end
Mixin=function(target,source)for k,v in pairs(source)do target[k]=v end;return target end
local testedBuild=os.getenv('TQH_FOREVER_BUILD') or '71139'
assert(testedBuild=='71139' or testedBuild=='71309','unexpected test build')
GetBuildInfo=function()return '1.60.1',testedBuild,'',16001 end
tContains=function(a,v)for _,x in ipairs(a)do if x==v then return true end end return false end
tDeleteItem=function(a,v)for i,x in ipairs(a)do if x==v then table.remove(a,i);return end end end
EnumUtil={MakeEnum=function(...)local t={};for i=1,select('#',...)do t[select(i,...)]=i end;return t end}
Enum={QuestClassification={Campaign=9}}
ObjectiveTrackerSlidingMixin={EndSlide=function(self) self.slideInfo=nil end}
AutoQuestPopupTrackerMixin={AddAutoQuestObjectives=noop}
ObjectiveTrackerAnimLineMixin={};ObjectiveTrackerAnimLineState={Present=1,Completed=2,Completing=3,Faded=4}
TRACKER_HEADER_QUESTS='Misiones';QUEST_WATCH_QUEST_READY='Lista';OBJECTIVE_TRACKER_COLOR={Complete={}}
-- Execute the original dirty queue, including its pre-hook method capture.
RunNextFrame=function(f)C_Timer.After(0,f)end
assert(loadfile(reference..'/MixinUtil.lua'))()
EventRegistry={RegisterCallback=noop}
GenerateClosure=function(fn,obj,dirty)return function()fn(obj,dirty)end end
IsInInstance=function()return false,'none'end
GetMoney=function()return 0 end
GetNumQuestLeaderBoards=function()return 1 end
GetQuestLogLeaderBoard=function(_,index)return 'Objetivo '..index,'monster',false end
GetQuestLogCompletionText=function()return nil end
QuestMapFrame_GetFocusedQuestID=function()return 0 end
IsQuestSequenced=function()return false end
SetQuestTitleLevelAndDifficultyColor=function(id,title)return '['..id..'] '..title end
local logIndex,questAtIndex={},{}
local itemQuests={[2]=true,[4]=true}
QuestUtil={CanCreateQuestGroup=function()return false end,QuestShowsItemByIndex=function(i)return itemQuests[questAtIndex[i]]==true end}
C_SuperTrack={GetSuperTrackedQuestID=function()return 0 end}
EditModeManagerFrame={IsEditModeActive=function()return false end}
ManageFramePositions=noop
local ids,quests={},{}
for id=1,23 do
 ids[id]=id;logIndex[id]=id;questAtIndex[id]=id
 local q={title='Mision '..id,requiredMoney=0}
 function q:GetID()return id end
 function q:GetQuestLogIndex()return logIndex[id] end
 function q:IsComplete()return id==23 end
 function q:IsCalling()return false end
 function q:IsDisabledForSession()return false end
 function q:GetQuestClassification()return 0 end
 quests[id]=q
end
QuestCache={Get=function(_,id)return quests[id]end}
C_QuestLog={GetNumQuestWatches=function()return #ids end,GetQuestIDForQuestWatchIndex=function(i)return ids[i]end,
 GetNumQuestLogEntries=function()return 24 end,
 GetInfo=function(i)if i==1 then return {isHeader=true,title='Zona'}end;return {isHeader=false,questID=questAtIndex[i-1]}end,
 GetTitleForQuestID=function(id)return quests[id].title end,
 GetQuestDifficultyLevel=function(id)return id end,
 GetLogIndexForQuestID=function(id)return logIndex[id] end,
 GetQuestObjectives=function(id)return {{text='Objetivo '..id}}end,
 IsFailed=function()return false end,GetNextWaypointText=function()return nil end,GetTimeAllowed=function()return nil end,
 AddQuestWatch=function()watchWrites=watchWrites+1 end,RemoveQuestWatch=function()watchWrites=watchWrites+1 end}
local allocations,releases,clicks=0,0,0
local clickedQuest,tooltipQuest
local itemCharges={[2]=5,[4]=3}
C_QuestLog.GetQuestIDForLogIndex=function(index)return questAtIndex[index]end
GetQuestLogSpecialItemInfo=function(index)
 local id=questAtIndex[index]
 if itemQuests[id] then return 'item:'..id,id,itemCharges[id],false end
end
GetQuestLogSpecialItemCooldown=function()return 10,5,1 end
IsQuestLogSpecialItemInRange=function()return 1 end
UseQuestLogSpecialItem=function(index)clicks=clicks+1;clickedQuest=questAtIndex[index]end
IsModifiedClick=function()return false end
SetItemButtonTexture=noop;SetItemButtonCount=noop;SetItemButtonTextureVertexColor=noop
CooldownFrame_Set=function(self,start,duration,enable)self.start,self.duration,self.enable=start,duration,enable end
C_Minimap={IsInsideQuestBlob=function()return false end}
GameTooltip={SetOwner=noop,SetQuestLogSpecialItem=function(_,index)tooltipQuest=questAtIndex[index]end}
TOOLTIP_UPDATE_TIME=0.2
-- Execute the actual pinned native item mixin, not an imitation of its
-- SetUp/OnClick/OnUpdate/UpdateCooldown logic. The hardware APIs are mocks.
local sharedFile=assert(io.open(reference..'/Blizzard_ObjectiveTrackerShared.lua','r'))
local shared=sharedFile:read('*a');sharedFile:close()
local itemStart=assert(shared:find('QuestObjectiveItemButtonMixin = { };',1,true))
local itemEnd=assert(shared:find('QuestObjectiveFindGroupButtonMixin = { };',itemStart,true))
assert((loadstring or load)(shared:sub(itemStart,itemEnd-1)))()
ObjectiveTrackerManager={AcquireFrame=function(_,module,template)
 allocations=allocations+1
 local b=node('native');b.template=template;b.usedLines={}
 if template=='QuestObjectiveItemButtonTemplate' or template=='TQHOwned_QuestObjectiveItemButtonTemplate' then
  Mixin(b,template=='QuestObjectiveItemButtonTemplate' and QuestObjectiveItemButtonMixin or TQHOwned_QuestObjectiveItemButtonMixin)
  b.Cooldown=node('cooldown',b);b.HotKey=node('font',b);b.Glow=node('texture',b);b.GlowAnim={}
  b:SetScript('OnClick',b.OnClick)
  return b,true
 end
 b.HeaderText=node('title',b);b.poiButton=node('poi',b);b.HeaderButton=node('button',b)
  b.poiButton:SetSize(poiWidth,poiHeight) -- parsed from the native POI template
 function b:AddRightEdgeFrame(settings,id)
  local item=self.parentModule:GetRightEdgeFrame(settings,id)
  item:ClearAllPoints();item:SetPoint('TOPRIGHT',self,'TOPRIGHT',0,0);item:SetUp(id);return item
 end
 function b:Init()end
 function b:Reset()self.used=false;self.height=0;self.ItemButton=nil end
 function b:SetHeader(t)self.HeaderText:SetText(t);self.height=24 end
 function b:GetExistingLine(k)return self.usedLines[k]end
 function b:AddObjective(k,t)
  self.height=self.height+28
  local line=self.usedLines[k] or {state=1,Text=node('text',self),Icon=node('texture',self),SetState=function(l,v)l.state=v end}
  line.Text:SetText(t);self.usedLines[k]=line;return line
 end
 function b:ForEachUsedLine(fn)for k,l in pairs(self.usedLines)do fn(l,k)end end
 function b:SetPOIInfo(id,complete)self.poiButton.questID=id;self.poiButton.complete=complete end
 function b:OnLayout()self.poiButton:SetPoint('TOPRIGHT',self.HeaderText,'TOPLEFT',poiX,poiY)end
 function b:Free()self:Hide()end
 return b,true
end,ReleaseFrame=function(_,f)releases=releases+1;f:Hide()end,map={}}
function ObjectiveTrackerManager:GetContainerForModule(m)return self.map[m]end
function ObjectiveTrackerManager:SetModuleContainer(m,c)local old=self.map[m];if old then old:RemoveModule(m)end;self.map[m]=c;c:AddModule(m)end
assert(loadfile(reference..'/Blizzard_ObjectiveTrackerModule.lua'))()
assert(loadfile(reference..'/Blizzard_QuestObjectiveTracker.lua'))()
assert(loadfile(reference..'/Blizzard_ObjectiveTrackerContainer.lua'))()
local function mix(target,source)for k,v in pairs(source)do if target[k]==nil then target[k]=v end end end
local ui=node('ui');ui.top=1000;ui.height=1000
local container=node('container',ui);mix(container,ObjectiveTrackerContainerMixin)
container.height=800;container.top=900;container.left=2515;container.width=260
container.clamped=true;container.clamp={-3,4,5,-6}
container:OnLoad()
container.topModulePadding=38;container.bottomModulePadding=10;container.moduleSpacing=10
container.topPaddingProviders={};container.modules={};container.NineSlice=node('background',container)
container.IsInDefaultPosition=function()return false end
container:SetScript('OnSizeChanged',container.OnSizeChanged)
local tracker=node('tracker',container);tracker.width=260;mix(tracker,QuestObjectiveTrackerMixin)
tracker.Header=node('header',tracker);tracker.Header.width=260;tracker.Header.Text=node('font');tracker.Header.MinimizeButton=node('button')
tracker.Header.PlayAddAnimation=noop;tracker.Header.SetCollapsed=noop;tracker.Header.height=26
tracker.Header:SetPoint("TOPLEFT",tracker,"TOPLEFT",0,0)
tracker.ContentsFrame=node('contents',tracker);tracker.ContentsFrame.width=260
tracker.ContentsFrame:SetPoint('TOPLEFT',tracker,'TOPLEFT',0,-26)
tracker.parentContainer=container;tracker.usedBlocks={};tracker.uiOrder=2
container.modules={tracker};_G.QuestObjectiveTracker=tracker;ObjectiveTrackerManager.map[tracker]=container
for _,e in ipairs(tracker.events)do tracker:RegisterEvent(e)end
container:Update()
local function nativeCount(m)local n=0;for _,id in ipairs(ids)do local b=m:GetExistingBlock(id);if b and b.used then n=n+1 end end;return n end
assert(nativeCount(tracker)>0 and nativeCount(tracker)<23,'native reference truncates')
-- Keep the real native fixture separate; presentation must never change it.
local stockTracker,stockContainer,stockManager=tracker,container,ObjectiveTrackerManager
local stockMethods={};for k,v in pairs(stockTracker) do stockMethods[k]=v end
local stockContentsParent=stockTracker.ContentsFrame:GetParent()
local stockWrites=stockTracker.writes
if not enumerationPrototype then
 TQHOwned_OBJECTIVE_TRACKER_COLOR=OBJECTIVE_TRACKER_COLOR
 TQHOwned_ObjectiveTrackerSlidingMixin=ObjectiveTrackerSlidingMixin
 TQHOwned_AutoQuestPopupTrackerMixin=AutoQuestPopupTrackerMixin
 TQHOwned_ObjectiveTrackerAnimLineMixin=ObjectiveTrackerAnimLineMixin
 TQHOwned_ObjectiveTrackerAnimLineState=ObjectiveTrackerAnimLineState
 -- Execute the actual independent source, including its private manager references.
 assert(loadfile(root..'/OwnedTracker/Blizzard_ObjectiveTrackerModule.lua'))()
 assert(loadfile(root..'/OwnedTracker/Blizzard_QuestObjectiveTracker.lua'))()
 TQHOwned_QuestCache={Get=function(_,id)return quests[id]end}
 local itemCode=shared:sub(itemStart,itemEnd-1):gsub('QuestObjectiveItemButtonMixin','TQHOwned_QuestObjectiveItemButtonMixin'):gsub('QuestObjectiveTracker','TQHOwned_QuestObjectiveTracker')
 assert((loadstring or load)(itemCode))()
 TQHOwned_ObjectiveTrackerManager={AcquireFrame=stockManager.AcquireFrame,ReleaseFrame=stockManager.ReleaseFrame,map={}}
 TQHOwned_ObjectiveTrackerManager.GetContainerForModule=stockManager.GetContainerForModule
 TQHOwned_ObjectiveTrackerManager.SetModuleContainer=stockManager.SetModuleContainer
 container=node('owned-container',ui);mix(container,ObjectiveTrackerContainerMixin)
 container.height=800;container.top=900;container.left=2515;container.width=260
 container:OnLoad();container.topModulePadding=38;container.bottomModulePadding=10;container.moduleSpacing=10
 container.topPaddingProviders={};container.modules={};container.NineSlice=node('background',container)
 container.IsInDefaultPosition=function()return false end
 container:SetScript('OnSizeChanged',container.OnSizeChanged)
 tracker=CreateFrame('Frame',nil,container,'ObjectiveTrackerModuleTemplate')
 Mixin(tracker,TQHOwned_QuestObjectiveTrackerMixin);tracker.width=260;tracker.uiOrder=2;tracker.usedBlocks={}
 TQHOwned_QuestObjectiveTracker=tracker
 TQHOwned_ObjectiveTrackerManager:SetModuleContainer(tracker,container)
 for _,e in ipairs(tracker.events)do tracker:RegisterEvent(e)end
 container:Update()
end
local originals={};for _,k in ipairs({'EnumQuestWatchData','BuildQuestWatchInfos','UpdateSingle','CanFitBlock','GetBlock'})do originals[k]=tracker[k]end
local originalMethods={}
for _,k in ipairs({'Update','BeginLayout','EndLayout','LayoutContents','CanFitBlock','EnumQuestWatchData','BuildQuestWatchInfos','FreeBlock','UpdateSingle','GetBlock','MarkDirty'}) do
 originalMethods[k]=tracker[k]
end
-- Third-party adapters attach to the native global instance, not to an
-- addon-private pointer. This reproduces the observable AddBlock/Sweep
-- contract used by Spoken, without copying its code.
local originalContent,originalHeader=tracker.ContentsFrame,tracker.Header
local originalWidth=originalContent:GetWidth()
local nativeContentLeft=originalContent:GetLeft()
local beforeHooks,afterHooks,playControls={}, {}, {}
local originalHeaderExtension=node("external-header-control",originalHeader)
hooksecurefunc(tracker,"AddBlock",function(_,block)
 if type(block.id)=="number" then
  beforeHooks[block]=block.id
  -- Same generic contract as Spoken: third-party child follows the
  -- original block's native right edge; do not copy addon code.
  if not playControls[block] then playControls[block]=node("external-play",block) end
  local control=playControls[block]
  control:SetSize(14,14);control:ClearAllPoints()
  local edge=block.ItemButton
  if edge then control:SetPoint("TOPRIGHT",edge,"BOTTOMRIGHT",0,-2)
  else control:SetPoint("TOPRIGHT",block,"TOPRIGHT",0,0) end
  control.questID=block.id
 end
end)
local opts={trackerNativeEngine=true,trackerZoneSections=true,trackerScrollBeta=true,trackerSearchButton=true,trackerSortMode='native'}
local ns={Config={Get=function(k)return opts[k]==true end,Settings=function()return opts end}}
if enumerationPrototype then
 local originalUpdate=tracker.Update
 local originalParent=tracker.ContentsFrame:GetParent()
 local headerExtension=node("external-header-control",tracker.Header)
 local enumBefore,enumAfter=0,0
 hooksecurefunc(tracker,"EnumQuestWatchData",function()enumBefore=enumBefore+1 end)
 local probe=assert(loadfile(root..'/../experiments/NativeEnumerationProbe.lua'))()
 local mode="descending"
 local state=assert(probe.Install(tracker,function(quests)
  if mode=="invalid" then return {quests[1],quests[1]} end
  if mode=="error" then error("planner failed") end
  table.sort(quests,function(a,b)
   if mode=="descending" then return a:GetID()>b:GetID() end
   return a:GetID()<b:GetID()
  end)
  return quests
 end))
 -- Mimic a second addon registering after activation. Neither hook belongs
 -- to the probe; they must observe the original live module.
 hooksecurefunc(tracker,"EnumQuestWatchData",function()enumAfter=enumAfter+1 end)
 hooksecurefunc(tracker,"AddBlock",function(_,block)
  if type(block.id)=="number" then afterHooks[block]=block.id end
 end)
 local function refresh()
  tracker:MarkDirty();drain()
  assert((enumerationPrototype and _G.QuestObjectiveTracker or TQHOwned_QuestObjectiveTracker)==tracker and container:HasModule(tracker))
  assert(tracker:IsEventRegistered("QUEST_LOG_UPDATE") and tracker:IsEventRegistered("QUEST_WATCH_LIST_CHANGED"))
  assert(tracker.Header==originalHeader and tracker.ContentsFrame==originalContent)
  assert(tracker.ContentsFrame:GetParent()==originalParent and tracker.ContentsFrame:GetWidth()==originalWidth)
  assert(headerExtension:GetParent()==originalHeader and headerExtension:IsShown())
  assert(tracker.Update==originalUpdate and tracker.UpdateSingle==originals.UpdateSingle
   and tracker.GetBlock==originals.GetBlock and tracker.CanFitBlock==originals.CanFitBlock)
  local b=tracker.firstBlock;local count=0
  while b do
   assert(tracker:GetExistingBlock(b.id)==b and b.used)
   assert(beforeHooks[b]==b.id and afterHooks[b]==b.id,"external hook missed a live block")
   count=count+1;b=b.nextBlock
  end
  assert(count>0 and count<23,"native capacity changed during enumeration proof")
 end
 refresh()
 assert(tracker.firstBlock.id==23 and state.reason=="ordered")
 assert(enumBefore>0 and enumAfter>0)
 mode="invalid";refresh();assert(tracker.firstBlock.id==1 and state.reason=="native-order-invalid-plan")
 mode="error";refresh();assert(tracker.firstBlock.id==1 and state.reason=="native-order-invalid-plan")
 mode="ascending";refresh()
 local item=assert(tracker:GetExistingBlock(2).ItemButton)
 local click=item:GetScript("OnClick")
 assert(click==(enumerationPrototype and QuestObjectiveItemButtonMixin.OnClick or TQHOwned_QuestObjectiveItemButtonMixin.OnClick) and item:GetAttribute("questID")==2)
 click(item);assert(clickedQuest==2)
 item:OnEnter();assert(tooltipQuest==2)
 -- Native combat enumeration, including log-index changes, is never deferred.
 combat=true;mode="descending"
 logIndex[2],logIndex[4]=4,2;questAtIndex[2],questAtIndex[4]=4,2
 refresh();assert(tracker.firstBlock.id==1)
 local rebound=assert(tracker:GetExistingBlock(2).ItemButton)
 assert(rebound:GetAttribute("questID")==2 and rebound:GetAttribute("questLogIndex")==4)
 rebound:GetScript("OnClick")(rebound);assert(clickedQuest==2)
 combat=false;refresh();assert(tracker.firstBlock.id==23)
 local before=enumAfter
 state.Disable();refresh();assert(tracker.firstBlock.id==1 and enumAfter>before)
 assert(watchWrites==0,"prototype mutated native watch membership")
 print("OK OFFLINE prototype: original identity, pre/post hooks, native capacity, item index rebind, invalid-plan recovery; live taint NOT tested")
 return
end
for _,file in ipairs({'QuestHelper_TrackerSort.lua','QuestHelper_NativeLayoutPlan.lua','QuestHelper_NativeTracker.lua','QuestHelper_NativeCapacity.lua','QuestHelper_TrackerZones.lua'})do assert(loadfile(root..'/'..file))('addon',ns)end
local E,Z=ns.NativeTracker,ns.TrackerZones
Z.Initialize()
local ev;for _,f in ipairs(frames)do if f.scripts.OnEvent then ev=f end end
assert(ev);ev.scripts.OnEvent(ev,'PLAYER_ENTERING_WORLD');drain()
local active=assert(E.GetActive(),E.GetReason())
local function checkNativeUnchanged()
 assert(_G.QuestObjectiveTracker==stockTracker and ObjectiveTrackerManager==stockManager)
 assert(stockTracker.ContentsFrame:GetParent()==stockContentsParent and stockTracker.writes==stockWrites)
 for key,value in pairs(stockMethods) do assert(stockTracker[key]==value,'native changed: '..key) end
 for key in pairs(stockTracker) do assert(stockMethods[key]~=nil,'new native field: '..key) end
 assert(stockContainer:HasModule(stockTracker))
 print('PASS native methods, fields, geometry, registration and manager unchanged')
end
if methodIdentityContract then checkNativeUnchanged() end
if identityContract then
 local failures=0
 local function check(id,ok)
  print((ok and "PASS " or "FAIL ")..id)
  if not ok then failures=failures+1 end
 end
 hooksecurefunc(tracker,"AddBlock",function(_,block)
  if type(block.id)=="number" then afterHooks[block]=block.id end
 end)
 active:MarkDirty();drain()
 check("NATIVE-01 original module instance draws the live rows",active==tracker and (enumerationPrototype and _G.QuestObjectiveTracker or TQHOwned_QuestObjectiveTracker)==tracker)
 check("NATIVE-02 original module remains registered",container:HasModule(tracker))
 check("NATIVE-03 original quest events remain registered",tracker:IsEventRegistered("QUEST_LOG_UPDATE") and tracker:IsEventRegistered("QUEST_WATCH_LIST_CHANGED"))
 check("NATIVE-04 original header and content identities retained",active.Header==originalHeader and active.ContentsFrame==originalContent)
 check("NATIVE-05 original content width retained",active.ContentsFrame:GetWidth()==originalWidth)
 local allBefore,allAfter,allSweep,seen=true,true,true,0
 for _,id in ipairs(ids) do
  local block=active:GetExistingBlock(id)
  if block and block.used then
   seen=seen+1
   allBefore=allBefore and beforeHooks[block]==id
   allAfter=allAfter and afterHooks[block]==id
   allSweep=allSweep and tracker:GetExistingBlock(id)==block
  end
 end
 check("ADDON-01 hooks installed before activation see live rows",seen>0 and allBefore)
 check("ADDON-02 hooks installed after activation see live rows",seen>0 and allAfter)
 check("ADDON-03 global block lookup finds the same rendered rows",seen>0 and allSweep)
 -- Analytic horizontal boundary check using the exact pinned native
 -- offsets and base POI template dimensions; the frame mock is not a
 -- rendering engine and cannot model the actual clipping/hit-test.
 local nativePOILeft=tracker.blockOffsetX-7-20
 local scroll=active.tqhScroll
 local leftInset=scroll and active.ContentsFrame:GetLeft()-scroll:GetLeft()
 check("GEOM-01 base POI hitbox fits horizontal clipping rectangle",
     not scroll or (type(leftInset)=="number" and leftInset+nativePOILeft>=0))
 local nativePOIArtLeft=tracker.blockOffsetX-7-10-16
 check("GEOM-02 normal 32-unit POI artwork fits clipping rectangle",
     not scroll or (type(leftInset)=="number" and leftInset+nativePOIArtLeft>=0))
 local nativePOIGlowLeft=tracker.blockOffsetX-7-10-25
 check("GEOM-03 native 50-unit POI glow fits horizontal clipping rectangle",
     not scroll or (type(leftInset)=="number" and leftInset+nativePOIGlowLeft>=0))
 check("GEOM-04 original content left coordinate retained",active.ContentsFrame:GetLeft()==nativeContentLeft)
 local rightBleed=scroll and scroll:GetRight()-active.ContentsFrame:GetRight()
 check("GEOM-05 right edge of native item artwork/count fits clipping rectangle",
     not scroll or (type(rightBleed)=="number" and rightBleed>=16))
 check("ADDON-04 original header child remains attached and visible",
     originalHeaderExtension:GetParent()==originalHeader and originalHeaderExtension:IsShown())
 local externalOK=true
 for _,id in ipairs(ids) do
  local b=active:GetExistingBlock(id)
  if b and b.used then
   local c=playControls[b]
   externalOK=externalOK and b.parentModule==tracker and c and c:GetParent()==b and c.questID==id
  end
 end
 check("ADDON-05 actual row children and menu parent identity retained",externalOK)
 assert(failures==0,("native compatibility contract: %d violations"):format(failures))
 checkNativeUnchanged()
 print("OK owned identity, adapter hooks and horizontal boundary contract; native unchanged")
 return
end
assert((enumerationPrototype and _G.QuestObjectiveTracker or TQHOwned_QuestObjectiveTracker)==tracker and active==tracker)
assert(container:HasModule(tracker) and tracker:IsEventRegistered('QUEST_LOG_UPDATE'))
assert(active.Header==originalHeader and active.ContentsFrame==originalContent)
assert(active.ContentsFrame:GetWidth()==originalWidth)
assert(active.UpdateSingle==originals.UpdateSingle and active.GetBlock==originals.GetBlock)
hooksecurefunc(tracker,"AddBlock",function(_,block)
 if type(block.id)=="number" then afterHooks[block]=block.id end
end)
active:MarkDirty();drain()
local function layout()
 local state=Z.GetDiagnosticState()
 assert(container:GetHeight()==800 and container:GetTop()==900)
 local endY=0
 for _,g in ipairs(state.geometry)do assert(g.y>=endY,'overlap');endY=g.y+g.height end
 assert(state.viewport<=container.height-38-10-26)
 return state
end
local state=layout();assert(state.native==23 and #state.auxiliary==1)
assert(state.auxiliary[1].frame.template=='TisteltiQuestHelperZoneBlockTemplate','synthetic row entered native shared template pool')
local function checkArrowColumn(row,poi,collapsed,padding)
 padding=padding or 0
 local arrow=assert(row.tqhArrow)
 local point,relative,relativePoint,x,y=arrow:GetPoint(1)
 assert(point=="TOPLEFT" and relative==row and relativePoint=="TOPLEFT" and x==0 and y==-padding,
  "native arrow must be inside the zone block, not offset from its title")
 local nativeLeft=active.blockOffsetX+poiX-poiWidth
 if poi then
  local pp,pr,prp,px=poi:GetPoint(1)
  assert(pp=="TOPRIGHT" and prp=="TOPLEFT" and poi.width==poiWidth and px==poiX)
 end
 -- Read the actual native block anchor, not merely the offset field.
 local leftAnchor=assert(row:Anchor("LEFT"))
 assert(row.offsetX==nativeLeft and leftAnchor[4]==nativeLeft,
  "whole zone block must start at the native POI left edge")
 local tp,tr,tp2,tx,ty=row.HeaderText:GetPoint(1)
 assert(tp=="TOPLEFT" and tr==arrow and tp2=="TOPRIGHT" and tx==nativeGap and ty==0,
  "zone title must follow the arrow in the same row")
 assert(arrow.width==arrowW and arrow.height==arrowH and arrow.texture==arrowTexture,
  "disclosure artwork or size is not the native menu arrow")
 assert(arrow.rotation==-(collapsed and 0 or math.pi/2),"native arrow orientation incorrect")
 local hp,hr,hrp,hx,hy=row.HeaderButton:GetPoint(1)
 assert(hp=="TOPLEFT" and hr==arrow and hrp=="TOPLEFT" and hx==0 and hy==0,
  "zone arrow is outside the clickable header")
 local r,g,b=active.Header.Text:GetTextColor()
 local tr,tg,tb,ta=row.HeaderText:GetTextColor()
 local ar,ag,ab,aa=unpack(arrow.vertexColor)
 assert(tr==r and tg==g and tb==b and ta==1,"zone title color differs from native header")
 assert(ar==r and ag==g and ab==b and aa==1,"zone arrow color differs from native header")
end
checkArrowColumn(state.auxiliary[1].frame,assert(active:GetExistingBlock(2).poiButton),false)
for _,id in ipairs(ids)do
 local b=active:GetExistingBlock(id)
 assert(b:GetScript('OnMouseWheel')==nil and b:IsMouseClickEnabled()==nil,'native pooled row input was changed')
 assert(beforeHooks[b]==id and afterHooks[b]==id,'third-party AddBlock observer missed original row')
 local c=assert(playControls[b]);assert(c:GetParent()==b and c.questID==id and b.parentModule==tracker)
end
local item=assert(active:GetExistingBlock(2).ItemButton)
local click=item:GetScript('OnClick');assert(click==(enumerationPrototype and QuestObjectiveItemButtonMixin.OnClick or TQHOwned_QuestObjectiveItemButtonMixin.OnClick) and item:GetAttribute('questID')==2)
local play=assert(playControls[active:GetExistingBlock(2)])
local _,edge,point=play:GetPoint(1)
assert(edge==item and point=="BOTTOMRIGHT",'third-party control lost native item anchor')
click(item);assert(clicks==1 and clickedQuest==2)
item:OnEnter();assert(tooltipQuest==2)
item:OnEvent('BAG_UPDATE_COOLDOWN');assert(item.Cooldown.duration==5)
itemCharges[2]=4
item:OnUpdate(1);drain()
assert(item.charges==4,'original global dirty notification failed to refresh charges')
for i=1,100 do E.Scroll(-1)end
assert(active.tqhScroll:GetVerticalScroll()==state.contentHeight-state.viewport)
for i=1,100 do E.Scroll(1)end
assert(active.tqhScroll:GetVerticalScroll()==0)
local before=allocations
for i=1,30 do container:Update();layout();drain() end
assert(allocations==before,'native pool grew in stable layout')
assert(item:GetScript('OnClick')==click)
combat=true;active:MarkDirty();drain();assert(item:IsShown());click(item);assert(clicks==2 and clickedQuest==2)
-- An unrelated protected child must not suppress the original native refresh.
-- Actual protected item writes are not emulated as proof of hardware security.
local unrelated=node('external-protected-control',active.Header);unrelated.protected=true
active:MarkDirty();drain()
assert(active:GetExistingBlock(2).ItemButton:GetAttribute('questID')==2)
combat=false;unrelated.protected=false;ev.scripts.OnEvent(ev,'PLAYER_REGEN_ENABLED');drain()
-- Reassign native log indices while keeping watch identities stable.
-- The original item action must be rebound by the native layout pass.
logIndex[2],logIndex[4]=4,2;questAtIndex[2],questAtIndex[4]=4,2
combat=true;active:MarkDirty();drain()
local rebound=assert(active:GetExistingBlock(2).ItemButton)
assert(rebound:GetAttribute('questID')==2 and rebound:GetAttribute('questLogIndex')==4)
rebound:GetScript('OnClick')(rebound);assert(clickedQuest==2,"stale item action after quest index swap")
combat=false;ev.scripts.OnEvent(ev,'PLAYER_REGEN_ENABLED');drain()
-- Recycling when a watched quest disappears and returns.
table.remove(ids,2);ev.scripts.OnEvent(ev,'QUEST_WATCH_LIST_CHANGED');active:MarkDirty();drain()
assert(not active:GetExistingBlock(2),"removed watch remained in native pool")
assert(not rebound:IsShown(),"released item remained visible")
table.insert(ids,2,2);ev.scripts.OnEvent(ev,'QUEST_WATCH_LIST_CHANGED');active:MarkDirty();drain()
local restored=assert(active:GetExistingBlock(2).ItemButton)
restored:GetScript('OnClick')(restored);assert(clickedQuest==2)
Z.ToggleZone('Zona');drain();assert(layout().native==0)
-- Folding and unfolding reuse the same disclosure column.
local foldedHeading=assert(layout().auxiliary[1].frame)
checkArrowColumn(foldedHeading,nil,true)
-- Native module inset may change, and the zone must follow it even
-- without a currently visible quest from which to copy an anchor.
local previousInset=active.blockOffsetX
active.blockOffsetX=previousInset+5
active:MarkDirty();drain()
checkArrowColumn(assert(layout().auxiliary[1].frame),nil,true)
active.blockOffsetX=previousInset
active:MarkDirty();drain()
checkArrowColumn(assert(layout().auxiliary[1].frame),nil,true)
Z.ToggleZone('Zona');drain();assert(layout().native==23)
checkArrowColumn(layout().auxiliary[1].frame,assert(active:GetExistingBlock(2).poiButton),false)
local search;for _,f in ipairs(frames)do if f.kind=='EditBox'then search=f end end
assert(search);search:SetText('Mision 12');drain()
assert(layout().native==1 and layout().geometry[1].id==12)
search:SetText('not found');drain();assert(layout().native==0 and #layout().auxiliary==1)
local empty=assert(layout().auxiliary[1].frame)
assert(empty.template=="TisteltiQuestHelperEmptyBlockTemplate" and not empty.tqhArrow,
 "empty search must not reuse a zone block")
search:SetText('');drain();assert(layout().native==23)
-- A search must reveal a match inside a folded zone without losing its fold state.
Z.ToggleZone('Zona');drain();assert(layout().native==0)
search:SetText('Mision 12');drain();assert(layout().native==1)
search:SetText('');drain();assert(layout().native==0)
Z.ToggleZone('Zona');drain();assert(layout().native==23)
for _,mode in ipairs({'native','level_asc','level_desc','name','zone','zone_level_asc','zone_level_desc'})do
 opts.trackerSortMode=mode;Z.RefreshSettings('trackerSortMode');drain()
 local state=layout();assert(state.native==23)
 for i=1,100 do E.Scroll(-1)end
 assert(active.tqhScroll:GetVerticalScroll()==state.contentHeight-state.viewport)
 search:SetText('Mision 12');drain();assert(layout().native==1 and active.tqhScroll:GetVerticalScroll()==0)
 search:SetText('');drain()
end
-- Multiple zones: validate actual owned row padding and native height
-- accounting. Folded consecutive headers must not acquire extra space.
local originalGetInfo,originalGetNum=C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries
C_QuestLog.GetNumQuestLogEntries=function()return 25 end
C_QuestLog.GetInfo=function(i)
 if i==1 then return {isHeader=true,title="Zona A"} end
 if i==13 then return {isHeader=true,title="Zona B"} end
 return {isHeader=false,questID=questAtIndex[i-(i>13 and 2 or 1)]}
end
opts.trackerSortMode="native"
local function zonesChanged()
 ev.scripts.OnEvent(ev,'QUEST_LOG_UPDATE');active:MarkDirty();drain()
end
zonesChanged()
local function headers()
 local first,second
 for _,a in ipairs(layout().auxiliary)do
  if a.frame.tqhZone=="Zona A" then first=a.frame
  elseif a.frame.tqhZone=="Zona B" then second=a.frame end
 end
 return assert(first),assert(second)
end
local first,second=headers()
local gap=math.max(0,-active.fromBlockOffsetY/2)
assert(gap>0)
checkArrowColumn(first,nil,false,0)
checkArrowColumn(second,nil,false,gap)
assert(first.tqhTopPadding==0 and second.tqhTopPadding==gap)
assert(second:GetHeight()==first:GetHeight()+gap,"zone padding not included in native row height")
local previous=active.firstBlock
while previous and previous.nextBlock~=second do previous=previous.nextBlock end
assert(previous and type(previous.id)=="number","second zone must follow a quest")
assert(previous:GetBottom()-second.tqhArrow:GetTop()==-active.fromBlockOffsetY+gap,
 "visible gap between previous quest and zone header incorrect")
Z.ToggleZone("Zona A");drain()
first,second=headers()
checkArrowColumn(first,nil,true,0)
checkArrowColumn(second,nil,false,0)
assert(second:GetHeight()==first:GetHeight(),"folded adjacent zones must retain native spacing")
Z.ToggleZone("Zona A");drain()
first,second=headers()
checkArrowColumn(second,nil,false,gap)
C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries=originalGetInfo,originalGetNum
zonesChanged();assert(layout().native==23 and #layout().auxiliary==1)
-- Integrated native-derived profession scroll, same original container.
-- Native profession layout and header-click method are real; recipe data and hardware APIs are mocks.
local recipeCount=25
local openedRecipe
PROFESSIONS_TRACKER_HEADER_PROFESSION='Profesiones'
PROFESSIONS_TRACKER_REAGENT_FORMAT='%s %s'
PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT='%d/%d'
PROFESSIONS_TRACKER_REAGENT_RANGE_FORMAT='%d-%d'
OBJECTIVE_TRACKER_COLOR.Normal={}
NegateIf=function(value,flag)return flag and -value or value end
ContinuableContainer={Create=function()
 return {Cancel=noop,AddContinuable=noop,ContinueOnLoad=function(_,callback)callback();return true end}
end}
Item={CreateFromItemID=function(_,id)return {GetItemName=function()return 'Material '..id end}end}
local reagentSlot={reagents={{itemID=9001}},IsVariableQuantityReagent=function()return false end,
 GetQuantityRequired=function()return 5 end}
ProfessionsUtil={
 CreateRecipeReagentsForAllBasicReagents=function()return {{itemID=9001}}end,
 GetRecipeSchematic=function(id)return {name='Receta '..id,reagentSlotSchematics={reagentSlot}}end,
 IsReagentSlotRequired=function()return true end,
 IsReagentSlotModifyingRequired=function()return false end,
 IsReagentSlotBasicRequired=function()return true end,
 AccumulateReagentsInPossession=function()return 2 end,
}
ProfessionsFrame={}
C_TradeSkillUI={
 GetRecipesTracked=function(recraft)local a={};if not recraft then for i=1,recipeCount do a[i]=i end end;return a end,
 IsRecipeProfessionLearned=function()return true end,
 OpenRecipe=function(id)openedRecipe=id end,
}
assert(loadfile(root..'/OwnedTracker/Blizzard_ProfessionsRecipeTracker.lua'))()
local nativeProf=TQHOwned_ProfessionsRecipeTrackerMixin
local prof=CreateFrame('Frame',nil,container,'ObjectiveTrackerModuleTemplate')
Mixin(prof,nativeProf);prof.uiOrder=3;prof.usedBlocks={}
TQHOwned_ProfessionsRecipeTracker=prof
TQHOwned_ObjectiveTrackerManager:SetModuleContainer(prof,container)
local originalProfessionMethods={}
for _,key in ipairs({'Update','BeginLayout','EndLayout','LayoutContents','CanFitBlock','FreeBlock','GetBlock','MarkDirty','OnBlockHeaderClick'}) do
 originalProfessionMethods[key]=prof[key]
end
E.Recover(true)
local p=assert(E.GetActiveProfession(),E.GetProfessionReason())
assert(p==prof and TQHOwned_ProfessionsRecipeTracker==prof and container:HasModule(prof))
local recipeHeaderControl=node("external-recipe-search",prof.Header)
assert(recipeHeaderControl:GetParent()==p.Header and recipeHeaderControl:IsShown())
assert(loadfile(root..'/QuestHelper_TrackerAccordion.lua'))('addon',ns)
ns.TrackerAccordion.Initialize(true)
drain()
assert(p:IsCollapsed() and not active:IsCollapsed(),'initial accordion did not prioritize quests')
local function checkTogether()
 assert(active:GetContentsHeight()+p:GetContentsHeight()+container.moduleSpacing
    <=container:GetHeight()-container.topModulePadding,'combined modules exceed native budget')
end
checkTogether()
p:SetCollapsed(false);drain()
assert(active:IsCollapsed() and not p:IsCollapsed())
assert(p:GetExistingBlock(25) and p:GetExistingBlock(25).used,'last profession row inaccessible')
assert(p.OnBlockHeaderClick==nativeProf.OnBlockHeaderClick,'recipe header callback replaced')
p:OnBlockHeaderClick(p:GetExistingBlock(25),'LeftButton');assert(openedRecipe==25)
assert(p:GetExistingBlock(25).usedLines[1].Text:GetText():find('2/5',1,true),'native reagent row not rendered')
for i=1,100 do E.Scroll(-1,p)end
assert(p.tqhScroll:GetVerticalScroll()==p.tqhFull-p.tqhViewport)
assert(p.tqhViewport>0 and p.tqhFull>p.tqhViewport)
checkTogether()
active:SetCollapsed(false);drain()
assert(p:IsCollapsed() and not active:IsCollapsed())
checkTogether()
container:SetHeight(500);drain();checkTogether()
p:SetCollapsed(false);drain();checkTogether()
assert(p:GetExistingBlock(25).used and p.tqhViewport>0)
container:SetHeight(800);drain();checkTogether()
combat=true;active:SetCollapsed(false);drain()
assert(p:IsCollapsed() and not active:IsCollapsed(),'safe combat accordion failed')
combat=false;ev.scripts.OnEvent(ev,'PLAYER_REGEN_ENABLED');drain()
assert(recipeHeaderControl:GetParent()==prof.Header and recipeHeaderControl:IsShown())
opts.trackerScrollBeta=false;Z.RefreshSettings('trackerScrollBeta');drain()
assert(not active.tqhScroll and not p.tqhScroll and tracker.ContentsFrame:GetParent()==tracker)
opts.trackerScrollBeta=true;Z.RefreshSettings('trackerScrollBeta');drain()
assert(active.tqhScroll and p.tqhScroll and tracker.ContentsFrame:GetWidth()==originalWidth)
opts.trackerNativeEngine=false;Z.RefreshSettings('trackerNativeEngine');drain()
assert(E.GetActive()==nil and E.GetActiveProfession()==nil)
assert(container:HasModule(tracker) and container:HasModule(prof))
assert(tracker:IsEventRegistered('QUEST_LOG_UPDATE') and prof:IsEventRegistered('TRACKED_RECIPE_UPDATE'))
assert(tracker.ContentsFrame:GetParent()==tracker and tracker.ContentsFrame:GetWidth()==originalWidth)
assert(tracker.Header==originalHeader and tracker.ContentsFrame==originalContent)
local countAfter=0
for _,id in ipairs(ids) do local b=tracker:GetExistingBlock(id);if b and b.used then countAfter=countAfter+1;assert(afterHooks[b]==id) end end
assert(countAfter>0 and countAfter<23,'native capacity not restored on disable')
assert(watchWrites==0)
-- The regular release keeps the exact compatibility gate.
local savedBuild=GetBuildInfo
GetBuildInfo=function()return '1.60.1','71140','',16001 end
assert(E.Attach()==false and E.GetReason()=="unreviewed-forever-build")
assert(E.GetActive()==nil and tracker.ContentsFrame:GetParent()==tracker)
GetBuildInfo=function()return '1.60.2',testedBuild,'',16001 end
assert(E.Attach()==false and E.GetReason()=="unreviewed-forever-build")
GetBuildInfo=function()return '1.60.1',testedBuild,'',16002 end
assert(E.Attach()==false and E.GetReason()=="unreviewed-forever-build")
assert(E.GetActive()==nil and tracker.ContentsFrame:GetParent()==tracker)
GetBuildInfo=savedBuild
checkNativeUnchanged()
print('OK independent Forever reference: native block chain, items, scroll, search, folding, combat deferral and restore')

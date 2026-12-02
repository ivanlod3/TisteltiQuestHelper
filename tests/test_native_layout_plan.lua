-- Native enumeration planner regressions. No frame or watch API is used.
local root=assert(arg[1])
local settings={trackerSortMode="native"}
local levels={[1]=20,[2]=10,[3]=30,[4]=20}
local names={[1]="Beta",[2]="Alfa",[3]="Gamma",[4]="Alfa"}
C_QuestLog={GetQuestDifficultyLevel=function(id)return levels[id]end,
 GetTitleForQuestID=function(id)return names[id]end,
 AddQuestWatch=function()error("watch mutation")end,
 RemoveQuestWatch=function()error("watch mutation")end}
CreateFrame=function()error("frame allocation in planner")end
local ns={Config={Settings=function()return settings end}}
assert(loadfile(root.."/QuestHelper_TrackerSort.lua"))("addon",ns)
assert(loadfile(root.."/QuestHelper_NativeLayoutPlan.lua"))("addon",ns)
local P=ns.NativeLayoutPlan
local zones={[1]="B",[2]="A",[3]="B",[4]="A"}
local input={}
for i=1,4 do local id=i;input[i]={quest={GetID=function()return id end},index=i,isTracked=true,actionMarker={id=id}} end
local function build(grouped,mode,extra)
 settings.trackerSortMode=mode
 local opt={grouped=grouped,needsZone=ns.TrackerSort.NeedsZone(),
 zone=function(id)return zones[id]end,order=ns.TrackerSort.Order,collapsed=function()return false end}
 for k,v in pairs(extra or {})do opt[k]=v end
 return P.Build(input,opt)
end
local function seq(plan)
 local out={}
 for _,row in ipairs(plan.rows)do
  if row.kind=="zone" then out[#out+1]="zone:"..row.zone
  elseif not row.hidden then
   assert(row.entry.info==input[row.entry.id] and row.entry.quest==input[row.entry.id].quest)
   out[#out+1]=tostring(row.entry.id)
  end
 end
 return table.concat(out,",")
end
local expectations={native="1,2,3,4",level_asc="2,4,1,3",level_desc="3,4,1,2",
 zone="2,4,1,3",zone_level_asc="2,4,1,3",zone_level_desc="4,2,3,1",name="2,4,1,3"}
for mode,expected in pairs(expectations) do
 local plan=assert(build(false,mode));assert(seq(plan)==expected,mode..":"..seq(plan))
 for i,info in ipairs(input)do assert(info.index==i and info.actionMarker.id==i and info.sortOriginal==nil)end
end
local plan=assert(build(true,"level_desc"))
assert(seq(plan)=="zone:A,4,2,zone:B,3,1")
plan=assert(build(true,"level_desc",{collapsed=function(z)return z=="A"end}))
assert(seq(plan)=="zone:A,zone:B,3,1")
local search=assert(build(true,"level_desc",{searching=true,matches=function(id)return id==2 end,collapsed=function()return true end}))
assert(seq(search)=="zone:A,2","search must reveal a match in a folded zone")
assert(seq(assert(build(true,"native",{searching=true,matches=function()return false end})))=="")
-- Sorting while a search is active must prime all watched quests, not only
-- its visible match. A restricted-state search clear uses the same comparator.
local warm=assert(build(true,"level_desc",{searching=true,matches=function(id)return id==2 end}))
assert(warm.matched==1)
local oldLevel,oldTitle=C_QuestLog.GetQuestDifficultyLevel,C_QuestLog.GetTitleForQuestID
C_QuestLog.GetQuestDifficultyLevel=function()error("restricted difficulty read")end
C_QuestLog.GetTitleForQuestID=function()error("restricted title read")end
local cached=assert(build(true,"level_desc",{order=function(entries,g)ns.TrackerSort.Order(entries,g,true)end}))
assert(seq(cached)=="zone:A,4,2,zone:B,3,1")
C_QuestLog.GetQuestDifficultyLevel,C_QuestLog.GetTitleForQuestID=oldLevel,oldTitle
local invalid,reason=build(true,"native",{searching=true,matches=function(id)if id==2 then return nil else return true end end})
assert(not invalid and reason=="unreadable-search")
invalid,reason=build(true,"native",{collapsed=function()return nil end})
assert(not invalid and reason=="unreadable-fold")
invalid,reason=P.Build({input[1],input[1]},{})
assert(not invalid and reason=="invalid-or-duplicate-id")
local got={}
local ok,status=P.Emit(plan,function()return false end,function(q,info)
 assert(q==info.quest);got[#got+1]=q:GetID();return true
end)
assert(ok and status=="flat-remainder" and table.concat(got,",")=="4,2,3,1","declined heading trapped a quest")
got={}
ok,status=P.Emit(plan,function()return true end,function(q)got[#got+1]=q:GetID();return false end)
assert(not ok and status=="native-capacity" and #got==1,"native capacity not respected")
-- Next generation is freshly constructed, not the previous presentation.
input[1]=nil;table.remove(input,1)
local nextPlan=assert(build(true,"native"))
assert(nextPlan.sourceCount==3 and plan.sourceCount==4)
print("OK native enumeration planning, all sort modes, folding, search, identity, native capacity and fresh generations")

local root=assert(arg[1])
CreateFrame=function()return {RegisterEvent=function()end,SetScript=function()end}end
local ns={}
assert(loadfile(root.."/QuestHelper_Announcements.lua"))("TisteltiUtils_QuestHelper",ns)
assert(ns.Config.Defaults().trackerNativeEngine==true)
local function init(settings)
 TisteltiQuestHelperDB=settings and {settings=settings} or nil
 ns.Config.Init()
 assert(ns.Config.Settings().trackerNativeEngineRevision==3)
 return ns.Config.Settings()
end
assert(init(nil).trackerNativeEngine==true)
local old=init({trackerZoneSections=false,trackerScrollBeta=false,trackerSortMode="zone_level_asc",markBaganator=true})
assert(old.trackerNativeEngine==true and old.trackerZoneSections==false and old.trackerScrollBeta==false)
assert(old.trackerSortMode=="zone_level_asc" and old.markBaganator)
assert(init({trackerNativeEngineRevision=1,trackerNativeEngine=false}).trackerNativeEngine==true)
assert(init({trackerNativeEngineRevision=2,trackerNativeEngine=true}).trackerNativeEngine==true)
assert(init({trackerNativeEngineRevision=2,trackerNativeEngine=false}).trackerNativeEngine==false)
local off=init({trackerNativeEngineRevision=3,trackerNativeEngine=false})
ns.Config.Init()
assert(ns.Config.Settings()==off and off.trackerNativeEngine==false)
assert(init({trackerNativeEngineRevision=3,trackerNativeEngine="bad"}).trackerNativeEngine==true)
print("OK 1.0 native engine default, stable migration and saved opt-out")

local root=assert(arg[1])
local combat,secret,gamepad=false,false,false
local build=os.getenv("TQH_FOREVER_BUILD") or "71309"
local version,interface="1.60.1",16001
GetBuildInfo=function()return version,build,"",interface end
InCombatLockdown=function()return combat end
C_Secrets={ShouldAurasBeSecret=function()return secret end}
InputUtil={IsGamepadUIEnabled=function()return gamepad end}
local function nativeModule()
 local original={}
 for _,k in ipairs({"Update","CanFitBlock","LayoutContents","EndLayout","FreeBlock","BuildQuestWatchInfos","EnumQuestWatchData","SetCollapsed","MarkDirty"}) do
  original[k]=function() error("addon entered native update chain: "..k) end
 end
 local proxy=setmetatable({},{
  __index=original,
  __newindex=function(_,k)error("addon wrote native field: "..k)end
 })
 return proxy,original
end
local q,qMethods=nativeModule()
local p,pMethods=nativeModule()
_G.QuestObjectiveTracker=q;_G.ProfessionsRecipeTracker=p
_G.ObjectiveTrackerManager=setmetatable({},{__index=function()error("addon accessed manager")end})
CreateFrame=function()error("addon created a native viewport")end
local ns={}
assert(loadfile(root.."/QuestHelper_NativeTracker.lua"))("addon",ns)
local E=ns.NativeTracker
local function stock()
 assert(E.GetActive()==nil and E.GetActiveProfession()==nil)
 assert(ns.ActiveTracker()==q and ns.ActiveProfessionTracker()==p)
 assert(not E.CanPresent() and not E.CanPresentModule(q) and not E.CanPresentModule(p))
 for k,v in pairs(qMethods)do assert(q[k]==v)end
 for k,v in pairs(pMethods)do assert(p[k]==v)end
 E.Request(true);E.Scroll(1,q)
end
for _,b in ipairs({"71139","71309"}) do
 build=b;assert(E.Recover(true)==false and E.GetReason()=="native-taint-quarantine");stock()
 combat=true;assert(not E.Attach() and E.GetReason()=="restricted-or-gamepad");stock();combat=false
 secret=true;assert(not E.Attach());stock();secret=false
 gamepad=true;assert(not E.Attach());stock();gamepad=false
 assert(E.Recover(false));stock()
end
build="71140";assert(not E.Attach() and E.GetReason()=="unreviewed-forever-build")
build="71309";interface=16002;assert(not E.Attach() and E.GetReason()=="unreviewed-forever-build")
interface=16001;version="1.60.2";assert(not E.Attach() and E.GetReason()=="unreviewed-forever-build")
stock()
print("OK quarantine: no native method replacements, native updates, manager access or viewport writes")

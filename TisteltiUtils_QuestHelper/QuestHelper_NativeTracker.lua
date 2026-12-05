-- WoW Forever 1.60.1: conservative containment of the 1.0.1 native update taint.
-- Do not assign methods, reparent native content, or mark Blizzard modules dirty.
-- A full reload is required after replacing 1.0.1. Preferences are preserved.
local _,ns=...
local Engine={}
ns.NativeTracker=Engine
local REVIEWED_BUILDS={["71139"]=true,["71309"]=true}
local reason="native-taint-quarantine"
local function read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(v)) then return v end
end
local function restricted()
    local fn=C_Secrets and C_Secrets.ShouldAurasBeSecret
    return (type(InCombatLockdown)=="function" and read(InCombatLockdown)~=false)
        or (type(fn)=="function" and read(fn)~=false)
end
function Engine.GetActive() return nil end
function Engine.GetActiveProfession() return nil end
function Engine.GetReason() return reason end
function Engine.GetProfessionReason() return reason end
function Engine.GetViewInfo() return nil end
function ns.ActiveTracker() return _G.QuestObjectiveTracker end
function ns.ActiveProfessionTracker() return _G.ProfessionsRecipeTracker end
function Engine.CanPresent() return false end
function Engine.CanPresentModule() return false end
function Engine.Attach()
    if restricted() or (InputUtil and type(InputUtil.IsGamepadUIEnabled)=="function" and read(InputUtil.IsGamepadUIEnabled)~=false) then
        reason="restricted-or-gamepad";return false
    end
    if type(GetBuildInfo)~="function" then reason="unreviewed-forever-build";return false end
    local ok,version,build,_,interface=pcall(GetBuildInfo)
    if not ok or (issecretvalue and (issecretvalue(version) or issecretvalue(build) or issecretvalue(interface)))
        or version~="1.60.1" or not REVIEWED_BUILDS[tostring(build)] or interface~=16001 then
        reason="unreviewed-forever-build";return false
    end
    reason="native-taint-quarantine"
    return false
end
function Engine.Detach() reason="native-taint-quarantine";return true end
function Engine.Request() end
function Engine.Scroll() end
function Engine.Recover(wanted)
    if not wanted then return Engine.Detach() end
    return Engine.Attach()
end

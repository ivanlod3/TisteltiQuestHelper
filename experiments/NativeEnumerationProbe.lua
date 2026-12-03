-- OFFLINE EXPERIMENT ONLY: not loaded by the addon TOC.
-- Tests the smallest plausible original-instance extension. A successful
-- Lua test does not establish that assigning a method is safe in WoW.
local Probe={}
local function public(v)
    return (not issecretvalue or not issecretvalue(v)) and v~=nil
        and (type(v)~="table" or not canaccesstable or canaccesstable(v))
end
local function read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and public(v) then return v end
end
local function restricted()
    if read(InCombatLockdown)~=false then return true end
    local secretCheck=C_Secrets and C_Secrets.ShouldAurasBeSecret
    return type(secretCheck)=="function" and read(secretCheck)~=false
end
local function validOrder(input,ordered)
    if not public(ordered) or type(ordered)~="table" or #ordered~=#input then return false end
    local seen={}
    for _,quest in ipairs(input) do
        if not public(quest) or type(quest)~="table" or seen[quest] then return false end
        seen[quest]=true
    end
    for _,quest in ipairs(ordered) do
        if not public(quest) or not seen[quest] then return false end
        seen[quest]=nil
    end
    return not next(seen)
end
function Probe.Install(module,order)
    if module~=_G.QuestObjectiveTracker or not public(module)
        or type(order)~="function" or restricted() then return nil,"not-eligible" end
    local previous=module.EnumQuestWatchData
    if type(previous)~="function" then return nil,"missing-method" end
    local state={enabled=true,reason="ready",previous=previous}
    -- Do not modify AddBlock, UpdateSingle, layout methods, geometry, event
    -- registration, frame pools, native item attributes or watch membership.
    -- The old enumeration (including hooks already installed) is still called.
    local function wrapper(self,callback)
        if self~=module or not state.enabled or restricted() then
            return previous(self,callback)
        end
        local quests={}
        previous(self,function(_,quest) quests[#quests+1]=quest;return true end)
        -- Pass a copy, so a failed ordering function cannot change fallback order.
        local candidate={}
        for i,quest in ipairs(quests) do candidate[i]=quest end
        local ok,ordered=pcall(order,candidate)
        if not ok or not validOrder(quests,ordered) then
            ordered=quests
            state.reason="native-order-invalid-plan"
        else
            state.reason="ordered"
        end
        for _,quest in ipairs(ordered) do if not callback(self,quest) then return end end
    end
    state.wrapper=wrapper
    module.EnumQuestWatchData=wrapper
    -- Disabling does not assign the method back: a later addon may have
    -- installed a hook. Reload is required to remove this experimental write.
    function state.Disable() state.enabled=false end
    return state
end
return Probe

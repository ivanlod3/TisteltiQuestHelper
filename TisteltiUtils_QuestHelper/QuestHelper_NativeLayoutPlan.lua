-- Native logical enumeration planner, loaded before the native-derived adapter.
-- Plan the native enumeration before the engine acquires/anchors any blocks.
-- No frames, watches, secure attributes, events or cached layout generations.
local _,ns=...
local Plan={}
ns.NativeLayoutPlan=Plan
local function readable(v)
    return (not issecretvalue or not issecretvalue(v)) and v~=nil
        and (type(v)~="table" or not canaccesstable or canaccesstable(v))
end
local function safe(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and readable(v) then return v end
end

-- Returns a fresh logical generation or nil + reason. On nil, the adapter
-- must enumerate the original native list, never a previous custom plan.
-- Each row retains the original native watch info and quest object identity.
function Plan.Build(infos,options)
    if not readable(infos) or type(infos)~="table" or type(options)~="table" then
        return nil,"unreadable-input"
    end
    local count=#infos
    if count>500 then return nil,"unexpected-count" end
    local grouped=options.grouped==true
    local searching=options.searching==true
    local entries,seen={},{}
    for i=1,count do
        local info=infos[i]
        if not readable(info) or type(info)~="table" or not readable(info.quest)
            or (type(info.quest)~="table" and type(info.quest)~="userdata") then return nil,"unreadable-info" end
        local quest=info.quest
        local id=safe(quest.GetID,quest)
        if type(id)~="number" or id<=0 or id~=math.floor(id) or seen[id] then
            return nil,"invalid-or-duplicate-id"
        end
        seen[id]=true
        local zone="Otras misiones"
        if grouped or options.needsZone then
            local value=safe(options.zone,id)
            if type(value)=="string" and value~="" then zone=value end
        end
        local matched=true
        if searching then
            matched=safe(options.matches,id,quest)
            if type(matched)~="boolean" then return nil,"unreadable-search" end
        end
        -- Sort the complete watch list first so cached metadata includes
        -- rows hidden by a search (which can be cleared during combat).
        entries[#entries+1]={id=id,quest=quest,info=info,zone=zone,original=i,matched=matched}
    end
    if options.order then
        local ok=pcall(options.order,entries,grouped)
        if not ok then return nil,"sort-failed" end
    end
    local rows,zone,matchedCount={},nil,0
    for _,entry in ipairs(entries) do
        if entry.matched then
        matchedCount=matchedCount+1
        if grouped and entry.zone~=zone then
            zone=entry.zone
            local collapsed=false
            if not searching and options.collapsed then
                local value=safe(options.collapsed,zone)
                if type(value)~="boolean" then return nil,"unreadable-fold" end
                collapsed=value
            end
            rows[#rows+1]={kind="zone",zone=zone,collapsed=collapsed}
        end
        local hidden=false
        if grouped and not searching and options.collapsed then
            local value=safe(options.collapsed,entry.zone)
            if type(value)~="boolean" then return nil,"unreadable-fold" end
            hidden=value
        end
        rows[#rows+1]={kind="quest",entry=entry,hidden=hidden}
        end
    end
    return {rows=rows,matched=matchedCount,sourceCount=count}
end

-- Adapter contract: native layout calls this exactly once in its enumeration.
-- A declined heading must not leave the remaining quests trapped under an
-- unrendered collapsed heading. Continue in a flat native order for the rest
-- of this generation. If a native quest callback stops, respect its capacity.
-- Callbacks must not make partial writes when returning false.
function Plan.Emit(plan,addHeading,addQuest)
    local flat=false
    for _,row in ipairs(plan.rows) do
        if row.kind=="zone" then
            if not flat and addHeading(row.zone,row.collapsed)~=true then flat=true end
        elseif flat or not row.hidden then
            if not addQuest(row.entry.quest,row.entry.info) then return false,"native-capacity" end
        end
    end
    return true,flat and "flat-remainder" or "complete"
end

-- Optional bounded presentation-only allowance for our zone headings.
-- Native capacity, watches and the container's dimensions remain untouched.
local _,ns=...
local H={}
ns.HeaderSpace=H
local KEY="TQHZoneHeaders"
local tracker,refresh,requested,writing
local siblings=setmetatable({}, {__mode="k"})
local parents=setmetatable({}, {__mode="k"})
local function readable(v)return not issecretvalue or not issecretvalue(v) end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and readable(v) then return v end
end
local function num(v)return readable(v) and type(v)=="number" and v==v and math.abs(v)<6000 end
local function unsafe()
    if safe(InCombatLockdown)~=false then return true end
    local check=C_Secrets and C_Secrets.ShouldAurasBeSecret
    return check~=nil and safe(check)~=false
end
function H.GetApplied(t)
    local mods=t and t.heightModifiers
    if not readable(mods) then return end
    if mods==nil then return 0 end
    if type(mods)~="table" then return end
    local v=mods[KEY]
    if not readable(v) then return end
    if v==nil then return 0 end
    if num(v) and v>=0 then return v end
end
local function target(t,wanted)
    if not num(wanted) or wanted<=0 or not t then return 0 end
    local parent=t.parentContainer
    if not parent or not parents[parent] or safe(t.IsCollapsed,t)~=false
        or safe(parent.IsCollapsed,parent)~=false or safe(t.IsDisplayable,t)~=true then return 0 end
    local old=H.GetApplied(t)
    local h=safe(t.GetHeight,t)
    local max=safe(parent.GetHeight,parent)
    local top,bottom,spacing=parent.topModulePadding,parent.bottomModulePadding,parent.moduleSpacing
    local available=t.availableHeight
    if not num(old) or not num(h) or not num(max) or not num(top) or not num(bottom)
        or not num(spacing) or not num(available) or top<0 or bottom<0 or spacing<0
        or h-old<=0 or max<=0 or available<=0 then return 0 end
    local base=h-old
    local used,count,found=top+bottom+base,1,false
    if not readable(parent.modules) or type(parent.modules)~="table" then return 0 end
    for _,other in ipairs(parent.modules) do
        if other==t then found=true
        else
            -- Refuse unobserved siblings: a later layout may consume the gap.
            if not siblings[other] then return 0 end
            local display=safe(other.IsDisplayable,other)
            if type(display)~="boolean" then return 0 end
            if display then
                local height=safe(other.GetHeight,other)
                if not num(height) or height<=0 then return 0 end
                used,count=used+height,count+1
            elseif other==_G.ProfessionsRecipeTracker and safe(other.IsCollapsed,other)==true then
                -- The collapsed profession header can appear on a later pass.
                local hh,bs=other.headerHeight,other.bottomSpacing
                if not num(hh) or not num(bs) or hh<0 or bs<0 then return 0 end
                used,count=used+hh+bs,count+1
            end
        end
    end
    if not found then return 0 end
    used=used+(count-1)*spacing
    return math.max(0,math.floor(math.min(wanted,max-used,available-base)))
end
function H.Apply(t,wanted)
    if unsafe() or writing or not t or safe(t.IsProtected,t)~=false then return end
    local old=H.GetApplied(t)
    if old==nil then return end
    requested=num(wanted) and math.max(0,wanted) or 0
    local nextValue=target(t,requested)
    if nextValue==old then return end
    if type(t.SetHeightModifier)~="function" or type(t.ClearHeightModifier)~="function" then return end
    writing=true
    local ok
    if nextValue==0 then ok=pcall(t.ClearHeightModifier,t,KEY)
    else ok=pcall(t.SetHeightModifier,t,KEY,nextValue) end
    writing=false
    if ok and ns.Perf then ns.Perf.Count("layout.height.header_modifier") end
end
local function geometryChanged()
    if writing or unsafe() or not tracker or not refresh then return end
    local old=H.GetApplied(tracker)
    if old~=nil and target(tracker,requested or 0)~=old then refresh() end
end
function H.Initialize(t,onChanged)
    if unsafe() or not t or not t.parentContainer or type(hooksecurefunc)~="function" then return end
    tracker,refresh=t,onChanged
    local parent=t.parentContainer
    if not parents[parent] and type(parent.HookScript)=="function" then
        parents[parent]=pcall(parent.HookScript,parent,"OnSizeChanged",geometryChanged)
    end
    if not readable(parent.modules) or type(parent.modules)~="table" then return end
    for _,other in ipairs(parent.modules) do
        if other~=t and not siblings[other] and type(other.EndLayout)=="function" then
            siblings[other]=pcall(hooksecurefunc,other,"EndLayout",geometryChanged)
        end
    end
end

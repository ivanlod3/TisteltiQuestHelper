-- Optional bounded presentation-only allowance for our zone headings.
-- Native capacity, watches and the container's dimensions remain untouched.
local _,ns=...
local H={}
ns.HeaderSpace=H
local KEY="TQHZoneHeaders"
local tracker,refresh,requested,writing,extent
local reason="not-initialized"
local lastLimit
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
local function target(t,wanted,nativeExtent)
    reason="not-needed";lastLimit=nil
    if not num(wanted) or wanted<=0 or not t then return 0 end
    local parent=t.parentContainer
    if not parent or not parents[parent] or safe(t.IsCollapsed,t)~=false
        or safe(parent.IsCollapsed,parent)~=false or safe(t.IsDisplayable,t)~=true then reason="unavailable-module";return 0 end
    local old=H.GetApplied(t)
    local h=safe(t.GetHeight,t)
    local max=safe(parent.GetHeight,parent)
    local top,bottom,spacing=parent.topModulePadding,parent.bottomModulePadding,parent.moduleSpacing
    local available=t.availableHeight
    if not num(old) or not num(h) or not num(max) or not num(top) or not num(bottom)
        or not num(spacing) or not num(available) or top<0 or bottom<0 or spacing<0
        or h-old<=0 or max<=0 or available<=0 then reason="unknown-geometry";return 0 end
    local base=h-old
    if num(nativeExtent) and nativeExtent>0 then
        local tt,ct=safe(t.GetTop,t),t.ContentsFrame and safe(t.ContentsFrame.GetTop,t.ContentsFrame)
        if not num(tt) or not num(ct) or tt<ct then reason="unknown-native-inset";return 0 end
        base=math.max(base,tt-ct+nativeExtent)
    end
    local used,count,found=top+bottom+base,1,false
    if not readable(parent.modules) or type(parent.modules)~="table" then reason="unknown-modules";return 0 end
    for _,other in ipairs(parent.modules) do
        if other==t then found=true
        else
            -- Refuse unobserved siblings: a later layout may consume the gap.
            if not siblings[other] then reason="unobserved-sibling";return 0 end
            local display=safe(other.IsDisplayable,other)
            if type(display)~="boolean" then reason="unknown-sibling-state";return 0 end
            if display then
                local height=safe(other.GetHeight,other)
                if not num(height) or height<=0 then reason="unknown-sibling-height";return 0 end
                used,count=used+height,count+1
            elseif other==_G.ProfessionsRecipeTracker and safe(other.IsCollapsed,other)==true then
                -- The collapsed profession header can appear on a later pass.
                local hh,bs=other.headerHeight,other.bottomSpacing
                if not num(hh) or not num(bs) or hh<0 or bs<0 then reason="unknown-profession-header";return 0 end
                used,count=used+hh+bs,count+1
            end
        end
    end
    if not found then reason="tracker-not-in-container";return 0 end
    used=used+(count-1)*spacing
    lastLimit=math.max(0,math.min(max-used,available-base))
    local grant=math.min(wanted,lastLimit)
    reason=grant+0.001>=wanted and "granted" or "bounded"
    return grant
end
function H.Apply(t,wanted,nativeExtent)
    if unsafe() or writing or not t or safe(t.IsProtected,t)~=false then reason="restricted";return end
    local old=H.GetApplied(t)
    if old==nil then return end
    requested=num(wanted) and math.max(0,wanted) or 0
    extent=nativeExtent
    local nextValue=target(t,requested,extent)
    if math.abs(nextValue-old)<0.001 then return end
    if type(t.SetHeightModifier)~="function" or type(t.ClearHeightModifier)~="function" then return end
    writing=true
    local ok
    if nextValue==0 then ok=pcall(t.ClearHeightModifier,t,KEY)
    else ok=pcall(t.SetHeightModifier,t,KEY,nextValue) end
    writing=false
    if not ok then reason="modifier-error" end
    if ok and ns.Perf then ns.Perf.Count("layout.height.header_modifier") end
end
local function geometryChanged()
    if writing or unsafe() or not tracker or not refresh then return end
    local old=H.GetApplied(tracker)
    if old~=nil and math.abs(target(tracker,requested or 0,extent)-old)>=0.001 then refresh() end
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

function H.GetState(t)
    return {requested=requested,applied=H.GetApplied(t),limit=lastLimit,nativeExtent=extent,reason=reason}
end

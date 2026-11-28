local root=assert(arg[1])
local combat,secret=false,false
InCombatLockdown=function()return combat end
C_Secrets={ShouldAurasBeSecret=function()return secret end}
local function forbidden()error("forbidden native layout or container mutation")end
C_Timer={After=forbidden}
hooksecurefunc=function(o,k,f)local old=o[k];o[k]=function(...)old(...);f(...)end end
local p={height=800,topModulePadding=38,bottomModulePadding=10,moduleSpacing=10,Update=forbidden,MarkDirty=forbidden,SetHeight=forbidden}
function p:GetHeight()return self.height end
function p:IsCollapsed()return false end
function p:HookScript(k,f)assert(k=="OnSizeChanged");self.onSize=f end
local q={parentContainer=p,availableHeight=762,base=600,heightModifiers={other=20},writes=0,closed=false}
function q:GetHeight()return self.base+(self.heightModifiers.other or 0)+(self.heightModifiers.TQHZoneHeaders or 0)end
function q:IsCollapsed()return self.closed end
function q:IsProtected()return false end
function q:IsDisplayable()return true end
function q:SetHeightModifier(key,v)assert(key=="TQHZoneHeaders");self.heightModifiers[key]=v;self.writes=self.writes+1 end
function q:ClearHeightModifier(key)assert(key=="TQHZoneHeaders");self.heightModifiers[key]=nil;self.writes=self.writes+1 end
local r={height=25,display=true,closed=true,headerHeight=25,bottomSpacing=0}
function r:GetHeight()return self.height end
function r:IsDisplayable()return self.display end
function r:IsCollapsed()return self.closed end
function r:EndLayout()end
_G.ProfessionsRecipeTracker=r
p.modules={q,r}
local ns={}
assert(loadfile(root.."/QuestHelper_HeaderSpace.lua"))("addon",ns)
local H=ns.HeaderSpace
local refreshes=0
H.Initialize(q,function()refreshes=refreshes+1;H.Apply(q,135)end)
H.Apply(q,135)
assert(H.GetApplied(q)==97 and q:GetHeight()==717,"must reserve sibling and padding")
for i=1,200 do H.Apply(q,135)end
assert(q.writes==1 and q.heightModifiers.other==20,"accumulation or redundant writes")
r.height=100;r:EndLayout()
assert(H.GetApplied(q)==22 and refreshes==1,"shrink for later native module")
r:EndLayout();assert(refreshes==1)
p.height=760;p.onSize()
assert(H.GetApplied(q)==0 and q.heightModifiers.other==20,"resize overflow")
p.height=800;p.onSize();assert(H.GetApplied(q)==22)
H.Apply(q,12);assert(H.GetApplied(q)==12,"only requested heading pixels")
q.closed=true;H.Apply(q,135);assert(H.GetApplied(q)==0,"collapsed restore")
q.closed=false;combat=true;H.Apply(q,135);assert(H.GetApplied(q)==0);combat=false
secret=true;H.Apply(q,135);assert(H.GetApplied(q)==0);secret=false
H.Apply(q,135);assert(H.GetApplied(q)==22)
H.Apply(q,0);assert(H.GetApplied(q)==0,"disable restore")
p.modules={q,r,{}};H.Apply(q,135);assert(H.GetApplied(q)==0,"unknown sibling must not expand")
p.modules={q,r};q.GetTop=function()return 1000 end;q.ContentsFrame={GetTop=function()return 974 end}
H.Apply(q,27,600)
assert(H.GetState(q).nativeExtent==600 and H.GetState(q).applied==16,"native extent must reserve real space before adding headings")
assert(H.GetState(q).reason=="bounded")
H.Apply(q,0)
print("OK bounded heading modifier, no accumulation, sibling and resize reconciliation, safety and restore")

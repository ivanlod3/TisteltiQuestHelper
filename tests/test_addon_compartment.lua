local root=assert(arg[1])
local f=assert(io.open(root.."/TisteltiUtils_QuestHelper.toc","r"))
local toc=f:read("*a");f:close()
local callback=assert(toc:match("## AddonCompartmentFunc: ([%w_]+)"))
local events={}
CreateFrame=function()
 return {RegisterEvent=function(_,event)events[event]=true end,
 SetScript=function()end}
end
local ns={}
assert(loadfile(root.."/QuestHelper_Options.lua"))("TisteltiUtils_QuestHelper",ns)
assert(events.PLAYER_LOGIN and type(_G[callback])=="function")
local calls=0
ns.OpenOptions=function(appearance)
 assert(appearance==false,"menu callback must open main options, not appearance subcategory")
 calls=calls+1
end
-- Native AddonCompartment calls the TOC-declared function with addon
-- name and mouse-button arguments. Those are not OpenOptions arguments.
_G[callback]("TisteltiUtils_QuestHelper","LeftButton")
_G[callback]("TisteltiUtils_QuestHelper","RightButton")
assert(calls==2)
print("OK native addon compartment TOC callback and main options routing")

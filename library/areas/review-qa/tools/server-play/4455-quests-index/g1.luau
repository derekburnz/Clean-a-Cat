local G,B=S("GuideRules"),S("BuildRules")
local base=G.baseFor(LiveFlags.isOn) local list=G.listNow(base+1,LiveFlags.isOn)
local off={} for _,id in B.offered(LiveFlags.isOn) do off[id]=true end
print("base",base,#list,"offered",table.concat(B.offered(LiveFlags.isOn),","))
local n=0
for i=1,#list+2 do local s=G.stepNow(base+i,LiveFlags.isOn) local av=G.available(s,LiveFlags.isOn,function(id) return off[id]==true end) if av then n+=1 end print(i,av and n or "-",s.id,s.text,"goal",s.goal,"pay",s.coins,s.counts,s.build,s.built) end
local I,C=S("IndexMilestones"),S("CatRules")
for _,m in I.list(C.roster()) do print(m.key,m.need,m.of,I.rewardText(m.reward,"good")) end
for r,l in C.roster() do print(r,#l,table.concat(l,",")) end
print("special",table.concat(C.specialCats(),","))

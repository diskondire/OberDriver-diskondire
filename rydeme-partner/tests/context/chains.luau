-- Real context pools and ranking, mocked road responses.
math.randomseed(541)
local cfg=require("rydeme/core/config").dropoffs
cfg.chance=1
local function plan(kind)
    local p=C.new(dense,8,true,kind,500,7000,1800)
    p.stopSeats,p.maxRide=3,7000
    return p
end
local two,three,pool,failed=0,0,0,0
for i=1,150 do
    local p=run(plan(if i<=100 then "Group" else "Shared"))
    if p.chain then
        local total=if p.via then p.via.length else 0
        check(#p.chain>=2 and #p.chain<=p.stopLimit and p.chain[1]==p.dest,"checked prefix")
        for k,c in p.chain do
            if k>1 then
                local last=p.chain[k-1].result
                check(c.length>=400 and c.length<=2000 and Pick.distance(c.result,p.pick.result)>=
                    Pick.distance(last,p.pick.result)+Pick.distance(last,c.result)/3,"forward checked leg")
            end
            total+=c.length
            check(c.done and c.result and total<=7000,"bounded metres")
        end
        if p.via then pool+=1 elseif #p.chain==3 then three+=1 else two+=1 end
    end
end
check(two>0 and three>0 and pool>0,"both group variants and split pool")
for i=1,40 do
    local p=plan("Group")
    while not p.done and p.leg~="extension" do C.tick(p,1/60) end
    if p.done then continue end
    fault="timeout"
    while not p.done and not next(roads) do C.tick(p,1/60) end
    if next(roads) then
        if failed==0 then C.cancel(p,"test") else p.seconds=18 C.tick(p,0.1)
            check(p.dest.result and not p.chain and p.done,"timeout keeps common drop")
        end
        check(not next(roads),"no leaked extension probe")
        failed+=1
    end
    fault=nil
    if failed==2 then break end
end
check(failed==2,"interrupted extension cases")
cfg.chance=0
check(not run(plan("Group")).chain and not run(plan("Shared")).chain,"common drops retained")
print("Extra stops G2/G3/Pool, peak concurrent routes",two,three,pool,peakLive)

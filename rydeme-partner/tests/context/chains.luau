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
local natural={}
for i=1,150 do
    local p=run(plan(if i<=100 then "Group" else "Shared"))
    if p.chain then
        local total=(if p.via then p.via.length else 0)+(if p.via3 then p.via3.length else 0)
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
        if p.via3 then natural[#p.chain]=true end
        if p.via then pool+=1 elseif #p.chain==3 then three+=1 else two+=1 end
    end
end
check(natural[2] and natural[3],"normal RydePool splits two and three ways")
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

-- Matched first destinations and wishes. Include failed searches. Report
-- route-planning overhead separately from the supplied-route trip benchmark.
for _,chance in {0,1/3,1} do
    cfg.chance=chance
    local samples,extra,probes,ticks,sum={},0,0,0,0
    for i=1,300 do
        math.randomseed(54000+i)
        local from=if i%4==0 then sparse else dense
        local kind=if i%2==0 then "Group" else "Shared"
        local start=os.clock()
        local p=C.new(from,8,true,kind,500,7000,1800)
        p.maxRide,p.stopSeats=7000,3
        run(p)
        local elapsed=(os.clock()-start)*1000
        table.insert(samples,elapsed)
        sum+=elapsed
        probes+=p.probes
        ticks+=p.ticks
        if p.chain then extra+=1 end
    end
    table.sort(samples)
    print(string.format("Extension %.2f: %d/300 chains, planning ms mean %.3f p95 %.3f peak %.3f, probes %.2f ticks %.2f",
        chance,extra,sum/300,samples[285],samples[300],probes/300,ticks/300))
end

cfg.chance=0
for _,range in {{2,2},{3,3},{2,3}} do
    local matches=0
    for i=1,20 do
        local p=plan("Group")
        p.dropRange=range
        run(p)
        if p.chain then
            check(#p.chain<=range[2] and p.service<=7000,"requested stop cap")
            if #p.chain>=range[1] then matches+=1 end
        end
    end
    check(matches>0,"Developer bypasses random chance")
end

local split=0
for i=1,30 do
    local p=plan("Shared")
    p.dropRange={2,2,pickups=2}
    run(p)
    if p.chain then
        check(p.via.result and #p.chain==2 and p.chain[1].result.slot~=p.chain[2].result.slot and p.service<=7000,"split Pool route")
        split+=1
    end
end
check(split>0,"Pool filter bypasses zero chance")

for count=1,3 do
    local matches=0
    for i=1,60 do
        local p=plan("Shared")
        p.dropRange={count,count,pickups=3}
        run(p)
        check(p.probes<=36 and not next(roads),"bounded three-pickup route")
        if not p.reason and p.via3 and p.via3.result and p.dest and p.dest.result and (if p.chain then #p.chain else 1)==count then
            local seen={}
            for _,c in {p.pick,p.via,p.via3} do
                check(not seen[c.result.slot],"distinct pickups")
                seen[c.result.slot]=true
            end
            for _,c in p.chain or {p.dest} do
                check(not seen[c.result.slot],"distinct destinations")
                seen[c.result.slot]=true
            end
            check(p.service<=7000,"full route cap")
            matches+=1
        end
    end
    check(matches>0,"three-pickup route available "..count)
    print("3 pickups, destinations / matches",count,matches)
end

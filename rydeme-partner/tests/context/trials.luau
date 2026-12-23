-- Independent cold dispatches. Matching hours, locations and length wishes.
local times,frames,searches,probes={},{},{},{}
local function summary(k,t)
    table.sort(t)
    local sum=0
    for _,v in t do sum+=v end
    print(string.format("%s n=%d mean=%.4f p95=%.4f max=%.4f",k,#t,sum/#t,t[math.ceil(0.95*#t)],t[#t]))
end
local function buckets()
    return {0,0,0,0}
end
local counts,failures,attempts={},{},{}
local standards={0,0}
local function record(t,special,generated,accepted)
    t[1]+=1
    if special then t[2]+=1 end
    if generated then t[3]+=1 end
    if accepted then t[4]+=1 end
end
Stats.tick()
local quote=Tiers.choose(Tiers.check(cab))
local accept,requested,generated,acceptedSpecial,reverse=0,0,0,0,0
for area,from in {dense,sparse} do
    for h,hr in {8,13,19,23} do
        local stats=buckets()
        local spec,okSpec=0,0
        for n=1,1250 do
            local seed=50000+area*10000+h*1500+n
            math.randomseed(seed)
            local band=if n%11<4 then {500,2000} elseif n%11<8 then {2000,3500} else {3500,7000}
            local wish=band[1]+math.random()*(band[2]-band[1])
            local prev=issued
            local start=os.clock()
            local p=if experiment then C.new(from,hr,true,"Solo",band[1],band[2],wish)
                else {pick=Pick.pickup_choice(from,true),lo=band[1],hi=band[2],wish=wish,wide=false,done=false}
            local ticks=0
            while not p.done and ticks<1250 do
                local now=os.clock()
                if experiment then C.tick(p,1/60) else controlTick(p,1/60) end
                table.insert(times,(os.clock()-now)*1000)
                ticks+=1
            end
            table.insert(searches,(os.clock()-start)*1000)
            table.insert(frames,ticks)
            table.insert(probes,issued-prev)
            check(p.done and not next(roads) and peakLive<=4,"route ownership")
            local paired=p.dest and p.dest.result and p.dest.length
            local special=experiment and p.id~=9
            if experiment then attempts[p.attempt]=(attempts[p.attempt] or 0)+1 end
            local accepted=false
            if p.returning then reverse+=1 end
            if experiment and p.first~=9 then requested+=1 end
            if paired then
                check(paired>=500 and paired<=7000,"length")
                if experiment then
                    local a,b=p.pick.result,p.dest.result
                    check(not b.pickup_only and not a.no_way_in and not b.no_way_in and Pick.distance(a,b)>400,"geometry")
                    check(a.slot~=b.slot and (a.tag~=1 or b.tag~=1) and p.probes<=36 and p.tried<=1280,"same/limit")
                    local function fits(d,category)
                        local index=require("rydeme/locations/index")
                        return table.find(index[category],d.slot)~=nil
                    end
                    check(fits(a,p.origin) and fits(b,p.target),"pair")
                end
                if special then spec+=1 generated+=1 else standards[area]+=1 end
                -- Synthetic responders accept four of five search indices, then cancel before boarding.
                if n%5~=0 then
                    local ticket=Pay.accept(cab,quote,paired)
                    check(ticket and ticket.gross==Pay.estimate(paired,quote.rate),"quote")
                    Pay.cancel(ticket,false)
                    accepted=true accept+=1
                    if special then okSpec+=1 acceptedSpecial+=1 end
                end
            else
                local why=p.reason or "no route"
                failures[why]=(failures[why] or 0)+1
            end
            local label=if experiment then tostring(p.id) else "control"
            counts[label]=counts[label] or buckets()
            record(counts[label],special,paired,accepted)
            record(stats,special,paired,accepted)
            table.clear(logs)
        end
        print("cell",area,hr,table.concat(stats,","),spec,okSpec)
    end
end
for n,count in attempts do print('attempts',n,count) end
for name,row in counts do print("purpose",name,table.concat(row,",")) end
for k,v in failures do print("failure",k,v) end
print("special requested/generated/accepted; total accepted; reverse",requested,generated,acceptedSpecial,accept,reverse)
summary("tick_ms",times)
summary("search_ms",searches)
summary("ticks",frames)
summary("probes",probes)
check(credits==0,"no early credit")
if experiment then
    local n=0
    for _,row in counts do n+=1 assert(row[3]>0) end
    check(n==9,"all purposes")
    check(standards[2]>standards[1] and generated>=8700 and generated<=9300,"geographic distribution")
    check(accept>=7900 and attempts[2]>0,"availability and retry")
end

local index=require("rydeme/locations/index")
check(table.isfrozen(index) and table.isfrozen(index.data) and #index.data==1372*8,"immutable")
local homes,excluded,gates=0,0,0
for i=1,#index.data,8 do
    local r,tag=C.resolve(i)
    local d=require("rydeme/locations/drops").decode(r)
    if d.home then homes+=1 end
    if (d.gate_m or 0)>=150 then gates+=1 end
    if d.no_way_in then
        excluded+=1
        check(not Pick.contextPlace(r,false) and not table.find(index.standard,i),"no way in")
    end
    if d.pickup_only then check(not Pick.contextPlace(r,true),"pickup only") end
    if tag==1 then check(d.home,"airport home") end
end
check(homes==915 and excluded==15 and gates==173 and #index.airport_transfer==7,"source")
local row=C.resolve(1)
local x0=row[2]
row[2]+=1
check(not C.resolve(1),"stale index")
row[2]=x0
local function plan(seed,donor,kind,where)
    math.randomseed(seed)
    return C.new(where or dense,8,donor,kind or "Solo",500,2000,1800)
end
local none=run(plan(3,true,"Solo",{x=50000,y=50000,z=2}))
check(none.reason and none.probes==0 and not none.dest,"empty pool")
local a=Pick.contextPlace(C.resolve(index.airport_transfer[1]),false)
a.tag,a.slot=1,index.airport_transfer[1]
local function forced(b)
    local p=plan(10,true)
    p.forced,p.cursor,p.count,p.blocked,p.lists=1,0,0,0,{{}}
    p.pick={done=true,result=a,length=500}
    p.leg,p.from,p.limit,p.floor="dest",a,7000,500
    p.pool,p.n,p.offset={b},1,0
    check(run(p).reason and p.probes==0,"same terminal or adjacent")
end
for _,slot in index.airport_transfer do forced(slot) end
for _,case in {"missing","empty","timeout","long","gap"} do
    local reset=Pick.isolate()
    fault=case
    local p=run(plan(123,true))
    check(p.reason and p.probes>0 and not p.dest,"closed "..case)
    reset()
end
fault="timeout"
local p=plan(312,true)
for i=1,100 do C.tick(p,.01) if next(roads) then break end end
check(next(roads),"pending route")
C.cancel(p,"sign out")
check(not next(roads) and p.done and not p.dest,"cancel")
Pick.release_routes()
fault=nil
Stats.tick()
local quote=Tiers.choose(Tiers.check(cab))
for _,kind in {"Solo","Group","Shared"} do
    for _,donor in {true,false} do
        local ok,blocked,paid=0,0,0
        local reasons={}
        for seed=1,300 do
            local q=run(plan(seed+5000,donor,kind))
            if not q.reason then
                ok+=1
                local a,b=q.pick.result,q.dest.result
                check(C.donorOK(q,donor) and (not a.home or not C.donorOK(q,false)),"donor")
                local length=q.dest.length
                if kind=="Shared" then
                    local v=q.via.result
                    check(q.via.length>=150 and q.via.length<=3000 and Pick.distance(v,a)>=150 and Pick.distance(v,b)>400,"shared")
                    check(not v.home or not C.donorOK(q,false),"via donor")
                    length+=q.via.length
                end
                check(length<=7000 and length>=500,"combined")
                if paid<5 then
                    local t=Pay.accept(cab,quote,length,1,kind~="Solo")
                    local old=credits
                    check(t and not Pay.finish(t,cab,1,nil,true),"unboarded")
                    Pay.start(t)
                    Pay.tick(100,18)
                    if t.pair then check(not Pay.finish(t,cab,1,nil,false),"missing rider") end
                    check(Pay.finish(t,cab,1,nil,true) and not Pay.finish(t,cab,1,nil,true) and credits==old+1,"once")
                    paid+=1
                end
            else
                if string.find(q.reason,"donor") then blocked+=1 end
                reasons[q.reason]=(reasons[q.reason] or 0)+1
            end
            table.clear(logs)
        end
        print("stress",kind,donor,ok,blocked,paid)
        check(paid==5 and ok>=290,"availability")
    end
end
x=-886
local survey=require("rydeme/locations/survey")
for i=1,5000 do
    survey.tick(1/60,false,false)
    if survey.finished then break end
end
check(survey.finished and not next(roads),"survey")
for _,v in logs do check(not v:find("survey error"),v) end
print("edge checks",checks)

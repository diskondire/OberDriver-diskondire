-- Synthetic models share an outfit ID. The first pair occurs twice on purpose.
local function model(n, phase, style)
    local key = string.format("0xFFFFFFFFFFFF%04X", n)
    return {model=key, phase=phase, role="Example staff", style=style, preferred=0xF0000001,
        looks={{outfit=0xF0000001, screen="everyday", pairs={key,"0x0123456789ABCDEF",key}}}}
end
local a,b,c = model(1,1,"formal"), model(2,1,"business"), model(3,1,"casual")
local d,e,f = model(4,3,"visitor"), model(5,5,"sport"), model(6,4,"evening")
local g = model(7,2,"visitor")
local all = {a,b,c,d,e,f,g}
local enabled = {[1]=true,[2]=true,[3]=true,[4]=true,[5]=true}
local allow = {}
for _, m in all do allow[m.model] = {[m.preferred]=true} end
local function pick(models, seed)
    return Selector.new(models, enabled, allow, seed or 42)
end
local standard = {purpose="Standard"}
local work = {purpose="Business", rideId="Saver"}
local leisure = {purpose="Leisure"}
assert(not pick({})())
assert(not Selector.new(all, {}, allow)())
assert(not Selector.new(all, enabled, {})())
assert(not Selector.new({a}, enabled, {[a.model]={[2]=true}})())
assert(not Selector.new({a}, {[1]="false"}, allow)())
assert(not pick({a,b})(work,a.model,b.model))
assert(pick({a,b,c})(work,a.model,b.model).model == c.model)
local controlled = Selector.new({a,b,c}, enabled, allow, 42, true)
assert(not controlled(work,a.model,b.model))
assert(not controlled({purpose="Nightlife",rideId="Executive"}))
assert(not controlled({purpose="Business",context={accommodation="Resort"}}))
assert(controlled({purpose="Airport transfer",context={accommodation="Resort"}}))
assert(controlled({purpose="Shopping"}).model == c.model)
assert(controlled(standard))

-- All five phases are individually gated. Role and off-duty information is explicit.
for _,m in all do
    local info = {purpose="Shopping", context={passengerRole=m.role}}
    local result = Selector.new(all, {[m.phase]=true}, {[m.model]=allow[m.model]})(info)
    assert(result.model == m.model and result.outfit == m.preferred)
    assert(result.pairs[1] == m.model and result.pairs[3] == m.model and #result.pairs == 3)
    result.pairs[1] = "changed"
    assert(m.looks[1].pairs[1] == m.model)
end
assert(not pick({d,e})(standard))
assert(not pick({d,e})({purpose="Residential commute",context={passengerRole="Other"}}))
assert(pick({d})({purpose="Residential commute",context={offDuty=true}}).model == d.model)
assert(not pick({d})({purpose="Business",context={offDuty=true}}))
e.looks[1].screen = "sport"
table.insert(e.looks, {outfit=3,screen="everyday",pairs={e.model}})
allow[e.model][3] = true
assert(not pick({e})({purpose="Shopping",context={passengerRole=e.role}}))
assert(pick({e})(leisure).model == e.model)
for _,screen in {"gear review","work review","beach review","coverage review","rebuild review","unknown"} do
    e.looks[1].screen = screen
    assert(not pick({e})({purpose="Leisure",context={passengerRole=e.role}}))
end

-- A cached Developer selector still enforces the pending trial's job gate.
assert(not Selector.new({e}, enabled, allow, 42, false, {}, true)(leisure))
local gated = Selector.new({e}, enabled, allow, 42, false, {}, true, function(m,info)
    return m==e and info.purpose=="Leisure"
end)
assert(not gated(leisure),"pending trial rejects invalid clothing")
e.looks[1].screen = "sport"
assert(gated(leisure).outfit==e.preferred and gated(leisure).outfit==e.preferred)
assert(not gated(work) and gated(leisure).model==e.model and not gated(standard))

-- Same purpose, different context. A cached selector must observe the next trip.
do
    local guest, beach = table.clone(a), table.clone(b)
    guest.style, beach.style = "relaxed", "beach"
    local resort = {purpose="Resort Transfer",context={accommodation="Resort",pickup=6,dropoff=2,period=2}}
    local function selector()
        return Selector.new({guest,beach},enabled,allow,1771,false,nil,true)
    end
    local broad=selector()
    for _=1,20 do assert(broad(resort).model==beach.model) end
    guest.strictCue,beach.strictCue="ordinary","summer"
    local strict=selector()
    assert(strict(resort).model~=strict(resort).model,"everyday resort guest can rotate with beachwear")
    guest.style,guest.strictCue="dressy","evening"
    local timeSensitive=selector()
    assert(timeSensitive(resort).model==beach.model)
    resort.context.period=3
    assert(timeSensitive(resort).model==guest.model,"evening guests on a cached resort selector")
    resort.context.period=nil
    assert(timeSensitive(resort).model==beach.model,"missing period keeps base priorities")
    assert(not timeSensitive(resort,guest.model,beach.model),"both passenger exclusions still apply")
end

-- Ordinary trips do not impose a clothing preference on the broad civilian pool.
do
    local ordinary, tourist, city = table.clone(a),table.clone(b),table.clone(c)
    ordinary.style,ordinary.strictCue="relaxed","ordinary"
    tourist.style,tourist.strictCue="relaxed","summer"
    city.strictCue="ordinary"
    local trip={purpose="Shopping",context={pickup=6,dropoff=5,period=2}}
    local draw=Selector.new({ordinary,tourist,city},enabled,allow,125,false,nil,true)
    local seen={}
    for _=1,8 do seen[draw(trip).model]=true end
    assert(seen[city.model] and seen[ordinary.model] and seen[tourist.model])
    assert(draw(trip,ordinary.model,city.model).model==tourist.model,"summer cue is a preference only")

    local office=table.clone(a)
    office.strictCue="ordinary"
    local function wins(origin,dest,period)
        local chosen=0
        local info={purpose="Residential commute",context={pickup=origin,dropoff=dest,period=period}}
        for i=1,100 do
            local choose=Selector.new({office,city},enabled,allow,i*7193,false,nil,true)
            if choose(info).model==office.model then chosen+=1 end
        end
        return chosen
    end
    office.style="business"
    assert(wins(6,4,1)==wins(4,6,1) and wins(6,4,3)==wins(4,6,3),"commute stays broad")
    office.strictCue,city.strictCue=nil,nil
    assert(wins(6,4,1)==wins(4,6,1),"ordinary model rows ignore Strict cues")
end

-- Independent head and model histories, exact permission per outfit, one draw per model.
do
    local one,two,three = model(11,1,"casual"),model(12,1,"casual"),model(13,1,"casual")
    local permissions = {}
    for _,m in {one,two,three} do
        permissions[m.model]={[m.preferred]=true}
        m.jobs={Standard=true}
        m.looks[1].family="shared"
    end
    three.looks[1].family="other"
    local history={ages={},families={},heads={}}
    local function selectFor(pool,purpose)
        return Selector.new(pool,enabled,permissions,42,false,{},true,nil,history,purpose)
    end
    local draw=selectFor({one,two},"Standard")
    local first=draw(standard)
    assert(not draw(standard,first.model),"second model sharing the first head is excluded")
    history.ages.shared=3
    assert(selectFor({one,two,three},"Standard")(standard).model==three.model)
    history.ages[three.model]=6
    assert(selectFor({one,three},"Standard")(standard).model==one.model,"oldest eligible face when all recent")
    local alt={outfit=2,verified=true,screen="everyday",pairs={one.model},family="new",jobs={Business=true}}
    table.insert(one.looks,alt)
    assert(not selectFor({one},"Business")(work),"unlisted outfit")
    permissions[one.model][2]=true
    local business=selectFor({one},"Business")
    assert(business(work).outfit==2 and business(work).outfit==2,"a casual preferred look cannot stand in for business")
    assert(selectFor({one},"Standard")(standard).outfit==one.preferred,"alternate keeps its own permissions")
    alt.verified=false
    assert(not selectFor({one},"Business")(work),"unverified alternate")
end

-- The job wins over service. Only equivalent ranks avoid the previous model.
local direct = pick({a,c})
for i=1,10 do assert(direct(work).model == a.model) end
assert(pick({a,c})({rideId="Executive"}).model == a.model)
assert(pick({a,c})({rideId="Moto"}).model == c.model)
assert(pick({a,c,g})({purpose="Business",context={accommodation="Hotel"}}).model == g.model)
assert(pick({a,c,g})({purpose="Airport transfer",context={accommodation="Resort"}}).model == g.model)

-- Fixed seeds reproduce the full sequence and never advance dispatch randomness.
math.randomseed(300)
local expected = math.random()
math.randomseed(300)
local first, second = pick({a,b,c}), pick({a,b,c})
local last = nil
for i=1,300 do
    local x,y = first(standard),second(standard)
    assert(x.model == y.model and x.outfit == y.outfit and x.model ~= last)
    last = x.model
end
assert(math.random() == expected)
local formal = 0
local weighted = pick({a,b,c})
for i=1,3000 do
    if weighted(work).model == a.model then formal += 1 end
    assert(weighted({rideId="Saver"}).model == c.model)
end
assert(formal > 1550 and formal < 1850, "Business 18:14 weighting")

-- A second look is never a second model ticket. No implicit default on an empty pool.
local before = pick({a,b,c})
local seq = {}
for i=1,100 do seq[i] = before().model end
table.insert(a.looks, {outfit=2,screen="sport",pairs={a.model}})
assert(pick({a})(leisure).outfit == a.preferred)
local restricted = pick({a})
assert(restricted(leisure).outfit == a.preferred and restricted(leisure).outfit == a.preferred)
allow[a.model][2] = true
local rotation = pick({a})
assert(rotation(leisure).outfit == a.preferred)
assert(rotation(leisure).outfit == 2)
assert(rotation(leisure).outfit == a.preferred)
assert(rotation(standard).outfit == a.preferred)
local after = pick({a,b,c})
for i=1,100 do assert(after().model == seq[i]) end
a.looks[1].pairs[1] = "0x0000"
assert(not pcall(pick,{a}))

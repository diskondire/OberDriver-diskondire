-- The normal booking, boarding, settlement and unload paths with a simulated F21 host.
local pilot=require("rydeme/passengers/pilot")
local config=require("rydeme/core/config")
local profiles=require("rydeme/career/profiles")
local cleanup=require("rydeme/passengers/cleanup")
local helpers=loaded.vise_helpers
local fare=loaded["rydeme/passengers/fare"]
local previous=vise.native.call
local trial=loaders["rydeme/pilot/phase3_01"]~=nil
if shippedCatalogue then
    check(config.wardrobePilot and trial and config.wardrobeTest34 and config.wardrobeExpansion=="C","shipped catalogue defaults")
end
config.wardrobeTest34=trial
local stage=config.wardrobeExpansion
local extra=({[""]=0,A=1,B=2,C=3})[stage]
local total=({270,339,467,521})[extra+1]
local full=not trial and loaders["rydeme/pilot/phase_one_69"]~=nil
config.wardrobePhaseOne=full
local key=if full then "rydeme/pilot/phase_one_69" else "rydeme/pilot/phase1_01"
local citySix=not full and loaders[key]~=nil
if not loaders[key] then
    loaders[key]=function()
        local data={models={},allow={}}
        for i=1,6 do
            local hash=string.format("0xF00000000000000%d",i)
            local look={screen="everyday",outfit=0xF0000001,pairs={hash,"0x1122334455667788",hash}}
            local style=({"formal","business","casual","visitor","smart","evening"})[i]
            table.insert(data.models,{model=hash,style=style,phase=1,preferred=look.outfit,looks={look}})
            data.allow[hash]={[look.outfit]=true}
        end
        return data
    end
end
local data=require(key)
if not trial and not full then config.citySixFixture=data end
local phases={}
if trial then
    data={models={}}
    local ids={"phase3_01","phase4_02","phase_one_69","phase_two","phase_five"}
    for i=1,2+extra do
        local id=ids[i]
        for _,m in require("rydeme/pilot/"..id).models do
            table.insert(data.models,m)
            phases[m.model]=m.phase
        end
    end
end
if shippedCatalogue then
    local looks,heads,distinct,alternates=0,{},0,0
    for _,m in data.models do
        for i,look in m.looks do
            check(look.family and table.find(look.pairs,look.family),"selected head belongs to outfit")
            if i>1 then
                check(look.verified and next(look.jobs) and m.phase~=5,"screened alternate")
                alternates+=1
            end
            if not heads[look.family] then distinct+=1 heads[look.family]=true end
            looks+=1
        end
    end
    check(#data.models==521 and looks==745 and alternates==224 and distinct==397,"release catalogue coverage")
end
local expected,looksByModel={},{}
for _,m in data.models do
    expected[m.model]=m.looks[1]
    looksByModel[m.model]=m.looks
end
local zero="0x0000000000000000"
local player="player"
local active,models,collections,items,world={},{},{},{},{}
local n,nextPed,deleted,created,released,samples=0,0,0,0,0,0
local mode,mission,velocity,cleared=nil,false,0,0
local applied={}
local function advance(dt) U.clock+=dt or 0.1 pilot.tick() end
vise.time.clock=function() return U.clock end
vise.gameui.mission_flag=function() return mission end
vise.native.resolve=yes
vise.native.handle_valid=function(h) return type(h)=="string" and #h==16 and h~=string.rep("\0",16) end
helpers.current_vehicle=function(p)
    if p==player then return cab end
    return if world[p] then world[p].vehicle or (seatOf[p] and "cab") else nil
end
helpers.entity_coords=function(p)
    return true,if world[p] and not seatOf[p] then world[p].x else x,0,0
end
local function remove(p)
    vacate(p)
    world[p]=nil
    released+=1
end
fare.own=remove
fare.release=remove
fare.detach=function() cleared+=1 end
loaded["rydeme/passengers/exit"].start=function(p,veh)
    check(velocity<1 and veh=="cab" and world[p] and world[p].ours,"only stopped owned exit")
    exits[p]=(exits[p] or 0)+1
    if not waitAtExit then vacate(p) end
end
local function arrive(hash,px)
    nextPed+=1
    local handle=string.format("%016d",nextPed)
    world[handle]={hash=hash,x=px,ours=true}
    return handle
end
vise.native.call=function(name,sig,a,b,c,d,...)
    if name=="STREAMING::IS_MODEL_A_PED" then return expected[a]~=nil
    elseif name=="STREAMING::REQUEST_MODEL" then assert(not models[a]) models[a]=true
    elseif name=="STREAMING::HAS_MODEL_LOADED" then return mode~="model timeout"
    elseif name=="STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED" then assert(models[a]) models[a]=nil
    elseif name=="VISE::_REQUEST_MODEL_OUTFIT" then
        assert(models[a] and not active[a])
        for _,look in looksByModel[a] do
            if b==look.outfit then active[a]=look break end
        end
        assert(active[a],"unknown model/outfit pair")
        return a:sub(3)
    elseif name=="MISC::_RELEASE_OUTFIT_REQUEST" then
        local hash="0x"..a
        assert(active[hash])
        active[hash]=nil
    elseif name=="MISC::_HAS_OUTFIT_REQUEST_LOADED" then return mode~="stream timeout"
    elseif name=="MISC::_REQUEST_OUTFIT_COLLECTION" then n+=1 collections[n]={} return n
    elseif name=="MISC::_RELEASE_OUTFIT_COLLECTION" then assert(collections[a]) collections[a]=nil
    elseif name=="MISC::_INSERT_OUTFIT_COLLECTION_ITEM" then
        table.insert(collections[a],b)
        return mode~="insert"
    elseif name=="VISE::_LOAD_OUTFIT_COLLECTION" then return mode~="load"
    elseif name=="MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION" then return string.format("%016d",a)
    elseif name=="MISC::_COPY_PED_OUTFIT_TO_COLLECTION" then
        local w=assert(world[a])
        w.checks+=1 samples+=1
        if w.checks<=2 then
            check(active[w.hash] and models[w.hash],"request held through two readbacks")
            check(U.clock-applied[a]>=0.25*w.checks-0.00001,"timed readback")
        else check(active[w.hash] and not models[w.hash],"only the outfit request stays loaded") end
        local result=collections[b]
        for i=#w.pairs,1,-1 do table.insert(result,w.pairs[i]) end
        if mode=="mismatch"..w.checks then result[1]="0xABCDEF1234567890" end
        if mode=="short" then table.remove(result) end
        if mode=="extra" then table.insert(result,result[1]) end
        if mode=="duplicate" then
            -- Same length and all keys known, but the multiplicities differ.
            for i=2,#result do
                if result[i]~=result[1] then result[i]=result[1] break end
            end
        end
        return true
    elseif name=="VISE::_GET_OUTFIT_COLLECTION_ITEM" then
        if mode=="unterminated" and b==#collections[a] then return nil end
        return collections[a][b+1] or zero
    elseif name=="ITEMSETS::CREATE_ITEMSET" then assert(not items.open) items.open=true return 123
    elseif name=="ITEMSETS::IS_ITEMSET_VALID" then return true
    elseif name=="ITEMSETS::DESTROY_ITEMSET" then assert(items.open) table.clear(items)
    elseif name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then
        for p,w in world do if math.abs(w.x-a)<d then table.insert(items,p) end end
        return #items
    elseif name=="ITEMSETS::GET_ITEMSET_SIZE" then return #items
    elseif name=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then
        -- NPC-Wardrobe F21 passes a zero-based index first and the item set second.
        assert(items.open and b==123 and a>=0 and a<#items,"expected index, item set")
        return a+1
    elseif name=="MISC::_GET_PED_FROM_INDEXED_ITEM" then
        if mode=="transient" then mode=nil return string.rep("\0",16) end
        if mode=="invalid" then return nil end
        return items[a]
    elseif name=="VISE::_CREATE_PED" and expected[a] then
        assert(active[a] and models[a])
        if mode=="refused" then return 0 end
        created+=1
        if mode~="late" then
            local p=arrive(a,b)
            if mode=="ambiguous" then arrive(a,b) end
            if mode=="occupied" then world[p].vehicle="other" end
        end
        return 1
    elseif name=="ENTITY::DOES_ENTITY_EXIST" then return a==cab or world[a]~=nil
    elseif name=="PED::GET_VEHICLE_PED_IS_USING" then return helpers.current_vehicle(a) or string.rep("\0",16)
    elseif name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return previous(name,sig,a,b,c,d,...) or string.rep("\0",16)
    elseif name=="ENTITY::GET_ENTITY_MODEL" and world[a] then return world[a].hash
    elseif name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then return world[a] and world[a].ours
    elseif name=="ENTITY::IS_ENTITY_VISIBLE" then return world[a].visible==true
    elseif name=="ENTITY::SET_ENTITY_VISIBLE" then
        if b then check(world[a].checks==3,"no early visibility") end
        world[a].visible=b
    elseif name=="PED::IS_PED_IN_ANY_VEHICLE" then return helpers.current_vehicle(a)~=nil
    elseif name=="ENTITY::GET_ENTITY_SPEED" then return velocity
    elseif name=="INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED" then
        local w=assert(world[a])
        local parts=collections[tonumber(b)]
        check(active[w.hash] and table.concat(parts)==table.concat(active[w.hash].pairs),"ordered application")
        w.pairs,w.checks,applied[a]=table.clone(parts),0,U.clock
        return mode~="apply"
    elseif name=="ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY" then return true
    elseif name=="ENTITY::DELETE_ENTITY" then
        local p=buffer.readstring(a,0,16)
        assert(world[p] and world[p].ours and not helpers.current_vehicle(p))
        deleted+=1 world[p]=nil
    else return previous(name,sig,a,b,c,d,...) end
end

local function clean()
    check(not next(active) and not next(models) and not next(collections) and not next(items),"no request leaks")
end
local function job()
    return {ticket={id=71},cab=cab,spot=pickup,pickup=pickup,info={purpose="Standard"},phase="pickup",tries=0}
end
local function start(j)
    return pilot.begin(j,function(q) return q.spot end,function() return 0 end)
end
local function poll(j)
    for i=1,125 do
        advance()
        local handled,p=pilot.poll(j)
        if not handled or p or j.phase~="find" then return p end
    end
    error("unbounded request")
end
local dev=profiles.dev
config.wardrobePilot=false
profiles.dev=yes
check(not start(job()),"off switch blocks Developer")
profiles.dev=dev
config.wardrobePilot=true
if not trial then check(not start(job()),"legacy six and Phase One remain Developer only") end
profiles.dev=yes
if trial then profiles.cycle(12) end
mission=true check(not start(job()),"mission guard") mission=false
x=100
local integrated=pilot
for _,failure in {"model timeout","stream timeout","insert","load","refused","apply","short","extra","duplicate",
    "mismatch1","mismatch2","mismatch3"} do
    -- Each case starts a new VM-equivalent provider. Failed models stay out for that session.
    pilot=loaders["rydeme/passengers/pilot"]()
    mode=failure
    local j=job()
    check(start(j),failure)
    local failed=logs[#logs]:match("model=(0x%x+)")
    check(not poll(j) and j.phase=="pickup" and not start(j),"bounded fallback "..failure)
    check(not next(world),"no undressed ped "..failure)
    pilot.reset(j)
    for i=1,8 do
        local nextJob=job()
        check(start(nextJob) and failed and not logs[#logs]:find(failed,1,true),"failed look remains disabled")
        pilot.cancel(nextJob)
    end
    clean()
end
pilot=integrated
mode=nil
local j=job()
start(j) advance() pilot.poll(j)
cab="other" advance() pilot.poll(j) cab="cab"
check(j.phase=="pickup" and not pilot.poll(j),"vehicle change invalidates request")
clean()
j=job() start(j)
for i=1,3 do advance() pilot.poll(j) end
pilot.cancel(j)
check(not pilot.poll(j),"stale callback ignored")
clean()
-- Session 49. A valid reservation can change while a companion outfit
-- streams. Revalidate in the actual Pilot.poll submission path.
do
    pilot=loaders["rydeme/passengers/pilot"]()
    loaded["rydeme/passengers/pilot"]=pilot
    local spawn=loaders["rydeme/passengers/spawn"]()
    loaded["rydeme/passengers/pilot"]=integrated
    local peds=loaded["rydeme/passengers/peds"]
    local scan=peds.scan
    local host=vise.native.call
    local submitted
    vise.native.call=function(name,...)
        if name=="VISE::_CREATE_PED" then submitted=U.clock end
        return host(name,...)
    end
    for _,case in {"car","deadline","apply"} do
        local lead=job()
        lead.fare,lead.info="A",{purpose="Business",kind="Group",pax=3}
        local point={x=pickup.x+3,y=0,z=0}
        local r={ticket=lead.ticket,info=lead.info,cab=cab,pickup=pickup,spot=point,aim=point,
            phase="pickup",timer=0,tries=0,ordinal=3,stage=1,requests=0,waited=0,nextAt=0,
            createAt=U.clock,method="pavement walk",before={}}
        local createdBefore=created
        local function find(member)
            local handled,ped,fallback=pilot.poll(member)
            check(handled and not ped,"no unsafe handoff")
            return fallback
        end
        spawn.tick(lead,r,.03,start,find,pickup,true)
        check(r.phase=="find" and r.checkPlacement,"guard installed even after prior donor scan")
        local retryAt=r.createAt
        peds.scan=function(_,_,_,_,kind)
            return {size=if case=="car" and kind==2 then 1 else 0}
        end
        submitted=nil
        mode=if case=="apply" then "apply" else nil
        for _=1,60 do
            if case=="deadline" and pilot.failureStage(r)=="creation" then r.waited=5 end
            advance(.15)
            spawn.tick(lead,r,.15,start,find,pickup,true)
            if r.phase~="find" then break end
        end
        if case=="apply" then
            check(submitted and created==createdBefore+1 and r.createAt>=submitted+1.5
                and r.createAt>retryAt,"actual submission bounds failed verification retry")
        else
            check(not submitted and created==createdBefore and r.acquisitionFailure=="position invalidated",
                "no creation after "..case)
        end
        spawn.close(r)
        peds.scan=scan
        mode=nil
        clean()
    end
    vise.native.call=host
    pilot=integrated
end
-- Exercise fallback through the actual passenger manager, including the original donor dress.
-- Isolate the injected rejection so it cannot consume one of the Pool test's two riders.
do
    local isolated=loaders["rydeme/passengers/pilot"]()
    loaded["rydeme/passengers/pilot"]=isolated
    local manager=loaders["rydeme/passengers/manager"]()
    loaded["rydeme/passengers/pilot"]=integrated
    if citySix then
        local unmatched=job()
        unmatched.info.purpose="Nightlife"
        unmatched.excludeModel=data.models[5].model
        local before=created
        check(manager.make_fare(unmatched) and unmatched.source=="donor" and created==before,
            "no suitable style sends this booking straight to ordinary passenger selection")
        manager.find_spawn(unmatched)
        check(unmatched.phase=="wait" and not isolated.tracked(unmatched.fare),"ordinary fallback passenger ready")
        cleanup.handoff(unmatched.fare,false)
        table.clear(roster)
        clean()
    end
    j=job()
    mode="insert"
    check(manager.make_fare(j) and j.phase=="find","normal acquisition boundary")
    for i=1,15 do
        U.clock+=0.1
        isolated.tick()
        manager.find_spawn(j)
        if j.phase=="pickup" then break end
    end
    mode=nil
    check(j.phase=="pickup" and manager.make_fare(j) and j.source=="donor","one bounded attempt then donor")
    manager.find_spawn(j)
    check(j.phase=="wait" and j.fare=="A" and not isolated.tracked(j.fare),"existing provider retained")
    cleanup.handoff(j.fare,false)
    table.clear(roster)
    clean()
end

j=job()
start(j)
for i=1,3 do advance() pilot.poll(j) end
pilot.reset(j)
check(j.phase=="pickup" and not pilot.poll(j),"pending save reload")
clean()
j=job() start(j)
advance() pilot.poll(j)
mission=true
advance() pilot.poll(j)
mission=false
check(j.phase=="pickup" and not next(models),"mission interrupts streaming")
clean()

pilot=loaders["rydeme/passengers/pilot"]()
local function acquire(j)
    check(start(j),"pilot began")
    j.fare=assert(poll(j))
    check(active[world[j.fare].hash] and not next(models) and not next(collections) and not next(items),
        "one request per rider, temporary resources released")
    return j.fare
end
if trial then
    local saved,original=pilot,profiles.id
    local storage=vise.storage
    local store,writes={},0
    vise.storage={get=function(key) return store[key] end,set=function(key,value)
        check(key=="rydeme_riders_v1_"..profiles.id,"cosmetic storage only")
        store[key]=value
        writes+=1
        return true
    end}
    profiles.dev=dev
    local first={}
    for _,id in {1,2,3} do
        profiles.select(id)
        if id==3 then profiles.cycle(12) end
        local key="rydeme_riders_v1_"..id
        local recent={}
        for i=1,16 do
            -- Each acquisition reloads the module with the same session seed.
            pilot=loaders["rydeme/passengers/pilot"]()
            local one=job()
            one.info.purpose="Business"
            local before=writes
            local rider=acquire(one)
            local model=world[rider].hash
            local rule=active[model].jobs or require("rydeme/pilot/context")[model].jobs
            check(rule.Business and writes==before and pilot.strict()==(id==3),"profile context and no speculative writes")
            check(not table.find(recent,model),"recent rider excluded across reload")
            if i==1 then first[id]=model end
            table.insert(recent,model)
            if #recent>12 then table.remove(recent,1) end
            check(pilot.reserve(rider,cab,1),"profile seat reserved")
            seatOf[rider],occupants[1]=1,rider
            check(pilot.confirm(one) and pilot.confirm(one,true),"boarding and settlement recheck")
            check(writes==before+1 and not store[key]["13"] and store[key]["1"]==recent[1],"one bounded history update")
            vacate(rider) pilot.dismiss(rider)
            clean()
        end
    end
    check(first[1]==first[2] and first[2]==first[3],"profiles have independent initial history")
    profiles.cycle(12)
    profiles.select(1)
    pilot=loaders["rydeme/passengers/pilot"]()
    local stale=job()
    check(start(stale),"Lucia request")
    profiles.select(2)
    check(not poll(stale) and stale.phase=="pickup","profile change interrupts request")
    pilot.cancel(stale)
    clean()
    profiles.select(original)
    profiles.dev=yes
    vise.storage=storage
    pilot=saved
end
-- Matched acquisition with the entry's optional timing hook off and on.
do
    local saved,host,clock=pilot,vise.native.call,vise.time.clock
    local function run(detailed)
        pilot=loaders["rydeme/passengers/pilot"]()
        local stages,calls,reads={},0,0
        vise.time.clock=function() reads+=1 return clock() end
        vise.native.call=function(...) calls+=1 return host(...) end
        if detailed then
            U.perf=function(name,a,b)
                assert(b>=a)
                stages[name]=(stages[name] or 0)+1
            end
        end
        local first=U.clock
        local rider=acquire(job())
        local model=world[rider].hash
        local ticks=math.round((U.clock-first)*10)
        U.perf=nil
        vise.native.call,vise.time.clock=host,clock
        pilot.dismiss(rider)
        clean()
        return model,ticks,calls,reads,stages
    end
    local model,ticks,calls,reads=run(false)
    local other,elapsed,count,clocks,stages=run(true)
    check(model==other and ticks==elapsed and count==calls,"timing leaves acquisition unchanged")
    for _,name in {"model","request","stream","collection_build","collection_load","pilot_create",
        "discovery","grounding","application","cleanup","readback"} do
        check(stages[name],"measured "..name)
    end
    check(stages.readback==3,"three measured acquisition checks")
    print("3A probe acquisition ticks, calls, extra clock reads",ticks,calls,clocks-reads)
    pilot=saved
end
-- S1: compare scheduling through the same manager, car, pickup and 60 Hz
-- polling loop. First/repeat are script state only, never a host cache model.
do
    local path="rydeme/passengers/pilot"
    local saved,host=loaded[path],vise.native.call
    if trial then profiles.cycle(12) end
    for _,usePilot in {false,true} do
        config.wardrobePilot=usePilot
        local provider=loaders[path]()
        loaded[path]=provider
        local manager=loaders["rydeme/passengers/manager"]()
        local label=if usePilot then "pilot" else "donor"
        for pass=1,(if trial then 3 else 2) do
            local one=job()
            one.info.kind,one.info.purpose=if pass==3 then "Group" else "Solo","Hospitality"
            if pass==3 then one.info.pax=3 end
            local peak,creation,submitted,ready,reported=0,nil,nil,nil,0
            local calls,creates=0,0
            vise.native.call=function(name,...)
                calls+=1
                if name=="VISE::_CREATE_PED" then creates+=1 end
                return host(name,...)
            end
            U.perf=function(name)
                if name==label.."_create" then reported+=1 end
            end
            for i=0,180 do
                calls=0
                U.clock+=1/60
                provider.tick()
                if i==0 then check(manager.make_fare(one),"S1 matched pickup")
                else manager.find_spawn(one) end
                peak=math.max(peak,calls)
                if creates>0 and not submitted then submitted,creation=i,calls end
                if one.phase=="wait" then ready=i break end
            end
            U.perf,vise.native.call=nil,host
            check(creates==1 and reported==1 and ready and ready>submitted and one.fare,
                "one measured creation, separate discovery and handoff")
            if usePilot then
                check(world[one.fare].checks==3 and submitted>0,"staged pilot readbacks")
                provider.cancel(one) -- discard any unclaimed warm slots
                provider.dismiss(one.fare)
            else
                check(submitted==0 and one.source=="donor","ordinary creation preserved")
                cleanup.handoff(one.fare,false)
                table.clear(roster)
            end
            clean()
            print("3B control provider, kind, pass, submit/ready ticks, create/peak calls",label,one.info.kind,pass,submitted,ready,creation,peak)
        end
    end
    loaded[path]=saved
    if trial then profiles.cycle(12) end
end
-- T4: suspend at each real stage. Move only the wall clock, never game time.
do
    local saved,clock=pilot,vise.time.clock
    local W=require("rydeme/passengers/wardrobe")
    local advanceStage=W.advance
    local wall,current=0,nil
    vise.time.clock=function() return clock()+wall end
    W.advance=function(r)
        current=r
        return advanceStage(r)
    end
    local function beginAt(stage)
        pilot=loaders["rydeme/passengers/pilot"]()
        current=nil
        local one=job()
        check(start(one),"begin "..stage)
        for _=1,90 do
            if (current and current.stage or "model")==stage then return one end
            advance()
            pilot.poll(one)
        end
        error("unreached "..stage)
    end
    local recovered,failures=0,{}
    for _,stage in {"model","request","stream","build","load","create","find","first","second","retained"} do
        local before=created
        local one=beginAt(stage)
        for _=1,3 do
            wall+=10
            pilot.tick()
        end
        local rider=poll(one)
        if rider then
            check(created==before+1 and world[rider].checks==3,"one arrival and complete readback after "..stage)
            pilot.dismiss(rider)
            recovered+=1
        else
            table.insert(failures,stage)
        end
        clean()
    end
    check(recovered==10,"pause rejected stages: "..table.concat(failures,","))
    -- Short held callbacks and a missed-callback interval followed by one
    -- active frame must neither consume the readback wait nor restart it.
    local one=beginAt("first")
    local before=samples
    for _=1,5 do
        pilot.pause()
        wall+=0.8
        advance(0.01)
        pilot.poll(one)
    end
    U.real_tick()
    wall+=10
    U.clock+=0.1
    U.real_tick()
    pilot.tick()
    pilot.poll(one)
    check(samples==before and one.phase=="find","suspension cannot skip the initial delay")
    advance(0.11)
    pilot.poll(one)
    check(samples==before+1,"active readback progress retained")
    pilot.dismiss(assert(poll(one)))
    clean()
    U.real_tick()

    one=beginAt("request")
    advance(3.8)
    wall+=10
    pilot.tick()
    check(one.phase=="find","suspended near deadline")
    advance(0.21)
    check(one.phase=="pickup" and not start(one),"active expiry still rejects after pause")
    clean()
    one=beginAt("stream")
    for _=1,82 do wall+=0.1 pilot.tick() end
    check(one.phase=="pickup","ordinary stalled polls expire on wall time")
    clean()
    one=beginAt("model")
    for _,dt in {3.9,3.9,7.9,4.9} do
        advance(dt)
        pilot.poll(one)
    end
    wall+=10
    pilot.tick()
    check(one.phase=="find","under overall budget")
    advance(3.5)
    check(one.phase=="pickup","24 active second limit survives suspension")
    clean()
    one=beginAt("create")
    before=created
    wall+=10
    pilot.tick()
    mission=true
    pilot.poll(one)
    mission=false
    check(created==before and one.phase=="pickup","mission still interrupts before creation")
    clean()
    one=beginAt("find")
    wall+=10
    pilot.tick()
    pilot.cancel(one)
    check(not pilot.poll(one) and not next(world),"cancelled queue cannot resume")
    clean()
    one=beginAt("build")
    pilot.pause()
    wall+=10
    pilot.reset(one)
    pilot.tick()
    check(not pilot.poll(one),"reset during pause invalidates work")
    clean()
    if trial then
        pilot=loaders["rydeme/passengers/pilot"]()
        one=job()
        one.info={kind="Group",pax=3,purpose="Business"}
        check(start(one),"warm group")
        for _=1,5 do advance(0.03) pilot.poll(one) end
        wall+=30
        pilot.tick()
        local lead=assert(poll(one))
        for _=1,20 do advance(0.03) end
        wall+=30
        pilot.tick()
        local hashes={world[lead].hash}
        for i=2,3 do
            local member=job()
            member.ticket,member.info,member.ordinal=one.ticket,one.info,i
            member.excludeModel,member.otherModel=hashes[1],hashes[2]
            check(start(member) and logs[#logs-1]:find("prepared handoff stage=create",1,true),
                "warm slot retained after suspension")
            local ped=assert(poll(member))
            hashes[i]=world[ped].hash
            pilot.dismiss(ped)
        end
        pilot.dismiss(lead)
        clean()
    end
    print("3C offline recovered stages",recovered)
    W.advance,vise.time.clock,pilot=advanceStage,clock,saved
end
-- S2: interleave three independent owners through boarding, post-jump
-- verification and settlement. Count every read including the terminator.
do
    local saved,host=pilot,vise.native.call
    pilot=loaders["rydeme/passengers/pilot"]()
    local comparisons,reads,expectedReads=0,0,0
    local maps={}
    vise.native.call=function(name,sig,a,b,...)
        if name=="VISE::_GET_OUTFIT_COLLECTION_ITEM" then
            reads+=1
            if b==0 then comparisons+=1 end
        end
        return host(name,sig,a,b,...)
    end
    local trip=job()
    local riders={}
    for i=1,3 do
        local member=if i==1 then trip else job()
        member.ticket=trip.ticket
        local ped=acquire(member)
        expectedReads+=7*(#world[ped].pairs+1)
        local owner=cleanup.owner(ped)
        check(table.isfrozen(owner.expectedItems) and owner.seenItems~=owner.expectedItems
            and not maps[owner.expectedItems] and not maps[owner.seenItems],"rider-local comparison maps")
        maps[owner.expectedItems],maps[owner.seenItems]=ped,ped
        riders[i]=ped
        check(pilot.reserve(ped,cab,i-1),"three independent reservations")
        seatOf[ped],occupants[i-1]=i-1,ped
    end
    trip.first,trip.third=riders[2],riders[3]
    check(pilot.confirm(trip),"three boarding readbacks")
    pilot.recheck()
    check(pilot.watch(trip) and pilot.confirm(trip,true),"fresh recheck and settlement")
    check(comparisons==21 and reads==expectedReads,"all pairs plus seven terminators per rider")
    for _,ped in riders do
        local owner=cleanup.owner(ped)
        check(maps[owner.expectedItems]==ped and maps[owner.seenItems]==ped,"same two maps through settlement")
    end
    print("3D control comparisons and component reads",comparisons,reads)
    vise.native.call=host
    local W=require("rydeme/passengers/wardrobe")
    for _,fault in {"short","extra","duplicate","altered","unterminated"} do
        local owner=cleanup.owner(riders[1])
        mode=if fault=="altered" then "mismatch"..(world[riders[1]].checks+1) else fault
        local ok,err=pcall(W.snapshot,owner)
        mode=nil
        check(not ok and tostring(err):find("item/variant mismatch",1,true),"reject "..fault)
        check(W.snapshot(cleanup.owner(riders[2])) and W.snapshot(owner),"fresh reads after "..fault)
    end
    for _,ped in riders do vacate(ped) pilot.dismiss(ped) end
    clean()
    pilot=saved
end
-- T1: three seated riders over ten seconds. Count native and game UI
-- boundaries separately, then inject changes even without advancing time.
do
    local saved,host,flag=pilot,vise.native.call,vise.gameui.mission_flag
    pilot=loaders["rydeme/passengers/pilot"]()
    local trip,riders=job(),{}
    trip.phase="ride"
    for i=1,3 do
        local member=job()
        member.ticket=trip.ticket
        local ped=acquire(member)
        riders[i]=ped
        check(pilot.reserve(ped,cab,i-1),"T1 reservation")
        seatOf[ped],occupants[i-1]=i-1,ped
    end
    trip.fare,trip.first,trip.third=riders[1],riders[2],riders[3]
    check(pilot.confirm(trip),"T1 boarding")
    local calls,missions,seats,probes,ownership,peak,reads=0,0,0,0,0,0,0
    local pendingSeat,direct=nil,0
    vise.gameui.mission_flag=function() missions+=1 return flag() end
    vise.native.call=function(name,...)
        calls+=1
        if name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then
            seats+=1
            local _,_,index=...
            if index==pendingSeat then direct+=1 pendingSeat=nil end
        end
        if name=="PED::IS_PED_IN_VEHICLE" then
            probes+=1
            local _,ped=...
            pendingSeat=seatOf[ped]
        end
        if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then ownership+=1 end
        if name=="VISE::_GET_OUTFIT_COLLECTION_ITEM" then reads+=1 end
        return host(name,...)
    end
    for i=1,600 do
        U.clock+=1/60
        local n=calls
        assert(pilot.watch(trip))
        peak=math.max(peak,calls-n)
    end
    print("3E control native/peak/mission/seat/probes/ownership/items",calls,peak,missions,seats,probes,ownership,reads)
    check(ownership==1803 and direct==probes and probes>=138 and probes<=150,
        "all identities and scheduled reserved seats checked directly")
    check(missions==602 and seats>=probes and seats<2*probes,"only redundant observations removed")
    vise.native.call,vise.gameui.mission_flag=host,flag
    local W=require("rydeme/passengers/wardrobe")
    local snapshot=W.snapshot
    W.snapshot=function(r)
        local ok=snapshot(r)
        mission=true
        return ok
    end
    pilot.recheck()
    check(not pilot.watch(trip),"revalidate mission after a snapshot")
    W.snapshot=snapshot
    mission=true
    check(not pilot.watch(trip),"mission detected on next watch even at same timestamp")
    mission=false
    check(pilot.watch(trip),"mission recovery")
    occupants[1]="stranger"
    check(not pilot.confirm(trip,true),"fresh settlement rejects stolen seat")
    local latency=0
    repeat
        U.clock+=1/60
        latency+=1
    until not pilot.watch(trip) or latency>13
    check(latency<=13,"theft detected by scheduled seat probe")
    print("3E control theft detection ticks",latency)
    occupants[1]=riders[2]
    pilot.recheck()
    check(pilot.watch(trip),"fresh reservations restored")
    local lost=riders[3]
    world[lost].ours=false
    check(not pilot.watch(trip) and not pilot.confirm(trip,true),"ownership lost on next watch and settlement")
    world[lost].ours=true
    check(not pilot.watch(trip),"lost identity cannot revive")
    for _,ped in riders do vacate(ped) pilot.dismiss(ped) end
    world[lost]=nil
    clean()
    pilot=saved
end
-- M1: real pilot transitions, simulated host. Isolate terminal faults by VM.
do
    local path="rydeme/passengers/wardrobe"
    local saved,original,host=pilot,loaded[path],vise.native.call
    local before,handed,reads=created,released,samples
    pilot=loaders["rydeme/passengers/pilot"]()
    for i=1,500 do
        local rider=acquire(job())
        check(pilot.dismiss(rider) and not pilot.dismiss(rider),"one handoff")
        clean()
    end
    check(created-before==500 and released-handed==500 and samples-reads==1500
        and not cleanup.hasOwners() and not original.hasReleases(),"500 clean M1 cycles")
    for _,case in {"dismiss","cancel","snapshot","reset","unload"} do
        local W=loaders[path]()
        loaded[path]=W
        pilot=loaders["rydeme/passengers/pilot"]()
        local one=job()
        local target=if case=="snapshot" then "MISC::_RELEASE_OUTFIT_COLLECTION" else "MISC::_RELEASE_OUTFIT_REQUEST"
        local calls=0
        vise.native.call=function(name,...)
            if name==target then
                calls+=1
                if calls==1 then error("vise.native.call resolve failed for '"..name.."': unavailable") end
            end
            return host(name,...)
        end
        if case=="cancel" then
            check(start(one),"start pending request")
            for i=1,3 do advance() pilot.poll(one) end
            pilot.cancel(one)
        elseif case=="snapshot" then
            check(start(one) and not poll(one),"failed temporary release interrupts acquisition")
        else
            local rider=acquire(one)
            check(pilot.dismiss(rider) and not pilot.tracked(rider),"release survives detach")
        end
        check(W.hasReleases() and not start(job()),"suspend while unresolved")
        local attempts=calls
        if case=="reset" then pilot.reset(one) elseif case=="unload" then pilot.unload() end
        for i=1,10 do advance(0.25) end
        if case=="reset" or case=="unload" then
            check(W.hasReleases() and calls==attempts and next(active) and not start(job()),
                "explicit unresolved status without cross-world replay")
            table.clear(active) -- discard this simulated host
        else
            check(calls==attempts+1 and not W.hasReleases() and not next(world),"one safe retry: "..case)
            clean()
            local another=job()
            check(start(another),"pilot resumes after recovery")
            pilot.cancel(another)
        end
        vise.native.call=host
    end
    pilot,loaded[path]=saved,original
end
do
    local saved=pilot
    pilot=loaders["rydeme/passengers/pilot"]()
    for _,case in {{"Group",160,true},{"Group",175,true},{"Group",175.1,false},
                   {"Solo",150,true},{"Solo",150.1,false},{"Pool",150.1,false}} do
        local one=job()
        one.info.kind=case[1]
        x=pickup.x+case[2]
        local before=created
        check(start(one),"distance request")
        local rider=poll(one)
        if case[3] then
            check(rider and created==before+1,"create within pickup range")
            if case[1]=="Group" then check(one.groupQueuedAt~=nil,"group creation timestamp") end
            pilot.dismiss(rider)
        else
            check(not rider and created==before and one.phase=="pickup","distance fallback before create")
            check(logs[#logs-1]:find("distance interrupted",1,true),"distance logged separately")
        end
        clean()
    end
    local delayed=job()
    delayed.info.kind="Group"
    x=pickup.x+180
    check(start(delayed),"distance timeout request")
    advance(5)
    check(delayed.phase=="pickup" and logs[#logs-1]:find("distance interrupted",1,true),
        "distance timeout has no model penalty")
    clean()
    x=100
    pilot=saved
end
local p
if trial then
    local rules=require("rydeme/pilot/context")
    check(not pilot.strict(),"unrestricted opt in")
    local plan={pick={result={tag=6}},dest={result={tag=4}},period=1}
    check(pilot.tripContext(plan)==nil,"unrestricted preserves ordinary context")
    profiles.cycle(12)
    check(pilot.strict(),"strict default")
    local trip=pilot.tripContext(plan)
    check(trip.pickup==6 and trip.dropoff==4 and trip.period==1 and not plan.context,
        "Strict forwards endpoint direction and time without changing the plan")
    plan.context={accommodation="Hotel",pickup=1,via=2,dropoff=6,period=4}
    check(pilot.tripContext(plan)==plan.context,"retain resolved stay and airport precedence")
    local held=0
    for _,rule in rules do
        check(rule.cue~=nil and (rule.tag~="marine gear" or rule.cue=="equipment"),"generated Strict cue")
        if rule.cue=="equipment" then held+=1 end
    end
    if stage=="C" then check(held==59,"Stage C retains 54 protective and 5 marine pairs for Unrestricted") end
    config.wardrobeExpansion="invalid"
    local invalid=loaders["rydeme/passengers/pilot"]()
    check(invalid.strict() and not invalid.begin(job(),nil,nil),"bad stage fails closed without losing Strict")
    config.wardrobeExpansion=stage
    -- S3: rebuild the pre-index selector independently at each boundary.
    -- Observe table identities rather than noisy GC timings or model names.
    do
        local key="rydeme/pilot/selector"
        local selector=require(key)
        local saved=pilot
        local lists,rows={},{}
        local builds,copies,distinctLists,distinctRows,draws=0,0,0,0,0
        local coverage,disabled={},{}
        local purpose
        loaded[key]={new=function(models,enabled,allowed,seed,context,live,across,pending,history,jobPurpose)
            builds+=1
            if not lists[models] then lists[models]=true distinctLists+=1 end
            if purpose then
                for _,m in models do
                    copies+=1
                    if not rows[m] then rows[m]=true distinctRows+=1 end
                end
            end
            local expectedModels,permissions={},{}
            for _,m in data.models do
                if purpose then
                    local rule=rules[m.model]
                    local match=rule.jobs[purpose]
                    for i=2,#m.looks do match=match or m.looks[i].jobs[purpose] end
                    if not match or rule.cue=="equipment" then continue end
                    m=table.clone(m)
                    m.style=rule.tag
                    m.strictCue=rule.cue
                    m.jobs=rule.jobs
                end
                table.insert(expectedModels,m)
                if not disabled[m.model] then
                    permissions[m.model]={}
                    for _,look in m.looks do permissions[m.model][look.outfit]=true end
                end
            end
            check(#models==#expectedModels,"purpose index size")
            for i,m in expectedModels do
                assert(models[i].model==m.model and models[i].style==m.style and models[i].strictCue==m.strictCue
                    and (allowed[m.model]~=nil)==(permissions[m.model]~=nil),"ordered eligibility and rejection")
            end
            local reference=selector.new(expectedModels,{[3]=true,[4]=true,[1]=extra>=1,[2]=extra>=2,[5]=extra>=3},permissions,
                521+Pick.session%1000000,false,coverage,true,function(m,info)
                    return rules[m.model].jobs[info.purpose]
                end,{ages=table.clone(history.ages),families=table.clone(history.families),heads=table.clone(history.heads)},purpose)
            local actual=selector.new(models,enabled,allowed,seed,context,live,across,pending,history,jobPurpose)
            return function(info,a,b)
                local control=assert(reference(info,a,b))
                local choice=assert(actual(info,a,b))
                check(control.model==choice.model and control.outfit==choice.outfit and control.phase==choice.phase
                    and table.concat(control.pairs)==table.concat(choice.pairs),"exact seeded selection")
                draws+=1
                return choice
            end
        end}
        pilot=loaders["rydeme/passengers/pilot"]()
        local session=Pick.session
        for round=1,3 do
            Pick.session=round*237
            for _,category in {"Business","Hospitality","Resort","Airport transfer","Leisure","Shopping",
                "Standard","Nightlife","Residential commute","Transport connection","Unrestricted"} do
                local unrestricted=category=="Unrestricted"
                if unrestricted then profiles.cycle(12) end
                purpose=if unrestricted then nil else category
                local ids={}
                for i=1,3 do
                    local one=job()
                    one.info.purpose=purpose or "Business"
                    one.info.context={pickup=6,dropoff=4,period=i}
                    one.info.rideId=({"Saver","Executive","Premium"})[i]
                    one.excludeModel,one.otherModel=ids[1],ids[2]
                    check(start(one),"seeded purpose change")
                    local hash=assert(logs[#logs]:match("model=(0x%x+)"))
                    table.insert(ids,hash)
                    if round==2 and category=="Hospitality" and i==1 then
                        mode="refused"
                        check(not poll(one),"fresh rejection after index reuse")
                        mode=nil
                        disabled[hash]=true
                    else
                        pilot.cancel(one)
                    end
                    clean()
                end
                if unrestricted then profiles.cycle(12) end
            end
        end
        Pick.session,loaded[key],pilot=session,selector,saved
        check(draws==99 and builds==34,"selector reseeded on each boundary only")
        check(distinctLists==11 and distinctRows<=#data.models,"bounded purpose lists and contextual copies")
        print("3D control draws, lists before/actual, styled rows before/actual",draws,builds,distinctLists,copies,distinctRows)
    end
    local pre=created
    for i=1,5+extra do pilot.preload({info={purpose="Business"}}) end
    check(created==pre and not next(active) and logs[#logs]:find("Wardrobe preload Business",1,true),
        "prepare Business before pickup without streaming or selecting")
    for _,purpose in {"Standard","Business","Nightlife","Shopping","Resort","Airport transfer","Leisure","Hospitality","Residential commute","Transport connection"} do
        for _,kind in {"Solo","Group","Shared"} do
            local ids={}
            for n=1,(if kind=="Solo" then 1 else 3) do
                local one=job()
                one.info.purpose,one.info.kind=purpose,kind
                one.excludeModel,one.otherModel=ids[1],ids[2]
                local rider=acquire(one)
                local hash=world[rider].hash
                check((active[hash].jobs or rules[hash].jobs)[purpose] and not table.find(ids,hash),"strict "..kind.." "..purpose)
                check(rules[hash].cue~="equipment","Strict equipment hold")
                table.insert(ids,hash)
                pilot.dismiss(rider)
                clean()
            end
        end
    end
    do
        local lead=job()
        lead.info={purpose="Business",kind="Group",pax=3}
        local before=created
        check(start(lead),"group lead started")
        for _=1,5 do advance(0.03) pilot.poll(lead) end
        local count=0
        local heads={}
        for hash,look in active do
            count+=1
            check((look.jobs or rules[hash].jobs).Business,"business preparation")
            if look.family then
                check(not heads[look.family],"no shared head in prepared group")
                heads[look.family]=true
            end
        end
        check(count==3 and created==before,"three concurrent outfit requests before creation")
        pilot.cancel(lead)
        clean()
    end
    do
        -- M1: the two warm slots and lead must each keep their own failed release.
        local lead=job()
        lead.info={purpose="Business",kind="Group",pax=3}
        check(start(lead),"group release fault setup")
        for _=1,5 do advance(0.03) pilot.poll(lead) end
        local host,attempts=vise.native.call,{}
        vise.native.call=function(name,sig,value,...)
            if name=="MISC::_RELEASE_OUTFIT_REQUEST" then
                attempts[value]=(attempts[value] or 0)+1
                if attempts[value]==1 then error("vise.native.call resolve failed for '"..name.."': unavailable") end
            end
            return host(name,sig,value,...)
        end
        pilot.cancel(lead)
        check(next(active) and not start(job()),"unresolved group releases block new work")
        advance(0.3)
        vise.native.call=host
        local recovered=0
        for _,calls in attempts do
            check(calls==2,"only one retry per group resource")
            recovered+=1
        end
        check(recovered==3,"all three group requests recovered")
        clean()
    end
    do
        local before=created
        local lead=job()
        lead.info={purpose="Business",kind="Group",pax=3}
        check(start(lead),"second group")
        local passengers={assert(poll(lead))}
        for _=1,24 do advance(0.03) end
        check(created==before+1,"prepared companions remain unspawned")
        for i=2,3 do
            local member=job()
            member.ticket,member.info,member.ordinal=lead.ticket,lead.info,i
            member.excludeModel=world[passengers[1]].hash
            if i==3 then member.otherModel=world[passengers[2]].hash end
            check(start(member) and logs[#logs-1]:find("prepared handoff stage=create",1,true),"prepared companion handed off")
            advance(0.03)
            pilot.poll(member)
            check(created==before+i,"only approved rider created")
            passengers[i]=assert(poll(member))
            pilot.cancel(member)
        end
        for _,ped in passengers do pilot.dismiss(ped) end
        clean()
    end
    local business=job()
    business.info.purpose="Business"
    mode="refused"
    check(start(business),"strict business request")
    local refused=logs[#logs]:match("model=(0x%x+)")
    local permitted=false
    for _,look in looksByModel[refused] do
        if (look.jobs or rules[refused].jobs).Business then permitted=true end
    end
    check(permitted and not poll(business),"business model refused")
    mode=nil
    local replacement=acquire(business)
    local retryHash=world[replacement].hash
    check(retryHash~=refused and (active[retryHash].jobs or rules[retryHash].jobs).Business,
        "only another business passenger can replace a failed business spawn")
    pilot.dismiss(replacement)
    clean()
    local unknown=job()
    unknown.info.purpose="Unmapped"
    check(not require("rydeme/passengers/manager").make_fare(unknown),"no generic donor for unknown purpose")
    profiles.cycle(12)
    pilot=loaders["rydeme/passengers/pilot"]()
end
if full or trial then
    local seen={}
    if trial then
        local rules=require("rydeme/pilot/context")
        local count=0
        for key,rule in rules do
            check(expected[key] and expected[key].outfit==rule.outfit,"exact contextual eligibility")
            count+=1
        end
        check(count==total,"eligible preferred combinations")
    end
    local previousPhase=nil
    -- Standard in Unrestricted covers the original 270 plus A and B.
    -- Stage C stays on its named jobs, including after a cached purpose switch.
    local pendingJobs={}
    if stage=="C" then
        for purpose,n in {["Residential commute"]=46,Leisure=4,Nightlife=3,Shopping=1} do
            for _=1,n do table.insert(pendingJobs,purpose) end
        end
    end
    for i=1,(if trial then total else 69) do
        local one=job()
        local purpose=pendingJobs[i-467]
        if purpose then one.info.purpose=purpose end
        local rider=acquire(one)
        local hash=world[rider].hash
        if stage=="C" then
            check((phases[hash]==5)==(purpose~=nil),"pending trial purpose boundary")
            if purpose then
                local jobs=require("rydeme/pilot/context")[hash].jobs
                check(jobs[purpose] and not jobs.Business and not jobs.Standard,"pending trial context")
            end
        end
        check(not seen[hash] and expected[hash],"unique pilot draw")
        if trial and i<=144 then
            check(previousPhase~=phases[hash],"rotate phase while both have unused candidates")
            previousPhase=phases[hash]
        end
        seen[hash]=true
        check(pilot.reserve(rider,cab,1),"reservation")
        seatOf[rider],occupants[1]=1,rider
        check(pilot.confirm(one),"boarding")
        advance(6)
        check(pilot.watch(one) and pilot.confirm(one,true),"delayed and settlement checks")
        vacate(rider) pilot.dismiss(rider)
        clean()
    end
    for _,purpose in {"Business","Nightlife","Shopping","Resort","Airport transfer","Leisure","Hospitality","Residential commute","Transport connection"} do
        local one=job()
        one.info.purpose=purpose
        local rider=acquire(one)
        pilot.dismiss(rider)
        clean()
    end
end
if citySix then
    for _,m in data.models do
        local probe=job()
        probe.info.purpose=({formal="Business",business="Business",casual="Shopping",visitor="Resort",evening="Nightlife"})[m.style]
        for _,other in data.models do
            if other~=m and (other.style==m.style or (probe.info.purpose=="Business" and (other.style=="formal" or other.style=="business")) or (m.style=="casual" and other.style=="visitor")) then
                if probe.excludeModel then probe.otherModel=other.model else probe.excludeModel=other.model end
            end
        end
        local rider=acquire(probe)
        check(world[rider].hash==m.model,"context selection "..m.model)
        pilot.dismiss(rider)
        clean()
    end
    local one,two=job(),job()
    one.info.purpose="Business"
    one.excludeModel=data.models[4].model
    two.ticket=one.ticket
    p=acquire(one)
    check(world[p].hash==data.models[2].model,"formal control")
    check(pilot.reserve(p,cab,1) and not pilot.confirm(one),"reservation alone is insufficient")
    seatOf[p],occupants[1]=1,p
    check(pilot.confirm(one),"solo boarded")
    local count=samples
    advance(1)
    check(pilot.confirm(one) and samples==count,"route selection does not duplicate boarding snapshot")
    advance(6)
    check(pilot.watch(one) and samples==count+1,"solo in-ride match")
    for i=1,48 do
        advance(5)
        check(pilot.watch(one) and samples==count+1,"no recurring full reads in Basic")
    end
    pilot.recheck()
    check(pilot.watch(one) and samples==count+2,"world jump revalidates outfit")
    check(pilot.watch(one) and samples==count+2,"jump consumed once")
    mode="mismatch7"
    check(not pilot.confirm(one,true) and samples==count+3,"settlement always takes fresh sample")
    mode=nil
    two.info.purpose="Business"
    two.excludeModel=one.excludeModel
    check(not start(two),"failed formal look remains excluded")
    vacate(p) pilot.dismiss(p)
    check(not pilot.tracked(p) and not next(world),"solo dismissal")
    clean()
    pilot=loaders["rydeme/passengers/pilot"]()
    local value=profiles.value
    profiles.value=function(index) return if index==11 then "Detailed" else value(index) end
    one=job()
    p=acquire(one)
    check(pilot.reserve(p,cab,1),"detailed reservation")
    seatOf[p],occupants[1]=1,p
    check(pilot.confirm(one),"detailed boarding")
    count=samples
    for i=1,3 do
        advance(5)
        check(pilot.watch(one) and samples==count+i,"detailed interval")
    end
    mode="mismatch8"
    advance(5)
    check(not pilot.watch(one),"detailed late mismatch detected")
    mode=nil
    vacate(p) pilot.dismiss(p)
    profiles.value=value
    clean()
else
    -- Two independent requests, no duplicate seats even if the engine reports both free.
    local one,two=job(),job()
    two.ticket=one.ticket
    local q
    p,q=acquire(one),acquire(two)
    one.first=q
    check(world[p].hash~=world[q].hash and pilot.reserve(p,cab,1) and not pilot.reserve(q,cab,1),"one seat per rider")
    check(pilot.reserve(q,cab,2) and not pilot.confirm(one),"reserved is not occupied")
    seatOf[p],seatOf[q],occupants[1],occupants[2]=1,2,p,q
    check(pilot.confirm(one),"confirmed pair")
    local stale=table.clone(one)
    stale.ticket={id=one.ticket.id}
    check(not pilot.confirm(stale) and not pilot.watch(stale),"same number, stale ticket")
    world[q].vehicle="other"
    check(not pilot.confirm(one),"wrong vehicle")
    world[q].vehicle=nil
    occupants[2]="unrelated"
    check(not pilot.watch(one),"seat stolen")
    occupants[2]=q
    mode="mismatch5"
    advance(6)
    check(not pilot.watch(one),"ride recheck mismatch")
    check(not start(job()),"mismatch routes next pickup to existing provider")
    mode=nil
    velocity=9
    pilot.dismiss(p) pilot.dismiss(q)
    check(not exits[p] and not exits[q],"no moving exit")
    velocity=0 waitAtExit=true
    for i=1,6 do advance(3.1) end
    check(exits[p]==3 and exits[q]==3 and pilot.tracked(p) and pilot.tracked(q),"bounded failed exit, no release")
    vacate(p) vacate(q) advance(0.3)
    check(not pilot.tracked(p) and not pilot.tracked(q) and not next(world),"confirmed dismissal")
    waitAtExit=false
    pilot=loaders["rydeme/passengers/pilot"]()
    one,two=job(),job()
    two.ticket=one.ticket
    p,q=acquire(one),acquire(two)
    one.first=q
    pilot.reset(one)
    check(not cleanup.hasOwners() and not one.fare and not one.first,"all owners cleared on shared reload")
    world[p],world[q]=nil,nil
    clean()
end
pilot=loaders["rydeme/passengers/pilot"]()
j=job() p=acquire(j)
world[p].ours=false
local detachedBefore=cleared
check(not pilot.watch(j) and pilot.dismiss(p) and world[p] and cleared==detachedBefore+1,"no action after ownership loss")
world[p]=nil
j=job() p=acquire(j)
pilot.reset(j)
check(not j.fare and not pilot.tracked(p) and world[p],"reload forgets recycled handles")
world[p]=nil clean()

-- M2: read failures block commands and settlement without retiring the rider.
do
    local host=vise.native.call
    local one=job()
    local rider=acquire(one)
    local hash=world[rider].hash
    check(pilot.reserve(rider,cab,1),"M2 reservation")
    seatOf[rider],occupants[1]=1,rider
    check(pilot.confirm(one),"M2 boarding")
    local fail,reads,commands=nil,0,0
    vise.native.call=function(name,sig,a,...)
        if a==rider then
            if name=="ENTITY::GET_ENTITY_MODEL" then
                reads+=1
                if fail=="snapshot" and reads==2 then error("intermittent model read") end
                if fail=="zero" then return zero end
            end
            if name==fail then error("unavailable identity read") end
            if name:match("^TASK::") then commands+=1 end
        end
        return host(name,sig,a,...)
    end
    fail="snapshot"
    check(not pilot.confirm(one,true) and reads==2 and active[hash],"failed settlement read retains outfit")
    fail=nil
    check(pilot.confirm(one,true),"settlement requires a fresh successful check")
    local before=released
    waitAtExit=true
    for _,fault in {"ENTITY::GET_ENTITY_MODEL","zero","PED::IS_PED_A_PLAYER",
            "ENTITY::IS_ENTITY_A_MISSION_ENTITY","ENTITY::DOES_ENTITY_EXIST"} do
        fail=fault
        check(pilot.dismiss(rider),"dismissal still owned")
        advance(0.3)
        check(pilot.tracked(rider) and cleanup.owner(rider).seat==1 and active[hash]
            and not exits[rider] and commands==0 and released==before,"unknown identity holds seat and outfit")
    end
    fail=nil
    advance(0.3)
    check(exits[rider]==1 and active[hash],"verified rider can exit")
    vacate(rider)
    fail="ENTITY::GET_ENTITY_MODEL"
    advance(3.1)
    check(pilot.tracked(rider) and active[hash] and commands==0,"verify identity after exit")
    fail=nil
    advance(0.3)
    check(released==before+1 and commands==1 and not pilot.tracked(rider),"single recovered handoff")
    waitAtExit=false
    rider=acquire(job())
    hash=world[rider].hash
    local lost=cleared
    world[rider].hash="0x1111111111111111"
    check(not pilot.safe(rider),"confirmed model change")
    world[rider].hash=hash
    check(pilot.dismiss(rider) and cleared==lost+1 and commands==1 and not exits[rider]
        and world[rider] and not pilot.tracked(rider),"reused handle receives no commands")
    world[rider]=nil
    vise.native.call=host
    clean()
end

-- M3: stalled exits retain their own seats, then recover independently.
do
    local saved,host=pilot,vise.native.call
    pilot=loaders["rydeme/passengers/pilot"]()
    local riders,hashes={},{}
    for i=1,3 do
        local one=job()
        one.excludeModel,one.otherModel=hashes[1],hashes[2]
        local rider=acquire(one)
        riders[i],hashes[i]=rider,world[rider].hash
        check(pilot.reserve(rider,cab,i-1),"M3 reserve")
        seatOf[rider],occupants[i-1]=i-1,rider
    end
    local before,from=released,#logs+1
    local probes,early,late=0,0,0
    local missing,fault=false,nil
    vise.native.call=function(name,sig,a,...)
        if name==fault then error("unavailable vehicle read") end
        if name=="ENTITY::DOES_ENTITY_EXIST" and a==cab and missing then return false end
        if name=="ENTITY::GET_ENTITY_MODEL" and a==riders[1] then probes+=1 end
        return host(name,sig,a,...)
    end
    velocity,waitAtExit=8,true
    for _,rider in riders do pilot.dismiss(rider) end
    check(not start(job()),"full exit backlog blocks new pilot work")
    advance(1)
    velocity=0
    fault="PED::IS_PED_IN_ANY_VEHICLE"
    advance(1)
    fault=nil
    for _,rider in riders do check(not exits[rider],"no command while moving or unreadable") end
    for i=1,2400 do
        advance(0.25)
        if i==80 then early=probes elseif i==2320 then late=probes end
    end
    check(probes-late<=6 and early>probes-late and probes<300,"600s backoff")
    local warnings=0
    for i=from,#logs do
        if logs[i]:find("exit pending age=",1,true) and logs[i]:find("attempts=3 pending=3",1,true) then warnings+=1 end
    end
    check(warnings>0 and warnings<=30,"bounded backlog reports")
    for i,rider in riders do
        check(exits[rider]==3 and active[hashes[i]] and cleanup.owner(rider).seat==i-1,"stalled rider protected")
    end
    for _,rider in riders do vacate(rider) end
    for _,name in {"PED::GET_VEHICLE_PED_IS_USING","ENTITY::DOES_ENTITY_EXIST","VEHICLE::GET_PED_IN_VEHICLE_SEAT"} do
        fault=name
        advance(4.1)
        check(released==before,"unreadable exit remains protected")
    end
    fault=nil
    occupants[0]=riders[1]
    advance(4.1)
    check(released==before+2 and active[hashes[1]],"remaining seat blocks only its rider")
    missing=true
    advance(4.1)
    occupants[0]=nil
    advance(4.1)
    check(released==before+3 and not cleanup.hasOwners(),"destroyed vehicle and verified on-foot handoff once")
    waitAtExit=false
    vise.native.call=host
    clean()
    local nextJob=job()
    check(start(nextJob),"acquisition resumes after handoff")
    pilot.cancel(nextJob)
    pilot=saved
end

-- M4: reset at different stages of the same Group ticket. Recycled handles are off limits.
do
    local saved,host=pilot,vise.native.call
    for _,stage in {"preparation","queued","boarding","ride","paid","closing","unload"} do
        pilot=loaders["rydeme/passengers/pilot"]()
        local lead=job()
        lead.info={purpose="Business",kind="Group",pax=3}
        local member=job()
        member.ticket,member.info,member.ordinal=lead.ticket,lead.info,2
        lead.party={members={lead,member}}
        local rider
        if stage=="preparation" or stage=="queued" then
            local before=created
            check(start(lead),"Group generation setup")
            for i=1,40 do
                advance(0.04)
                pilot.poll(lead)
                if (stage=="preparation" and i==4) or created>before then break end
            end
            check(next(active) and created==before+(if stage=="queued" then 1 else 0),"correct acquisition stage")
        else
            check(start(lead),"begin Group with concurrent preparation")
            rider=assert(poll(lead))
            lead.fare=rider
            check(pilot.reserve(rider,cab,1),"pending Group seat")
            if stage~="boarding" then
                seatOf[rider],occupants[1]=1,rider
                check(pilot.confirm(lead),"active Group seat")
                if stage=="paid" then cleanup.paid(rider,lead.ticket.id,1) end
                if stage=="closing" then waitAtExit=true pilot.dismiss(rider) end
            end
        end
        local touched=0
        vise.native.call=function(name,...)
            if name:match("^TASK::") or name:match("^ENTITY::") or name:match("^PED::") then touched+=1 end
            return host(name,...)
        end
        if stage=="unload" then
            waitAtExit=true
            pilot.unload()
            check(exits[rider]==1 and pilot.tracked(rider) and active[world[rider].hash]
                and logs[#logs]:find("unresolved",1,true),"blocked teardown has explicit outstanding ownership")
            -- End this simulated host. No callback into the old world.
            touched=0
        end
        pilot.reset(lead)
        cleanup.reset()
        advance(10)
        check(not pilot.poll(lead) and not pilot.poll(member) and not cleanup.hasOwners()
            and not lead.fare and touched==0,"no old Group commands at "..stage)
        clean()
        vise.native.call=host
        waitAtExit=false
        if rider then vacate(rider) end
        table.clear(world)
    end
    pilot=saved
end

-- An actual two-stop RydePool booking through the entry point, no early credit.
local function switchDriver(id)
    local old=profiles.id
    check(Stats.activate(id),"activate test driver")
    require("rydeme/career/career").switch(old,false)
    require("rydeme/storage/preferences").switch(old,false)
    Tiers.switch(old,false)
    require("rydeme/notifications/journal").switch(old,false)
end
pilot=integrated
if not citySix then
    if trial then profiles.cycle(12) end
    local firstLog=#logs+1
    profiles.dev=dev
    config.groups.weights.Economy={0,0,100}
    ready()
    if trial then
        switchDriver(3)
        take()
        check(not Ride.trip() and not Offer.pending(),"driver change withdraws the old profile's quote")
        profiles.choose(3,4)
        ready()
    else profiles.dev=yes end
    take()
    x=100
    loaded["rydeme/passengers/boarding"].side_of=function(_,ped)
        return if Ride.trip().first then "left" else "right",true
    end
    runUntil(function() return Ride.trip() and Ride.trip().first end,"pilot Pool first",65)
    for i=200,600,100 do x=i frame() end
    runUntil(function() return Ride.trip() and Ride.trip().phase=="ride" end,"pilot Pool second",65)
    local trip=assert(Ride.trip())
    local poolPhases={phases[world[trip.first].hash],phases[world[trip.fare].hash]}
    check(credits==0 and pilot.tracked(trip.first) and pilot.tracked(trip.fare) and Group.together(trip),"Pool boarding")
    local before=samples
    local timingStart=#logs+1
    local originalClock=vise.time.clock
    local simulatedTime=U.clock
    vise.time.clock=function() return simulatedTime end
    for i=1,55 do simulatedTime+=0.1 frame() end
    vise.time.clock=originalClock
    check(samples>=before+2,"in-ride readbacks")
    local gaps=0
    for i=timingStart,#logs do
        if logs[i]:find("tick gap #"..trip.ticket.id.." ",1,true) then
            gaps+=1
            check(logs[i]:find("between_ms=",1,true) and logs[i]:find("prior_ms=",1,true),"gap timing fields")
        end
    end
    check(gaps>0 and gaps<=6,"rate limited Developer timing on simulated 100ms frames")
    for i=700,2100,100 do x=i frame() end
    frame()
    check(credits==0 and trip.record.closed and trip.record.row.total>0 and not Ride.on_ride() and not next(world),
        "simulated Developer settlement and both exits without cash")
    for rider=1,2 do
        local tag=(if trial then "Phase "..poolPhases[rider].." #" elseif full then "Phase 1 #" else "City Six #")..trip.ticket.id.." rider="..rider.." "
        local order={" queued "," created "," applied "," first matched "," second matched "," retained matched ",
            " max_poll_gap_ms="," seat verified "," in-ride match"," outfit request released"," exit confirmed "}
        local wanted=1
        for i=firstLog,#logs do
            if logs[i]:find(tag,1,true) and logs[i]:find(order[wanted],1,true) then
                wanted+=1
                if wanted>#order then break end
            end
        end
        check(wanted>#order,"independent rider evidence "..rider.." missing stage "..wanted)
    end
    clean()
end

-- Exercise normal paid bookings through the same manager after Developer use.
if trial then
    profiles.dev=dev
    for _,id in {1,2} do
        switchDriver(id)
        check(not pilot.strict(),"normal catalogue with donor fallback")
        local prior,balance,rides=credits,money,Stats.now.rides
        config.groups.weights.Economy={100,0,0}
        ready() take()
        x=100
        runUntil(function() return Ride.trip() and Ride.trip().phase=="ride" end,"paid rider aboard",100)
        local trip=Ride.trip()
        check(pilot.tracked(trip.fare) and credits==prior and not trip.info.test,"paid catalogue rider")
        for i=200,2100,100 do x=i frame() end
        frame()
        check(trip.record.closed and trip.record.row.total>0 and credits==prior+1
            and money==balance+trip.record.row.total and Stats.now.rides==rides+1,"single paid catalogue settlement")
        check(not Ride.on_ride() and not next(world),"paid passenger exit")
        clean()
    end
    switchDriver(3)
end

-- No handle can be inferred from other occupants or an ambiguous scan.
x=100
if trial then
    local saved=pilot
    pilot=loaders["rydeme/passengers/pilot"]()
    check(pilot.strict(),"late recovery uses strict rules")
    local function delayed()
        local one=job()
        one.info.purpose="Business"
        mode="late"
        local before=created
        check(start(one),"begin late arrival")
        for i=1,30 do
            advance()
            pilot.poll(one)
            if created>before then break end
        end
        check(created==before+1,"one queued creation")
        local hash=next(active)
        for i=1,44 do advance() pilot.poll(one) end
        check(active[hash] and one.phase=="find","still observing after four seconds")
        return one,hash
    end
    local one,hash=delayed()
    local handle=arrive(hash,100)
    check(poll(one)==handle,"verified arrival within grace")
    pilot.dismiss(handle)
    clean()
    one,hash=delayed()
    for i=1,18 do advance() pilot.poll(one) end
    check(one.phase=="pickup" and pilot.blocked(hash),"timeout in quarantine")
    mode=nil
    local replacement=acquire(one)
    check(world[replacement].hash~=hash,"different replacement model")
    local late=arrive(hash,100)
    advance(0.25)
    check(world[replacement] and not world[late],"only late arrival removed")
    pilot.dismiss(replacement)
    clean()
    one,hash=delayed()
    for i=1,62 do advance() pilot.poll(one) end
    check(pilot.blocked(hash) and not pilot.blocked("other"),"missing model stays isolated")
    mode=nil
    replacement=acquire(one)
    check(world[replacement].hash~=hash,"unrelated model survives empty timeout")
    pilot.dismiss(replacement)
    clean()
    pilot=saved
end
local priorCreates=created
mode="transient"
j=job()
local recovered=acquire(j)
check(created==priorCreates+1 and not mode and world[recovered].checks==3,"retry whole scan without duplicate creation")
pilot.dismiss(recovered)
clean()
local savedPilot=pilot
pilot=loaders["rydeme/passengers/pilot"]()
mode="invalid"
j=job()
check(start(j) and not poll(j) and not start(job()),"persistent invalid handle fails closed")
clean()
table.clear(world)
pilot=savedPilot
local prior=deleted
mode="occupied"
j=job() start(j)
for i=1,15 do advance() pilot.poll(j) end
pilot.cancel(j)
check(deleted==prior,"no occupied deletion")
pilot.reset(j) table.clear(world)
mode="late"
j=job() start(j)
for i=1,15 do advance() pilot.poll(j) end
local hash=next(active)
pilot.cancel(j)
check(pilot.blocked("unrelated"),"no overlapping donor while waiting for arrival")
arrive(hash,100)
advance(0.2)
check(not pilot.poll(j) and not next(world),"late creation cleaned without adoption")
mode="ambiguous"
j=job() start(j)
prior=deleted
check(not poll(j) and deleted==prior and next(world),"ambiguous arrival untouched")
clean()
check(not start(job()),"unconfirmed cleanup blocks another pilot")
unload("test")
print(if trial then "All-profile wardrobe "..total.." checks" elseif full then "Phase 1 checks" else "City Six checks",checks,"readbacks",samples)

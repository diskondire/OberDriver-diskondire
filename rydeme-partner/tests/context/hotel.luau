local idx=require("rydeme/locations/index")
math.randomseed(6104)
local arrivals={}
for i,hour in {8,13,19,23} do
    local n=0
    for j=1,500 do
        local p=C.new(dense,hour,true,"Solo",500,7000,1800)
        p.forced=2
        C.tick(p,1/60)
        if p.target=="hospitality" then n+=1 end
        C.cancel(p,"sample")
    end
    arrivals[i]=n
end
print("Arrival draws per 500",table.concat(arrivals,","))
check(arrivals[1]<arrivals[2] and arrivals[2]<arrivals[3] and arrivals[4]<arrivals[3],"dayparts")
local seen,links={},{}
local function exercise(from,side,party,donor,wish)
    local p=C.new(from,13,donor,party,500,7000,wish)
    p.forced,p.direction=2,side
    run(p)
    if p.reason then return end
    local a,b=p.pick.result,p.dest.result
    local hotel=if a.tag==2 then a else b
    local link=if a.tag==2 then b else a
    local stay=idx.stays[hotel.slot]
    check(stay and p.context.accommodation==stay and p.context.arriving==(b.tag==2),"attributes")
    check(C.donorOK(p,donor) and not b.pickup_only and not a.no_way_in and not b.no_way_in,"access")
    local airport=link.tag==1 or (p.via and p.via.result.tag==1)
    check(p.purpose==(if airport then "Airport transfer" else stay.." Transfer"),"priority")
    if party=="Solo" then
        seen[stay..side]=true
        links[tostring(link.tag)..side]=true
        if link.tag==1 and stay=="Hotel" then links["airport"..side]=true end
    else
        seen[party]=true
    end
end
for _,slot in idx.hospitality do
    local row,tag=C.resolve(slot)
    local d=Pick.contextPlace(row,false,true)
    check(tag==2 and d and Pick.contextPlace(row,true,true),"source")
    local from={x=d.x+325,y=d.y,z=d.z}
    for _,side in {"Outbound","Return"} do
        for i=1,20 do
            exercise(from,side,"Solo",true,math.random(700,6500))
        end
    end
end
for i=1,80 do
    for _,party in {"Solo","Group","Shared"} do
        exercise(dense,if i%2==0 then "Return" else "Outbound",party,i%3~=0,math.random(700,6500))
    end
end
for _,side in {"Outbound","Return"} do
    for _,s in {"Hotel","Motel","Inn","Resort"} do check(seen[s..side],s..side) end
    for _,tag in {"airport","3","4","5","8"} do check(links[tag..side],tag..side) end
end
check(seen.Group and seen.Shared,"multiple")
-- Synthetic allowlist matches exercise preference and nearest eligible fallback.
local ids={}
for hash in require("rydeme/passengers/passers") do table.insert(ids,hash) end
vise.mm3_64=function(n) return if n=="a_m_m_business_01" then ids[2] else ids[3] end
local ped=loaders["rydeme/passengers/peds"]()
ped.scan=function() return {handles={"1","2","3"}} end
ped.ordinary=function() return true end
loaded.vise_helpers.entity_coords=function(id) return true,tonumber(id),0,0 end
vise.native.call=function(_,_,id) return ids[tonumber(id)] end
local function source(t,exclude) return ped.passer_by(0,0,0,40,nil,exclude,t) end
check(source({pickup=4})=="2" and source({accommodation="Resort"})=="3","preferred")
check(source({pickup=4},ids[2])=="1" and source({pickup=5})=="1","fallback")
print("Accommodation checks",checks)

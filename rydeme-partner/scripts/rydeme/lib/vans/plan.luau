-- The vehicle is supplied and driven by the tester. No model spawning or location lookup.
local P = {}
P.vehicles = {
    ["0xC38702A78B32861B"]="Vapid_Shuttle", -- vise-validate: model-hash
}
-- Selected stop coordinates. Ober Driver by armaku (c) 2026, https://github.com/armaku-mods/OberDriver
-- Some positions: gtadb.org and all contributors, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
-- Selected from the public location index. No free-form trip destinations.
local airport = {name="VCIA central lower", id=5585, x=-2303.6,y=-781.2,z=1.9}
local hotels = {
    {name="Banner", id=6185, x=-1685.1,y=-815.8,z=2.2},
}
P.routes = {}
for _,hotel in hotels do
    table.insert(P.routes,{airport,hotel})
    table.insert(P.routes,{hotel,airport})
end
P.pacing = {"Serial","Spaced","Together"}
P.sides = {"Right","Left","Both"}
P.modes = {"Journey","Parked"}
function P.defaults()
    return {mode=1, route=1, load=5, order={4,3,2,1,0}, schedule=1, side=1, fixture=1,
        bayClear=false, reverseExit=false}
end
function P.seats(options)
    return table.clone(options.order)
end
function P.check(o,census)
    assert(P.modes[o.mode] and P.routes[o.route] and P.sides[o.side] and P.pacing[o.schedule],"invalid_options")
    assert(o.fixture>=1 and o.fixture<=16,"invalid_fixture")
    local seats=P.seats(o)
    assert((o.load==4 or o.load==5) and #seats==o.load,"manifest_size")
    local seen={}
    local function check(s)
        assert(type(s)=="number" and s>=0 and s<o.load and s<census.limit and s%1==0,"seat_outside_census")
        assert(not seen[s],"duplicate_seat")
        assert(census.map[s]=="F","seat_occupied_or_warp_only")
        seen[s]=true
    end
    for _,s in seats do check(s) end
    for k in seats do assert(type(k)=="number" and k%1==0 and k>=1 and k<=o.load,"manifest_keys") end
    return seats
end
function P.distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end
function P.near(a,b)
    return P.distance(a,b)<=18 and math.abs(a.z-b.z)<=2.5
end
function P.side(o,i)
    return if o.side==1 or (o.side==3 and i%2==1) then 1 else -1
end
return P

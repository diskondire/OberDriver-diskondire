local profiles=require("rydeme/career/profiles")
local function test(direction,donor,kind)
    return run(C.new(dense,10,donor,kind or "Solo",500,3500,2200,direction))
end
check(not profiles.value(7) and test("To Central",true).reason,"no normal override")
profiles.select(3)
check(profiles.value(7)=="Off","fixture off by default")
profiles.cycle(7) profiles.cycle(7)
local close={x=-2280,y=-780,z=2}
local short=run(C.new(close,10,true,"Solo",500,3500,2200,profiles.value(7)))
check(not short.reason and short.pick.length<200 and not Pick.contextRound(24),"close airport pickup only")
fault="gap"
local broken=run(C.new(close,10,true,"Solo",500,3500,2200,profiles.value(7)))
check(broken.reason and not broken.dest and string.find(broken.help,"No pickup route"),"still checks nearby roads")
fault=nil
profiles.defaults()
check(profiles.value(7)=="Off","reset")
local tested=0
for _,t in {"Central","North","South"} do
    for _,direction in {"To ","From "} do
        profiles.cycle(7)
        local airport=profiles.value(7)
        check(airport==direction..t,"tools")
        local p=test(airport,true)
        if p.reason then print(p.reason,airport) end
        check(not p.reason and p.purpose=="Airport transfer","fixed transfer")
        local a,b=p.pick.result,p.dest.result
        local terminal=if direction=="To " then b else a
        check(terminal.tag==1 and terminal.z<3 and terminal.home,"lower terminal")
        check((if direction=="To " then a else b).slot==8841,"Nauticus")
        Pick.mark(a) Pick.mark(b)
        check(not test(airport,true,"Group").reason,"repeat and group")
        check(test(airport,true,"Shared").reason,"no second pickup")
        check((not test(airport,false).reason)==(direction=="To "),"donor")
        tested+=1
    end
end
profiles.cycle(7)
check(profiles.value(7)=="Off" and tested==6,"off")
print("airport directions",tested,"checks",checks)

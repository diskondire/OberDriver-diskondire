local P=require("rydeme/career/profiles")
local function request()
    return C.new(dense,12,true,"Solo",500,3500,1900)
end
math.randomseed(7312)
-- Force all three specialized choices to fail, then restore roads for Standard.
local p=request()
p.standardRate=0
fault="gap"
for i=1,400 do
    C.tick(p,1/60)
    if p.attempt==4 or p.done then break end
end
check(p.id==9 and #p.misses==3 and p.specials==3,"Standard after three specialized misses")
fault=nil
check(not run(p).reason and p.dest.length>=500 and p.attempt==4,"checked Standard")
local k=0
for _ in p.used do k+=1 end
check(k==4,"no repeated purpose")
-- Even when the first choice is Standard, a failed search has other options.
p=request()
p.standardRate=100
fault="gap"
for i=1,400 do
    C.tick(p,1/60)
    if p.attempt==2 or p.done then break end
end
fault=nil
check(p.first==9 and p.id~=9 and not run(p).reason,"Standard first may retry")
P.select(3)
check(P.value(8)=="Auto" and P.value(9)=="Auto" and P.value(10)=="Instant","defaults")
for id=1,9 do
    P.cycle(8)
    for i=1,3 do
        local q=run(request())
        check(q.attempt==1 and q.id==id,"forced rule")
        local t=q.context
        local label=if not t then P.value(8) elseif t.pickup==1 or t.dropoff==1 then "Airport transfer" else t.accommodation.." Transfer"
        check(q.purpose==label,"forced purpose")
        if id~=9 and i>1 then
            check((q.origin:find("_links")~=nil or q.origin=="residential")== (i==2),"direction")
        end
        P.cycle(9)
    end
end
fault="gap"
local fixed=run(request())
check(fixed.reason and fixed.attempt==1,"forced failures stay explicit")
fault=nil
P.cycle(7)
check(P.value(8)=="Auto" and P.value(9)=="Auto","airport overrides")
P.cycle(8)
check(P.value(7)=="Off","purpose overrides airport")
P.select(1)
check(not request().forced,"normal profile isolation")
local a,b=nil,nil
for i=1,50 do
    local r=run(C.new(sparse,23,true,"Solo",500,3500,1900,nil,9,a,b))
    check(not r.reason and r.pick.result.slot~=a and r.dest.result.slot~=b,"recent endpoints")
    a,b=r.pick.result.slot,r.dest.result.slot
    Pick.mark(r.pick.result)
    Pick.mark(r.dest.result)
end
local late=request()
C.tick(late,19)
check(late.done and late.reason and not next(roads),"deadline")
print("Purpose checks",checks)

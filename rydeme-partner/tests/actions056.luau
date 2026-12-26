-- Live offer, phone and settlement paths with the synthetic two-rider world.
local pref=require("rydeme/storage/preferences").values
Group.draw=function() return "Shared" end
local function accepted()
    ready()
    take()
    local j=Ride.trip()
    check(j and j.ticket,"accepted booking")
    return j
end

math.randomseed(521)
local j=accepted()
runUntil(function() return j.phase=="wait" end,"passenger ready",18)
check(not Ride.cancelPreview(j).covered,"Bronze has no protection")
occupants[0]="X"
check(not Ride.driverCancel(j) and not j.record.closed and Stats.now.cancelled==0,"Bronze blocked instead of ordinary penalty")
occupants[0]=nil
Stats.now.rides=150
local s=Stats.now
local initial=Ride.cancelPreview(j)
check(initial.covered and initial.balance.remaining==2,"Diamond starts at two")
local read=Stats.allowances
local function blocked(message)
    local preview=Ride.cancelPreview(j)
    check(preview and preview.blocked and not preview.covered,message.." preview")
    check(not Ride.driverCancel(j,initial) and not j.record.closed and read().remaining==2
        and s.cancelled==0 and s.reviews==0,message.." confirmation")
end
occupants[0],occupants[1],occupants[2]="X","Y","Z"
check(Group.capacity(j.cab)==0,"unrelated riders filled the cab")
blocked("occupied vehicle")
occupants[1],occupants[2]=nil,nil
blocked("unrelated occupant with spare seats")
occupants[0]=nil
local helpers=loaded.vise_helpers
local wanted,vehicle=helpers.get_wanted_level,helpers.current_vehicle
helpers.get_wanted_level=function() return true,2 end
blocked("new wanted level")
helpers.get_wanted_level=function() return false,0 end
blocked("unknown wanted level")
helpers.get_wanted_level=wanted
helpers.current_vehicle=function() return "another cab" end
blocked("cab changed")
helpers.current_vehicle=vehicle
local debit=Stats.spendAllowance
Stats.spendAllowance=function(kind,balance,validate)
    occupants[2]="X"
    local ok=debit(kind,balance,validate)
    occupants[2]=nil
    return ok
end
check(not Ride.driverCancel(j,initial) and read().remaining==2,"seat changed during debit")
Stats.spendAllowance=function(kind,balance,validate)
    helpers.get_wanted_level=function() return true,2 end
    local ok=debit(kind,balance,validate)
    helpers.get_wanted_level=wanted
    return ok
end
check(not Ride.driverCancel(j,initial) and read().remaining==2,"wanted during debit")
Stats.spendAllowance=debit
Stats.allowances=function() return nil,"storage" end
check(Ride.cancelPreview(j).blocked and not Ride.driverCancel(j,initial),"unknown storage pauses action")
Stats.allowances=read
local spend=Stats.spendAllowance
Stats.spendAllowance=function() return false,"storage" end
check(not Ride.driverCancel(j,initial) and not j.record.closed,"failed write leaves card active")
Stats.spendAllowance=spend
j.record.arrived=true
check(not Ride.driverCancel(j,initial) and not Ride.cancelPreview(j).covered,"arrival invalidates confirmation")
j.record.arrived=false
local start=j.record.start
j.record.start=U.clock-j.record.row.limit
check(not Ride.driverCancel(j,initial) and not Ride.cancelPreview(j).covered,"exact deadline excludes grace")
j.record.start=start
gen+=1
check(not Ride.driverCancel(j,initial),"save change")
gen-=1
check(Ride.driverCancel(j,initial) and not Ride.driverCancel(j,initial),"one protected cancellation")
check(s.cancelled==0 and s.reviews==0 and s.rides==150 and credits==0,"no driver penalty or reward")
check(j.record.row.stars==0 and j.record.row.total==0,"protected receipt")
local balance=read()
check(balance.daily==1 and balance.weekly==4 and balance.declines==1,"counts both periods only once")

ready()
local c=Offer.peek()
check(not Ride.declineBalance(c),"no positive streak")
-- A preference change cannot revoke an already displayed quote.
pref.shared=false
take()
pref.shared=true
j=Ride.trip()
check(j and j.ticket.pair,"preserved visible offer")
x=100
runUntil(function() return Ride.trip() and Ride.trip().first end,"first pickup",100)
local aboard=Ride.cancelPreview(Ride.trip())
check(not aboard.covered and not aboard.blocked and aboard.stars==1,"our Pool rider permits ordinary cancellation only")
for i=200,600,100 do x=i frame() end
runUntil(function() return Ride.trip() and Ride.trip().phase=="ride" end,"second boarding",100)
for i=700,2100,100 do x=i frame() end
runUntil(function() return not Ride.trip() end,"completed ride")
check(s.rides==151 and credits==1,"one settled ride")
ready()
c=Offer.peek()
local pilot=require("rydeme/passengers/pilot")
local watch=pilot.watch
take()
local technical=Ride.trip()
pilot.watch=function() return false end
frame()
pilot.watch=watch
check(not Ride.trip() and technical.record.row.stars==0 and read().remaining==1,"technical abort costs nothing")
ready()
c=Offer.peek()
local snapshot=Ride.declineBalance(c)
check(snapshot and snapshot.declines==1,"technical failure preserves streak")
helpers.get_wanted_level=function() return false,0 end
check(not Ride.declineBalance(c),"cannot preview a protected decline with unreadable heat")
Offer.respond(c,"keep",snapshot)
frame()
helpers.get_wanted_level=wanted
check(not Offer.pending() and read().declines==1 and s.declined==0,"unknown heat cannot spend a decline")
ready()
c=Offer.peek()
snapshot=Ride.declineBalance(c)
occupants[1],occupants[2]="X","Y"
Offer.respond(c,"keep",snapshot)
frame()
check(not Offer.pending() and read().declines==1 and s.declined==0,"invalidated seats withdraw without spending")
ready()
c=Offer.peek()
local keep=Ride.declineBalance(c)
check(keep and keep.declines==1,"live Diamond protection")
Stats.spendAllowance=function() return false,"changed" end
Offer.respond(c,"keep",keep)
frame()
Stats.spendAllowance=spend
check(Offer.peek()==c and s.declined==0,"refused spend keeps original offer")
open()
check(lines["Decline & keep streak"] and lines["1 left today"],"Diamond phone choice")
move(37) selectRow() frame()
close()
check(not Offer.peek() and s.declined==1 and read().declines==0,"manual decline recorded once")
check(s.rides==151 and credits==1 and read().remaining==1,"no waiver or award on protected decline")
Offer.respond(c,"keep",keep) frame()
check(s.declined==1 and not Offer.pending(),"duplicate rejected and normal delay")
ready()
c=Offer.peek()
check(Ride.declineBalance(c).declines==0,"existing streak kept, daily decline exhausted")
Offer.respond(c,"decline") frame()
ready()
check(not Ride.declineBalance(Offer.peek()) and s.declined==2,"ordinary decline breaks streak")
take()
j=Ride.trip()
open() move(40) selectRow()
check(lines["Use 1 protection / No review or cancellation count"],"preview waiver")
move(40) selectRow() close()
check(not Ride.trip() and read().remaining==0 and s.cancelled==0,"confirmed last waiver")
j=accepted()
open() move(40) selectRow()
check(lines["Daily limit reached / Resets at midnight"] and lines["$0 earnings / Streak ends / No funds deducted"],"exhaustion preview")
local before=money
move(40) selectRow() close()
check(not Ride.trip() and s.cancelled==1 and j.record.row.stars==2 and credits==1 and money==before,"ordinary cancellation never debits")
check(read().weekly==3 and read().declines==0 and s.rides==151,"daily exhausted, other counts intact")
print("Career action checks",checks)

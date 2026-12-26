Stats.tick()
local P=require("rydeme/career/profiles")
local key="RydeME Benefits 1"
local function yes() return true end
local function spend(b) return Stats.spendAllowance("cancel",b,yes) end
Stats.now.rides=150
local fresh=assert(Stats.allowances())
check(fresh.daily==2 and fresh.weekly==5 and fresh.declines==1 and not blobs[key],"read only")
check(not Stats.spendAllowance("cancel",fresh,function() return false end) and not blobs[key],"eligibility withdrawn")
check(spend(fresh) and not spend(fresh),"consume once")
local saved=blobs[key]
check(saved~=nil and not blobs["Ober Pro Stats"] and credits==0,"isolated save record")
blobs[key]=nil
check(not Stats.allowances(),"lost record is not a fresh account")
blobs[key]=saved
local once=assert(Stats.allowances())
check(once.daily==1 and once.weekly==4 and once.declines==1,"one from each")
check(Stats.spendAllowance("decline",once,yes) and not Stats.spendAllowance("decline",once,yes),"single decline")
local story=blobs[key]
blobs[key]=saved
check(not Stats.allowances(),"regressed decline record rejected")
blobs[key]=story
assert(Stats.activate(2))
Stats.now.rides=150
check(not spend(once) and spend(Stats.allowances()) and blobs[key]==story,"Jason separate")
assert(Stats.activate(3))
Stats.now.rides=150
check(spend(Stats.allowances()) and blobs[key]==story,"simulation separate")
assert(Stats.activate(1))
check(Stats.allowances().declines==0 and not spend(once),"Lucia restored")
gen+=1 blobs[key]=nil Stats.tick() Stats.now.rides=150
check(Stats.allowances().daily==2,"different save")
assert(Stats.activate(2))
check(Stats.allowances().daily==1,"Jason cross-save")
assert(Stats.activate(1))
gen+=1 blobs[key]=story Stats.tick() Stats.now.rides=150
check(Stats.allowances().declines==0 and Stats.allowances().daily==1,"return to save")
blobs[key]="2:unknown"
check(not Stats.allowances() and blobs[key]=="2:unknown","future schema preserved")
blobs[key]=story
check(Stats.activate(1,"reset") and Stats.allowances().daily==0 and blobs[key]=="1:empty","Lucia reset retires only this save")
Stats.now.rides=150
check(Stats.allowances().daily==2,"fresh career")
assert(Stats.activate(2))
local set=vise.storage.set
vise.storage.set=function() return false end
check(not spend(Stats.allowances()) and not Stats.allowances(),"Jason lost write")
vise.storage.set=set
check(Stats.activate(2,"reset") and Stats.allowances().daily==0,"verified Jason reset clears failed write latch")
assert(Stats.activate(1))
story=blobs[key]
local b=Stats.allowances()
vise.gameui.save_set=function() return true end
check(not spend(b) and not Stats.allowances() and blobs[key]==story,"lost write pauses")
check(credits==0 and Stats.now.cancelled==0 and Stats.now.reviews==0,"no payment or penalty")

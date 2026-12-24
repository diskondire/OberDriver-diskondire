import fs from 'node:fs'
import {LuauState} from 'luau-web'
import {modules} from './modules.mjs'
// Run from rydeme-partner. Optional argument is a stable rydeme-partner checkout.
const read=p=>fs.readFileSync((process.argv[2] || '.')+'/'+p,'utf8')
const vm=await LuauState.createAsync()
let code=`local vise,loaders,loaded={},{},{}
local function require(k)
 if loaded[k]==nil then loaded[k]=assert(loaders[k],k)() end
 return loaded[k]
end
math.randomseed(521)
`
for(const [key,path] of [...modules(),['rdyeme_partner','scripts/rdyeme_partner.luau']])
 code+='loaders["'+key+'"]=function()\n'+read(path)+'\nend\n'
for(const name of ['mock','context/fixture','world','passengers']) code+=read('tests/'+name+'.luau')+'\n'
code+=`
local cfg=require("rydeme/core/config")
cfg.groups.weights.Economy=if size==1 then {100,0,0} else {0,100,0}
if variant=="split" then
 local ctx=loaded["rydeme/dispatch/context"]
 local step=ctx.tick
 ctx.tick=function(p)
    step(p)
    if p.done then
        p.dest={result=place(900,"Park"),length=800,done=true}
        p.chain={p.dest,{done=true,result=place(1500,"Library"),length=600},{done=true,result=dest,length=600}}
    end
 end
end
local board=loaded["rydeme/passengers/boarding"]
board.groupRoute=function() return {{x=100,y=0,z=0}} end
board.atDoor=yes
loaded["rydeme/passengers/walk"].start=yes
loaded["rydeme/passengers/walk"].tick=function() return "there" end
Pick.pavement=function(q) return q end
loaded.vise_helpers.entity_coords=function(p)
 return true,if seatOf[p] or p=="cab" or p=="player" then x elseif p=="B" then 102 elseif p=="C" then 98 else 100,0,0
end
local calls,creates,enters,scans,requests,clearance,hud=0,0,0,0,0,0,0
local original=vise.native.call
vise.native.call=function(n,...)
 calls+=1
 if n=="VISE::_CREATE_PED" then
  creates+=1
 elseif n=="TASK::TASK_ENTER_VEHICLE" then enters+=1 end
 return original(n,...)
end
loaded["rydeme/passengers/peds"].passer_by=function() scans+=1 return "donor" end
local ask=loaded["rydeme/locations/nav"].ask
loaded["rydeme/locations/nav"].ask=function(...) requests+=1 return ask(...) end
loaded["rydeme/passengers/peds"].scan=function(px,_,_,_,kind)
 clearance+=1
 return {size=if variant=="blocked" and #roster==2 and kind==2 and math.abs(px-100)<2 then 1 else 0}
end
local line=phoneDraw.line
phoneDraw.line=function(...) hud+=1 return line(...) end
local samples={}
local step=frame
frame=function(dt)
 local t=os.clock()
 step(dt)
 table.insert(samples,(os.clock()-t)*1000000)
end
open() selectRow() close()
if size==2 then occupants[0]="visitor" end
runUntil(function() return Offer.peek() and Offer.peek().started end,"offer")
check(Offer.peek().info.pax==size,"size")
take()
x=100
local j=Ride.trip()
runUntil(function() return j.phase=="ride" end,"ride",100)
for pos=200,2100,100 do x=pos frame() if j.exiting then frame() end end
frame()
local released=0
for _,n in releases do released+=n end
check(credits==1 and released==size and j.record.row.riders==size,"settlement")
return table.concat(samples,","),table.concat({#samples,calls,creates,enters,scans,requests,clearance,hud,released},",")
`
console.log('size frames,calls,creates,enters,sources,paths,clearance,lines,releases samples mean_us p95_us max_us')
try{
 const cases=[[1,"solo"],[2,"pair"],[3,"trio"]]
 if(!process.argv[2]) cases.push([3,"blocked"],[3,"split"])
 for(const [n,label] of cases){
  if(n===3 && JSON.parse(read('package.json')).version==='0.5.2') break
  const run=vm.loadstring('local variant="'+label+'" local size='+n+'\n'+code,'bench',true)
  const times=[]
  let stats
  for(let i=0;i<110;i++){
   const [row,counts]=await run()
   if(i>=10) times.push(...row.split(',').map(Number))
   if(stats && counts!==stats) throw Error('unstable counts')
   stats=counts
  }
  times.sort((a,b)=>a-b)
  console.log(label,stats,times.length,times.reduce((a,b)=>a+b)/times.length,times[Math.ceil(.95*times.length)-1],times.at(-1))
 }
 // Separate deterministic probes for two modules mocked by the trip fixture.
 const probe=code.slice(0,code.indexOf('local cfg=require("rydeme/core/config")'))+`
local scans,held,peak,released,created,removed,starts,stops=0,0,0,0,0,0,0,0
loaded["rydeme/passengers/peds"].passer_by=function()
 scans+=1
 return "donor"..scans
end
local nativeCall=vise.native.call
vise.native.resolve=yes
vise.native.call=function(n,s,id,...)
 if n=="ENTITY::GET_ENTITY_MODEL" then return id end
 if n=="ENTITY::SET_ENTITY_AS_MISSION_ENTITY" then held+=1 peak=math.max(peak,held) end
 if n=="ENTITY::SET_PED_AS_NO_LONGER_NEEDED" then held-=1 released+=1 end
 if n=="MAP::BLIP_ADD_FOR_COORDS" then created+=1 return created end
 if n=="MAP::REMOVE_BLIP" then removed+=1 return end
 if n=="MAP::SET_BLIP_COORDS" then return true end
 if n=="PATH::_HAS_ROUTE_IN_GPS_SLOT" then return id==0 or starts>stops end
 if n=="PATH::_STOP_ROUTE_IN_GPS_SLOT" then assert(id~=0) stops+=1 return end
 if n=="VISE::_START_GPS_ROUTE" or n=="VISE::_START_GPS_ROUTE_TO_BLIP" then assert(id~=0) starts+=1 return 1 end
 return nativeCall(n,s,id,...)
end
local donor=loaders["rydeme/passengers/donor"]()
for i=1,600 do donor.tick(cab,1/60,true) end
donor.release()
local marks=loaders["rydeme/locations/marks"]()
marks.target(marks.STYLE_PLACE,pickup)
marks.target(marks.STYLE_PLACE,dest)
marks.clear_all()
assert(held==0 and created==removed and starts==stops)
print("Group cache scans/peak/releases",scans,peak,released,"GPS starts/stops, blips created/removed",starts,stops,created,removed)
`
 await vm.loadstring(probe,'resources',true)()
}finally{vm.destroy()}

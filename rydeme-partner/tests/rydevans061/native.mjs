// Run from the project with node tests/rydevans061/native.mjs. No host required.
import {readFileSync} from 'node:fs'
import {LuauState} from 'luau-web'

const files=['pilot/phase_one_69','vans/fixtures','vans/plan','vans/vehicle','vans/actors','vans/trial']
const modules=files.map(file=>{
  const source=readFileSync(new URL('../../scripts/rydeme/lib/'+file+'.luau',import.meta.url),'utf8')
  return 'modules["rydeme/'+file+'"]=(function()\n'+source+'\nend)()'
})
const vm=await LuauState.createAsync()
try {
  await vm.loadstring([
    'local vise={native={}} local modules={} local function require(k) return assert(modules[k],k) end',
    ...modules,
    `
    local P=require("rydeme/vans/plan")
    local T=require("rydeme/vans/trial")
    local seen={}
    for _,look in require("rydeme/vans/fixtures") do
        assert(not seen[look.model] and #look.pairs>0)
        seen[look.model]=true
    end
    local count=0
    for _,name in P.vehicles do count+=1 assert(name=="Vapid_Shuttle") end
    assert(count==1 and #P.routes==2 and #P.modes==2)
    for i,pair in P.routes do
        assert(pair[1].id==(if i==1 then 5585 else 6185))
        assert(pair[2].id==(if i==1 then 6185 else 5585))
    end
    local o=P.defaults()
    local c={limit=7,map={[0]="F","F","F","F","F","F","F"}}
    local ok,reason=pcall(T.begin,{},o,0)
    assert(not ok and string.find(reason,"bay_clearance_required"))
    assert(#P.check(o,c)==5)
    o.load=4 o.order={0,1,2,3}
    assert(#P.check(o,c)==4)
    for _,ids in {{0,1,2},{0,1,2,3,4,5},{0,1,2,5},{0,0,1,2}} do
        o.load=#ids o.order=ids
        assert(not pcall(P.check,o,c))
    end
    assert(T.clean({riders={}},0,true)==0)
    local N=require("rydeme/vans/vehicle")
    local fault,probes=nil,0
    vise.native.call=function(key,sig,...)
        local args={...}
        if key=="MISC::GET_MODEL_DIMENSIONS" then
            buffer.writef32(args[2],0,-1.2)
            buffer.writef32(args[3],0,1.2)
        elseif key=="ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS" then
            return args[2],if fault=="overlap" then 0 else args[3],2
        elseif key=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            probes+=1
            if fault=="missing" or (fault=="retry" and probes==1) then return false end
            buffer.writef32(args[4],0,if fault=="deck" then 5 else 2)
            return true
        else error(key) end
    end
    local base={v="van",model="mock"}
    assert(not pcall(N.staging,base,o,4) and probes==0)
    o.bayClear=true
    for side=1,2 do
        o.side=side
        for n=4,5 do
            local pts=N.staging(base,o,n)
            assert(#pts==n)
            for i,q in pts do
                assert(q.z==2 and (q.x>0)==(side==1))
                for j=1,i-1 do assert(P.distance(q,pts[j])>=1.45) end
            end
        end
    end
    for _,failure in {"missing","deck","overlap"} do
        fault=failure
        assert(not pcall(N.staging,base,o,4),failure)
    end
    fault,probes="retry",0
    assert(#N.staging(base,o,5)==5 and probes==6)
    local A=require("rydeme/vans/actors")
    local created=0
    A.prepare=function(r) assert(not r.ready) r.ready=true created+=1 end
    A.alive=function() end
    A.outside=function() return true end
    modules["rydeme/locations/pick"]={fare_spot=function(p) return p end,pavement=function(p) return p end}
    local road=true
    vise.native.call=function(k) assert(k=="PATH::IS_POINT_ON_ROAD") return road end
    local opt=P.defaults()
    local origin=P.routes[1][1]
    local run={base=c,riders={},started=0,log=function() end}
    local pos={x=origin.x+100,y=origin.y,z=origin.z}
    T.approach(run,opt,0,pos)
    assert(not run.points and not run.spots)
    road=false
    for i=1,40 do T.approach(run,opt,i*.1,pos) end
    assert(created==5 and run.waiting==5)
    N.vehicle=function() return "van" end
    N.census=function() return c end
    N.parked=function() return false end
    N.pos=function() return origin end
    opt.bayClear=true
    assert(not pcall(T.begin,run,opt,5))
    N.parked=function() return true end
    c.model="mock"
    local points=run.points
    T.begin(run,opt,6)
    assert(run.phase=="Stage" and run.points==points and #run.riders==5 and created==5)
    print("Native backend offline guards passed")
    `
  ].join('\n'),'native-vans',true)()
} finally {vm.destroy()}

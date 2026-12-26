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
    'local modules={} local function require(k) return assert(modules[k],k) end',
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
    print("Native backend offline guards passed")
    `
  ].join('\n'),'native-vans',true)()
} finally {vm.destroy()}

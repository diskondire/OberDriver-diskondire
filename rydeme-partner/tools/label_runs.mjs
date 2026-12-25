// Get the actual Inter glyph quads from the unoptimized runtime. No system fonts.
import { readFileSync } from 'node:fs'
import { LuauState } from 'luau-web'

const runs = []
function group(id, face, size, align, scale, words) {
  for (const text of words) {
    // Match preview_phone.ps1's phone grid and 2x HUD grid (default card anchor).
    // Use the fixed safety heading's exact origin for half-pixel rounding.
    const [x,y] = scale === 2 ? [89.4, 100.36] : id === 'safety' ? [40,709] : [300,100]
    runs.push({ id, face, size, align, scale, text, x, y, glyphs: [] })
  }
}
group('tabs','semibold',23,'center',1,['Home','Ride Types','Activity','Career'])

group('heading','bold',16,'left',2,[
  'Head to pickup','Pickup due soon','Pickup grace period','Late pickup',
  'First pickup','Second pickup','Third pickup','Passenger boarding','Passengers boarding',
  'At pickup','Passenger comfort','Booking accepted','Booking declined','Fuel stop','Drop-off',
  'Ride cancelled','Dispatch suspended','Vehicle destroyed'
])

const services = ['RydeBike','RydeLite','RydeGo','RydeXL','RydePlus','RydePlus XL','RydeBlack','RydePool']
group('rideType','semibold',28,'left',1,services)
group('request','semibold',29,'left',1,services)
group('history','semibold',26,'left',1,services)
group('offer','bold',19,'left',2,services)

group('topics','regular',21,'left',1,['2 questions'])
group('intro','regular',24,'left',1,['Choose a driver profile to continue.',
  'Choose the types of rides you want to accept.','Your rides, earnings and progress.'])
group('durations','medium',19,'center',1,['Pickup','Boarding','Total'])
group('result','semibold',19,'left',1,['Passenger rating','Comfort'])
group('section','semibold',20,'left',1,['PARTNER PROGRAMME','Go online when eligible.'])
group('metric','semibold',21,'left',1,['Passenger rating'])
group('caption','semibold',22,'left',1,['Driver updates','View ride performance','Dispatch & protection'])
group('detail','semibold',23,'left',1,['Restrictions and recent incidents.','Your progress and driving goals.',
  'Move up or down to view each benefit.','Current vehicle','Go online to receive rides','Vehicle condition'])
group('action','semibold',24,'left',1,['Total paid','Fuel & repair','Ride activity','Return to normal dispatch'])
group('fare','semibold',26,'left',1,['Fare breakdown'])
group('preferences','semibold',29,'left',1,['Booking preferences'])
group('safety','semibold',30,'left',1,['How to return to driving'])
group('simulation','semibold',13,'left',2,['No payout'])

const vm = await LuauState.createAsync({ quad(index,x,y,w,h,u,v,r,b) {
  const run = runs[index]
  run.glyphs.push([((x-w/2)*690)*run.scale, ((y-h/2)*1206)*run.scale,
    ((x+w/2)*690)*run.scale, ((y+h/2)*1206)*run.scale,u,v,r,b])
}})
const source = name => readFileSync('scripts/rydeme/lib/ui/'+name+'.luau','utf8')
try {
  await vm.loadstring(`
    local vise={joaat=function() return 1 end,gameui={picture_load=function(_,name) return name end},native={}}
    local index
    function vise.native.call(_,_,key,_,x,y,w,h,_,_,_,_,_,u,v,r,b)
        assert(key=="rdyeme_glyphs")
        quad(index,x,y,w,h,u,v,r,b)
    end
    local function require(name)
        if name=="rydeme/ui/glyphs" then ${source('glyphs')} end
        return {}
    end
    local Draw=(function() ${source('phone')} end)()
    Draw.load()
    ${runs.map(({x,y,text,face,size,align},i) =>
      `index=${i} assert(Draw.supports("${text}","${face}"))
      Draw.line(${x},${y},"${text}","${face}",${size},{255,255,255},1,"${align}")`).join('\n')}
  `, 'label quads', true)()
  console.log(JSON.stringify(runs))
} finally {
  vm.destroy()
}

import fs from 'node:fs'
import {LuauState} from 'luau-web'

const log = console.log
const hud = process.argv.includes('--hud-sprites')
const capture = hud || process.argv.includes('--phone-sprites')
console.log = (...args) => { if (!String(args[0]).startsWith('SPRITE ') || capture) log(...args) }
const vm = await LuauState.createAsync()
let bundle = `local vise,loaders,loaded = {},{},{}
local function require(k)
    if loaded[k]==nil then loaded[k]=assert(loaders[k],k)() end
    return loaded[k]
end
`
try {
  const files = ['scripts/rdyeme_partner.luau', ...fs.readdirSync('scripts/lib')
    .filter(n => /^rdyeme_\w+\.luau$/.test(n)).map(n => 'scripts/lib/'+n)]
  if (files.length !== 61) throw Error('Unexpected module count')
  for (const path of files) {
    const src = fs.readFileSync(path,'utf8')
    vm.loadstring(src,path,true)
    const key = path.split('/').pop().slice(0,-5)
    bundle += 'loaders.'+key+' = function()\n'+src+'\nend\n'
  }
  log('Compiled',files.length,'Luau scripts')
  const host = fs.readFileSync('tests/mock.luau','utf8')
  for (const name of ['modules','core','flow','patience','notification','events','cornering','combined','journey','brand','phone','career','group','boarding','party','spawn','pavement','fallback','cleanup','profiles','safety34','performance','migration04','navigation04','focus04','launch07','combined09']) {
    if (capture && name !== (hud ? 'notification' : 'phone')) continue
    const world = ['flow','group','party','spawn','boarding','profiles','safety34','navigation04','focus04','launch07','combined09'].includes(name) ? fs.readFileSync('tests/world.luau','utf8') : ''
    const passengers = ["group","party","spawn","boarding"].includes(name) ? fs.readFileSync("tests/passengers.luau","utf8") : ""
    const test = (capture ? 'local recordScreens=true\n' : '')+world+passengers+fs.readFileSync('tests/'+name+'.luau','utf8')
    const fresh = ['phone','migration04','navigation04','focus04','launch07','combined09'].includes(name)
    await vm.loadstring(bundle+'local firstUse='+(name==='navigation04')+'\nlocal freshProfile='+fresh+'\n'+host+'\n'+test,name,true)()
    log(name,'passed')
  }
} finally {
  vm.destroy()
}

import fs from 'node:fs'
import { modules } from './modules.mjs'
import {LuauState} from 'luau-web'

const log = console.log
const hud = process.argv.includes('--hud-sprites')
const capture = hud || process.argv.includes('--phone-sprites')
// The context runner includes the legacy gameplay fixtures with current economics.
if (!capture) {
  await import('./context/run.mjs')
  process.exit(process.exitCode ?? 0)
}
console.log = (...args) => { if (!String(args[0]).startsWith('SPRITE ') || capture) log(...args) }
const vm = await LuauState.createAsync()
let bundle = `local vise,loaders,loaded = {},{},{}
local function require(k)
    if loaded[k]==nil then loaded[k]=assert(loaders[k],k)() end
    return loaded[k]
end
`
try {
  const files = modules()
  files.set('rdyeme_partner','scripts/rdyeme_partner.luau')
  for (const [key,path] of files) {
    const src = fs.readFileSync(path,'utf8')
    vm.loadstring(src,path,true)
    bundle += 'loaders['+JSON.stringify(key)+'] = function()\n'+src+'\nend\n'
  }
  log('Compiled',files.size,'Luau scripts')
  const host = fs.readFileSync('tests/mock.luau','utf8')
  const name = hud ? 'notification' : 'phone'
  const geometry = 'local landingCapture='+process.argv.includes('--landing-sprites')+'\n'+'local missingMenu='+process.argv.includes('--missing-menu')+'\nlocal toolsCapture='+process.argv.includes('--developer-sprites')+'\nlocal referenceGeometry='+process.argv.includes('--reference-geometry')+'\n'
  const test = geometry+'local noLabels='+process.argv.includes('--no-labels')+'\nlocal recordScreens=true\n'+fs.readFileSync('tests/'+name+'.luau','utf8')
  await vm.loadstring(bundle+'local freshProfile='+(!hud)+'\n'+host+'\n'+test,name,true)()
  log(name,'passed')
} finally {
  vm.destroy()
}

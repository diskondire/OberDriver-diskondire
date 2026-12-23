import fs from 'node:fs'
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
  const files = ['scripts/rdyeme_partner.luau', ...fs.readdirSync('scripts/lib',{recursive:true}).map(n=>n.replaceAll('\\','/'))
    .filter(n => /^(rdyeme_\w+|rydeme\/\w+\/\w+)\.luau$/.test(n)).map(n => 'scripts/lib/'+n)]
  if (files.length !== 67) throw Error('Unexpected module count')
  for (const path of files) {
    const src = fs.readFileSync(path,'utf8')
    vm.loadstring(src,path,true)
    const key = path.replace(/^scripts\/(lib\/)?/,'').slice(0,-5)
    bundle += 'loaders['+JSON.stringify(key)+'] = function()\n'+src+'\nend\n'
  }
  log('Compiled',files.length,'Luau scripts')
  const host = fs.readFileSync('tests/mock.luau','utf8')
  const name = hud ? 'notification' : 'phone'
  const test = 'local recordScreens=true\n'+fs.readFileSync('tests/'+name+'.luau','utf8')
  await vm.loadstring(bundle+'local freshProfile='+(!hud)+'\n'+host+'\n'+test,name,true)()
  log(name,'passed')
} finally {
  vm.destroy()
}

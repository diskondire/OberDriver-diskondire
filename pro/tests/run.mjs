import fs from 'node:fs'
import {LuauState} from 'luau-web'

const log = console.log
console.log = (...args) => { if (!String(args[0]).startsWith('SPRITE ')) log(...args) }
const vm = await LuauState.createAsync()
let bundle = `local vise,loaders,loaded = {},{},{}
local function require(k)
    if loaded[k]==nil then loaded[k]=assert(loaders[k],k)() end
    return loaded[k]
end
`
try {
  const files = ['scripts/ober_driver_pro.luau', ...fs.readdirSync('scripts/lib')
    .filter(n => /^pro_ober_\w+\.luau$/.test(n)).map(n => 'scripts/lib/'+n)]
  if (files.length !== 55) throw Error('Unexpected module count')
  for (const path of files) {
    const src = fs.readFileSync(path,'utf8')
    vm.loadstring(src,path,true)
    const key = path.split('/').pop().replace(/^pro_/,'').slice(0,-5)
    bundle += 'loaders.'+key+' = function()\n'+src.replaceAll('require("pro_ober_', 'require("ober_')+'\nend\n'
  }
  log('Compiled',files.length,'Luau scripts')
  const host = fs.readFileSync('tests/mock.luau','utf8')
  for (const name of ['modules','core','flow','patience','notification','events','combined','journey']) {
    const test = fs.readFileSync('tests/'+name+'.luau','utf8')
    await vm.loadstring(bundle+host+'\n'+test,name,true)()
    log(name,'passed')
  }
} finally {
  vm.destroy()
}

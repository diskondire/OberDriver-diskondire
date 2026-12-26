import fs from 'node:fs'

// Use the same full import keys as VISE, with no basename aliases.
export function modules() {
  const base = 'scripts/rydeme/lib'
  const files = new Map()
  for (const path of fs.readdirSync(base,{recursive:true}).sort()) {
    if (!path.endsWith('.luau')) continue
    const key = 'rydeme/'+path.replaceAll('\\','/').slice(0,-5)
    if (files.has(key)) throw Error('Duplicate module '+key)
    files.set(key,base+'/'+path)
  }
  if (files.size!==75) throw Error('Unexpected module count')
  return files
}

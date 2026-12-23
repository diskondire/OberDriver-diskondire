import fs from 'node:fs'

// Use the same import keys as VISE. Never register an alias by basename.
export function modules() {
  const files = new Map()
  for (const [base,prefix] of [['scripts/lib',''],['scripts/rydeme/lib','rydeme/']]) {
    for (const path of fs.readdirSync(base,{recursive:true}).sort()) {
      if (!path.endsWith('.luau')) continue
      const key = prefix+path.replaceAll('\\','/').slice(0,-5)
      if (files.has(key)) throw Error('Duplicate module '+key)
      files.set(key,base+'/'+path)
    }
  }
  if (files.size!==65 || files.has("rdyeme_area_pics")) throw Error('Unexpected module count')
  return files
}

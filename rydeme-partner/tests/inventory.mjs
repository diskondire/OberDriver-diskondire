// Current source only. Installer receipts and local pilot exports are separate.
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { modules } from './modules.mjs'

const files = fs.readdirSync('scripts', { recursive: true })
  .map(name => name.replaceAll('\\', '/'))
const scripts = files.filter(name => name.endsWith('.luau'))
const libraries = modules()
const expected = new Set(['rdyeme_partner.luau', 'rdyeme_drivers.luau'])
for (const name of libraries.keys()) expected.add(name.replace(/^rydeme\//, 'rydeme/lib/') + '.luau')
assert.deepEqual(new Set(scripts), expected, 'Unexpected Luau source layout')

const source = scripts.map(name => fs.readFileSync('scripts/' + name, 'utf8')).join('\n')
const imports = new Set(Array.from(source.matchAll(/\brequire\(\s*["'](rydeme\/[^"']+)["']\s*\)/g), m => m[1]))
// Only these six imports are supplied by the private Developer installation.
for (const id of ['context', 'selector', 'phase1_01', 'phase_one_69', 'phase3_01', 'phase4_02']) {
  imports.delete('rydeme/pilot/' + id)
}
assert.deepEqual(imports, new Set(libraries.keys()), 'Library and import inventory differ')

const pictures = new Set(files.filter(name => name.endsWith('.png')))
const references = new Set(Array.from(source.matchAll(/["'](rydeme\/media\/[^"']+\.png)["']/g), m => m[1]))
assert.equal(pictures.size, 10, 'Unexpected picture count')
assert.deepEqual(pictures, references, 'Picture and reference inventory differ')
for (const notice of ['Inter', 'NotoSansCJK']) {
  assert.ok(fs.statSync('scripts/licenses/rdyeme_' + notice + '-LICENSE.txt').size > 0)
}
console.log('Checked', scripts.length, 'Luau files,', pictures.size, 'pictures and two font notices')

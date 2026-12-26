// Current source only. Installer receipts and local pilot exports are separate.
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { createHash } from 'node:crypto'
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
// The retired six-look diagnostic remains outside the public runtime.
imports.delete('rydeme/pilot/phase1_01')
assert.deepEqual(fs.readFileSync('scripts/rydeme/lib/pilot/selector.luau'),fs.readFileSync('tools/wardrobe_selector.luau'))
assert.deepEqual(imports, new Set(libraries.keys()), 'Library and import inventory differ')

const pictures = new Set(files.filter(name => name.endsWith('.png')))
const references = new Set(Array.from(source.matchAll(/["'](rydeme\/media\/[^"']+\.png)["']/g), m => m[1]))
assert.equal(pictures.size, 11, 'Unexpected picture count')
assert.deepEqual(pictures, references, 'Picture and reference inventory differ')
const menu = fs.readFileSync('scripts/rydeme/media/icons/rdyeme_menu.png')
assert.equal(createHash('sha256').update(menu).digest('hex'),
  '8828dc0675727418af82730ccef2ce8056c27eff5c317449d3a281ce123ef77e', 'Unexpected menu artwork')
assert.deepEqual([menu.readUInt32BE(16),menu.readUInt32BE(20)], [1536,1632])
const atlas = fs.readFileSync('scripts/rydeme/media/rdyeme_labels.png')
assert.equal(createHash('sha256').update(atlas).digest('hex'),
  '3af454ebb5f2aa7fc01b2cdadb9854a218292f6fde1dc1ee0d906c6edc3fd364', 'Unexpected static artwork')
const width = atlas.readUInt32BE(16), height = atlas.readUInt32BE(20)
assert.ok(width * height * 4 <= 2 * 1024 * 1024 && width && height)
assert.ok(source.includes('local LABEL_W, LABEL_H = '+width+', '+height))
for (const notice of ['Inter', 'NotoSansCJK', 'Catalogue']) {
  assert.ok(fs.statSync('scripts/licenses/rdyeme_' + notice + '-LICENSE.txt').size > 0)
}
console.log('Checked', scripts.length, 'Luau files,', pictures.size, 'pictures and two font notices and catalogue notices')

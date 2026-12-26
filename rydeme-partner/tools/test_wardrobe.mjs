// Offline Luau harness. --roundtrip receives in-memory SDK expectations from export_wardrobe.py.
import fs from 'node:fs'
import assert from 'node:assert/strict'
import { LuauState } from 'luau-web'

const read = name => fs.readFileSync(new URL(name, import.meta.url), 'utf8')
const selector = read('wardrobe_selector.luau')
assert(Buffer.byteLength(selector) <= 262144)
const prelude = 'local Selector = (function()\n' + selector + '\nend)()\n'
async function run(source, name) {
  const vm = await LuauState.createAsync()
  try {
    return await vm.loadstring(prelude + source, name, true)()
  } finally { vm.destroy() }
}

const inspect = `
end)()
local rows = {}
local count = 0
for _ in batch.allow do count += 1 end
assert(count == #batch.models)
for _,m in ipairs(batch.models) do
    local allowed = batch.allow[m.model]
    local n = 0
    for _, ok in allowed do assert(ok == true) n += 1 end
    assert(n == #m.looks)
    local pick = Selector.new({m}, {[m.phase]=true}, batch.allow, 2026)
    local info = {purpose="Leisure", context={passengerRole=m.role}}
    for _,look in ipairs(m.looks) do
        assert(allowed[look.outfit])
        local result = assert(pick(info), "missing selection")
        assert(result.model == m.model and result.outfit == look.outfit)
        assert(table.concat(result.pairs, ",") == table.concat(look.pairs, ","))
        table.insert(rows, table.concat({m.model, m.phase, m.role, m.style,
            string.format("0x%08X",m.preferred), string.format("0x%08X",result.outfit),
            look.screen, table.concat(result.pairs, ",")}, "|"))
    end
    assert(pick(info).outfit == m.preferred)
end
-- Exercise the whole module together, including the actual pilot.
local active = {[batch.models[1].phase]=true}
local first = Selector.new(batch.models, active, batch.allow, 521)
local second = Selector.new(batch.models, active, batch.allow, 521)
local context = {purpose="Leisure",context={passengerRole=batch.models[1].role}}
assert(not Selector.new(batch.models, {}, batch.allow)(context))
assert(not Selector.new(batch.models, active, {})(context))
for i=1,64 do
    local a,b = first(context), second(context)
    assert(a and b and batch.allow[a.model][a.outfit])
    assert(a.model == b.model and a.outfit == b.outfit)
    assert(table.concat(a.pairs, ",") == table.concat(b.pairs, ","))
end
return table.concat(rows, "\\n")
`

if (process.argv[2] === '--roundtrip') {
  const batches = JSON.parse(fs.readFileSync(0, 'utf8'))
  assert(batches.length)
  let total = 0, largest = 0
  for (const {models, source} of batches) {
    largest = Math.max(largest, Buffer.byteLength(source))
    assert(largest <= 262144, 'watcher limit exceeded')
    const [actual] = await run('local batch = (function()\n' + source + inspect, 'wardrobe-roundtrip')
    const expected = models.flatMap(m => m.looks.map(l =>
      [m.model, m.phase, m.role, m.style, m.preferred, l.outfit, l.screen, l.pairs.join(',')].join('|')))
    const rows = actual.split('\n')
    assert.equal(rows.length, expected.length)
    for (let i = 0; i < rows.length; i++) {
      assert(rows[i] === expected[i], 'SDK round trip failed for ' + expected[i].split('|')[0])
    }
    total += rows.length
  }
  console.log('PASS', total, 'SDK looks through Luau export and selection,', batches.length,
    'data modules, largest', largest, 'bytes')
} else {
  const peds = read('../scripts/rydeme/lib/passengers/peds.luau')
  const weights = s => s.match(/local weights[^=]*= (\{[\s\S]*?\n\})/)[1].replace(/\s/g, '')
  assert.equal(weights(selector), weights(peds), 'journey weights drifted from peds.luau')
  await run(read('test_wardrobe.luau'), 'wardrobe-synthetic')
  console.log('PASS synthetic Luau selector tests and RydeME weight comparison')
}

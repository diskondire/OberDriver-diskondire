import { readFileSync } from 'node:fs'
import { LuauState } from 'luau-web'

const mode = process.argv[2] ?? 'pass'
if (!['pass', 'cancel', 'partial', 'lost', 'abort', 'wrong'].includes(mode)) {
  throw Error('Expected pass, cancel, partial, lost, abort or wrong')
}
const read = file => readFileSync(new URL(file, import.meta.url), 'utf8')
const wrap = file => '(function()\n' + read(file) + '\nend)()'
const vm = await LuauState.createAsync()
try {
  const source = [
    'local index=' + wrap('../../scripts/rydeme/lib/locations/index.luau'),
    'local M=' + wrap('policy.luau'),
    'local session=' + wrap('vans.luau'),
    'local demo=' + JSON.stringify(mode),
    read('vans_cases.luau')
  ].join('\n')
  await vm.loadstring(source, 'RydeVans061', true)()
} finally {
  vm.destroy()
}

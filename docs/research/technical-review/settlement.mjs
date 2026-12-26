// Offline characterization of develop 68e9c25. A corrected implementation should differ.
// Usage from any directory: node settlement.mjs [path-to-rydeme-partner]
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { createRequire } from 'node:module'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const here = fileURLToPath(new URL('.', import.meta.url))
const base = path.resolve(process.argv[2] ?? path.join(here, '../../../rydeme-partner'))
process.chdir(base) // tests/modules.mjs reads relative to the package
const fromPackage = createRequire(path.join(base, 'package.json'))
const { LuauState } = await import(pathToFileURL(fromPackage.resolve('luau-web')))
const { modules } = await import(pathToFileURL(path.join(base, 'tests/modules.mjs')))
const read = file => fs.readFileSync(file, 'utf8').replaceAll('\r', '')
const files = modules()
for (const name of ['rdyeme_partner', 'rdyeme_drivers']) files.set(name, 'scripts/' + name + '.luau')
const flow = read('tests/flow.luau').split('\n')
// Pin just the Solo settings, waitPrompt, accept and board helpers for this commit.
const setup = [
  `local expectedVersion="0.5.5-dev.14"
local firstUse,freshProfile,experiment=false,false,true
local vise,loaders,loaded={},{},{}
local function require(k)
    if loaded[k]==nil then loaded[k]=assert(loaders[k],k)() end
    return loaded[k]
end
math.randomseed(521)`,
  ...Array.from(files, ([key, file]) => `loaders["${key}"]=function()\n${read(file)}\nend`),
  read('tests/mock.luau'), read('tests/context/fixture.luau'), read('tests/world.luau'),
  flow[0], ...flow.slice(34,44), ...flow.slice(56,69),
  'open() selectRow() close() accept() board()'
].join('\n')

const ride = `
for i=200,2000,100 do x=i frame() end
local j=assert(Ride.trip())
local Journal=require('rydeme/notifications/journal')
local before,rides,count=Stats.now.money,Stats.now.rides,Journal.count
local bank,wallet,bankRequest,walletRequest,calls,repeats=0,0,0,0,0,0
local function again()
    if Pay.finish(j.ticket,cab,1,j.record) then repeats+=1 end
end
local control=vise.native.call
vise.native.call=function(name,sig,a,b,...)
    if name~='VISE::_ADD_CASH' then return control(name,sig,a,b,...) end
    calls+=1
    assert(b>0 and calls<=2)
    if calls==1 then again() end
    if a==0x96F2DE61 then
        assert(calls==2)
        walletRequest=b
        if scenario=="both-refused" or scenario=="applied-wallet-refused" then return -1 end
        wallet+=b
        return wallet
    end
    assert(a==0x545AA73A and calls==1)
    bankRequest=b
    if scenario=="missing-bank" or scenario=="both-refused" then return -1 end
    if scenario=="nil-result" then return nil end
    if scenario=="bank-throws" then error("pre-write") end
    if scenario=="cap-one-dollar" then bank+=1 return 999999999 end
    if scenario=="cap-full" then return 999999999 end
    bank+=b
    if scenario=="applied-minus-one" or scenario=="applied-wallet-refused" then return -1 end
    if scenario=="applied-throws" then error("post-write") end
    return bank
end
x=2100 frame(.1)
local submitted=calls
again()
for i=1,12 do frame(.1) end
again()
local row=j.record.row
local income=Stats.now.money-before
assert(calls==submitted and calls==(if walletRequest>0 then 2 else 1))
assert(j.record.closed and count==1 and Journal.count==count and Journal.read(count).status==row.status)
assert(row.total==income and Stats.now.rides-rides==(if row.status=="Completed" then 1 else 0))
return bankRequest,walletRequest,bank,wallet,income,row.status,repeats
`

const [header, ...rows] = read(path.join(here, 'settlement.csv')).trim().split('\n')
assert.equal(rows.length, 10)
assert.equal(new Set(rows.map(row => row.split(',')[0])).size, 10)
console.log(header)
const vm = await LuauState.createAsync()
try {
  for (const expected of rows) {
    const name = expected.split(',')[0]
    assert.match(name, /^[a-z-]+$/)
    // Each chunk owns fresh Luau locals, module cache, storage and mock balances.
    const run = vm.loadstring(setup + '\nlocal scenario="' + name + '"\n' + ride, name, true)
    const actual = [name, ...await run()].join(',')
    console.log(actual)
    assert.equal(actual, expected)
  }
} finally {
  vm.destroy()
}

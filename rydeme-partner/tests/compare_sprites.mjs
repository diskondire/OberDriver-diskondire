// Run from rydeme-partner. --baseline checks the original build without atlas support.
// Pin the 33fc81f reference geometry and the optimized streams including UVs.
// v0.5.6: service captions (3,12,13), Help counts (10,35), preferences and Diamond lock (38,39,41).
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'

const baseline = process.argv.includes('--baseline')
const glyph = 'rdyeme_glyphs', label = 'rdyeme_labels'
// Verified against label-local glyph replay. Pin UVs as well as submission counts.
const optimized = {
  phone: 'f813ecf70423f6e655c79617e78f2c9e23823f5d6b704f04b4e8a38b16ea928c',
  hud: '615d2e93bdc1f6b71bed3dfd1315b43c32f40ec3921120576e040b189d0d5dc0'
}
const reference = {
  phone: { captures: 50, sprites: 16173, glyphs: 13101, peak: 465,
    hash: '14a1b3066fab13a58303b3594714be9bb8c6f200017c9404ed48b2a2273f77b3' },
  hud: { captures: 59, sprites: 3948, glyphs: 3613, peak: 153,
    hash: '9dbc93037953c352613b5c951f48e56ea040f27d2cdbc3eae86f29538fb51cb1' }
}

function capture(mode, flags = []) {
  const stream = execFileSync(process.execPath, ['tests/run.mjs', '--'+mode+'-sprites', ...flags],
    { encoding: 'utf8', maxBuffer: 16*1024*1024 })
  const frames = new Map(), counts = {}, sprites = []
  let tag, variant = 0
  for (const line of stream.split(/\r?\n/)) {
    const [op, id, key, ...v] = line.split(' ')
    if (op !== 'SPRITE' && op !== 'TEXT') continue
    // short, long and stress each repeat as "check" at three more resolutions.
    // Each begins with the full offer panel at the timer atlas origin.
    if (id !== 'check') {
      tag = id
      variant = 0
    } else if (op === 'SPRITE' && key === 'rdyeme_timer' && v[8] === '0' && v[9] === '0') {
      tag = tag.split('#')[0] + '#' + (++variant)
    }
    if (!frames.has(tag)) frames.set(tag, { rows: [], counts: {}, total: 0 })
    const frame = frames.get(tag)
    frame.rows.push({ line, texture: op === 'SPRITE' ? key : null, tint: v.slice(4,8).join(' ') })
    if (op === 'SPRITE') {
      sprites.push(line)
      counts[key] = (counts[key] ?? 0) + 1
      frame.counts[key] = (frame.counts[key] ?? 0) + 1
      frame.total++
    }
  }
  const peak = Math.max(...Array.from(frames.values(), f => f.total))
  const summary = { captures: frames.size, sprites: sprites.length, glyphs: counts[glyph], peak,
    hash: createHash('sha256').update(sprites.join('\n')).digest('hex') }
  return { frames, counts, summary }
}

function compare(tag, before, after) {
  // Draw.line emits its TEXT record immediately after its sprites. Walk in order
  // so identical words and adjacent runs of the same colour remain distinct.
  let j = 0
  for (let i = 0; i < after.length; i++) {
    const row = after[i]
    if (row.texture !== label) {
      assert.equal(row.line, before[j++]?.line, tag+' changed draw at row '+i)
      continue
    }
    const start = j
    while (before[j]?.texture === glyph) {
      assert.equal(row.tint, before[j++].tint, tag+' changed colour or opacity')
    }
    assert.ok(j-start > 1 && before[j]?.texture === null && after[i+1]?.texture === null,
      tag+' expected one mask for one complete glyph run at row '+i)
    assert.notEqual(before[start-1]?.texture, glyph, tag+' partially replaced glyph run')
  }
  assert.equal(j, before.length, tag+' dropped draw calls')
}

for (const mode of Object.keys(reference)) {
  const original = capture(mode, baseline ? [] : ['--no-labels'])
  const audited = mode === 'phone' && !baseline
    ? capture(mode, ['--no-labels','--reference-geometry']) : original
  const expected = { ...reference[mode] }
  if (!baseline && mode==='phone') Object.assign(expected, {
    sprites: 16187, glyphs: 13033,
    hash: '15d0e429c37e5237e1d8ff458b58cff696239bb6d8a6a88865987dcb3fb4e268'
  })
  assert.deepEqual(audited.summary, expected, mode+' reference geometry drifted')
  if (audited !== original) {
    // The same round texture now covers the full 36px disk in one submission.
    // Reference mode intercepts only those exact calls and draws their quadrants.
    for (const [id, frame] of original.frames) {
      const points = id === '48' ? 4 : id === '49' ? 6 : 0
      const circles = frame.rows.filter(({line}) => {
        const [, , key, x, , w, h, , , , , ...uv] = line.split(' ')
        return key === 'rdyeme_round' && +x === 85/690 && +w === 36/690 && +h === 36/1206
          && uv.join(' ') === '0 0 1 1'
      })
      assert.equal(circles.length, points, 'route markers on '+id)
      assert.equal(audited.frames.get(id).total-frame.total, 3*points)
    }
  }
  const current = baseline ? original : capture(mode)
  assert.deepEqual([...current.frames.keys()], [...original.frames.keys()], mode+' capture order')
  if (!baseline) assert.equal(current.summary.hash, optimized[mode], mode+' optimized sprite stream')
  let bars = 0
  console.log(mode, 'capture before after saved | per-texture before/after')
  for (const [tag, a] of audited.frames) {
    const b = current.frames.get(tag)
    if (!baseline) compare(mode+' '+tag, original.frames.get(tag).rows, b.rows)
    if (mode === 'phone') {
      const tabs = []
      b.rows.forEach(({ line }, i) => {
        const match = line.match(/^TEXT \d+ \S+ 1183 .* semibold center (Home|Ride Types|Activity|Career)$/)
        if (!match) return
        tabs.push(match[1])
        assert.equal(b.rows[i-1]?.texture, baseline ? glyph : label, tag+' navigation '+match[1])
      })
      if (tabs.length) {
        assert.deepEqual(tabs, ['Home', 'Ride Types', 'Activity', 'Career'])
        bars++
      }
    }
    assert.ok(b.total < (mode === 'phone' ? 480 : 154), tag+' exceeded sprite budget')
    const keys = new Set([...Object.keys(a.counts), ...Object.keys(b.counts)])
    const byTexture = [...keys].map(k => k.replace('rdyeme_', '')+'='+(a.counts[k] ?? 0)+'/'+(b.counts[k] ?? 0))
    console.log(mode, tag, a.total, b.total, a.total-b.total, '|', ...byTexture)
  }
  if (mode === 'phone') assert.equal(bars, 39, 'navigation bar coverage')
  for (const [name, data] of baseline ? [['baseline', original]] : [['audit', audited], ['fallback', original], ['optimized', current]]) {
    const { captures, sprites, peak } = data.summary
    console.log(mode, name, captures, 'captures', sprites, 'sprites, mean', (sprites/captures).toFixed(2),
      'peak', peak, JSON.stringify(data.counts))
  }
}

// Reject extra or missing text except for the three explicit header substitutes.
function withoutHeaderArt(frame) {
  const lines = frame.rows.filter(r=>!r.texture).map(r=>r.line)
  const extra = line => ['RydeME Partner','News','Setup'].includes(line.split(' ').slice(12).join(' '))
  assert.deepEqual(lines.filter(extra).map(line=>line.split(' ').slice(12).join(' ')), ['RydeME Partner','News','Setup'])
  return lines.filter(line=>!extra(line))
}

// Separate workspace captures keep the original 50 phone scenes comparable.
if (!baseline) {
  const plain = capture('phone', ['--developer-sprites', '--no-labels'])
  const tools = capture('phone', ['--developer-sprites'])
  assert.deepEqual([...tools.frames.keys()], Array.from({length:25}, (_,i)=>String(i+52)))
  assert.deepEqual([...plain.frames.keys()], [...tools.frames.keys()])
  assert.equal(plain.summary.hash, 'da8a9dede6683e152c620b9ebf306340459fd2265d6a729ec44db021d62fb02f')
  assert.equal(tools.summary.hash, '770aa8b76926a347342589d377d68e3382f9177735fd59a57c5d0c03d8964d1d')
  const missing = capture('phone', ['--developer-sprites','--no-labels','--missing-menu'])
  assert.equal(missing.summary.hash, 'cd8a975b389af4965ac58d6984fd514eda335ac63abd5b650557695da2251a8b')
  assert.ok(!missing.counts.rdyeme_menu && !missing.counts[label] && missing.summary.peak < 480)
  const text = frame => frame.rows.filter(r=>!r.texture).map(r=>r.line)
  for (const [tag, frame] of tools.frames) {
    const fallback = plain.frames.get(tag)
    assert.deepEqual(withoutHeaderArt(missing.frames.get(tag)), text(fallback), 'missing artwork text '+tag)
    compare('developer '+tag, fallback.rows, frame.rows)
    assert.ok(frame.total < 480 && fallback.total < 480 && frame.total < fallback.total, tag+' Developer budget')
  }
  for (const {summary,counts} of [missing,plain,tools]) {
    console.log('Developer',summary.captures,'captures',summary.sprites,'sprites, mean',
      (summary.sprites/summary.captures).toFixed(2),'peak',summary.peak,JSON.stringify(counts))
  }
}

// Measure Overview separately from the two Runtime shortcut states.
if (!baseline) {
  const home = (...options) => capture('phone', ['--landing-sprites', ...options])
  const rendered = home(), plain = home('--no-labels'), missing = home('--no-labels','--missing-menu')
  assert.equal(rendered.summary.hash, 'c8cde0d73b0c09892e9cf71e458926f1a35512424263b992917cd941c5726603')
  assert.equal(plain.summary.hash, '57de75fb4506b7e29fe2402bc176fc846c6edb58df1d8637154a39b992467182')
  assert.equal(missing.summary.hash, '26133194534757b1b7488816eb522c43df1b56ae799f2697390aa1eb8c33d9a1')
  assert.ok(!missing.counts.rdyeme_menu && !missing.counts[label])
  const words = frame => frame.rows.filter(r=>!r.texture).map(r=>r.line.split(' ').slice(12).join(' '))
  for (const [name, data] of [['optimized',rendered], ['fallback',plain], ['missing',missing]]) {
    assert.equal(data.frames.size,34)
    // Guard RGB separately from the stream pins. The menu rows are coloured,
    // whereas the solid fallback is a white pixel. Both keep full opacity.
    function surface(id, top, height, tint, flat) {
      const bare = data === missing
      const rows = data.frames.get(String(id)).rows.filter(({texture,line}) => {
        if (texture !== (bare ? 'rdyeme_px' : 'rdyeme_menu')) return false
        const [, , , x, y, , h] = line.split(' ')
        return +x === 0.5 && +y === (top+height/2)/1206 && +h === height/1206
      })
      assert.deepEqual(rows.map(r=>r.tint), [(bare ? flat : tint)+' 255'], name+' surface '+id+' at '+top)
    }
    surface(107,262,78,'20 22 32','2 2 4') // identity
    surface(107,354,180,'29 22 40','3 2 5') // dispatch
    surface(107,475,48,'49 44 64','5 4 8') // idle
    surface(106,475,48,'29 37 34','16 7 31') // start
    surface(88,475,48,'20 22 24','2 2 3') // blocked
    assert.ok(words(data.frames.get('108')).includes('RydeVans Test'))
    surface(108,819,55,'78 47 102','11 5 18') // selected shortcut
    assert.equal(data.frames.get('103').counts.rdyeme_cjk,3)
    assert.ok(words(data.frames.get('94')).includes('Get in the driver seat'))
    assert.ok(words(data.frames.get('109')).includes('Currently unavailable'))
    assert.ok(words(data.frames.get('110')).includes('Drive to Very long city boulevard'))
    for (const frame of data.frames.values()) {
      const captions = words(frame)
      for (const tab of ['Overview','Scenario','Driver','Runtime','Home','Ride Types','Activity','Career'])
        assert.ok(captions.includes(tab), name+' missing tab '+tab)
      assert.ok(!captions.includes('Developer tools'))
    }
    const pages = [...data.frames].filter(([id])=>id!=='81' && id!=='87')
    const sum = pages.reduce((n,[,frame])=>n+frame.total,0)
    const textures = {}
    for (const [,page] of pages) for (const [key,n] of Object.entries(page.counts))
      textures[key] = (textures[key] ?? 0) + n
    console.log('Landing',name,pages.length,'captures',sum,'sprites, mean',(sum/pages.length).toFixed(2),
      'peak',Math.max(...pages.map(([,frame])=>frame.total)),JSON.stringify(textures))
  }
  for (const [id, frame] of rendered.frames) {
    const fallback = plain.frames.get(id), bare = missing.frames.get(id)
    compare('Home '+id, fallback.rows, frame.rows)
    assert.ok(frame.total < fallback.total && fallback.total < 480 && bare.total < 480, 'Home budget '+id)
    assert.deepEqual(withoutHeaderArt(bare),fallback.rows.filter(r=>!r.texture).map(r=>r.line),'missing menu text '+id)
    console.log('Home',id,frame.total,fallback.total,bare.total)
  }
}

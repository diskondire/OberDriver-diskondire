// Run from rydeme-partner. --baseline checks the original build without atlas support.
// Pin the 33fc81f reference geometry and the optimized streams including UVs.
// dev.12 changes only the seven version strings in the original phone set.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'

const baseline = process.argv.includes('--baseline')
const glyph = 'rdyeme_glyphs', label = 'rdyeme_labels'
// Verified against label-local glyph replay. Pin UVs as well as submission counts.
const optimized = {
  phone: '4e04ad659f79669435142760dcf46ddcde24a373bb9775101693d9900049d2d6',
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
  if (!baseline && mode==='phone') expected.hash = 'd8ca6b001c083e4d1c2fe23f7a7943c6b2e135a9a79397b52fc21cddb46e264c'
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

// Separate Developer captures keep the original 50 phone scenes comparable.
if (!baseline) {
  const plain = capture('phone', ['--developer-sprites', '--no-labels'])
  const tools = capture('phone', ['--developer-sprites'])
  assert.deepEqual([...tools.frames.keys()], Array.from({length:25}, (_,i)=>String(i+52)))
  assert.deepEqual([...plain.frames.keys()], [...tools.frames.keys()])
  assert.equal(plain.summary.hash, 'd3a9fe96b853234577d953670137d9cf2c0bc169e395b801b0855fb5313426c9')
  assert.equal(tools.summary.hash, '50b482f23ff5fef09f1446dfd247876e6f70d1bc687380287db2ddd077ea0317')
  const missing = capture('phone', ['--developer-sprites','--no-labels','--missing-menu'])
  assert.equal(missing.summary.hash, '5407880d2cb26134a54587594debd8b6528da3117ba30dd5c0a234439b75df83')
  assert.ok(!missing.counts.rdyeme_menu && !missing.counts[label] && missing.summary.peak < 480)
  const text = frame => frame.rows.filter(r=>!r.texture).map(r=>r.line)
  for (const [tag, frame] of tools.frames) {
    const fallback = plain.frames.get(tag)
    // Without the menu wordmark the first extra run is the live app title.
    assert.deepEqual(text(missing.frames.get(tag)).slice(1), text(fallback), 'missing artwork text '+tag)
    compare('developer '+tag, fallback.rows, frame.rows)
    assert.ok(frame.total < 480 && fallback.total < 480 && frame.total < fallback.total, tag+' Developer budget')
  }
  for (const {summary,counts} of [missing,plain,tools]) {
    console.log('Developer',summary.captures,'captures',summary.sprites,'sprites, mean',
      (summary.sprites/summary.captures).toFixed(2),'peak',summary.peak,JSON.stringify(counts))
  }
}

// Keep Home and its direct Runtime destinations separate from the dev.11 tools.
if (!baseline) {
  const home = (...options) => capture('phone', ['--landing-sprites', ...options])
  const rendered = home(), plain = home('--no-labels'), missing = home('--no-labels','--missing-menu')
  assert.equal(rendered.summary.hash, '558c3cdcfbaf3212a0c4a4c62fac0ec55ef110474e927fc81597825387c96160')
  assert.equal(plain.summary.hash, '2e69b351114418ac0943741ffd340407effb25fd03acd138b970f886c1018322')
  assert.equal(missing.summary.hash, '646209aefa32598850527ecc4af4e0a7174ae9e43ff95e6e33ace3be1f5f36ba')
  assert.ok(!missing.counts.rdyeme_menu && !missing.counts[label])
  const words = frame => frame.rows.filter(r=>!r.texture).map(r=>r.line.split(' ').slice(12).join(' '))
  for (const [name, data] of [['optimized',rendered], ['fallback',plain], ['missing',missing]]) {
    assert.equal(data.frames.size,29)
    assert.equal(data.frames.get('103').counts.rdyeme_cjk,3)
    assert.ok(words(data.frames.get('94')).includes('Get in the driver seat'))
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
    // Text replaces absent header art. The compact header omits its workspace subtitle.
    const common = f => words(f).filter(w=>!['RydeME Partner','News','Setup','Testing workspace'].includes(w))
    assert.deepEqual(common(bare),common(frame),'missing menu text '+id)
    console.log('Home',id,frame.total,fallback.total,bare.total)
  }
}

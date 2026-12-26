// Turn the tested menu's draw calls into inspectable SVGs. The game only
// needs the PNG atlas. Text remains editable and uses the measured run width.
import {execFileSync} from 'node:child_process'
import {details} from './detail_icons.mjs'
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs'
import {icon} from '../../docs/ui-preview/v0.4/dist/icons.mjs'

const pages = ['splash','drivers','home','ride-types','activity','career','memberships',
  'benefits','pickup','dispatch','guide','settings','ride-types-middle','ride-types-last',
  'developer','continue','updates-focus','updates','footer','earnings','insights','fuel-focus','activity-focus',
  'milestones','achievements','diamond','safety','wanted','cooldown','suspended','safety-history','recent-rides','ride-history','career-drivers','group-ride','help-centre','help-answer','configuration','booking-basic','booking-gold','booking-benefits','booking-info','pool-insights','pool-history','pool-receipt','pool-protection','pool-priority','ride-performance','request-group','request-pool']
const names = ['home','car','activity','career','settings','bell','star','clock','power','crown','fuel','receipt',
  'sun','chevron','check','checkCircle','lock','route','code','shield','trend','users','user','trophy',
  'pin','money','flag','wrench','help','info','back','close','play','pause','comfort','bike',...Object.keys(details)]
const frames = pages.map(()=>[])
const filters = pages.map(()=>new Map())
const sheet = readFileSync('scripts/rydeme/media/icons/rdyeme_menu.png')
const sw = sheet.readUInt32BE(16), sh = sheet.readUInt32BE(20)
const base = sheet.toString('base64')
const color = rgb => '#'+rgb.map(v=>Math.round(255*(v/255)**(1/2.2)).toString(16).padStart(2,'0')).join('')
const round = v => Number(v.toFixed(3))
const escape = s => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const stream = execFileSync(process.execPath,['tests/run.mjs','--phone-sprites'],{encoding:'utf8',maxBuffer:16*1024*1024})
for (const line of stream.split(/\r?\n/)) {
  const [op,idx,key,...values]=line.split(' ')
  if (op==='TEXT') {
    const [y,width,size,r,g,b,a]=values.map(Number)
    const [, , , , , , , face,align,...words]=values
    const anchor=({left:'start',center:'middle',right:'end'})[align]
    const weight=({bold:700,semibold:600,medium:500,regular:400,huge:700})[face]
    frames[idx].push(`<text x="${key}" y="${round(y+size*.3635)}" text-anchor="${anchor}" font-size="${size}" font-weight="${weight}" textLength="${round(width)}" lengthAdjust="spacingAndGlyphs" fill="${color([r,g,b])}" opacity="${a}">${escape(words.join(' '))}</text>`)
    continue
  }
  if (op!=='SPRITE'||key==='rdyeme_glyphs'||key==='rdyeme_labels') continue
  const [cx,cy,pw,ph,r,g,b,a,u,v,u2,v2]=values.map(Number)
  const x=round((cx-pw/2)*690),y=round((cy-ph/2)*1206),w=round(pw*690),h=round(ph*1206)
  const area=`x="${x}" y="${y}" width="${w}" height="${h}"`
  const fill=color([r,g,b])
  const add = node => frames[idx].push(a===255?node:`<g opacity="${round(a/255)}">${node}</g>`)
  if (key==='rdyeme_px') add(`<rect ${area} fill="${fill}"/>`)
  else if (key==='rdyeme_round') {
    const rx=w/(u2-u)/2,ry=h/(v2-v)/2
    add(`<svg ${area} overflow="hidden"><ellipse cx="${rx*(1-2*u)}" cy="${ry*(1-2*v)}" rx="${rx}" ry="${ry}" fill="${fill}"/></svg>`)
  } else if (key==='rdyeme_menu') {
    const left=Math.round(u*sw),top=Math.round(v*sh)
    if ((top<192 && left>=704) || top===1380) {
      const id=names[top===1380?36+(left-416)/64:(top/64)*12+(left-704)/64]
      const path=details[id] ?? icon(id).replace(/^<svg[^>]+>|<\/svg>$/g,'')
      add(`<svg ${area} viewBox="-0.8 -0.8 25.6 25.6" fill="none" stroke="${fill}" stroke-width="1.85" stroke-linejoin="round" stroke-linecap="round">${path}</svg>`)
    } else {
      const id = 'tint-'+fill.slice(1)
      if (fill!=='#ffffff' && !filters[idx].has(id)) {
        const funcs = [r,g,b].map((v,i)=>`<feFunc${'RGB'[i]} type="linear" slope="${round((v/255)**(1/2.2))}"/>`)
        filters[idx].set(id,`<filter id="${id}" color-interpolation-filters="sRGB"><feComponentTransfer>${funcs.join('')}</feComponentTransfer></filter>`)
      }
      const tint = fill==='#ffffff' ? '' : ` filter="url(#${id})"`
      add(`<svg ${area}${tint} viewBox="${left} ${top} ${Math.round((u2-u)*sw)} ${Math.round((v2-v)*sh)}" overflow="hidden" preserveAspectRatio="none"><use xlink:href="#art"/></svg>`)
    }
  } else throw Error('Unknown sprite '+key)
}
mkdirSync('dist/svg',{recursive:true})
pages.forEach((name,i)=>{
  if (!frames[i].some(element=>element.startsWith('<text'))) throw Error('Missing text in '+name)
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="690" height="1206" viewBox="0 0 690 1206" font-family="Inter,Segoe UI,Arial,sans-serif">
  <title>RydeME Partner · ${name}</title>
  <defs><image id="art" width="${sw}" height="${sh}" xlink:href="data:image/png;base64,${base}"/>${[...filters[i].values()].join("")}</defs>
  ${frames[i].join('\n  ')}
</svg>`
  writeFileSync('dist/svg/'+name+'.svg',svg)
})
console.log('Exported',pages.length,'phone screens to dist/svg')

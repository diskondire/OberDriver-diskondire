// Compile version 5 of the owner's approved artwork into one VISE sprite sheet.
// Usage: node tools/menu_art.mjs <prototype/dist> <output directory>
// Use @resvg/resvg-js 2.6.2 and sharp 0.34.5. The installer only needs the compiled PNG.
import {details} from './detail_icons.mjs'
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs'
import {join,resolve} from 'node:path'
import {pathToFileURL} from 'node:url'
import sharp from 'sharp'
import {Resvg} from '@resvg/resvg-js'
const [, , source, out] = process.argv
const {icon} = await import(pathToFileURL(resolve(source, 'icons.mjs')))
const art = name => 'data:image/png;base64,' + readFileSync(join(source,'assets',name+'.png')).toString('base64')
const png = async path => 'data:image/png;base64,' + (await sharp(path).png().toBuffer()).toString('base64')
const logo = await png(join(source,'assets','rydeme-partner-logo.webp'))
const tiles = ['home','car','activity','career','settings','bell','star','clock','power','crown','fuel','receipt',
  'sun','chevron','check','checkCircle','lock','route','code','shield','trend','users','user','trophy',
  'pin','money','flag','wrench','help','info','back','close','play','pause','comfort','bike',...Object.keys(details)]
const gradients = [
  ['#493e5a','#2f1b3f','#745886'], ['#a83dff','#572091','#c073ff'],
  ['#48223e','#25172d','#ff2b93'], ['#262132','#1b1926','#393043'], ['#b146ff','#7520d9','#b96cff']
]
const svg = [`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1536" height="1632" viewBox="0 0 1536 1632">
<defs>
<image id="wordArt" width="1672" height="941" xlink:href="${logo}"/>
<!-- The navy field has very little red. Use the red channel as coverage
     for both pink and white ink in the header, preserving the full splash. -->
<filter id="headerInk" color-interpolation-filters="sRGB" x="0" y="0" width="100%" height="100%">
  <feColorMatrix type="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  1.25 0 0 0 -.12"/>
</filter>
<clipPath id="letterClip"><path d="M476 555 H774 L784 522 H817 L807 555 H1216 V750 H476Z"/></clipPath>
<clipPath id="square"><rect x="365.5" width="941" height="941" rx="120"/></clipPath>
<image id="city" width="1024" height="1536" xlink:href="${art('city-sunset')}"/>
<image id="drivers" width="1774" height="887" xlink:href="${art('drivers')}"/>
<image id="benefits" width="1774" height="887" xlink:href="${art('career-benefits')}"/>
<linearGradient id="shade" x2="0" y2="1">
  <stop stop-color="#111020" stop-opacity=".65"/><stop offset=".26" stop-color="#10101d" stop-opacity=".25"/>
  <stop offset=".52" stop-color="#1d1026" stop-opacity=".04"/><stop offset=".72" stop-color="#090611" stop-opacity=".15"/>
  <stop offset="1" stop-color="#08060b" stop-opacity=".9"/>
</linearGradient>
<clipPath id="screen"><rect width="690" height="1206"/></clipPath>
<clipPath id="panel"><rect x="2" y="2" width="606" height="152" rx="26"/></clipPath>
<radialGradient id="stage"><stop stop-color="#3b3543"/><stop offset="1" stop-color="#26222e"/></radialGradient>
</defs>
<g transform="translate(-149 1220) scale(.416)"><use xlink:href="#wordArt" clip-path="url(#square)"/></g>
<g transform="translate(1110.28 1480) scale(.136)" clip-path="url(#square)"><use xlink:href="#wordArt" filter="url(#headerInk)"/></g>
<g transform="translate(177 997) scale(.5)" clip-path="url(#letterClip)"><use xlink:href="#wordArt" filter="url(#headerInk)"/></g>
<rect x="407" y="1456" width="605" height="168" rx="24" fill="#1a1720" stroke="#332c3b" stroke-width="2"/>
<rect x="809" y="1280" width="605" height="168" rx="24" fill="#241b2d" stroke="#a36bcd" stroke-width="2"/>
<rect id="background" x="1050" y="1490" width="40" height="60" fill="#0e0e19"/>
<rect x="1100" y="1490" width="40" height="60" fill="#11101a"/>
<g id="sunset" clip-path="url(#screen)"><use xlink:href="#city" transform="translate(-57 0) scale(.78515625)"/><rect width="690" height="1206" fill="url(#shade)"/></g>`]
tiles.forEach((name,i)=>{
  const x=name==='reset'?1472:i<36?704+i%12*64:416+(i-36)*64
  const y=name==='reset'?0:i<36?Math.floor(i/12)*64:1380
  const shape = details[name] ?? icon(name).replace(/^<svg[^>]+>|<\/svg>$/g,'')
  svg.push(`<g id="${name}" fill="none" stroke="#fff" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round"
    transform="translate(${x+2} ${y+2}) scale(2.5)">${shape}</g>`)
})
for (let i=0;i<4;i++) {
  const x=[704,880,1056,1296][i], w=i<2?168:228, h=212
  const scale=Math.max(w,h)/887
  svg.push(`<clipPath id="p${i}"><rect width="${w}" height="${h}" rx="20"/></clipPath>
  <g transform="translate(${x} 196)"><g clip-path="url(#p${i})"><use xlink:href="#${i<2?'drivers':'benefits'}" transform="translate(${(w-scale*887)/2 - i%2*887*scale} ${(h-scale*887)/2}) scale(${scale})"/></g></g>`)
}
gradients.forEach(([left,right,edge],i)=>{
  svg.push(`<linearGradient id="g${i}" x2="1" y2=".3"><stop stop-color="${left}"/><stop offset="1" stop-color="${right}"/></linearGradient>
  <g transform="translate(704 ${420+i*168})">
  <rect x="2" y="2" width="606" height="152" rx="26" fill="url(#g${i})" stroke="${edge}" stroke-width="4"/>
  ${i<2?'<g clip-path="url(#panel)"><use xlink:href="#city" transform="translate(0 -478) scale(.6)" opacity=".15"/></g>':''}</g>`)
})
// Assets in the approved repository handoff are category examples only.
const vehicles = ['carbonrs','issi2','primo','granger','cognoscenti','granger2','superd']
for (const [i,model] of vehicles.entries()) {
  const path = join(source,'assets','vehicles',model+'.webp')
  const uri = await png(path)
  const pad = i===0?7:3
  svg.push(`<g transform="translate(1328 ${420+120*i})">
    <rect width="154" height="112" rx="14" fill="url(#stage)"/>
    <image x="${pad}" y="${pad}" width="${154-pad*2}" height="${112-pad*2}" xlink:href="${uri}" preserveAspectRatio="xMidYMid meet"/>
  </g>`)
}
// Tier and safety gradients occupy the free strip at the right of the sheet.
const washes = [
  ['#33231f','#6e4a3c'],['#292a39','#575568'],['#35281b','#79603c'],['#322a3d','#6d607b'],['#252843','#4c5079'],
  ['#1d302d','#39584e'],['#33202e','#6f3549'],['#33251e','#695034']
]
washes.forEach(([fill,edge],i)=>{
  svg.push(`<linearGradient id="wash${i}" x2="1" y2=".45"><stop stop-color="${fill}"/><stop offset=".9" stop-color="#1c1926"/></linearGradient>
  <rect x="1424.5" y="${1280.5+i*43}" width="107" height="39" rx="5" ry="4" fill="url(#wash${i})" stroke="${edge}"/>`)
})
svg.push('</svg>')
mkdirSync(out,{recursive:true})
await sharp('scripts/rydeme/media/branding/rdyeme_mark.png').resize(128,128).png().toFile(join(out,'rdyeme_icon.png'))
const data=svg.join('\n')
writeFileSync(join(out,'rdyeme_menu.svg'),data)
// The phone target reads these samples as linear light. Convert only the
// seven composited vehicle cells. Keep straight alpha and all other UI bytes.
const {data: rgba, info} = await sharp(new Resvg(data).render().asPng()).ensureAlpha().raw().toBuffer({resolveWithObject:true})
const linear = Uint8Array.from({length:256}, (_,i) => {
  const s=i/255
  return Math.round(255*(s<=0.04045 ? s/12.92 : ((s+0.055)/1.055)**2.4))
})
for (let i=0;i<vehicles.length;i++) {
  const top=420+i*120
  for (let y=top;y<top+112;y++) for (let x=1328;x<1482;x++) {
    const offset=(y*info.width+x)*4
    for(let c=offset;c<offset+3;c++) rgba[c]=linear[rgba[c]]
  }
}
await sharp(rgba,{raw:info}).png().toFile(join(out,'rdyeme_menu.png'))

// Compile the supplied HUD study's paths and chrome once. Reuse the former
// countdown texture slot so the new style needs no extra picture loads.
import { Resvg } from '@resvg/resvg-js'
import { writeFileSync } from 'node:fs'
const paths={check:'<path d="m5 12 4 4L19 6"/>',
clock:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
pin:'<path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/>',
users:'<circle cx="9" cy="7" r="3"/><path d="M3 21v-3a6 6 0 0 1 12 0v3m1-17a3 3 0 0 1 0 6m3 11v-3a6 6 0 0 0-3-5"/>',
warn:'<path d="M12 3 2 21h20ZM12 9v5m0 3v.5"/>',
shield:'<path d="m12 2 9 4v6c0 5-9 10-9 10S3 17 3 12V6Z"/><path d="M12 7v6m0 3v.5"/>',
money:'<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="12" cy="12" r="3"/>',
star:'<path d="m12 3 3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1Z"/>',
fuel:'<path d="M4 21V5a2 2 0 0 1 2-2h7v18M2 21h13M5 6h5v5H5m8 2h2a2 2 0 0 1 2 2v3a2 2 0 0 0 4 0V8l-4-4"/>',
seat:'<path d="M8 3h4v8h6v5H9a4 4 0 0 1-4-4V7m4 9-2 5m11-5 2 5"/>',
route:'<circle cx="5" cy="5" r="2"/><circle cx="19" cy="19" r="2"/><path d="M7 5h9a4 4 0 0 1 0 8H8a3 3 0 0 0 0 6h9"/>',
close:'<path d="m6 6 12 12M6 18 18 6"/>'};
const sheet = ['<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 512 512">']
const panel = h => `<rect x=".5" y=".5" width="303" height="${h-1}" rx="12" fill="#151322" fill-opacity=".96" stroke="#49405d"/>`
sheet.push(panel(180))
const tones = [['#b997ff','#2d263d'],['#74e8b9','#1b3631'],['#ffc46d','#382d22'],['#ff808e','#39232d']]
tones.forEach(([edge,well],i)=>{
  sheet.push(`<g transform="translate(0 ${188+i*76})">${panel(68)}
    <path d="M12 1 Q1 1 1 12 V56 Q1 67 12 67 Q4 65 4 56 V12 Q4 3 12 1" fill="${edge}"/>
    <rect x="15" y="18" width="32" height="32" rx="8" fill="${well}"/></g>`)
})
Object.values(paths).forEach((path,i)=>{
  sheet.push(`<g transform="translate(${320+i%4*44} ${4+Math.floor(i/4)*44}) scale(1.5)" stroke="#fff" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round" fill="none">${path}</g>`)
})
sheet.push('<rect x="320" y="140" width="112" height="24" rx="5" fill="#3b2b1d"/>',
  '<circle cx="326" cy="178" r="4" stroke="#ff5ba8" stroke-width="2" fill="#171423"/>',
  '<rect x="338" y="174" width="8" height="8" rx="1" stroke="#b997ff" stroke-width="2" fill="#171423"/>','</svg>')
writeFileSync('scripts/rydeme/media/icons/rdyeme_timer.png',new Resvg(sheet.join('')).render().asPng())

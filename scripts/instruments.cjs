// Original artwork for the two recessed 3D instrument faces and HUD.
// Run 'node scripts/instruments.cjs' with sharp installed to rebuild PNGs.
// Units are design pixels. Downsampling at authoring time keeps thin ticks clean.
const sharp = require('sharp')
const path = require('node:path')
const out = path.resolve(__dirname, '../game/assets')
const deg = Math.PI / 180
const gradients = `<defs>
<linearGradient id="rim" x1="0" y1="0" x2=".38" y2="1">
 <stop stop-color="#667481"/><stop offset=".14" stop-color="#fff"/>
 <stop offset=".28" stop-color="#73808d"/><stop offset=".48" stop-color="#182029"/>
 <stop offset=".72" stop-color="#a5b3bd"/><stop offset=".86" stop-color="#f7ffff"/><stop offset="1" stop-color="#475664"/>
</linearGradient>
<linearGradient id="pod" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#566776"/><stop offset=".07" stop-color="#29394b"/>
 <stop offset=".4" stop-color="#111d2b"/><stop offset="1" stop-color="#050a12"/>
</linearGradient>
<radialGradient id="face" cx=".47" cy=".38" r=".62">
 <stop stop-color="#263744"/><stop offset=".35" stop-color="#18232f"/>
 <stop offset=".63" stop-color="#0c1623"/><stop offset=".76" stop-color="#060b12"/>
 <stop offset=".85" stop-color="#192430"/><stop offset=".96" stop-color="#02050a"/>
</radialGradient>
<linearGradient id="glass" x1=".1" y1="0" x2=".42" y2="1">
 <stop stop-color="#d4f4ff" stop-opacity=".28"/><stop offset=".41" stop-color="#92d4ff" stop-opacity=".10"/>
 <stop offset="1" stop-color="#aacdee" stop-opacity="0"/>
</linearGradient></defs>`
function point(r,a) { return [r*Math.sin(a*deg),-r*Math.cos(a*deg)] }
function arc(r,a,b,color,w) {
 return `<path d="M${point(r,a)} A${r} ${r} 0 ${b-a>180?1:0} 1 ${point(r,b)}" fill="none" stroke="${color}" stroke-width="${w}"/>`
}
const circle = (r,fill,stroke='none',w=1) => `<circle r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${w}"/>`
function label(str,x,y,size,fill='#edf9ff') {
 return `<text x="${x}" y="${y}" font-family="Arial,sans-serif" font-weight="bold" font-size="${size}" fill="${fill}" text-anchor="middle">${str}</text>`
}
function dial(tach) {
 const red=tach?84:105
 let s=circle(299,'#030810')+circle(294,'url(#rim)')+circle(288,'url(#face)','#040911',4)
 for (let i=0;i<50;i++) s+=circle(33+i*2.18,'none',i%2?'#23303c':'#182232',.8)
 s+=circle(144,'none','#070e17',4)+circle(148,'none','#4b5d6f',1)
 s+=arc(260,-135,red,'#153e56',24)+arc(260,red,135,'#a31c11',24)
 s+=arc(274,-135,red,'#58eaff',4)+arc(274,red,135,'#ff5329',4)
 const ticks=tach?80:100
 for(let k=0;k<=ticks;k++) {
   const major=k%10===0,half=k%5===0,a=-135+k*270/ticks
   const len=major?46:half?30:15, w=major?8:half?5:3
   const col=a>=red?'#ff694d':major?'#ffffff':half?'#d2f7ff':'#8ed4ec'
   s+=`<path transform="rotate(${a})" d="M${-w/2} -270 h${w} l-0.6 ${len} h-${w-1.2} Z" fill="${col}"/>`
   if(major) {
     const [x,y]=point(tach?192:183,a)
     s+=label(tach?k/10:3*k,x,y+15,tach?54:38,a>=red?'#ff764c':'#fff')
   }
 }
 s+=label(tach?'RPM':'km/h',0,96,30,'#cbecff')
 if(tach) s+=label('×1000',0,124,23,'#92acbf')
 for(let i=0;i<3;i++) s+=`<path d="M${-39+i*26} -81 l16 -28 h21 l-16 28 Z" fill="${['#34d6ff','#4480fb','#ff5b33'][i]}"/>`
 s+=arc(259,153,207,'#02070c',20)+arc(260,153,207,'#657684',2)
 for(let i=0;i<11;i++) s+=arc(260,153+i*5,156+i*5,'#57defa',9)
 s+='<path d="M-277 36 A279 279 0 0 1 264 -90 Q54 -12 -277 36Z" fill="url(#glass)"/>'
 return '<g transform="translate(300 300)">'+s+'</g>'
}
function pod() {
 let s='<path d="M6 81 Q2 66 15 53 Q59 3 156 3 T297 53 Q310 66 306 81 L293 110 Q289 117 277 117 H35 Q23 117 19 110Z" fill="url(#pod)" stroke="#080e15" stroke-width="6"/>'
 s+='<path d="M6 81 Q2 66 15 53 Q59 3 156 3 T297 53 Q310 66 306 81 L293 110 Q289 117 277 117 H35 Q23 117 19 110Z" fill="none" stroke="url(#rim)" stroke-width="2.5"/>'
 s+='<g transform="translate(156 174)">'+arc(162,-48,48,'#020709',11)+arc(162,-48,30,'#285263',6)+arc(162,30,48,'#91322c',6)
 for(let i=0;i<=36;i++) s+=arc(151,-48+96*i/36-.28,-48+96*i/36+.28,i>=30?'#ff8865':'#bfd8e9',i%6?4:9)
 for(let i=0;i<=6;i++) {
   const [x,y]=point(137,-48+i*16)
   s+=label(i*50,x,y+4,11,i>=5?'#ff8a65':'#c6ddea')
 }
 s+='</g>'
 return s+'<path d="M68 89 H244" stroke="#435666" stroke-width="1"/>'
}
async function save(name,w,h,content,scale=1) {
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="${w*3}" height="${h*3}" viewBox="0 0 ${w} ${h}">${gradients}${content}</svg>`
 await sharp(Buffer.from(svg)).resize(w*scale,h*scale).png().toFile(path.join(out,name+'.png'))
}
Promise.all([save('speedometer',600,600,dial(false)),save('tachometer',600,600,dial(true)),save('cluster',312,120,pod(),3)]).catch(err=>{console.error(err);process.exitCode=1})

// Cove prints. Coordinates are normalized to 1920 x 1080; curves are rasterized directly at UHD.
import {execFileSync} from "node:child_process"
import {fileURLToPath} from "node:url"
import {writeFileSync, mkdtempSync, mkdirSync, rmSync} from "node:fs"
import {tmpdir} from "node:os"
let defs, body, seed
const rnd=()=> (seed=seed*16807%2147483647)/2147483647
function gradient(colors, x=0,y=0,u=0,v=1){
 const id='g'+defs.length
 defs.push(`<linearGradient id="${id}" x1="${x}" y1="${y}" x2="${u}" y2="${v}">${colors.split(' ').map((s,i,a)=>`<stop offset="${i/(a.length-1)}" stop-color="#${s}"/>`).join('')}</linearGradient>`)
 return 'url(#'+id+')'
}
function path(d,fill,alpha=1,extra=''){
 body+=`<path d="${d}" fill="${fill}" opacity="${alpha}" ${extra}/>`
}
function rect(fill){path("M0 0H1920V1080H0Z",fill)}
function glow(x,y,r,c,a=1){
 const id='r'+defs.length
 defs.push(`<radialGradient id="${id}"><stop stop-color="#${c}"/><stop offset="1" stop-color="#${c}" stop-opacity="0"/></radialGradient>`)
 body+=`<circle cx="${x}" cy="${y}" r="${r}" fill="url(#${id})" opacity="${a}"/>`
}
function silk(d,colors,angle,alpha=1){
 const f=d+' L2100 1360H-380Z'
 path(f,'#070d29',.43,'filter="url(#soft)"')
 path(f,gradient(colors,0,angle,1,1-angle),alpha)
 path(d,'none',.39,'stroke="#fff" stroke-width="1.2"')
}
function arc(dark,layers){
 rect(gradient(dark?'101532 302868 1f6098':'bcd9fd ffe1d9 f6a264',0,0,.68,1))
 glow(1270,340,740,dark?'7678ef':'fffbe5',.86)
 const curves=[
 "M-280 -50 C600 25 392 1110 1230 457 S1740 -215 2180 90",
 "M-220 280 C530 -135 650 1040 1190 600 S1720 -110 2160 270",
 "M-250 620 C440 802 1210 -285 2140 395",
 "M-270 682 C350 1070 960 110 1470 228 S1900 656 2200 668",
 "M-240 968 C625 1070 834 372 1284 283 S1615 862 2180 896",
 "M-240 720 C270 400 484 1090 1044 931 S1520 314 2200 465",
 "M-220 970 C370 258 600 1470 1252 929 S1820 548 2170 621",
 "M-260 1050 C400 410 780 1654 1500 830 Q1810 433 2180 940"]
 const light=["b76454 fea16e ffe0a2 a74839","873033 d06746 ffd795 fff6dc b6434e","fff5c4 ffc08b ff785c 953a50","fff5d2 ffd194 ef7967 b34a5b 623e5c","fa9c60 ffe4bc f6816e 81495d 393553","dea279 fff5d7 9fbcde 6075ab 364b83","ffcf9f ffe8c6 8795bf 393d71 141f44","e77d61 d28875 62618c 303a69 10264d"]
 const night=["111540 3041cc 55c0ff 0d245f","070e3d 2134aa 8387ff b6edff 2b2672","d3f0ff 878efc 436af3 29235d","8095ff 6a5afc 422bb0 291e6a 0b1033","1a48aa 9092fc 6045e0 201351 110e2a","9068ed 73aeff 284ae1 101461 101449","7fcfff 8275ff 3737ba 231c70 0b0c28","1146af 3431a5 181755 0c103c 030c24"]
 if(layers) { layers.push(body); body='' }
 curves.forEach((c,i)=>{
   silk(c,(dark?night:light)[i],i%3===0?.85:.06)
   if(layers) { layers.push(body); body='' }
 })
 glow(880,948,540,dark?'315bef':'ffdfcd',.34)
 if(layers) layers.push(body)
}
function gold(){
 rect(gradient("2c4674 87abcf fbe9cf f6c397"))
 glow(1340,427,600,"fff9d9")
 body+='<circle cx="1340" cy="444" r="79" fill="#fffcef"/>'
 const colors=["fce9c0 f6ba77 c88452 ffb468","ad603d eca85a ffe6ac f5ad5c","fee4ae ffa348 c0672e 99412b","803628 c57838 e78b44 fdb966","ffe49a e89539 9c422f 793032","a84229 f3983c 9c381e 3d1930","fbb65c d96a2a 882627 462139"]
 colors.forEach((p,i)=>{
 const y=520+76*i,b=i%2?230:-210
 silk(`M-320 ${y} C380 ${y+b} 416 ${y-b} 920 ${y} S1780 ${y-b} 2290 ${y+28}`,p,i%2?.2:.98)
 })
}
function vista(lake){
 const sky=lake?'284b91 87c7e9 e3f7f0 fff3cd':'43336e c16996 fca279 ffc997'
 const water=lake?'9bdce0 52b8c5 147d98 094460':'fac499 c37280 76548a 1c2760'
 const base=lake?624:500,sun=lake?1190:810
 rect(gradient(sky,0,0,0,.59));glow(sun,base-118,550,lake?'ffedd5':'ffd297',.96)
 body+=`<circle cx="${sun}" cy="${base-135}" r="62" fill="#fffae3"/>`
 function ridge(points,fuzz){
 let d='M'+points[0].join(' ')
 function add(x,y,a,b){
 if(a-x<3){d+='L'+a.toFixed(2)+' '+b.toFixed(2);return}
 const m=(a+x)/2, n=(b+y)/2+(rnd()-.5)*Math.pow(a-x,.74)*fuzz
 add(x,y,m,n);add(m,n,a,b)}
 for(let i=1;i<points.length;i++) add(...points[i-1],...points[i])
 return d
 }
 if(lake){
 for(let i=0;i<3;i++){
 const y=275+i*115
 path(ridge([[0,y-40],[224,y-100],[485,y+16],[680,y-59],[915,y+120],[1090,y+95],[1220,y+137],[1610,y-95],[1920,y-60]],1.3)+'V800H0Z',gradient(['8399b9 dee7de','587b9d cae1df','2b5883 9fced3'][i]))
 }}
 path(`M0 ${base}H1920V1080H0Z`,gradient(water))
 for(let i=0;i<3200;i++){
 const y=rnd()**2, x=i%3?rnd()*1920:sun+(rnd()-.5)*(45+430*y)
 path(`M${x} ${base+(1080-base)*y}h${(5+rnd()*72)*(y+.17)}`,'none',.04+rnd()*(i%3?.18:.65),`stroke="${i%3?'#d9edfb':'#fff4cd'}" stroke-width="${.28+y*1.35}"`)
 }
 for(let i=0;i<6;i++){
 const left=lake?i%2===0:i%3===2
 const a=lake?980-i*112:1310-i*156
 const y=base+35+i*65
 const pts=[[0,y-290-i*26],[a*.36,y-191],[a*.56,y-118],[a*.77,y-93],[a*.88,y-29],[a,y]]
 const d=ridge(pts,.77)+'H0Z'
 const c=lake?['54849a','39738c','225d71','114862','0b374c','052740'][i]:['c67980','945580','724270','5b366b','392c59','191934'][i]
 body+=left?'<g>':'<g transform="translate(1920) scale(-1 1)">'
 path(d,'#203762',.34,`transform="translate(0 ${y*1.34}) scale(1 -.34)" filter="url(#water)"`)
 path(d,gradient(c+' '+(lake?'092a42':'241b45')),1)
 body+='</g>'
 }
 for(let j=0;j<7;j++){
 const x=sun-200+j*45,y=300+25*Math.sin(j*1.44),k=7+6*rnd()
 path(`M${x} ${y}q${k/2} -2 ${k} 5q${k/2} -8 ${k} -6q-${k/2} 0 -${k} 10Z`,'#1b243e',.77)
 }
}
function prism(){
 rect(gradient("231d70 3f2092 0d2055",0,.8,1,.1))
 const bands=['176e99 97f9ed 71ddfd 283eaf','52fcfe 38bdfa 6256df 353bac','9c98ff cec0ff 7f31cf 2e1687','ff9c78 ff8a94 d745bb 821da4','fff5ad ffb769 fb638a ad158c','9df7e0 50e3d8 2481ec 1443b1']
 bands.forEach((colors,i)=>{
 const y=310+i*177
 silk(`M-360 ${y} Q450 ${y+415} 1060 ${y-180} T2250 ${y-660}`,colors,i%2?.36:.84)
 })
 glow(1130,466,420,'fff0f8',.34)
}
// Animate the eight separate silk contours on a staggered timeline. Render at
// twice the vector coordinate resolution before the final 1440p downsample.
function intro(dark){
 const layers=[]
 defs=[]; body=''
 arc(dark,layers)
 const dir=mkdtempSync(tmpdir()+'/cove-arc-')
 const out=fileURLToPath(new URL('../../assets/intros/',import.meta.url))
 mkdirSync(out,{recursive:true})
 const name=dark?'arc-dark':'arc-light'
 const inputs=[],filters=[]
 try {
   layers.forEach((layer,i)=>{
     const file=dir+'/'+i+'.png'
     // Keep the high points of the contours above the frame during entry.
     const svg='<svg xmlns="http://www.w3.org/2000/svg" width="4240" height="2800" viewBox="-100 -320 2120 1400"><defs><filter id="soft" x="-20%" y="-40%" width="140%" height="180%"><feGaussianBlur stdDeviation="23"/></filter>'+defs.join('')+'</defs>'+layer+'</svg>'
     execFileSync('rsvg-convert',['-o',file],{input:svg})
     inputs.push('-framerate','60','-i',file)
     if(!i){filters.push('[0:v]format=rgb24,crop=3840:2160:200:640,loop=loop=143:size=1:start=0[v0]');return}
     const t='clip((t-'+(i-1)*.067+')/1.82,0,1)'
     const remaining='(1-('+t+')*('+t+')*(3-2*('+t+')))'
     const x=i===9?0:(i%2?-1:1)*(61+13*i)
     const y=i===9?250:[0,520,720,540,815,780,1040,940,1160][i]
     filters.push('[v'+(i-1)+']['+i+":v]overlay=format=rgb:x='-200+"+x+"*"+remaining+"':y='-640+"+y+"*"+remaining+"'[v"+i+']')
   })
   filters.push('[v9]scale=2560:1440:flags=lanczos:out_color_matrix=bt709,format=yuv420p[out]')
   execFileSync('ffmpeg',['-hide_banner','-loglevel','error','-y','-filter_complex_threads','4',...inputs,
     '-filter_complex',filters.join(';'),'-map','[out]','-an','-frames:v','144','-r','60',
     '-c:v','libx264','-threads','6','-crf','15','-preset','fast','-color_primaries','bt709',
     '-color_trc','bt709','-colorspace','bt709','-movflags','+faststart',out+name+'.mp4'],{stdio:'inherit'})
   console.log(name,'intro ready')
 } finally { rmSync(dir,{recursive:true,force:true}) }
}
if(process.argv.includes('--intros')){
 intro(true); intro(false)
} else for (const [file,draw] of Object.entries({"arc-light":()=>arc(false),"arc-dark":()=>arc(true),gold,lake:()=>vista(true),coast:()=>vista(false),"originals/prism":prism})){
 seed=1789;defs=[];body=''
 draw()
 const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="3840" height="2160" viewBox="0 0 1920 1080"><defs><filter id="soft" x="-20%" y="-40%" width="140%" height="180%"><feGaussianBlur stdDeviation="23"/></filter><filter id="water"><feGaussianBlur stdDeviation="4 2"/></filter>${defs.join('')}</defs>${body}</svg>`
 const png=execFileSync('rsvg-convert',[],{input:svg,maxBuffer:40*1024*1024})
 writeFileSync(fileURLToPath(new URL('../../assets/'+file+'.png',import.meta.url)),png)
 console.log(file,png.length)
}

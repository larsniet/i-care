// Lays finished images out side by side with the App Store's spacing, to check them by eye.
// node sheet.mjs <languages|all> <phone|ipad|inner|outer|watch|store> <file.png> [height] [languages per row]
import fs from 'fs'; import path from 'path'; import {execFileSync} from 'child_process';
const HERE=import.meta.dirname, S=path.resolve(HERE,'../../build/store-images'), [,,L,SET,FILE,H='500',PER='1']=process.argv, h=+H;
const langs=L=='all'?Object.keys(JSON.parse(fs.readFileSync(HERE+'/captions.json'))):L.split(',');
const ratio={phone:1284/2778,ipad:2064/2752,inner:2853/2007,outer:1398/2034,watch:416/496,store:0}[SET], w=h*ratio, gap=w*10/228;
const rows=langs.map(l=>{const d=`${S}/out/${l}/${SET}`, f=fs.readdirSync(d).sort();
 const width=SET=='store'?h*(3840/1646+3840/2560)+10:w*f.length+gap*(f.length-1);
 return {width,html:`<div dir="${/^(ar|he)$/.test(l)?'rtl':'ltr'}" style="display:flex;gap:${SET=='store'?10:gap}px;width:${width}px">${f.map(x=>`<img src="file://${d}/${x}" style="height:${h}px;border-radius:${h*.03}px">`).join('')}</div>`}});
const W=Math.ceil(rows[0].width*PER+30*(PER-1)+20), HH=Math.ceil(Math.ceil(rows.length/PER)*(h+14)+20), page=`${S}/tmp/sheet-${process.pid}.html`;
fs.writeFileSync(page,`<body style="margin:10px;background:#fff;display:flex;flex-wrap:wrap;gap:14px 30px">${rows.map(r=>r.html).join('')}`);
execFileSync('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless=new','--hide-scrollbars','--allow-file-access-from-files','--force-device-scale-factor=1',`--user-data-dir=${S}/tmp/p${process.pid}`,`--window-size=${W},${HH}`,'--virtual-time-budget=20000',`--screenshot=${path.resolve(FILE)}`,'file://'+page],{stdio:'ignore'});
fs.rmSync(page); fs.rmSync(`${S}/tmp/p${process.pid}`,{recursive:true,force:true,maxRetries:5,retryDelay:200}); console.log(FILE,W+'x'+HH);

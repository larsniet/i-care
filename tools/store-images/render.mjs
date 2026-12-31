// Draws every App Store image from the captured screens. See README.md.
// node render.mjs [languages|all] [sets]
import fs from 'fs'; import path from 'path'; import {spawn} from 'child_process';
const HERE=import.meta.dirname, S=path.resolve(HERE,'../../build/store-images'), OUT=S+'/out', TMP=S+'/tmp'; fs.mkdirSync(TMP,{recursive:true});
const T=JSON.parse(fs.readFileSync(HERE+'/captions.json')), C=Object.fromEntries(Object.entries(T).map(([l,t])=>[l,Object.values(t)]));
const L=!process.argv[2]||process.argv[2]=='all'?Object.keys(T).join(','):process.argv[2], SETS=process.argv[3]||'phone,ipad,inner,outer,watch,store';
// The App Store shows screenshots 228 pt wide with 10 pt between them. A device that runs on
// into the next screenshot has to skip that strip, or it looks broken in two.
const GAP=10/228;
const img=(k,l,n)=>`file://${S}/raw/${k}-${l}-${n}.png`;
const LOC={ar:'ar-SA-u-ca-gregory-nu-latn','es-419':'es-MX',nb:'nb-NO','zh-Hans':'zh-CN','zh-Hant':'zh-TW'};
const esc=t=>t.replace(/&/g,'&amp;').replace(/(\p{L})-(\p{L})/gu,'$1\u2011$2');
// a caption that shrinks until it fits its box
const title=(t,x,y,w,h,fs,lh,wt,mid)=>`<div class="t" data-lines="${t.includes('|')?1:0}" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;font-size:${fs}px;line-height:${lh};font-weight:${wt};align-items:${mid?'center':'flex-start'}"><span>${esc(t).replaceAll('|','<br>')}</span></div>`;
const HERE_URL='file://'+HERE;
const logo=(cx,cy,s,gap=.3,wt=700,z=1.15)=>`<div dir="ltr" style="position:absolute;left:${cx-600}px;top:${cy-s}px;width:1200px;height:${2*s}px;display:flex;align-items:center;justify-content:center;gap:${s*gap}px;font-weight:${wt};font-size:${s*.78}px;color:#fff"><span style="display:flex;align-items:center;justify-content:center;width:${s*1.1}px;height:${s*1.1}px;border-radius:${s*.25}px;background:#fff"><img src="${HERE_URL}/logo.png" style="height:${s*.95}px"></span>iCare</div>`;
// a device: screen sw x sh centred on cx,cy
const dev=(cx,cy,sw,sh,b,r,tilt,inner,extra='',shadow='0 50px 120px rgba(10,80,65,.22),0 0 0 3px #3a3d3c')=>`<div style="position:absolute;left:${cx-sw/2-b}px;top:${cy-sh/2-b}px;width:${sw+2*b}px;height:${sh+2*b}px;transform:rotate(${tilt}deg)">${extra}<div style="position:absolute;inset:0;padding:${b}px;background:#060706;border-radius:${r}px;box-shadow:${shadow}"><div style="position:relative;width:${sw}px;height:${sh}px;border-radius:${r-b}px;overflow:hidden">${inner}</div></div></div>`;
const phoneScreen=(l,n,sw)=>{const k=sw/1320;return `<img src="${img('phone',l,n)}" style="width:100%;display:block"><i style="position:absolute;left:${471*k}px;top:${42*k}px;width:${378*k}px;height:${111*k}px;border-radius:99px;background:#000"></i>`};
const btn=(sw,sh)=>[[-1,.155,.045],[-1,.235,.075],[-1,.325,.075],[1,.27,.12]].map(([s,y,h])=>`<i style="position:absolute;${s<0?'left':'right'}:-9px;top:${y*sh}px;width:12px;height:${h*sh}px;border-radius:5px;background:#26282a"></i>`).join('');
const watchScreen=(l,n,w)=>{const k=w/416;return `<img src="${img('watch',l,n)}" style="width:100%;display:block"><i style="position:absolute;left:${230*k}px;top:${14*k}px;width:${175*k}px;height:${62*k}px;background:var(--wbg)"></i><b dir="ltr" style="position:absolute;right:${32*k}px;top:${35*k}px;font:500 ${34*k}px/1 system-ui;color:#fff">9:41</b>`};
const watch=(cx,cy,w,tilt,l,n)=>{const h=w*496/416,b=w*.075,band=`background:linear-gradient(90deg,#2c2d33,#474851 30%,#474851 70%,#2c2d33)`;
 return dev(cx,cy,w,h,b,w*.3,tilt,watchScreen(l,n,w),`<i style="position:absolute;left:14%;right:14%;top:-${w*.36}px;height:${w*.6}px;border-radius:${w*.14}px ${w*.14}px 0 0;${band}"></i><i style="position:absolute;left:14%;right:14%;bottom:-${w*.36}px;height:${w*.6}px;border-radius:0 0 ${w*.14}px ${w*.14}px;${band}"></i><i style="position:absolute;right:-${w*.055}px;top:27%;width:${w*.09}px;height:${w*.2}px;border-radius:${w*.03}px;background:#3b3d43"></i>`,`inset 0 0 0 ${w*.02}px #50535b,0 ${w*.06}px ${w*.15}px rgba(0,0,0,.25)`)};
const page=(W,H,bg,body)=>({W,H,body:`<div style="position:relative;width:${W}px;height:${H}px;overflow:hidden;background:${bg}">${body}</div>`});
const ipadScr=(l,rtl)=>{
  const date=new Intl.DateTimeFormat(LOC[l]||l,{weekday:'short',day:'numeric',month:'short'}).format(new Date(2027,0,13));
  const scr=(n,w)=>{const k=w/2064,h=2752*k,bar=(top,hh)=>`<div style="position:absolute;left:0;top:${top}px;width:100%;height:${hh}px;overflow:hidden"><img src="${img('ipad',l,n)}" style="position:absolute;width:${w}px;left:0;top:${-top}px;transform-origin:${650*k}px 0;transform:scaleX(4000)"></div>`;
   return `<img src="${img('ipad',l,n)}" style="width:100%;display:block">${bar(0,52*k)}${bar(h-80*k,80*k)}<div dir="${rtl?'rtl':'ltr'}" style="position:absolute;left:${84*k}px;right:${84*k}px;top:${19*k}px;display:flex;gap:${18*k}px;align-items:center;font:600 ${25*k}px/1 system-ui;color:#000"><span>9:41</span><span>${date}</span><span style="flex:1"></span><svg width="${34*k}" height="${24*k}" viewBox="0 0 17 12"><path d="M8.5 2.6c2.3 0 4.4.9 6 2.4l1.1-1.2A10.300 10.300 0 0 0 8.500 1C5.700 1 3.200 2.100 1.400 3.800L2.500 5c1.600-1.500 3.700-2.400 6-2.400zm0 3.500c1.400 0 2.600.5 3.500 1.400l1.200-1.200a6.700 6.700 0 0 0-9.400 0L5 7.500c.9-.9 2.100-1.400 3.500-1.400zm0 3.300L6.400 8.900 8.500 11l2.100-2.100a3 3 0 0 0-4.200 0z"/></svg><svg width="${54*k}" height="${25*k}" viewBox="0 0 27 13"><rect x=".5" y=".5" width="23" height="12" rx="3.800" fill="none" stroke="#000" stroke-opacity=".4"/><rect x="2" y="2" width="20" height="9" rx="2.500"/><path d="M25 4.500v4c.8-.3 1.300-1.100 1.300-2s-.5-1.700-1.300-2z" opacity=".5"/></svg></div>`};
  return scr};
const PHONE_BG='linear-gradient(#12917a,#0a6b5a 45%,#064439)';
const GREEN='radial-gradient(circle at 50% 30%,#12917a,#0a6b5a 48%,#064439)';
const build={
 phone(l,rtl){const c=C[l],P=1284,G=Math.round(P*GAP),O=i=>i*(P+G),W=O(4)+P,H=2778,m=x=>rtl?W-x:x,t=a=>rtl?-a:a,sw=913,sh=1984,B=46,R=165;
  const ph=(x,y,a,n)=>dev(m(x),y,sw,sh,B,R,t(a),phoneScreen(l,n,sw),btn(sw+2*B,sh+2*B),'0 50px 120px rgba(0,25,20,.4),0 0 0 3px #4a504e');
  const T=(i,s,y,h,mid)=>{const [x0,x1]=[[72,1212],[270,1224],[195,1089],[72,1212],[72,1212]][i],a=m(O(i)+x0),b=m(O(i)+x1);return title(s,Math.min(a,b),y,x1-x0,h,118,1.2,700,mid)};
  const LG=i=>logo(m(O(i)+P/2),180,128,.2,600,1.75);
  const b=page(W,H,PHONE_BG,
   ph(796,1867,-15,'home')+ph(O(1)+757,785,15,'break')+watch(m(O(1)+300),1705,232,t(-15),l,'break')+ph(O(2)+642,912+B+sh/2,0,'schedule')
   +watch(m(O(3)+1040),770,270,t(15),l,'home')+ph(O(3)+705,1823,-15,'welcome')+ph(O(4)+642,912+B+sh/2,0,'focus')
   +LG(0)+T(0,c[0],325,345)+T(1,c[1],2090,560,1)+LG(2)+T(2,c[2],325,440)+T(3,c[3],150,290)+LG(4)+T(4,c[4],325,500));
  return [{...b,shots:[0,1,2,3,4].map(i=>({x:rtl?W-O(i)-P:O(i),y:0,w:P,h:H,name:`page${i+1}`}))}]},
 ipad(l,rtl){const c=C[l],W=2064,H=2752,m=x=>rtl?W-x:x,t=a=>rtl?-a:a;
  const scr=ipadScr(l,rtl);
  const d=(x,y,w,a,n)=>dev(m(x),y,w,w*4/3,44,w*.055+44,t(a),scr(n,w));
  const T=(s,y,h)=>title(s,110,y,W-220,h,178,1.1,800);
  const top=842+44, bg=GREEN, w1=1352,w3=1628,w5=1544,k5=w5/2064;
  const call=`<div class="call" style="position:absolute;left:${(W-1440)/2}px;top:1870px;width:1440px;height:330px;border-radius:44px;background:#fff;overflow:hidden;box-shadow:0 40px 90px rgba(10,80,65,.28)"><img src="${img('ipad',l,'settings')}" style="position:absolute;width:${2064*1440/1028}px;left:${-518*1440/1028}px;top:${-CALL*1440/1028}px"></div>`;
  return [[d(W/2,top+w1*2/3,w1,0,'home')+logo(W/2,235,130)+T(c[0],395,420),'01_Every-20-Minutes'],[d(1294,2209,1660,-10,'welcome')+T(c[3],230,600),'02_Look-Away'],[d(W/2,top+w3*2/3,w3,0,'break')+T(c[5],270,500),'03_Rest-Your-Eyes'],[d(808,2088,1660,8,'history')+T(c[6],250,440),'04_History'],[d(W/2,top+98+w5*2/3,w5,0,'settings')+call+logo(W/2,235,130)+T(c[2],395,500),'05_Schedule']]
   .map(([b,n])=>({...page(W,H,bg,b),shots:[{x:0,y:0,w:W,h:H,name:n}]}))},
 duo(l,rtl,kind){const c=C[l],inn=kind=='inner',W=inn?2853:1398,H=inn?2007:2034;
  return [['01_Every-20-Minutes','home',0,1,0],['02_Look-Away','welcome',3,0,-5],['03_Rest-Your-Eyes','break',5,0,0],['04_History','history',6,0,5],['05_Schedule','settings',2,1,0]].map(([name,n,ci,lg,a])=>{
   const [sw,sh]=inn?(a?[1580,1111]:[1706,1200]):[1010,1469],fs=inn?168:132,b=inn?30:28,r=inn?100:110,L=inn?110:100,top=inn?70:80;
   let dt=top+L+30+Math.trunc(2*fs*1.08)+(inn?70:90); if(a)dt+=inn?35:40;
   const cam=inn?'':`<i style="position:absolute;width:${112/1398*sw}px;height:${112/1398*sw}px;border-radius:50%;background:#000;left:${(1254-56)/1398*sw}px;top:${(143-56)/1398*sw}px"></i>`;
   const ty=lg?top+L+30:top+(L+30)/2;
   return {...page(W,H,GREEN,dev(W/2,dt+b+sh/2,sw,sh,b,r,rtl?-a:a,`<img src="${img(kind,l,n)}" style="width:100%;display:block">${cam}`)+(lg?logo(W/2,top+L/2,L):'')+title(c[ci],inn?520:60,ty,W-(inn?1040:120),2*fs*1.08+(inn?20:30),fs,1.08,800)),shots:[{x:0,y:0,w:W,h:H,name:`${kind}_${name}`}]}})},
 inner(l,r){return this.duo(l,r,'inner')}, outer(l,r){return this.duo(l,r,'outer')},
 store(l,rtl){const W=3840,m=x=>rtl?W-x:x,t=a=>rtl?-a:a,H1=C[l][0];
  const rings=(cy,rs)=>rs.map(r=>`<i style="position:absolute;left:${W/2-r}px;top:${cy-r}px;width:${2*r}px;height:${2*r}px;border:5px solid rgba(255,255,255,.09);border-radius:50%"></i>`).join('');
  const sh='0 70px 160px rgba(0,25,20,.45),0 0 0 4px #4a504e';
  const duo=(x,y,w)=>dev(m(x),y,w,w*2007/2853,w*.0165,w*.058,0,`<img src="${img('inner',l,'home')}" style="width:100%;display:block">`,'',sh);
  const ph=(x,y,w,a)=>dev(m(x),y,w,w*2868/1320,w*.046,w*.18,t(a),phoneScreen(l,'break',w),'',sh);
  const bg='radial-gradient(circle at 50% 38%,#12917a,#0a6b5a 45%,#064439)';
  const search=rings(1700,[1150,1560,1970])+duo(1840,1830,2300)+ph(3090,1900,830,7)+watch(m(610),1960,560,t(-8),l,'break')
   +title(H1,200,150,W-400,720,320,1.08,800,1);
  const head=rings(823,[900,1300,1700])+duo(1840,1010,1900)+ph(2930,1000,660,7)+watch(m(820),1060,440,t(-8),l,'break');
  return [{...page(W,2560,bg,search),shots:[{x:0,y:0,w:W,h:2560,name:'SearchResult'}]},{...page(W,1646,bg,head),shots:[{x:0,y:0,w:W,h:1646,name:'Header'}]}]},
 watch(l,rtl){return [['home','01_Every-20-Minutes',0],['break','02_Rest-Your-Eyes',5],['paused','03_Schedule',2]].map(([n,name,c])=>({...page(416,496,GREEN,
   watch(208,346,232,0,l,n)+title(C[l][c],14,8,388,98,40,1.12,800,1)),shots:[{x:0,y:0,w:416,h:496,name}]}))}};
const CALL=+process.env.CALL||400;
const css=l=>`<!doctype html><html lang="${{'nb':'no'}[l]||l}"><meta charset=utf-8><style>:root{--wbg:#1c1c1e}*{margin:0;box-sizing:border-box}:lang(ko) .t{word-break:keep-all}body{font-family:system-ui,-apple-system,sans-serif;-webkit-font-smoothing:antialiased}.t{position:absolute;display:flex;justify-content:center;text-align:center;color:#fff;text-wrap:balance;letter-spacing:${/^(ar|he|hi|th|ja|ko|zh)/.test(l)?0:'-.022em'}}.t span{display:block;max-width:100%}</style><body dir="${/^(ar|he)$/.test(l)?'rtl':'ltr'}">`;
const port=9300+Math.floor(Math.random()*500),ch=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless=new','--hide-scrollbars','--allow-file-access-from-files','--force-device-scale-factor=1',`--remote-debugging-port=${port}`,`--user-data-dir=${TMP}/prof${port}`,'about:blank'],{stdio:'ignore'});
let tab; for(let i=0;i<60&&!tab;i++){await new Promise(r=>setTimeout(r,250)); try{tab=(await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t=>t.type=='page')}catch{}}
const ws=new WebSocket(tab.webSocketDebuggerUrl); await new Promise(r=>ws.onopen=r); let id=0; const wait={}; ws.onmessage=e=>{const m=JSON.parse(e.data); if(m.id){m.error?wait[m.id][1](new Error(m.error.message)):wait[m.id][0](m.result)}};
const cmd=(method,params={})=>new Promise((a,b)=>{wait[++id]=[a,b]; ws.send(JSON.stringify({id,method,params}))});
let n=0; for(const l of L.split(',')) for(const s of SETS.split(',')){fs.rmSync(`${OUT}/${l}/${s}`,{recursive:true,force:true}); for(const [i,p] of build[s](l,/^(ar|he)$/.test(l)).entries()){
 const f=`${TMP}/html-${port}.html`; fs.writeFileSync(f,css(l)+p.body);
 await cmd('Emulation.setDeviceMetricsOverride',{width:p.W,height:p.H,deviceScaleFactor:1,mobile:false}); await cmd('Page.navigate',{url:'file://'+f+'?'+(++n)});
 const r=await cmd('Runtime.evaluate',{awaitPromise:true,returnByValue:true,expression:`(async()=>{while(document.readyState!='complete'||!location.search.endsWith('?${n}'))await new Promise(r=>setTimeout(r,20));await Promise.all([...document.images].map(i=>i.decode()));await document.fonts.ready;for(const c of document.querySelectorAll('.call')){const i=c.firstChild,v=document.createElement('canvas');v.width=2064;v.height=900;const g=v.getContext('2d');g.drawImage(i,0,0);const d=g.getImageData(document.body.dir=='rtl'?1528:536,0,1,900).data;let y=300,e;for(;y<900;y++){if(d[y*4]>253){for(e=y;e<900&&d[e*4]>253;e++);if(e-y>150)break;y=e}}const k=1440/1028;c.style.height=(e-y)*k+'px';i.style.top=-y*k+'px'}let o=[];for(const t of document.querySelectorAll('.t')){let f=parseFloat(t.style.fontSize),f0=f;const s=t.firstChild;while((s.offsetHeight>t.clientHeight||s.scrollWidth>t.clientWidth)&&f>Math.min(30,f0*.6)){f-=f0<60?1:2;t.style.fontSize=f+'px'}if(f<f0*.74)o.push(s.textContent+' '+Math.round(f/f0*100)+'%')}return o})()`});
 if(r.exceptionDetails)console.log('ERROR',l,s,i,r.exceptionDetails.exception?.description); for(const o of r.result.value||[])console.log('SMALL',l,s,o);
 for(const c of p.shots){const d=`${OUT}/${l}/${s}`; fs.mkdirSync(d,{recursive:true}); const q=await cmd('Page.captureScreenshot',{format:s=='store'?'png':'jpeg',...(s.startsWith('store')?{}:{quality:94}),clip:{x:c.x,y:c.y,width:c.w,height:c.h,scale:1}}); fs.writeFileSync(`${d}/${c.name}.${s.startsWith('store')?'png':'jpg'}`,Buffer.from(q.data,'base64'))}}}
ws.close(); ch.kill(); await new Promise(r=>setTimeout(r,300)); fs.rmSync(`${TMP}/html-${port}.html`,{force:true}); fs.rmSync(`${TMP}/prof${port}`,{recursive:true,force:true,maxRetries:5,retryDelay:200}); console.log('done',L,n);

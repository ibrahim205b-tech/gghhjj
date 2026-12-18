// usage: node render.js <outdir> [t1,t2,...]   (no list = all frames)
const {chromium}=require('playwright');const path=require('path');const fs=require('fs');
(async()=>{const out=process.argv[2];fs.mkdirSync(out,{recursive:true});
const b=await chromium.launch();const p=await b.newPage({viewport:{width:1080,height:1920}});
await p.goto('file://'+path.join(__dirname,'promo.html'));await p.evaluate(()=>window.loadAll());
const FPS=30,DUR=14;const ts=process.argv[3]?process.argv[3].split(',').map(Number):Array.from({length:FPS*DUR},(_,i)=>i/FPS);
for(let i=0;i<ts.length;i++){await p.evaluate(t=>window.render(t),ts[i]);
 await p.screenshot({path:path.join(out,(process.argv[3]?'t'+ts[i]:'f'+String(i).padStart(4,'0'))+'.jpg'),type:'jpeg',quality:93});}
await b.close();})();

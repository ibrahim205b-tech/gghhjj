const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const dsf=+(process.argv[2]||1);
const p=await b.newPage({viewport:{width:1080,height:1920},deviceScaleFactor:dsf});
for(const n of (process.argv[3]||'1,2,3,4,5').split(',')){
 await p.goto('file://'+__dirname+'/story.html?n='+n);await p.evaluate(()=>document.fonts.ready);
 await p.waitForFunction(()=>[...document.images].every(i=>i.complete));await p.waitForTimeout(200);
 const out=dsf>1?`out/alhajji-story-${n}.png`:`/tmp/claude-0/s/506738884700/prev${n}.png`;
 await p.screenshot({path:out});console.log(out);}
await b.close();})();

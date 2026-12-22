const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:3240,height:1920}});
await p.goto('file://'+__dirname+'/covers.html');await p.evaluate(()=>document.fonts.ready);
await p.waitForFunction(()=>[...document.images].every(i=>i.complete));await p.waitForTimeout(300);
const dir=process.argv[2];
await (await p.$('#ban')).screenshot({path:dir+'/banner.png'});
for(let i=1;i<=6;i++) await (await p.$('#c'+i)).screenshot({path:`${dir}/cover-${i}.png`});
await b.close();})();

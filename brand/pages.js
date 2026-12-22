const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const dsf=+(process.argv[2]||1);const dir=process.argv[3];
const p=await b.newPage({viewport:{width:1920,height:1080},deviceScaleFactor:dsf});
await p.goto('file://'+__dirname+'/brand.html');await p.evaluate(()=>document.fonts.ready);
await p.waitForFunction(()=>[...document.images].every(i=>i.complete));await p.waitForTimeout(400);
for(let i=1;i<=5;i++){await (await p.$('#p'+i)).screenshot({path:`${dir}/brand-${i}.png`});}
await b.close();})();

const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080}});
await p.goto('file://'+__dirname+'/tv.html');await p.evaluate(()=>document.fonts.ready);
await p.waitForFunction(()=>[...document.images].every(i=>i.complete));
for(const t of process.argv.slice(2)){await p.evaluate(t=>render(t),+t);await p.screenshot({path:`/tmp/claude-0/s/506738884700/tv_${t}.jpg`,type:'jpeg'});}
await b.close();})();

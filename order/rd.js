const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();
for(const [cls,h,out] of [['',1350,'../discount/out/alhajji-discount-4x5.png'],['tall',1920,'../discount/out/alhajji-discount-story.png']]){
const p=await b.newPage({viewport:{width:1080,height:h},deviceScaleFactor:2});
await p.goto('file://'+__dirname+'/../discount/discount.html');await p.evaluate(c=>document.body.className=c,cls);
await p.evaluate(()=>document.fonts.ready);await p.waitForFunction(()=>[...document.images].every(i=>i.complete));await p.waitForTimeout(200);
await p.screenshot({path:out,clip:{x:0,y:0,width:1080,height:h}});}
await b.close();})();

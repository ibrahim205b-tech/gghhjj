const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const [cls,out,dsf,w,h]=process.argv.slice(2);
const p=await b.newPage({viewport:{width:+(w||1920),height:+(h||1080)},deviceScaleFactor:+(dsf||1)});
await p.goto('file://'+__dirname+'/logo.html');await p.evaluate(c=>document.body.className=c,cls||'');
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);
await p.screenshot({path:out,omitBackground:true});await b.close();})();

const {chromium}=require('playwright');
(async()=>{const [f,out,w,h,dsf,cls]=process.argv.slice(2);const b=await chromium.launch();
const p=await b.newPage({viewport:{width:+w,height:+h},deviceScaleFactor:+(dsf||1)});
await p.goto('file://'+__dirname+'/'+f);if(cls)await p.evaluate(c=>document.body.className=c,cls);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);
await p.screenshot({path:out,omitBackground:true,fullPage:true});await b.close();})();

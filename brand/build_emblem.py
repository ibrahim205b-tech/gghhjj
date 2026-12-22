import base64,math
s=open('emblem.svg.tpl').read()
rays=''.join(f'<path d="M500 500L{500+600*math.cos(math.radians(a-4)):.1f} {500+600*math.sin(math.radians(a-4)):.1f}L{500+600*math.cos(math.radians(a+4)):.1f} {500+600*math.sin(math.radians(a+4)):.1f}Z" fill="#fff"/>' for a in range(0,360,20))
e=s.replace('RAYS',rays).replace('PORTRAIT','data:image/png;base64,'+base64.b64encode(open('portrait.png','rb').read()).decode())
open('emblem.svg','w').write(e)
open('e.html','w').write('<!DOCTYPE html><html dir="rtl"><head><meta charset="utf-8"><link rel="stylesheet" href="fonts.css"><style>html,body{margin:0;width:1000px;height:1000px;background:#F5EFE4}body.t{background:transparent}svg{width:100vw;height:100vh;display:block}</style></head><body>'+e+'</body></html>')

# Cut, reframe and grade every shot into public/seg/<id>.mp4 (1080x1920 or 1080x608 window, 30fps)
import json,subprocess,sys,os
os.makedirs('public/seg',exist_ok=True)
GRADE="eq=contrast=1.07:saturation=1.06:gamma=0.98,colorbalance=rs=0.03:gs=0.0:bs=-0.04:rh=0.03:bh=-0.03"
only=sys.argv[1:]
for s in json.load(open('prep/shots.json')):
    if only and s['id'] not in only: continue
    src=f"public/stock/{s['src']}.mp4"; out=f"public/seg/{s['id']}.mp4"
    if s['mode']=='crop':
        vf=f"crop=ih*9/16:ih:max(0\\,min(iw-ih*9/16\\,{s['cx']}*iw-ih*9/32)):0,scale=1080:1920:flags=lanczos,unsharp=5:5:0.6"
    elif s['mode']=='window':
        vf="scale=1080:608:flags=lanczos,unsharp=5:5:0.4"
    else:
        vf="scale=1080:1920:flags=lanczos,unsharp=5:5:0.5"
    if not s['id'].startswith('fx'): vf+=','+GRADE
    if 'ramp' in s:
        a,f1,f2=s['ramp']; s['speed']=1
        vf+=f",setpts='if(lt(T\\,{a})\\,T/{f1}\\,{a}/{f1}+(T-{a})/{f2})/TB',fps=30"
        s['d']=a+(s['d']-a/f1)*f2
    else:
        vf+=f",setpts=PTS/{s['speed']},fps=30"
    subprocess.run(['ffmpeg','-v','error','-y','-ss',str(s['t']),'-t',str(s['d']*s['speed']+0.2),'-i',src,'-an','-vf',vf,
        '-c:v','libx264','-crf','15','-preset','medium','-g','15','-pix_fmt','yuv420p',out],check=True)
    print(s['id'],end=' ',flush=True)

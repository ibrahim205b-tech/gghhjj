"""Final mix. Places each voiceover phrase at its timeline cue, ducks music under the voice,
normalises to -14 LUFS / -1 dBTP and muxes with the picture.
usage: python3 audio/mix.py <silent_video.mp4> <out.mp4> [voiceover.wav]"""
import json, sys, wave, subprocess, numpy as np
TL = json.load(open('src/timeline.json')); SR = 48000
vid, out = sys.argv[1], sys.argv[2]; CRF = '23' if '4k' in out else '19'; vo_path = sys.argv[3] if len(sys.argv) > 3 else None

def read(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 's16le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, '<i2').reshape(-1, 2).T.astype(np.float64)/32768

music = read('out/music_sfx.wav'); N = music.shape[1]
voice = np.zeros_like(music)
if vo_path:
    v = read(vo_path).mean(0)
    # split the take into phrases on silences >= 0.45 s
    win = int(.02*SR); e = np.sqrt(np.convolve(v**2, np.ones(win)/win, 'same')); on = e > e.max()*0.04
    idx = np.flatnonzero(on); phrases = []; s = idx[0]; last = idx[0]
    for i in idx[1:]:
        if i-last > .45*SR: phrases.append((s, last)); s = i
        last = i
    phrases.append((s, last))
    cues = [c['t'] for c in TL['vo']]
    print('phrases found:', len(phrases), 'cues:', len(cues))
    if len(phrases) != len(cues):  # fall back: keep natural pacing, start at first cue
        phrases = [(phrases[0][0], phrases[-1][1])]; cues = cues[:1]
    for (a, b), t in zip(phrases, cues):
        a = max(0, a-int(.06*SR)); b = min(len(v), b+int(.15*SR)); seg = v[a:b]
        i = int(t*SR); seg = seg[:N-i]
        voice[:, i:i+len(seg)] += seg
        print(f'  phrase at {t:5.2f}s  len {len(seg)/SR:4.2f}s  ends {t+len(seg)/SR:5.2f}s')
    voice *= 0.5/np.abs(voice).max()
    # sidechain duck: -9 dB on music while the voice speaks (40 ms attack, 350 ms release)
    env = np.abs(voice).mean(0); k = int(.05*SR); env = np.convolve(env, np.ones(k)/k, 'same')
    act = (env > env.max()*.03).astype(float)
    sm = np.zeros_like(act); g = 0
    a_c, r_c = 1-np.exp(-1/(.04*SR)), 1-np.exp(-1/(.35*SR))
    for i in range(len(act)):
        g += (act[i]-g)*(a_c if act[i] > g else r_c); sm[i] = g
    music *= 1 - sm*(1-10**(-9/20))
mix = music*.8 + voice*1.15
tmp = 'out/_premix.wav'
with wave.open(tmp, 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(mix, -1, 1).T*32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-af', 'loudnorm=I=-14:TP=-1.0:LRA=11', '-ar', str(SR), 'out/final_mix.wav'], check=True)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', vid, '-i', 'out/final_mix.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'libx264', '-crf', CRF, '-preset', 'medium' if '4k' in out else 'slow', '-pix_fmt', 'yuv420p', '-profile:v', 'high',
                '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', '-shortest', out], check=True)
print('wrote', out)

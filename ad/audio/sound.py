"""Original score + sound design for the Al-Hajji commercial (fully synthesized, no third-party audio).
Reads src/timeline.json so every hit lands on the picture cuts. Writes out/music_sfx.wav (48 kHz stereo)."""
import json, wave, numpy as np
TL = json.load(open('src/timeline.json'))
SR = 48000; DUR = TL['duration']; N = int(SR * DUR)
rng = np.random.default_rng(11)
L = np.zeros(N); R = np.zeros(N)

def add(sig, t, g=1.0, pan=0.0):
    i = int(t * SR)
    if i >= N: return
    sig = sig[:N - i]
    L[i:i+len(sig)] += sig * g * (1 - max(0, pan)); R[i:i+len(sig)] += sig * g * (1 + min(0, pan))

def filt(x, lo=None, hi=None):
    X = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1/SR); m = np.ones_like(fr)
    if lo: m *= 1/(1+(lo/np.maximum(fr, 1))**4)
    if hi: m *= 1/(1+(fr/hi)**4)
    return np.fft.irfft(X*m, len(x))

def T(d): return np.arange(int(d*SR))/SR

def fade(x, a=.01, r=.05):
    n = len(x); e = np.ones(n); na, nr = int(a*SR), int(r*SR)
    if na: e[:na] = np.linspace(0, 1, na)
    if nr: e[-nr:] *= np.linspace(1, 0, nr)
    return x*e

# ---------- instruments ----------
def kick():
    t = T(.5); f = 42+120*np.exp(-t*30)
    return np.tanh(2.4*np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*7)) + rng.standard_normal(len(t))*np.exp(-t*500)*.25

def hat(o=False):
    t = T(.2 if o else .05); return filt(rng.standard_normal(len(t)), 7500)*np.exp(-t*(16 if o else 95))*.5

def clap():
    t = T(.35); x = filt(rng.standard_normal(len(t)), 900, 7000)
    e = sum((t >= k*.012)*np.exp(-np.maximum(t-k*.012, 0)*70) for k in range(3)) + .5*np.exp(-t*12)
    return x*e*.35

def boom(d=3.0):
    t = T(d); f = 28+80*np.exp(-t*7)
    s = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*1.6)
    nz = filt(rng.standard_normal(len(t)), None, 1800)*np.exp(-t*5)*.6
    tail = filt(rng.standard_normal(len(t)), 150, 3500)*np.exp(-t*1.8)*.15
    return np.tanh(1.5*(s+nz)) + tail

def whoosh(d=.5, up=True):
    t = T(d); x = rng.standard_normal(len(t)); n = len(t)
    # moving band: crossfade a few band-passed versions
    bands = [filt(x, lo, lo*2.2) for lo in (250, 600, 1400, 3200)]
    w = np.linspace(0, 3, n) if up else np.linspace(3, 0, n); y = np.zeros(n)
    for k, b in enumerate(bands): y += b*np.clip(1-abs(w-k), 0, 1)
    e = np.sin(np.pi*np.linspace(0, 1, n))**1.5
    return y/np.abs(y).max()*e

def riser(d=2.0):
    t = T(d); y = whoosh(d, True)*(t/d)**2.5
    tone = sum(np.sin(2*np.pi*np.cumsum(np.geomspace(f0, f0*4, len(t)))/SR) for f0 in (110, 165))*.15*(t/d)**3
    return y + tone

def sizzle(d, dens=900, bright=3500):
    """frying / grill sizzle: hissy band noise + random fat crackles"""
    n = int(d*SR); base = filt(rng.standard_normal(n), bright, 12000)*.25
    base *= 1 + .5*filt(rng.standard_normal(n), None, 6)/ .05  # slow flutter
    cr = np.zeros(n); k = rng.integers(0, n, int(d*dens))
    cr[k] = rng.standard_normal(len(k))*rng.uniform(.3, 1.5, len(k))
    cr = filt(cr, 1500, 9000)
    return fade(np.tanh(base*1.4)+cr*.9, .08, .15)

def fire(d):
    n = int(d*SR); rumble = filt(rng.standard_normal(n), 40, 400)*.6
    cr = np.zeros(n); k = rng.integers(0, n, int(d*60)); cr[k] = rng.uniform(.5, 2, len(k))
    cr = filt(cr, 800, 6000)
    return fade(rumble+cr, .1, .2)

def bubbling(d):
    n = int(d*SR); y = np.zeros(n)
    for _ in range(int(d*140)):
        i = rng.integers(0, n-3000); f0 = rng.uniform(600, 1800); t = T(.03)
        y[i:i+len(t)] += np.sin(2*np.pi*f0*(1+t*20)*t)*np.exp(-t*160)*rng.uniform(.2, .7)
    return fade(y + sizzle(d, 1500, 2500)*.6, .05, .1)

def pluck(f0, d=1.6, bright=.5):
    """Karplus-Strong plucked string (oud-like colour)"""
    n = int(d*SR); p = int(SR/f0); buf = rng.uniform(-1, 1, p); out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]; buf[i % p] = .996*(bright*buf[i % p]+(1-bright)*buf[(i+1) % p])
    return filt(out, 80, 5000)*np.exp(-T(d)*1.2)

def pad(freqs, d):
    t = T(d); y = sum(sum(np.sin(2*np.pi*f*dt*t + rng.uniform(0, 6)) for dt in (1, 1.004, .996)) for f in freqs)
    y = filt(y + .3*sum(np.sign(np.sin(2*np.pi*f*t)) for f in freqs), 90, 1400)
    return fade(y/len(freqs)/3, .8, 1.0)

def shimmer(d=2.5):
    t = T(d); return sum(np.sin(2*np.pi*f*t)*a for f, a in [(1174.7, .5), (1760, .35), (2349, .2), (2960, .12)])*np.exp(-t*1.6)

# ---------- score (D Hijaz: D Eb F# G A Bb C) ----------
D2, G2, C3, Eb3 = 73.4, 98.0, 130.8, 155.6
H = {'D3': 146.8, 'Eb3': 155.6, 'F#3': 185.0, 'G3': 196.0, 'A3': 220.0, 'Bb3': 233.1, 'C4': 261.6, 'D4': 293.7}
chords = [(D2, 146.8, 185.0, 220.0), (G2, 196.0, 233.1, 293.7), (C3, 130.8*2, 155.6*2, 196*2), (D2, 146.8, 185.0, 220.0)]
BPM = 100; B = 60/BPM
# drone + pads for the whole spot (dips at 40s hero drop)
add(pad((36.7, 73.4, 110.0), DUR), 0, .16)
for k in range(int(DUR/(8*B))+1):
    add(pad(chords[k % 4][1:], 8*B+.8), k*8*B, .07, .25 if k % 2 else -.25)
# oud motif: hook + brand
motif = [('D4', 0), ('Eb3', .45), ('F#3', .9), ('G3', 1.35), ('A3', 2.1), ('G3', 2.55), ('F#3', 3.0), ('Eb3', 3.45), ('D3', 4.0)]
for start in (0.15, 44.2):
    for n_, dt in motif: add(pluck(H[n_]*2 if start > 40 else H[n_]), start+dt, .32, .15)

# rhythm: 5s -> 40s
t = 5.0; beat = 0
while t < 39.9:
    sec = t
    add(kick(), t, .55 if sec < 27 else .7)
    if sec >= 14: add(hat(), t+B/2, .22, .3)
    if sec >= 27:
        if beat % 2: add(clap(), t, .5, -.1)
        add(hat(True), t+B*.75, .12, -.3)
    add(filt(np.sin(2*np.pi*chords[(beat//8) % 4][0]/2*T(B*.9))*np.exp(-T(B*.9)*3), None, 300), t, .5)  # sub bass
    t += B; beat += 1

# ---------- sound design locked to the cut list ----------
for s in TL['shots']:
    st = s['start']
    if s['in'] == 'whip': add(whoosh(.42, True), st-.32, .30, rng.uniform(-.4, .4))
    if s['in'] == 'flash' and st > 0: add(boom(), st, .9)
for st in (27.0, 40.0): add(riser(1.8), st-1.8, .45)
# hook: steam whisper + low hit on frame 0 so the first frame is not silent
add(boom(2.5), 0.0, .35); add(sizzle(5.0, 300, 5000), 0, .10)
add(sizzle(1.3), 6.6, .30)          # patty on the plancha
add(sizzle(1.4), 9.5, .30)          # burger flip
add(fire(1.5), 10.8, .5)            # flames under skewers
add(bubbling(1.9), 14.0, .45)       # fries in hot oil
add(whoosh(.9, False), 15.8, .25)   # oven door air
add(fire(2.6), 19.1, .45); add(sizzle(2.6, 700), 19.1, .25)  # charcoal + skewers
add(sizzle(2.2, 500), 24.8, .18)    # sizzling platter
add(sizzle(2.6, 600), 34.8, .22)    # grill category
add(fire(8.0), 43.6, .35)           # brand flames
add(shimmer(3.0), 43.9, .35, .2); add(shimmer(2.0), 48.0, .22, -.2)
add(boom(3.5), 43.6, .55)

# ---------- master ----------
end_fade = np.ones(N); nf = int(1.8*SR); end_fade[-nf:] = np.linspace(1, 0, nf)**1.5
mix = np.stack([L, R])*end_fade
mix = np.tanh(mix/np.abs(mix).max()*1.6)/np.tanh(1.6)*.89
with wave.open('out/music_sfx.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix.T*32767).astype('<i2').tobytes())
print('wrote out/music_sfx.wav', DUR, 's')

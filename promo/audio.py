# Synthesizes the promo soundtrack (beat, impacts, whooshes, riser) and mixes in the clip's own audio.
import numpy as np, wave, sys
SR = 44100; DUR = 14.0; N = int(SR * DUR)
rng = np.random.default_rng(7)
L = np.zeros(N); R = np.zeros(N)

def add(sig, t, gain=1.0, pan=0.0):
    i = int(t * SR); sig = sig[: max(0, N - i)]
    L[i:i + len(sig)] += sig * gain * (1 - max(0, pan))
    R[i:i + len(sig)] += sig * gain * (1 + min(0, pan))

def fft_filter(x, lo=None, hi=None):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); m = np.ones_like(f)
    if lo: m *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4)
    if hi: m *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * m, len(x))

def sweep_noise(dur, f0, f1, q=0.6):
    n = int(dur * SR); x = rng.standard_normal(n); y = np.zeros(n)
    fc = np.geomspace(f0, f1, n); low = band = 0.0
    for i in range(n):  # state-variable bandpass
        f = 2 * np.sin(np.pi * min(fc[i], SR / 6) / SR)
        low += f * band; high = x[i] - low - q * band; band += f * high; y[i] = band
    return y / (np.abs(y).max() + 1e-9)

def env(n, a, d):
    t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)

def kick():
    n = int(.45 * SR); t = np.arange(n) / SR
    f = 45 + 110 * np.exp(-t * 28); ph = 2 * np.pi * np.cumsum(f) / SR
    click = rng.standard_normal(n) * np.exp(-t * 400) * .3
    return np.tanh(2.2 * np.sin(ph) * np.exp(-t * 7)) + click

def clap():
    n = int(.3 * SR); t = np.arange(n) / SR
    x = fft_filter(rng.standard_normal(n), 900, 6000)
    e = sum(np.exp(-np.maximum(t - k * .011, 0) * 60) * (t >= k * .011) for k in range(3)) + np.exp(-t * 14) * .5
    return x * e / 2.5

def hat(open_=False):
    n = int((.18 if open_ else .05) * SR); t = np.arange(n) / SR
    return fft_filter(rng.standard_normal(n), 7000) * np.exp(-t * (18 if open_ else 90)) * .6

def boom():
    n = int(2.2 * SR); t = np.arange(n) / SR
    f = 32 + 90 * np.exp(-t * 9); s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.2)
    nz = fft_filter(rng.standard_normal(n), None, 2500) * np.exp(-t * 6) * .5
    tail = fft_filter(rng.standard_normal(n), 200, 4000) * np.exp(-t * 2.5) * .12
    return np.tanh(1.6 * (s + nz)) + tail

def whoosh(dur=.45, up=True):
    y = sweep_noise(dur, 300 if up else 6000, 6000 if up else 300)
    t = np.arange(len(y)) / SR; e = (t / dur) ** 2.2 if up else (1 - t / dur) ** 2
    return y * e

def ding():
    n = int(1.2 * SR); t = np.arange(n) / SR
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in [(1760, .5), (2640, .3), (3520, .15)]) * np.exp(-t * 4)

def blip(f):
    n = int(.06 * SR); t = np.arange(n) / SR
    return np.sign(np.sin(2 * np.pi * f * t)) * np.exp(-t * 50) * .25

def saw(f, dur):
    t = np.arange(int(dur * SR)) / SR
    return sum(2 * ((t * f * d) % 1) - 1 for d in (1, 1.006, .994)) / 3

# --- music: 120 bpm, A minor ---
BEAT = .5
chords = [(220, 261.6, 329.6), (174.6, 220, 261.6), (261.6, 329.6, 392), (196, 246.9, 293.7)]
roots = [55, 43.65, 65.4, 49]
for bar in range(7):  # 2 s per chord, through the end card
    t0 = bar * 2.0; ch = chords[bar % 4]
    pad = sum(saw(f, 2.0) for f in ch); pad = fft_filter(pad, 120, 1800)
    e = np.minimum(1, np.arange(len(pad)) / (.08 * SR)) * np.minimum(1, (len(pad) - np.arange(len(pad))) / (.1 * SR))
    add(pad * e, t0, .055, -.2 if bar % 2 else .2)
    bass_on = not (9.0 <= t0 < 10)
    for k in range(4):  # rolling sub bass on beats
        tb = t0 + k * BEAT
        if 9.0 <= tb < 10.0 or tb < .5 or tb >= 13.5: continue
        n = int(.45 * SR); tt = np.arange(n) / SR
        add(np.tanh(1.8 * np.sin(2 * np.pi * roots[bar % 4] * 2 * tt)) * env(n, .005, .25), tb, .28)

t = .5
while t < 13.5:
    if not (9.0 <= t < 10.0):
        half = t >= 10
        if not half or abs((t - 10) % 1.0) < 1e-6: add(kick(), t, .95)
        if (round(t / BEAT) % 2 == 1) and not half: add(clap(), t, .55)
        add(hat(), t + BEAT / 2, .35, .3)
        if not half: add(hat(), t + BEAT / 4, .18, -.3); add(hat(), t + 3 * BEAT / 4, .18, -.3)
    t += BEAT

# --- sound design ---
add(boom(), .35, .9)                                 # title slam
for c in [2.5, 4.5, 6.5]:
    add(whoosh(.45), c - .45, .55, .4); add(boom(), c, .75); add(whoosh(.5, False), c, .25, -.4)
for w in [4.6, 5.05, 5.5, 5.95]: add(kick(), w, .6); add(clap(), w, .4)   # word slams
add(whoosh(.35), 6.4, .3)
for k in range(10): add(blip(900 + k * 120), 7.0 + k * .1, .5)            # price counter
add(ding(), 8.0, .45); add(boom(), 7.0, .55)
r = sweep_noise(1.0, 400, 9000) * np.linspace(0, 1, SR) ** 2                 # riser into end card
add(r, 9.0, .5)
tr = np.arange(SR) / SR; add(np.sin(2 * np.pi * np.cumsum(110 * 2 ** (tr * 2)) / SR) * tr ** 2 * .3, 9.0, .6)
add(boom(), 10.0, 1.0); add(whoosh(.5, False), 10.0, .35)
add(boom(), 11.2, .5); add(ding(), 11.2, .25)                               # phone reveal

# --- original clip audio (sizzle/ambience) under the first 10 s ---
w = wave.open(sys.argv[1]); raw = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
o = raw.reshape(-1, 2)[: int(10 * SR)]
add(o[:, 0], 0, .35, 1); add(o[:, 1], 0, .35, -1)

# master: fades, soft clip, normalize
mix = np.stack([L, R], 1)
fade = np.ones(N); fi = int(.1 * SR); fo = int(.6 * SR); fade[:fi] = np.linspace(0, 1, fi); fade[-fo:] = np.linspace(1, 0, fo)
mix *= fade[:, None]; mix = np.tanh(mix * 0.8); mix /= np.abs(mix).max() / .9
out = wave.open(sys.argv[2], 'wb'); out.setnchannels(2); out.setsampwidth(2); out.setframerate(SR)
out.writeframes((mix * 32767).astype(np.int16).tobytes()); out.close()
print('ok')

"""The film's music and sounds, made from scratch: python3 score.py events.json out.wav

120 BPM in C major. Marimba chords, a glockenspiel tune, round bass, soft kick
and shaker, with every tick, pop and slide placed where the picture has it."""
import json, sys, wave
import numpy as np

SR, BEAT = 48000, 0.5
data = json.load(open(sys.argv[1]))
length, events = data["length"], data["events"]
N = int((length + 1) * SR)
music, fx = np.zeros((N, 2)), np.zeros((N, 2))
rng = np.random.default_rng(7)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)

def put(bus, t, sound, gain=1.0, pan=0.0):
    i = int(round(max(0, t) * SR)); n = min(len(sound), N - i)
    if n > 0:
        bus[i:i + n, 0] += sound[:n] * gain * np.cos((pan + 1) * np.pi / 4)
        bus[i:i + n, 1] += sound[:n] * gain * np.sin((pan + 1) * np.pi / 4)

def tone(m, dur, parts, decay, attack=0.003):
    t = np.arange(int(dur * SR)) / SR; f = hz(m)
    y = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * decay * d) for k, a, d in parts if f * k < 18000)
    return y * np.minimum(1, t / attack) * np.minimum(1, (dur - t) / 0.03)

marimba = lambda m, d=0.9: tone(m, d, [(1, 1, 1), (3.93, .28, 3.2), (9.2, .07, 7)], 6)
glock = lambda m, d=1.6: tone(m, d, [(1, 1, 1), (2.76, .35, 1.8), (5.4, .14, 3)], 3.4, .001)
bass = lambda m, d=0.42: tone(m, d, [(1, 1, 1), (2, .32, 1.4), (3, .1, 2)], 3.2, .008)
pad = lambda m, d: tone(m, d, [(1, 1, 0), (2, .22, 0), (1.004, .8, 0)], 0, .5) * np.minimum(1, np.linspace(d, 0, int(d * SR)) / .6)

def noise(dur, low, high):
    n = int(dur * SR); spec = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR)
    y = np.fft.irfft(spec * np.exp(-(low / np.maximum(f, 1)) ** 4) * np.exp(-(f / high) ** 4), n)
    return y / np.abs(y).max()

def sweep(f0, f1, dur, decay):
    t = np.arange(int(dur * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay) * np.minimum(1, t / .002) * np.minimum(1, (dur - t) / .02)

kick, clap = sweep(150, 48, .35, 11), noise(.16, 900, 5200) * np.exp(-np.arange(int(.16 * SR)) / SR * 30)
shake = noise(.06, 5500, 14000) * np.exp(-np.arange(int(.06 * SR)) / SR * 60)

# Music: C, A minor, F, G, one chord a bar. Quiet under the first poster, full from "Meet Sova."
CHORDS = [([60, 64, 67], 36), ([57, 60, 64], 33), ([57, 60, 65], 29), ([59, 62, 67], 31)]
TUNE = [[79, None, 76, None, 79, 84, None, 83], [81, None, 79, None, 76, None, 72, None], [77, None, 81, None, 84, None, 81, 79], [79, None, 83, None, 86, None, 83, None]]
drop = next((t for t, k, *_ in events if k == "hoot"), 0)
drop = round(drop / BEAT) * BEAT
finish = next((t for t, k, *_ in events if k == "final"), length)
beats = int(round(length / BEAT))
for b in range(beats):
    t = b * BEAT; bar = (b // 4) % 4; notes, root = CHORDS[bar]
    if t >= finish: break
    full = t >= drop
    if b % 4 == 0: [put(music, t, pad(n, 2.3), .035 if full else .06, p) for n, p in zip(notes, (-.5, 0, .5))]
    if not full:
        put(music, t, marimba(notes[b % 3] + 12), .16); continue
    put(music, t, kick, .5 if b % 2 == 0 else .3)
    if b % 2: put(music, t, clap, .1)
    for h in range(2): put(music, t + h * BEAT / 2, shake, .05 if h else .025, .35)
    put(music, t, bass(root), .34); put(music, t + BEAT * .75, bass(root + (12 if b % 2 else 0), .2), .2)
    for n, p in zip(notes, (-.35, 0, .35)): put(music, t + BEAT / 2, marimba(n), .13, p)
    for h in range(2):
        n = TUNE[bar][(b % 4) * 2 + h]
        if n: put(music, t + h * BEAT / 2, glock(n), .075, .15)
for i, n in enumerate([48, 60, 64, 67, 72, 76, 84]):
    put(music, finish + i * .035, marimba(n, 2.5), .22, (i - 3) / 6); put(music, finish + i * .035, glock(n + 12, 3), .07, (3 - i) / 6)
put(music, finish, bass(36, 2.4), .4); put(music, finish, kick, .5)

# Sounds that belong to the picture.
SCALE = [72, 74, 76, 79, 81, 84, 86, 88, 91]
def slide():
    y = noise(.42, 300, 3200); return y * np.sin(np.linspace(0, np.pi, len(y))) ** 2
def hoot(t0):
    for d, f, l in ((0, 520, .2), (.26, 470, .42)):
        t = np.arange(int(l * SR)) / SR
        y = np.sin(2 * np.pi * np.cumsum(f * (1 + .06 * np.exp(-t * 18) + .012 * np.sin(2 * np.pi * 6 * t))) / SR) * np.sin(np.pi * np.minimum(1, t / l)) ** .7
        put(fx, t0 + d, y, .2)
for t, kind, *arg in events:
    i = arg[0] if arg else 0
    if kind == "slide": put(fx, t - .06, slide(), .16)
    elif kind == "paper": put(fx, t, noise(.12, 1500, 7000) * np.linspace(1, 0, int(.12 * SR)) ** 2, .13, (i % 3 - 1) * .5); put(fx, t, sweep(300 + 40 * i, 220 + 30 * i, .12, 26), .2, (i % 3 - 1) * .5)
    elif kind == "key": put(fx, t, noise(.03, 1800, 6500) * np.linspace(1, 0, int(.03 * SR)) ** 2, .1 + .03 * (i % 3), -.1 + .02 * i)
    elif kind == "pop": put(fx, t, sweep(500 + i * 90, 900 + i * 90, .1, 30), .28)
    elif kind == "send": put(fx, t, marimba(84, .5), .2); put(fx, t + .08, glock(91), .16)
    elif kind == "tick": put(fx, t, sweep(700, 1100, .06, 45), .2); put(fx, t, glock(SCALE[i]), .2)
    elif kind == "chime": [put(fx, t + k * .05, glock(SCALE[i] + d), .11, k * .3 - .3) for k, d in enumerate((0, 4 if i % 2 == 0 else 3, 7))]
    elif kind in ("bloom", "finish"):
        run = [72, 76, 79, 84, 88] if kind == "bloom" else [72, 76, 79, 84, 88, 91, 96]
        for k, n in enumerate(run): put(fx, t + k * .06, glock(n), .15, k / len(run) - .4)
    elif kind == "hoot": hoot(t)

def room(x):  # a small, soft echo
    y = x.copy()
    for d, g in ((.031, .16), (.047, .13), (.083, .09), (.127, .06), (.191, .035)):
        k = int(d * SR); y[k:] += x[:-k][:, ::-1] * g
    return y
mix = np.tanh(room(music) * .95 + room(fx) * 1.05)[: int(length * SR)]
fade = int(.5 * SR); mix[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 1.5
mix *= .85 / np.abs(mix).max()
with wave.open(sys.argv[2], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix * 32767).astype("<i2").tobytes())

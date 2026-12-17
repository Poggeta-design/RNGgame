"""Generates the game's synth sound effects into assets/sfx/. Run: python3 tools/gen_sfx.py"""
import numpy as np, wave, os, sys

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")


def env(n, a=0.005, r=0.2):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(a, 1e-4)) * np.exp(-t / max(r, 1e-4))
    return e


def tone(freq, dur, wave_="sine", a=0.005, r=0.2, vib=0.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = freq * (1 + vib * np.sin(2 * np.pi * 6 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if wave_ == "sine":
        s = np.sin(ph)
    elif wave_ == "tri":
        s = 2 / np.pi * np.arcsin(np.sin(ph))
    elif wave_ == "sq":
        s = np.tanh(4 * np.sin(ph)) * 0.6
    elif wave_ == "saw":
        s = 2 * ((ph / (2 * np.pi)) % 1) - 1
    return s * env(n, a, r)


def sweep(f0, f1, dur, wave_="sine", a=0.01, r=0.3):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) if wave_ == "sine" else 2 / np.pi * np.arcsin(np.sin(ph))
    return s * env(n, a, r)


def noise(dur, a=0.001, r=0.05, lp=0.5):
    n = int(SR * dur)
    x = np.random.uniform(-1, 1, n)
    y = np.zeros(n)
    for i in range(1, n):
        y[i] = y[i - 1] + lp * (x[i] - y[i - 1])
    return y * env(n, a, r)


def mix(parts, total):
    out = np.zeros(int(SR * total))
    for start, sig in parts:
        i = int(start * SR)
        j = min(len(out), i + len(sig))
        out[i:j] += sig[: j - i]
    return out


def echo(x, delay=0.12, fb=0.35, n=4):
    out = np.copy(x)
    d = int(delay * SR)
    out = np.concatenate([out, np.zeros(d * n)])
    for k in range(1, n + 1):
        out[d * k : d * k + len(x)] += x * (fb ** k)
    return out


def save(name, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def note(n):  # midi -> hz
    return 440.0 * 2 ** ((n - 69) / 12)


np.random.seed(7)
os.makedirs(OUT, exist_ok=True)
save("roll", tone(880, 0.07, "tri", 0.001, 0.025) + 0.3 * noise(0.07, 0.001, 0.01, 0.3), 0.45)
save("coin", mix([(0, tone(note(88), 0.25, "sine", 0.001, 0.08)), (0.05, tone(note(93), 0.35, "sine", 0.001, 0.12))], 0.45), 0.5)
save("rare", echo(mix([(i * 0.05, tone(note(n), 0.4, "tri", 0.002, 0.15)) for i, n in enumerate([76, 79, 83, 88])], 0.7)), 0.6)
save("epic", echo(mix([(i * 0.06, tone(note(n), 0.6, "tri", 0.002, 0.25, 0.004)) for i, n in enumerate([72, 76, 79, 84, 88, 91])] +
                      [(0, sweep(200, 1600, 0.5, "sine", 0.05, 0.3) * 0.3)], 1.1), 0.15, 0.4), 0.7)
save("legend", echo(mix([(i * 0.07, tone(note(n), 0.9, "saw", 0.003, 0.35, 0.006) * 0.5 + tone(note(n), 0.9, "sine", 0.003, 0.4)) for i, n in enumerate([60, 67, 72, 76, 79, 84, 88])] +
                        [(0, noise(1.2, 0.3, 0.4, 0.05) * 0.4)], 1.6), 0.18, 0.45, 5), 0.75)
save("combo", mix([(0, sweep(300, 2400, 0.35, "tri", 0.01, 0.4)), (0.25, tone(note(84), 0.4, "sq", 0.002, 0.15) * 0.5), (0.25, tone(note(91), 0.4, "tri", 0.002, 0.2))], 0.8), 0.6)
save("buy", mix([(0, tone(note(72), 0.12, "sq", 0.001, 0.04) * 0.6), (0.04, tone(note(79), 0.16, "tri", 0.001, 0.06))], 0.25), 0.5)
save("deny", tone(110, 0.18, "sq", 0.002, 0.08) * 0.5, 0.4)
save("prestige", echo(mix([(0, sweep(80, 1200, 1.6, "tri", 0.4, 0.8)), (0, noise(1.8, 0.8, 0.6, 0.08) * 0.6)] +
                          [(1.2 + i * 0.08, tone(note(n), 1.0, "tri", 0.002, 0.5, 0.004)) for i, n in enumerate([72, 76, 79, 84, 88, 91, 96])], 2.8), 0.2, 0.4), 0.8)
save("card", mix([(0, noise(0.09, 0.001, 0.03, 0.7)), (0, tone(1800, 0.05, "sine", 0.001, 0.01) * 0.2)], 0.09), 0.45)
save("hand", echo(mix([(i * 0.08, tone(note(n), 0.5, "tri", 0.002, 0.2)) for i, n in enumerate([67, 71, 74, 79])], 0.9)), 0.6)
save("reel", tone(520, 0.04, "sq", 0.001, 0.012) * 0.5 + noise(0.04, 0.001, 0.008, 0.5) * 0.3, 0.35)
save("jackpot", echo(mix([(i * 0.09, tone(note(n), 0.5, "sq", 0.002, 0.25) * 0.5 + tone(note(n + 12), 0.5, "sine", 0.002, 0.25)) for i, n in enumerate([72, 76, 79, 84, 79, 84, 88, 91, 96])], 1.6), 0.15, 0.4), 0.8)
save("tick", tone(1400, 0.03, "tri", 0.001, 0.008), 0.35)
save("unlock", echo(mix([(0, sweep(400, 1600, 0.25, "sine", 0.01, 0.2)), (0.15, tone(note(91), 0.5, "tri", 0.002, 0.25))], 0.8)), 0.6)
print("ok")
# --- space update: anticipation, supernova, constellations, events, system jump
save("charge", mix([(0, sweep(90, 900, 0.9, "tri", 0.6, 2.0) * 0.7), (0, noise(0.9, 0.7, 1.5, 0.05) * 0.5),
                    (0, sweep(180, 1800, 0.9, "sine", 0.7, 2.0) * 0.3)], 0.95), 0.55)
save("nova", echo(mix([(0, noise(1.6, 0.002, 0.5, 0.06) * 1.2), (0, sweep(60, 30, 1.2, "sine", 0.002, 0.6) * 1.0)] +
                      [(0.05 + i * 0.05, tone(note(n), 1.2, "sine", 0.002, 0.5) * 0.35) for i, n in enumerate([84, 88, 91, 96, 100])], 1.9), 0.18, 0.3), 0.85)
save("constellation", echo(mix([(i * 0.07, tone(note(n), 0.8, "sine", 0.004, 0.35, 0.003)) for i, n in enumerate([79, 86, 91, 95, 98])], 1.3), 0.14, 0.4), 0.6)
save("event", mix([(0, tone(note(81), 0.3, "sine", 0.002, 0.12)), (0.12, tone(note(88), 0.45, "sine", 0.002, 0.2)), (0, noise(0.3, 0.05, 0.1, 0.1) * 0.15)], 0.7), 0.5)
save("warp", echo(mix([(0, sweep(1500, 60, 1.4, "tri", 0.05, 0.9) * 0.6), (0, noise(1.5, 0.3, 0.7, 0.04) * 0.7)], 1.6), 0.2, 0.3), 0.7)
save("bad", mix([(0, tone(note(52), 0.35, "sq", 0.002, 0.15) * 0.4), (0.1, tone(note(47), 0.45, "sq", 0.002, 0.2) * 0.4)], 0.6), 0.5)

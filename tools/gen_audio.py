#!/usr/bin/env python3
"""Synthesises every Luckforge sound effect and the two music tracks.

Run from the repo root:  python3 tools/gen_audio.py
Needs numpy and ffmpeg (with libvorbis) for the music.
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import lfilter

SR = 44100
OUT_SFX = "assets/sfx"
OUT_MUS = "assets/music"
rng = np.random.default_rng(7)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.1, sus_t=0.0):
    """ADSR envelope with exponential decay, length n samples."""
    out = np.zeros(n)
    ia = max(1, int(a * SR))
    out[:ia] = np.linspace(0, 1, ia)[: min(ia, n)] if ia <= n else np.linspace(0, 1, n)
    if ia >= n:
        return out
    rest = np.arange(n - ia) / SR
    out[ia:] = s + (1 - s) * np.exp(-rest / max(d, 1e-4))
    if r > 0:
        ir = min(n, int(r * SR))
        out[-ir:] *= np.linspace(1, 0, ir)
    return out


def sine(f, t, ph=0.0):
    return np.sin(2 * np.pi * f * t + ph)


def fm_bell(f, dur, ratio=3.5, index=2.0, decay=0.6, bright=1.0):
    t = t_axis(dur)
    ienv = np.exp(-t / (decay * 0.4)) * index * bright
    mod = np.sin(2 * np.pi * f * ratio * t) * ienv
    y = np.sin(2 * np.pi * f * t + mod)
    y += 0.3 * np.sin(2 * np.pi * f * 2.01 * t + mod * 0.5) * np.exp(-t / (decay * 0.5))
    return y * env(len(t), 0.002, decay, 0, 0.05)


def noise(n):
    return rng.standard_normal(n)


def lowpass(x, cutoff):
    """One-pole lowpass; cutoff can be scalar or an array (applied in 256-sample blocks)."""
    x = np.asarray(x, dtype=float)
    if np.ndim(cutoff) == 0:
        a = 1 - np.exp(-2 * np.pi * float(cutoff) / SR)
        return lfilter([a], [1, a - 1], x)
    c = np.asarray(cutoff, dtype=float)
    y = np.zeros_like(x)
    zi = np.zeros(1)
    for s in range(0, len(x), 256):
        a = 1 - np.exp(-2 * np.pi * c[s] / SR)
        y[s:s + 256], zi = lfilter([a], [1, a - 1], x[s:s + 256], zi=zi)
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandnoise(n, lo, hi):
    return highpass(lowpass(noise(n), hi), lo)


def pluck(f, dur, bright=0.5):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for k in range(1, 8):
        y += (bright ** (k - 1)) * np.sin(2 * np.pi * f * k * t) * np.exp(-t * (4 + k * 3))
    return y


def reverb(x, wet=0.3, size=1.0, sr=SR):
    """Cheap Schroeder-ish reverb with comb + allpass filters (vectorised combs via fft conv)."""
    n = len(x)
    tail = int(sr * 1.6 * size)
    ir = np.zeros(tail)
    tt = np.arange(tail) / sr
    dens = noise(tail) * np.exp(-tt / (0.45 * size))
    dens = lowpass(dens, 5000)
    ir += dens * 0.6
    ir[0] = 0
    L = n + tail
    nfft = 1 << (L - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:L]
    y /= max(1e-9, np.max(np.abs(ir)) * 25)
    out = np.zeros(L)
    out[:n] = x
    return out * (1 - wet * 0.5) + y * wet


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x if m < 1e-9 else x / m * peak


def fade(x, ms=8):
    k = min(len(x), int(SR * ms / 1000))
    x[-k:] *= np.linspace(1, 0, k)
    k2 = min(len(x), 32)
    x[:k2] *= np.linspace(0, 1, k2)
    return x


def write_wav(path, x, stereo=False):
    x = np.clip(x, -1, 1)
    if stereo:
        data = (x.T * 32767).astype(np.int16).tobytes()
        ch = 2
    else:
        data = (x * 32767).astype(np.int16).tobytes()
        ch = 1
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, sec, total=None):
    pad = np.zeros(int(sec * SR))
    y = np.concatenate([pad, x])
    if total:
        y = np.pad(y, (0, max(0, int(total * SR) - len(y))))
    return y


def note(n):
    """MIDI note to Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


# ------------------------------------------------------------------ effects
def sfx():
    S = {}
    # UI
    t = t_axis(0.05)
    S["hover"] = sine(2400, t) * env(len(t), 0.001, 0.012) * 0.4
    t = t_axis(0.08)
    S["click"] = (sine(1500, t) * env(len(t), 0.001, 0.02) + bandnoise(len(t), 2000, 8000) * env(len(t), 0.0005, 0.006) * 0.4)
    # roll: dice tumble + soft tick
    n = int(0.16 * SR)
    clicks = np.zeros(n)
    for i, tm in enumerate([0.0, 0.035, 0.065, 0.09]):
        k = int(tm * SR)
        c = bandnoise(int(0.02 * SR), 1500, 6000) * env(int(0.02 * SR), 0.0005, 0.005)
        clicks[k:k + len(c)] += c * (1 - i * 0.18)
    S["roll"] = clicks + pluck(880, 0.16, 0.3) * 0.25
    S["ping"] = fm_bell(1320, 0.4, ratio=2.0, index=1.2, decay=0.18) * 0.7
    # landings by importance
    S["land1"] = reverb(fm_bell(note(76), 0.6, 3.0, 1.5, 0.3) + fm_bell(note(83), 0.6, 3.0, 1.0, 0.3) * 0.5, 0.25, 0.6)
    S["land2"] = reverb(mix(fm_bell(note(72), 0.9, 2.0, 2.0, 0.45), at(fm_bell(note(79), 0.9, 2.0, 2.0, 0.45), 0.06), at(fm_bell(note(84), 0.9, 2.0, 2.0, 0.5), 0.12)), 0.3, 0.8)
    chord = [60, 64, 67, 72, 76]
    S["land3"] = reverb(mix(*[at(fm_bell(note(m), 1.4, 1.0 + i * 0.5, 2.5, 0.7), i * 0.045) for i, m in enumerate(chord)]), 0.4, 1.0)
    big = [48, 55, 60, 64, 67, 71, 74, 79]
    tt = t_axis(2.2)
    sub = sine(note(36), tt) * env(len(tt), 0.01, 0.9) * 0.6
    S["land4"] = reverb(mix(sub, *[at(fm_bell(note(m), 2.0, 2.0, 3.0, 1.0), i * 0.035) for i, m in enumerate(big)]), 0.5, 1.4)
    # shimmer: rising glassy sparkles
    parts = []
    for i in range(12):
        f = note(84 + (i * 5) % 19)
        parts.append(at(fm_bell(f, 0.3, 4.0, 1.0, 0.1) * (0.6 - i * 0.03), i * 0.03))
    S["shimmer"] = reverb(mix(*parts), 0.35, 0.6)
    # buy: two-tone coin
    S["buy"] = mix(fm_bell(note(88), 0.25, 1.5, 1.0, 0.08), at(fm_bell(note(93), 0.35, 1.5, 1.0, 0.14), 0.05))
    S["coin"] = mix(fm_bell(note(95), 0.2, 1.41, 1.5, 0.06), at(fm_bell(note(100), 0.25, 1.41, 1.5, 0.08), 0.04)) * 0.7
    S["milestone"] = reverb(mix(*[at(fm_bell(note(m), 0.6, 2.0, 1.4, 0.25), i * 0.07) for i, m in enumerate([72, 76, 79, 84])]), 0.3, 0.7)
    t = t_axis(0.22)
    S["deny"] = (np.sign(sine(140, t)) * 0.3 + sine(110, t) * 0.5) * env(len(t), 0.002, 0.09)
    S["deny"] = lowpass(S["deny"], 1800)
    # open: soft whoosh up
    n = int(0.3 * SR)
    sweep = np.linspace(400, 3000, n)
    S["open"] = lowpass(noise(n), sweep) * np.sin(np.linspace(0, np.pi, n)) * 0.5
    S["unlock"] = reverb(mix(fm_bell(note(79), 0.8, 3.0, 2.0, 0.3), at(fm_bell(note(86), 0.8, 3.0, 2.0, 0.4), 0.09), at(fm_bell(note(91), 1.0, 3.0, 2.0, 0.5), 0.18)), 0.35, 0.9)
    S["boon_ready"] = reverb(mix(*[at(fm_bell(note(m), 0.7, 2.0, 1.5, 0.35), i * 0.09) for i, m in enumerate([67, 71, 74, 79, 83])]), 0.4, 1.0)
    tt = t_axis(0.9)
    S["boon_pick"] = reverb(mix(fm_bell(note(74), 0.9, 1.0, 3.0, 0.5), fm_bell(note(81), 0.9, 1.0, 3.0, 0.5) * 0.6,
                                lowpass(noise(len(tt)), np.linspace(6000, 300, len(tt))) * env(len(tt), 0.001, 0.15) * 0.3), 0.4, 1.0)
    # shuffle: card riffle
    n = int(0.45 * SR)
    sh = np.zeros(n)
    for i in range(16):
        k = int(i * 0.024 * SR)
        c = bandnoise(int(0.018 * SR), 2500, 9000) * env(int(0.018 * SR), 0.0005, 0.004)
        sh[k:k + len(c)] += c * (0.5 + 0.5 * rng.random())
    S["shuffle"] = sh * 0.7
    # omen: low ominous swell with detuned pad
    tt = t_axis(2.4)
    pad = sum(np.sin(2 * np.pi * f * tt + rng.random() * 6) for f in [note(45) * d for d in (1, 1.004, 0.996)])
    pad += 0.5 * sum(np.sin(2 * np.pi * f * tt) for f in [note(52), note(57) * 1.003])
    S["omen"] = reverb(lowpass(pad, 1200) * np.sin(np.linspace(0, np.pi, len(tt))) ** 1.5 * 0.4, 0.5, 1.5)
    # star appear: high twinkle descending
    S["star_appear"] = reverb(mix(*[at(fm_bell(note(m), 0.5, 3.5, 1.2, 0.2) * 0.6, i * 0.06) for i, m in enumerate([96, 91, 88, 84])]), 0.5, 1.0)
    S["star_catch"] = reverb(mix(*[at(fm_bell(note(m), 0.8, 2.0, 2.0, 0.4), i * 0.04) for i, m in enumerate([72, 79, 84, 88, 91, 96])]), 0.45, 1.1)
    # reforge: fire roar + anvil hit
    tt = t_axis(2.6)
    roar = lowpass(noise(len(tt)), np.linspace(300, 2500, len(tt)) * (1 + 0.3 * np.sin(tt * 13))) * np.minimum(1, tt / 1.2) * np.exp(-np.maximum(0, tt - 1.3) * 3)
    anvil = at(fm_bell(note(57), 1.4, 2.76, 4.0, 0.6) + fm_bell(note(69), 1.4, 3.1, 3.0, 0.5) * 0.5, 1.25)
    boom = at(sine(note(31), t_axis(1.0)) * env(int(SR), 0.003, 0.35) * 0.9, 1.25)
    S["reforge"] = reverb(mix(roar * 0.35, anvil, boom), 0.4, 1.3)
    # ascend: rising choir-ish pad + bells
    tt = t_axis(3.5)
    f0 = note(48) * 2 ** (np.minimum(tt, 2.0) / 2.0)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    pad = sum(np.sin(ph * m + rng.random() * 6) * (0.6 ** i) for i, m in enumerate([1, 1.5, 2, 3, 4]))
    pad *= np.minimum(1, tt / 0.3) * np.exp(-np.maximum(0, tt - 2.0) * 1.5)
    bells = mix(*[at(fm_bell(note(m), 1.5, 2.0, 2.0, 0.8), 2.0 + i * 0.05) for i, m in enumerate([72, 76, 79, 84, 88, 91])])
    S["ascend"] = reverb(mix(lowpass(pad, 3000) * 0.3, bells), 0.55, 1.6)
    S["feat"] = reverb(mix(*[at(fm_bell(note(m), 0.9, 2.0, 1.6, 0.4), i * 0.08) for i, m in enumerate([67, 72, 76, 79, 84])]), 0.35, 1.0)
    # risers and hits for reveals
    for lvl, dur in ((1, 1.0), (2, 1.6), (3, 2.4)):
        tt = t_axis(dur)
        n = len(tt)
        sweep = np.geomspace(300, 6000 + lvl * 2000, n)
        nz = lowpass(noise(n), sweep) * (tt / dur) ** 2
        f = note(48 + lvl * 2) * 2 ** (2 * tt / dur)
        ph = 2 * np.pi * np.cumsum(f) / SR
        tone = (np.sin(ph) + 0.5 * np.sin(ph * 1.5) + 0.3 * np.sin(ph * 2.01)) * (tt / dur) ** 1.5
        trem = 1 + 0.3 * np.sin(2 * np.pi * (4 + 12 * tt / dur) * tt)
        S["riser%d" % lvl] = reverb((nz * 0.4 + tone * 0.25) * trem, 0.3, 0.8)
        hit_chord = [[60, 67, 72, 76], [55, 62, 67, 71, 74, 79], [48, 55, 60, 64, 67, 71, 74, 79, 84]][lvl - 1]
        th = t_axis(1.2 + lvl * 0.6)
        boom = sine(note(28 + lvl * 2), th) * env(len(th), 0.002, 0.25 + lvl * 0.15) * 0.9
        crack = bandnoise(len(th), 800, 9000) * env(len(th), 0.0005, 0.04 + lvl * 0.03) * 0.6
        bells = mix(*[fm_bell(note(m), 1.0 + lvl * 0.6, 2.0, 2.0 + lvl, 0.5 + lvl * 0.3) * 0.5 for m in hit_chord])
        S["hit%d" % lvl] = reverb(mix(boom, crack, bells), 0.35 + lvl * 0.1, 0.8 + lvl * 0.4)
    # capsule
    n = int(0.16 * SR)
    rattle = np.zeros(n)
    for i in range(5):
        k = int(i * 0.028 * SR)
        c = bandnoise(int(0.02 * SR), 800, 4000) * env(int(0.02 * SR), 0.0005, 0.006)
        rattle[k:k + len(c)] += c
    S["capsule_shake"] = rattle * 0.8 + pluck(330, 0.16, 0.6) * 0.25
    tt = t_axis(1.4)
    pop = bandnoise(len(tt), 200, 6000) * env(len(tt), 0.0005, 0.03)
    sweep = lowpass(noise(len(tt)), np.geomspace(8000, 400, len(tt))) * env(len(tt), 0.002, 0.3) * 0.4
    sparkle = mix(*[at(fm_bell(note(84 + (i * 7) % 15), 0.4, 4.0, 1.0, 0.15) * 0.4, 0.05 + i * 0.04) for i in range(8)])
    S["capsule_open"] = reverb(mix(pop, sweep, sparkle), 0.4, 1.0)
    S["charm_new"] = reverb(mix(*[at(fm_bell(note(m), 1.0, 2.0, 2.0, 0.5), i * 0.07) for i, m in enumerate([72, 76, 79, 83, 86])]), 0.45, 1.1)
    S["level_up"] = reverb(mix(*[at(fm_bell(note(m), 0.6, 1.5, 1.5, 0.25), i * 0.06) for i, m in enumerate([67, 71, 74, 79])]), 0.3, 0.8)
    t = t_axis(0.12)
    S["place"] = lowpass(sine(220, t) * env(len(t), 0.001, 0.04) + bandnoise(len(t), 300, 3000) * env(len(t), 0.0005, 0.01) * 0.5, 2500)
    return S


# ------------------------------------------------------------------ music
def pad_voice(freqs, dur, bright=1500, detune=0.006):
    t = t_axis(dur)
    y = np.zeros((2, len(t)))
    for f in freqs:
        for ch, d in ((0, 1 - detune), (1, 1 + detune)):
            ph = rng.random() * 6
            saw = np.zeros(len(t))
            for k in range(1, 9):
                saw += np.sin(2 * np.pi * f * d * k * t + ph * k) / k
            y[ch] += saw
    a = min(1.5, dur * 0.3)
    e = np.minimum(1, t / a) * np.minimum(1, (dur - t) / a)
    y *= e
    y[0] = lowpass(y[0], bright)
    y[1] = lowpass(y[1], bright)
    return y


def stereo_reverb(y, wet, size):
    l = reverb(y[0], wet, size)
    r = reverb(np.roll(y[1], 113), wet, size * 1.07)
    n = min(len(l), len(r))
    return np.vstack([l[:n], r[:n]])


def add(dst, src, start):
    s = int(start * SR)
    e = min(dst.shape[1], s + src.shape[1])
    if e > s:
        dst[:, s:e] += src[:, : e - s]


def track(seed, root, progression, bpm, bars_per_chord, cycles, arp_pattern, bright):
    global rng
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    chord_len = beat * 4 * bars_per_chord
    total = chord_len * len(progression) * cycles + 4.0
    out = np.zeros((2, int(total * SR)))
    tpos = 0.0
    for cyc in range(cycles):
        for ci, ch in enumerate(progression):
            notes = [root + n for n in ch]
            # pad
            pv = pad_voice([note(n) for n in notes], chord_len + 1.5, bright)
            add(out, pv * 0.10, tpos)
            # bass
            tb = t_axis(chord_len)
            bf = note(notes[0] - 12)
            bass = (np.sin(2 * np.pi * bf * tb) + 0.25 * np.sin(4 * np.pi * bf * tb)) * np.minimum(1, tb / 0.4) * np.minimum(1, (chord_len - tb) / 0.4)
            add(out, np.vstack([bass, bass]) * 0.18, tpos)
            # arpeggio bells (skip first cycle partly for build)
            if cyc > 0 or ci >= 2:
                steps = int(chord_len / (beat / 2))
                for s in range(steps):
                    pat = arp_pattern[s % len(arp_pattern)]
                    if pat < 0:
                        continue
                    if rng.random() < 0.18:
                        continue
                    m = notes[pat % len(notes)] + 12 * (1 + pat // len(notes))
                    b = fm_bell(note(m), 1.6, 3.0 if cyc % 2 else 2.0, 1.2, 0.5) * (0.07 + 0.03 * rng.random())
                    pan = 0.5 + 0.35 * np.sin(s * 0.7 + ci)
                    add(out, np.vstack([b * (1 - pan), b * pan]) * 2, tpos + s * beat / 2)
            # occasional high sparkle
            if cyc > 0 and rng.random() < 0.7:
                m = notes[-1] + 24
                b = fm_bell(note(m), 2.5, 4.0, 0.8, 1.2) * 0.05
                add(out, np.vstack([b, b]), tpos + beat * rng.integers(0, 4 * bars_per_chord))
            tpos += chord_len
    # soft air noise bed
    n = out.shape[1]
    air = lowpass(noise(n), 900) * 0.012
    out += np.vstack([air, np.roll(air, 777)])
    out = stereo_reverb(out, 0.5, 1.8)
    # fade in/out for clean looping
    n = out.shape[1]
    fi = int(2.5 * SR)
    fo = int(5.0 * SR)
    out[:, :fi] *= np.linspace(0, 1, fi)
    out[:, -fo:] *= np.linspace(1, 0, fo)
    out /= np.max(np.abs(out)) / 0.7
    return out


def music():
    os.makedirs(OUT_MUS, exist_ok=True)
    a = track(11, 50, [[0, 7, 12, 15, 19], [-4, 3, 8, 12, 15], [-7, 0, 5, 8, 12], [-2, 5, 10, 14, 17]],
              bpm=72, bars_per_chord=2, cycles=4, arp_pattern=[0, 2, 4, 3, 1, 4, 2, 5], bright=1400)
    b = track(23, 53, [[0, 7, 11, 14, 16], [-3, 4, 9, 12, 16], [-5, 2, 7, 11, 14], [-8, -1, 4, 7, 11]],
              bpm=66, bars_per_chord=2, cycles=4, arp_pattern=[4, 2, 0, 2, 5, -1, 3, 1], bright=1700)
    for name, y in (("forge_a", a), ("forge_b", b)):
        tmp = "/tmp/%s.wav" % name
        write_wav(tmp, y, stereo=True)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(OUT_MUS, name + ".ogg")], check=True)
        print("music", name, "%.1fs" % (y.shape[1] / SR))


def main():
    os.makedirs(OUT_SFX, exist_ok=True)
    S = sfx()
    for name, x in S.items():
        x = fade(norm(np.asarray(x, dtype=float), 0.8))
        write_wav(os.path.join(OUT_SFX, name + ".wav"), x)
    print("sfx", len(S))
    music()


if __name__ == "__main__":
    main()

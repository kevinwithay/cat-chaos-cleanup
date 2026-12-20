#!/usr/bin/env python3
"""Synthesise all Cat Chaos Cleanup SFX + the cheerful looping music bed (no samples used).

Run: python3 tools/gen_audio.py
Outputs: assets/audio/*.wav + assets/audio/music_cozy_loop.ogg
"""
import os, math, random, subprocess, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 44100


def save_wav(name, x, sr=SR):
    x = np.asarray(x, dtype=np.float64)
    peak = max(1e-9, np.max(np.abs(x)))
    target = 0.86 if not name.startswith("music") else 0.8
    if peak > target:
        x = x * (target / peak)
    data = np.int16(np.clip(x, -1, 1) * 32767)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())
    print("  wrote", name, f"{len(x)/sr:.2f}s")


def t_axis(dur):
    return np.linspace(0, dur, int(dur * SR), endpoint=False)


def adsr(n, a=0.01, d=0.05, s=0.6, r=0.1):
    env = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n); nd = min(nd, max(0, n - na)); nr = min(nr, max(0, n - na - nd))
    if na: env[:na] = np.linspace(0, 1, na)
    if nd: env[na:na + nd] = np.linspace(1, s, nd)
    if nr: env[n - nr:] *= np.linspace(1, 0, nr)
    return env


def exp_decay(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def noise(n, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, n)


def onepole_lp(x, cutoff):
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = a * acc + (1 - a) * v
        y[i] = acc
    return y


def lp_fast(x, cutoff):
    # vectorised-ish FIR moving average with window ~ SR/cutoff
    w = max(1, int(SR / max(1, cutoff)))
    kernel = np.ones(w) / w
    return np.convolve(x, kernel, mode="same")


def hp_fast(x, cutoff):
    return x - lp_fast(x, cutoff)


def note_freq(note):
    return 440.0 * (2 ** ((note - 69) / 12))


def blip(freq, dur, amp=0.8, wave_type="sine", drop=1.0, tau=0.08, attack=0.004):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = freq * (drop ** (t / dur))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if wave_type == "sine":
        y = np.sin(ph)
    elif wave_type == "tri":
        y = 2 / np.pi * np.arcsin(np.sin(ph))
    elif wave_type == "softsq":
        y = np.tanh(np.sin(ph) * 2.2) * 0.8
    else:
        y = np.sin(ph)
    return amp * y * exp_decay(n, tau) * adsr(n, attack, 0.01, 1.0, dur * 0.35)


def mix_events(events, dur=None):
    end = max(int(s * SR) + len(y) for s, y in events)
    out = np.zeros(end + (int(dur * SR) if dur else 0))
    for s, y in events:
        i = int(s * SR)
        out[i:i + len(y)] += y
    return out


def write(name, x):
    save_wav(name, x)


# ------------------------------------------------------------------ SFX
def sfx():
    # tap: tiny soft pop
    write("sfx_tap.wav", blip(620, 0.07, 0.7, "sine", 1.25, 0.025))
    # pop: satisfying snap/placement pop with a little sparkle
    ev = [(0.0, blip(520, 0.10, 0.8, "sine", 1.7, 0.03)),
          (0.035, blip(1040, 0.09, 0.45, "sine", 1.25, 0.035)),
          (0.07, blip(1560, 0.09, 0.25, "sine", 1.0, 0.05))]
    write("sfx_pop.wav", mix_events(ev))
    # wrong: gentle rubbery thud, not harsh
    n = int(0.2 * SR); t = np.arange(n) / SR
    f = 170 * (0.72 ** (t / 0.2))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * exp_decay(n, 0.055) + 0.15 * lp_fast(noise(n, 5), 500) * exp_decay(n, 0.03)
    write("sfx_wrong.wav", 0.65 * y * adsr(n, 0.003, 0.02, 1.0, 0.08))
    # undo / whoosh
    n = int(0.16 * SR); t = np.arange(n) / SR
    y = np.sin(2 * np.pi * np.cumsum(480 * (0.6 ** (t / 0.16)) * 2) / SR) * exp_decay(n, 0.05)
    write("sfx_undo.wav", 0.55 * y * adsr(n, 0.005, 0.02, 1.0, 0.06))
    # hint twinkle
    ev = [(i * 0.055, blip(f, 0.22, 0.45, "sine", 1.0, 0.07)) for i, f in enumerate([880, 1108.7, 1318.5, 1760])]
    write("sfx_hint.wav", mix_events(ev))
    # star chimes (three pitches)
    for i, f in enumerate([1046.5, 1318.5, 1568.0]):
        ev = [(0.0, blip(f, 0.42, 0.7, "sine", 1.0, 0.12)),
              (0.0, blip(f * 2, 0.32, 0.25, "sine", 1.0, 0.07)),
              (0.04, blip(f * 1.5, 0.35, 0.22, "sine", 1.0, 0.09))]
        write(f"sfx_star{i+1}.wav", mix_events(ev))
    # win fanfare: bouncy major arpeggio + chord
    seq = [(0.0, 523.25), (0.11, 659.25), (0.22, 783.99), (0.33, 1046.5), (0.48, 1318.5)]
    ev = []
    for s, f in seq:
        ev.append((s, blip(f, 0.36, 0.5, "tri", 1.0, 0.11)))
        ev.append((s, blip(f * 2, 0.26, 0.2, "sine", 1.0, 0.06)))
    for f in (523.25, 659.25, 783.99, 1046.5):
        ev.append((0.62, blip(f, 0.9, 0.26, "tri", 1.0, 0.34, 0.01)))
    write("sfx_win.wav", mix_events(ev, 0.1))
    # unlock sound
    ev = [(0.0, blip(659.25, 0.3, 0.45, "tri", 1.0, 0.09)), (0.12, blip(987.77, 0.4, 0.5, "tri", 1.0, 0.13)), (0.24, blip(1318.5, 0.5, 0.35, "sine", 1.0, 0.16))]
    write("sfx_unlock.wav", mix_events(ev))
    # sand clear: crisp sandy pop + airy noise burst
    n = int(0.14 * SR); t = np.arange(n) / SR
    ev = [(0.0, blip(620, 0.12, 0.65, "sine", 1.8, 0.03)),
          (0.0, 0.35 * hp_fast(noise(n, 8), 1800) * exp_decay(n, 0.03) * adsr(n, 0.002, 0.02, 1.0, 0.04))]
    write("sfx_sand_clear.wav", mix_events(ev))
    # shelf clear: bubbly two-note pop
    ev = [(0.0, blip(660, 0.11, 0.6, "sine", 1.5, 0.035)), (0.065, blip(990, 0.16, 0.5, "sine", 1.35, 0.05)), (0.11, blip(1480, 0.14, 0.25, "sine", 1.0, 0.05))]
    write("sfx_shelf_clear.wav", mix_events(ev))
    # scrub swish: bandpassed noise with a rising "foam" tone
    n = int(0.22 * SR); t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / 0.22, 0, 1)) ** 0.7
    sw = hp_fast(lp_fast(noise(n, 3), 3800), 900) * env * 0.55
    sw += 0.15 * np.sin(2 * np.pi * np.cumsum(900 + 900 * t / 0.22) / SR) * env
    write("sfx_scrub.wav", sw)
    # sparkle / confetti burst
    rng = random.Random(4)
    ev = []
    for i in range(7):
        f = rng.choice([1318.5, 1568, 1760, 2093, 2349, 2637])
        ev.append((i * 0.035 + rng.uniform(0, 0.012), blip(f, 0.22, 0.24, "sine", 1.0, 0.06)))
    write("sfx_sparkle.wav", mix_events(ev))
    # merge: rising magical pop + chord
    ev = [(i * 0.055, blip(f, 0.24, 0.4, "tri", 1.0, 0.08)) for i, f in enumerate([523.25, 659.25, 783.99, 1046.5])]
    ev.append((0.17, blip(1568, 0.34, 0.3, "sine", 1.0, 0.12)))
    write("sfx_merge.wav", mix_events(ev))
    # goodie box pop
    ev = [(0.0, blip(330, 0.1, 0.5, "sine", 1.8, 0.035)), (0.06, blip(880, 0.18, 0.5, "sine", 1.3, 0.07)), (0.10, blip(1320, 0.15, 0.25, "sine", 1.0, 0.06))]
    write("sfx_box.wav", mix_events(ev))
    # shuffle
    n = int(0.24 * SR); t = np.arange(n) / SR
    sw = hp_fast(lp_fast(noise(n, 12), 4500), 1200) * np.sin(np.pi * t / 0.24) * 0.4
    ev = [(0.02, 0.3 * np.sin(2 * np.pi * np.cumsum(500 + 500 * t / 0.24) / SR) * np.sin(np.pi * t / 0.24))]
    write("sfx_shuffle.wav", sw + mix_events(ev, 0)[:n])
    # meows: formant-ish synth with pitch contour
    def meow(dur, f0, f1, f2, bright=1.0, seed=1):
        n = int(dur * SR); t = np.arange(n) / SR
        u = t / dur
        # pounce-shaped pitch: up then down
        pitch = np.where(u < 0.35, f0 + (f1 - f0) * (u / 0.35) ** 0.7, f1 + (f2 - f1) * ((u - 0.35) / 0.65) ** 1.3)
        pitch *= 1 + 0.025 * np.sin(2 * np.pi * 6.2 * t) * (1 - u)
        ph = 2 * np.pi * np.cumsum(pitch) / SR
        # harmonics, like a voiced "me-ow"
        y = np.zeros(n)
        for k, amp in [(1, 1.0), (2, 0.55 * bright), (3, 0.34 * bright), (4, 0.2 * bright), (5, 0.12 * bright), (6, 0.07)]:
            y += amp * np.sin(k * ph + 0.3 * k * np.sin(2 * np.pi * 2.0 * t))
        # vowel-ish formant sweep + breath
        y = lp_fast(y, 2600 + 900 * bright)
        y += 0.08 * lp_fast(noise(n, seed), 3500) * (0.4 + 0.6 * np.sin(np.pi * u))
        env = np.sin(np.pi * np.clip(u, 0, 1)) ** 0.55 * np.clip(u / 0.07, 0, 1) * np.clip((1 - u) / 0.16, 0, 1)
        return 0.75 * y * env
    write("sfx_meow1.wav", meow(0.55, 520, 760, 600, 0.9, 2))
    write("sfx_meow2.wav", meow(0.72, 390, 690, 430, 1.5, 6))
    write("sfx_meow3.wav", meow(0.48, 310, 470, 380, 0.7, 9))
    # purr: low rumble with 24 Hz pulse, 1.1s
    n = int(1.1 * SR); t = np.arange(n) / SR
    rum = lp_fast(noise(n, 21), 190) * 2.2
    pulse = 0.55 + 0.45 * np.sin(2 * np.pi * 24 * t) ** 2
    env = np.clip(t / 0.12, 0, 1) * np.clip((1.1 - t) / 0.2, 0, 1)
    write("sfx_purr.wav", 0.7 * rum * pulse * env)


# ------------------------------------------------------------------ MUSIC
def music():
    bpm = 104.0
    beat = 60.0 / bpm
    bars = 16
    total = bars * 4 * beat
    n = int(total * SR)
    rng = np.random.default_rng(77)
    buf = np.zeros((n, 2), dtype=np.float64)

    def add(samples, start, gain=1.0, pan=0.0):
        """Add mono samples at time `start` with wrap-around so the loop is seamless."""
        i0 = int(round(start * SR)) % n
        l = math.sqrt(0.5 * (1 - pan)); r = math.sqrt(0.5 * (1 + pan))
        idx = (i0 + np.arange(len(samples))) % n
        buf[idx, 0] += samples * gain * l * 1.414
        buf[idx, 1] += samples * gain * r * 1.414

    def note_pluck(freq, dur=0.7, bright=1.0, amp=0.5):
        m = int(dur * SR); t = np.arange(m) / SR
        y = np.zeros(m)
        for k, a in [(1, 1.0), (2, 0.45 * bright), (3, 0.22 * bright), (4, 0.12 * bright), (5, 0.06)]:
            y += a * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * (2.8 + k * 1.5))
        # wooden click transient
        click = lp_fast(noise(m, int(freq))[:m], 3000) * np.exp(-t * 95) * 0.25
        y = (y + click) * np.clip(t / 0.004, 0, 1)
        # damp tail to zero before wrap
        y *= np.clip((dur - t) / 0.04, 0, 1)
        return amp * y

    def note_soft(freq, dur=1.2, amp=0.25, attack=0.02):
        m = int(dur * SR); t = np.arange(m) / SR
        y = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t + 0.4) + 0.12 * np.sin(2 * np.pi * freq * 3 * t)
        env = np.clip(t / attack, 0, 1) * np.clip((dur - t) / (dur * 0.45), 0, 1) ** 1.5
        return amp * y * env

    def pad_chord(freqs, dur, amp=0.11):
        m = int(dur * SR); t = np.arange(m) / SR
        y = np.zeros(m)
        for f in freqs:
            y += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) + 0.25 * np.sin(2 * np.pi * f * 2 * t + rng.uniform(0, 6))
        env = np.clip(t / (dur * 0.35), 0, 1) * np.clip((dur - t) / (dur * 0.4), 0, 1)
        return amp * y * env / len(freqs) * 2.2

    def bass_note(freq, dur=0.55, amp=0.42):
        m = int(dur * SR); t = np.arange(m) / SR
        y = np.sin(2 * np.pi * freq * t) + 0.35 * np.tanh(np.sin(2 * np.pi * freq * 2 * t) * 1.5)
        env = np.clip(t / 0.008, 0, 1) * np.exp(-t * 3.4) * np.clip((dur - t) / 0.05, 0, 1)
        return amp * y * env

    def shaker(dur=0.08, amp=0.09, seed=0):
        m = int(dur * SR); t = np.arange(m) / SR
        y = hp_fast(noise(m, seed), 4200) * np.exp(-t * 55) * np.clip(t / 0.005, 0, 1)
        return amp * y

    def soft_kick(amp=0.28):
        m = int(0.2 * SR); t = np.arange(m) / SR
        f = 130 * np.exp(-t * 22) + 48
        y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 19)
        return amp * y

    # chords: C G Am F, repeated 4x (4 bars each = 16 bars)
    chords = [(60, [60, 64, 67, 71]), (55, [55, 59, 62, 67]), (57, [57, 60, 64, 69]), (53, [53, 57, 60, 65])]
    # 16 bars of chord roots
    for bar in range(bars):
        root, tones = chords[bar % 4]
        bar_start = bar * 4 * beat
        # pad
        add(pad_chord([note_freq(x) for x in tones[:3]], 4 * beat * 1.02, 0.095), bar_start, 0.9, 0.0)
        # bass: beats 1 and 3, with a pickup on the and-of-2 sometimes
        add(bass_note(note_freq(root - 12), 0.62, 0.44), bar_start, 1.0, 0.0)
        add(bass_note(note_freq(root - 12), 0.5, 0.3), bar_start + 2 * beat, 1.0, 0.0)
        if bar % 2 == 1:
            add(bass_note(note_freq(root - 5), 0.28, 0.2), bar_start + 3.5 * beat, 1.0, 0.0)
        # marimba arpeggio pattern (8th notes, light swing)
        pattern = [0, 2, 1, 3, 2, 1, 3, 2]
        for e in range(8):
            swing = 0.0
            if e % 2 == 1: swing = 0.018
            deg = pattern[e] + (1 if (bar % 4 == 3 and e >= 6) else 0)
            f = note_freq(tones[deg % len(tones)] + (12 if e in (3, 6) else 0))
            velocity = 0.36 if e in (0, 4) else 0.24
            pan = -0.25 if e % 2 == 0 else 0.22
            add(note_pluck(f, 0.55, 1.0, velocity), bar_start + e * beat * 0.5 + swing, 1.0, pan)
        # melody: a soft call-and-response phrase in bars 4-7, 12-15
        if bar % 8 >= 4:
            # 8th-note melody built on C major pentatonic / chord tones
            phrases = {
                4: [(0.0, 71), (0.75, 74), (1.5, 76), (2.0, 74), (3.0, 71)],
                5: [(0.0, 74), (0.5, 71), (1.25, 67), (2.0, 69), (3.0, 71), (3.5, 74)],
                6: [(0.0, 76), (0.75, 72), (1.5, 69), (2.0, 72), (3.0, 76)],
                7: [(0.0, 74), (0.5, 72), (1.0, 69), (2.0, 67), (3.0, 72), (3.5, 74)],
            }
            ph = phrases[bar % 8]
            for bt, nt in ph:
                add(note_soft(note_freq(nt), 0.8, 0.22, 0.015), bar_start + bt * beat, 1.0, 0.08)
                add(note_pluck(note_freq(nt - 12), 0.5, 0.8, 0.22), bar_start + bt * beat, 1.0, -0.05)
        # percussion: shakers on 8ths, soft kick on 1 & 3, snap on 2 & 4
        for e in range(8):
            amp = 0.085 if e % 2 == 0 else 0.055
            add(shaker(0.07, amp, bar * 8 + e), bar_start + e * beat * 0.5 + (0.012 if e % 2 else 0), 1.0, 0.35 if e % 2 else -0.3)
        add(soft_kick(0.26), bar_start, 1.0, 0.0)
        add(soft_kick(0.2), bar_start + 2 * beat, 1.0, 0.0)
        for b in (1, 3):
            snap = lp_fast(hp_fast(noise(int(0.06 * SR), bar * 4 + b), 1400), 5200) * np.exp(-np.arange(int(0.06 * SR)) / (0.016 * SR))
            add(0.09 * snap, bar_start + b * beat, 1.0, 0.12)
    # gentle "cat purr" low bed? skip to keep music clean.

    # normalise + soft clip
    peak = np.max(np.abs(buf))
    buf = buf / peak * 0.82
    buf = np.tanh(buf * 1.15) / np.tanh(1.15) * 0.86
    # write wav then encode ogg with ffmpeg
    tmp_wav = os.path.join(OUT, "_music_tmp.wav")
    pcm = np.int16(np.clip(buf, -1, 1) * 32767)
    with wave.open(tmp_wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    mp3 = os.path.join(OUT, "music_cozy_loop.mp3")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_wav, "-c:a", "libmp3lame", "-b:a", "128k", mp3], check=True)
    os.remove(tmp_wav)
    print("  wrote music_cozy_loop.mp3", f"{total:.2f}s loop, {os.path.getsize(mp3)/1024:.0f} KB")


if __name__ == "__main__":
    print("SFX:")
    sfx()
    print("Music:")
    music()
    print("Audio done.")

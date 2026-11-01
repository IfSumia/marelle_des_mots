"""Generate the sound effects as WAV files (marimba notes + bubbles).

Usage: python3 tool/make_sounds.py
Replace any file in assets/audio/ with a recording of the same name when you like.
"""
import math, random, struct, wave

RATE = 44100
random.seed(3)

def marimba(f, dur=0.9, gain=0.5):
    # wooden bar: fundamental + a 4x overtone that dies fast + a short mallet tick
    partials = [(1.0, 1.0, 0.45), (4.0, 0.35, 0.09), (9.2, 0.10, 0.03)]
    n = int(RATE * dur)
    buf = []
    for k in range(n):
        t = k / RATE
        s = sum(a * math.sin(2 * math.pi * f * r * t) * math.exp(-t / d) for r, a, d in partials)
        s += random.uniform(-1, 1) * math.exp(-t / 0.002) * 0.12
        buf.append(s * min(1.0, t / 0.002) * gain)
    return buf

def bubble(f0, f1, dur=0.16, gain=0.5):
    # rising chirp with a fast decay: a bubble "bloop"
    n = int(RATE * dur)
    buf, phase = [], 0.0
    for k in range(n):
        t = k / n
        f = f0 * (f1 / f0) ** t
        phase += 2 * math.pi * f / RATE
        env = math.sin(min(1.0, t * 10) * math.pi / 2) * math.exp(-3.5 * t)
        buf.append(math.sin(phase) * env * gain)
    return buf

def mix(parts):
    total = max(int(off * RATE) + len(b) for off, b in parts)
    out = [0.0] * total
    for off, b in parts:
        o = int(off * RATE)
        for i, x in enumerate(b):
            out[o + i] += x
    return out

def save(name, buf):
    peak = max(1e-9, max(abs(x) for x in buf))
    scale = min(1.0, 0.85 / peak)
    with wave.open(f"assets/audio/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x * scale)) * 32767)) for x in buf))

# C major pentatonic, two octaves: one note per hopscotch square, so the trail
# plays a rising scale as she reads.
SCALE = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51, 1567.98, 1760.00]
for i, f in enumerate(SCALE):
    save(f"note{i}", marimba(f))

save("again", bubble(380, 820, 0.22, gain=0.45))                       # gentle, still positive
save("boing", mix([(0, bubble(500, 1500, 0.13)), (0.07, bubble(700, 1900, 0.12))]))  # poke
save("fanfare", mix([(0.00, marimba(523.25)), (0.09, marimba(659.25)), (0.18, marimba(783.99)),
                     (0.27, marimba(1046.5)), (0.50, marimba(523.25, 1.2)), (0.50, marimba(659.25, 1.2)),
                     (0.50, marimba(783.99, 1.2)), (0.50, marimba(1046.5, 1.2))]))
save("cheer", mix([(0.07 * i, marimba(f)) for i, f in enumerate([659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51])]))

# --- extras: feeding, tickle, level up ---
def noise_burst(dur, decay, gain=0.3):
    return [random.uniform(-1, 1) * math.exp(-(k / RATE) / decay) * gain for k in range(int(RATE * dur))]

def wobble(f0, f1, dur, vib_hz, vib_depth, gain=0.45, grit=0.12):
    # low "pffrt": gliding tone with fast vibrato plus a little noise
    n = int(RATE * dur)
    buf, phase = [], 0.0
    for k in range(n):
        t = k / n
        f = (f0 + (f1 - f0) * t) * (1 + vib_depth * math.sin(2 * math.pi * vib_hz * k / RATE))
        phase += 2 * math.pi * f / RATE
        env = min(1.0, t * 12) * (1 - t) ** 0.6
        buf.append((math.sin(phase) + 0.4 * math.sin(2 * phase) + random.uniform(-1, 1) * grit) * env * gain)
    return buf

save("munch", mix([(0, bubble(330, 190, 0.07, gain=0.5)), (0, noise_burst(0.05, 0.015)),
                   (0.11, bubble(300, 170, 0.07, gain=0.45)), (0.11, noise_burst(0.05, 0.015))]))
save("giggle", mix([(0.085 * i, bubble(620 + 90 * (i % 3), 1150 + 120 * (i % 3), 0.07, gain=0.4)) for i in range(6)]))
save("rumble", wobble(70, 110, 0.7, 19, 0.25, gain=0.5))
save("phoot", mix([(0, wobble(230, 85, 0.5, 31, 0.12, gain=0.5)), (0, noise_burst(0.35, 0.12, 0.18))]))
save("levelup", mix([(0.1 * i, marimba(f, 1.1)) for i, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.51])]
                    + [(0.55, marimba(f, 1.4)) for f in (523.25, 783.99, 1046.5, 1568.0)]))
print("ok")

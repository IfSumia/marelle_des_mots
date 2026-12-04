import wave, struct, math, random
SR = 22050
def save(name, xs):
    peak = max(1e-9, max(abs(x) for x in xs))
    with wave.open(f'assets/audio/{name}.wav', 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x / peak * 0.8)) * 32767)) for x in xs))
def lp(xs, a):
    y = 0; o = []
    for x in xs:
        y += a * (x - y); o.append(y)
    return o
def noise(n): return [random.uniform(-1, 1) for _ in range(n)]
# chomp: noise click + thump
n = int(.16 * SR)
nz = lp(noise(n), .3)
save('chomp', [nz[i] * math.exp(-i / SR * 35) + .9 * math.sin(2 * math.pi * 110 * i / SR) * math.exp(-i / SR * 28) for i in range(n)])
# burp: falling buzzy pitch with gurgle
n = int(.85 * SR); ph = 0; raw = []
for i in range(n):
    t = i / SR
    f = 105 - 50 * t / .85 + random.uniform(-4, 4)
    ph += f / SR
    saw = (ph % 1) * 2 - 1
    env = min(1, t / .05) * math.exp(-t * 2.2)
    raw.append(saw * env * (0.6 + 0.4 * math.sin(2 * math.pi * 26 * t)))
save('burp', lp(raw, .13))
# sigh: breathy noise, closing filter, soft tone
n = int(1.2 * SR); nz = noise(n); y = 0; o = []; ph = 0
for i in range(n):
    t = i / SR; u = t / 1.2
    y += (.4 - .33 * u) * (nz[i] - y)
    ph += (230 - 50 * u) / SR
    env = math.sin(math.pi * min(1, u * 1.1)) ** 1.5
    o.append((y * 1.4 + .25 * math.sin(2 * math.pi * ph)) * env)
save('sigh', o)
# slurp: rising whistle + wet noise + gurgle at the end
n = int(.95 * SR); ph = 0; nz = lp(noise(n), .5); o = []
for i in range(n):
    t = i / SR; u = t / .95
    ph += (450 + 1100 * u) / SR
    gur = 1 if u < .7 else .5 + .5 * math.sin(2 * math.pi * 20 * t)
    o.append((.45 * math.sin(2 * math.pi * ph) + .55 * nz[i]) * min(1, t / .04) * min(1, (.95 - t) / .08) * gur)
save('slurp', o)
print('sounds ok')

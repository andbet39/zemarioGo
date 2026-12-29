"""Strumenti di sintesi: onde, inviluppi, filtri, riverbero e un piccolo sequencer. Solo numpy."""
import numpy as np

RATE = 44100
rng = np.random.default_rng(7)

NOTES = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(note):
    """'A4' -> 440."""
    return 440.0 * 2 ** ((NOTES[note[:-1]] + 12 * int(note[-1]) - 57) / 12)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * RATE))


def env(seconds, attack, release, hold=1.0, curve=2.0):
    """Attacco lineare, poi scende da 1 a `hold` e si chiude in `release`."""
    x = t(seconds)
    up = np.clip(x / max(attack, 1e-4), 0, 1)
    down = np.clip((seconds - x) / max(release, 1e-4), 0, 1) ** curve
    return up * down * (hold + (1 - hold) * np.exp(-x * 4))


def decay(seconds, rate, attack=0.002):
    x = t(seconds)
    return np.exp(-x * rate) * np.clip(x / attack, 0, 1) * np.clip((seconds - x) / 0.01, 0, 1)


def band(x, low=0.0, high=20000.0, soft=0.35):
    """Filtro passa banda nel dominio delle frequenze, con bordi morbidi (in ottave)."""
    f = np.fft.rfftfreq(len(x), 1 / RATE) + 1e-6
    gain = np.ones_like(f)
    if low > 0:
        gain *= 1 / (1 + (low / f) ** (2 / soft))
    if high < 20000:
        gain *= 1 / (1 + (f / high) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))


def sweep(f0, f1, seconds, shape=1.0):
    """Fase di un tono che va da f0 a f1."""
    x = np.linspace(0, 1, int(seconds * RATE)) ** shape
    return 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** x) / RATE


def modes(freqs, rates, gains, seconds):
    """Somma di risonanze: campane, metallo, ossa."""
    x = t(seconds)
    out = np.zeros_like(x)
    for f, r, g in zip(freqs, rates, gains):
        out += g * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x * r)
    return out * np.clip(x / 0.001, 0, 1)


def mix(*parts):
    """Somma suoni di lunghezze diverse: ogni parte è (ritardo, volume, onda)."""
    size = max(int(d * RATE) + len(w) for d, _, w in parts)
    out = np.zeros(size)
    for d, g, w in parts:
        i = int(d * RATE)
        out[i:i + len(w)] += g * w
    return out


_halls = {}


def hall(seconds, bright):
    key = (seconds, bright)
    if key not in _halls:
        r = np.random.default_rng(3)
        n = int(seconds * RATE)
        x = np.arange(n) / RATE
        side = []
        for _ in range(2):
            h = band(r.normal(0, 1, n), 120, bright) * np.exp(-x * 6.9 / seconds) * np.clip(x / 0.012, 0, 1)
            side.append(h / np.sqrt(np.sum(h ** 2)))
        _halls[key] = side
    return _halls[key]


def convolve(a, b):
    n = len(a) + len(b) - 1
    size = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(a, size) * np.fft.rfft(b, size), size)[:n]


def reverb(stereo, wet, seconds=2.6, bright=5000, loop=False):
    """Riverbero di sala. Con `loop` la coda rientra all'inizio, così il giro si chiude senza stacchi."""
    out = []
    n = stereo.shape[1]
    for x, h in zip(stereo, hall(seconds, bright)):
        y = convolve(x, h) * wet
        if loop:
            tail = y[n:]
            y = y[:n].copy()
            y[:len(tail)] += tail[:n]
            out.append(x + y)
        else:
            out.append(np.concatenate([x, np.zeros(len(h) - 1)]) + y)
    return np.array(out)


# ---------------------------------------------------------------- strumenti

def pluck(f, seconds, bright=0.5):
    """Corda pizzicata (Karplus-Strong), calcolata a blocchi."""
    period = max(int(RATE / f), 2)
    n = int(seconds * RATE)
    line = band(rng.uniform(-1, 1, 4096), 0, 1500 + 7000 * bright)[:period]
    line = line - line.mean()
    out = np.empty(n + period)
    i = 0
    while i < n:
        out[i:i + period] = line
        line = 0.996 * (0.5 * line + 0.5 * np.roll(line, 1))
        i += period
    # L'accordatura esatta: il periodo intero stona, si ricampiona.
    exact = RATE / f / (period + 0.5)
    x = np.arange(n) / exact
    x = x[x < n - 1]
    y = np.interp(x, np.arange(n), out[:n])
    y = np.pad(y, (0, n - len(y)))
    return y * np.clip((seconds - t(seconds)) / 0.05, 0, 1) / (np.abs(y).max() + 1e-6)


def strings(f, seconds, attack=0.5, release=0.8, bright=1800):
    """Archi: seghe scordate, filtrate."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    out = np.zeros(n)
    vibrato = 0.004 * np.sin(2 * np.pi * 5.1 * x) * np.clip(x / 0.8, 0, 1)
    for d in (-0.0055, -0.002, 0.0023, 0.006):
        p = np.cumsum(f * (1 + d + vibrato)) / RATE + rng.random()
        out += 2 * (p % 1) - 1
    return band(out, f * 0.7, bright) * env(seconds, attack, release, curve=1.4) * 0.3


def choir(f, seconds, attack=0.7, release=1.0):
    """Coro su una «a»: seghe attraverso tre formanti."""
    n = int(seconds * RATE)
    x = np.arange(n) / RATE
    raw = np.zeros(n)
    for d, v in ((-0.007, 4.7), (0.001, 5.3), (0.008, 5.0)):
        p = np.cumsum(f * (1 + d + 0.006 * np.sin(2 * np.pi * v * x + d * 900))) / RATE + rng.random()
        raw += 2 * (p % 1) - 1
    out = band(raw, 550, 900, 0.5) + 0.55 * band(raw, 1000, 1350, 0.4) + 0.2 * band(raw, 2500, 3100, 0.4) + 0.3 * band(raw, 0, 420)
    return out * env(seconds, attack, release, curve=1.4) * 0.4


def flute(f, seconds):
    x = t(seconds)
    vib = 0.005 * np.sin(2 * np.pi * 5 * x) * np.clip((x - 0.25) / 0.5, 0, 1)
    p = 2 * np.pi * np.cumsum(f * (1 + vib)) / RATE
    tone = np.sin(p) + 0.32 * np.sin(2 * p) + 0.1 * np.sin(3 * p)
    breath = band(noise(seconds), f * 0.9, f * 3) * 0.12
    return (tone + breath) * env(seconds, 0.07, 0.22, 0.8) * 0.5


def brass(f, seconds):
    x = t(seconds)
    out = np.zeros_like(x)
    e = env(seconds, 0.05, 0.25, 0.75)
    for k in range(1, 12):
        out += np.sin(2 * np.pi * f * k * x * (1 + 0.0006 * k) + k) / k * e ** (1 + 0.22 * k)
    return out * 0.45


def bell(f, seconds):
    ratios = [0.5, 1, 1.19, 1.5, 2, 2.74, 3.0, 4.07]
    return modes([f * r for r in ratios], [0.7, 0.9, 1.6, 2.0, 2.2, 3.5, 4.0, 6.0], [0.5, 1, 0.5, 0.35, 0.5, 0.25, 0.2, 0.15], seconds) * 0.4


def sub(f, seconds, attack=0.03, release=0.3):
    x = t(seconds)
    return (np.sin(2 * np.pi * f * x) + 0.35 * np.sin(4 * np.pi * f * x)) * env(seconds, attack, release, 0.8) * 0.7


def taiko(power=1.0, f=58):
    s = 0.9
    body = np.sin(sweep(f * 2.4, f, s, 0.28)) * decay(s, 6.5)
    skin = band(noise(s), 80, 900) * decay(s, 28) * 0.8
    return (body + skin) * power


def tick():
    return band(noise(0.12), 2500, 9000) * decay(0.12, 55)


class Track:
    """Una musica in ciclo: le note che sforano la fine rientrano all'inizio."""

    def __init__(self, bpm, beats):
        self.beat = 60.0 / bpm
        self.size = int(round(beats * self.beat * RATE))
        self.data = np.zeros((2, self.size))

    def add(self, beat, wave, gain=1.0, pan=0.0):
        start = int(beat * self.beat * RATE) % self.size
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        index = (start + np.arange(len(wave))) % self.size
        np.add.at(self.data[0], index, wave * gain * left)
        np.add.at(self.data[1], index, wave * gain * right)

    def finish(self, wet, seconds=3.0, bright=4500, level=0.12):
        out = reverb(self.data, wet, seconds, bright, loop=True)
        out = np.array([band(c, 28) for c in out])
        return normal(out, level)


def normal(x, level, ceiling=0.89):
    """Porta al volume medio richiesto, arrotondando i picchi."""
    loud = np.sqrt(np.mean(x ** 2)) + 1e-9
    y = x * level / loud
    return np.tanh(y / ceiling) * ceiling


def peak(x, level=0.85):
    return x * level / (np.abs(x).max() + 1e-9)

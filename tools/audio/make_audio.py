"""Tutti i suoni e le musiche del gioco, sintetizzati da zero.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/audio/make_audio.py -- [nomi]
Blender serve solo perché porta con sé numpy e il codificatore Ogg. Le musiche sono in re minore
e condividono un tema: re la fa mi | re do la.
"""
import sys
from pathlib import Path

import aud
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth import *  # noqa: E402,F403
from synth import t as time_axis  # noqa: E402

SOUNDS = {}


def sound(function):
    SOUNDS[function.__name__] = function
    return function


def save(name, data):
    data = np.atleast_2d(data)
    if len(data) == 1:
        data = np.vstack([data, data])
    folder = ROOT / "assets/audio"
    folder.mkdir(parents=True, exist_ok=True)
    aud.Sound.buffer(np.ascontiguousarray(data.T, dtype=np.float32), RATE).write(
        str(folder / f"{name}.ogg"), RATE, aud.CHANNELS_STEREO, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 160000)
    f = np.fft.rfftfreq(data.shape[1], 1 / RATE)
    power = np.abs(np.fft.rfft(data.mean(axis=0))) ** 2
    print(f"SUONO {name}: {data.shape[1] / RATE:.2f} s, picco {np.abs(data).max():.2f}, medio {np.sqrt(np.mean(data ** 2)):.3f}, "
          f"centro {np.sum(f * power) / np.sum(power):.0f} Hz")


# ---------------------------------------------------------------- effetti

@sound
def step():
    return peak(mix((0, 1, band(noise(0.13), 90, 700) * decay(0.13, 38)), (0.02, 0.4, band(noise(0.1), 1500, 5000) * decay(0.1, 45))), 0.4)


@sound
def jump():
    return peak(mix((0, 1, band(noise(0.2), 300, 1600) * env(0.2, 0.05, 0.14)), (0, 0.5, np.sin(sweep(170, 330, 0.16)) * env(0.16, 0.01, 0.12))), 0.38)


@sound
def land():
    return peak(mix((0, 1, np.sin(sweep(130, 52, 0.2, 0.4)) * decay(0.2, 22)), (0, 0.7, band(noise(0.18), 100, 1100) * decay(0.18, 30))), 0.5)


@sound
def swing():
    x = noise(0.24)
    return peak(band(x, 700, 3800) * np.sin(np.pi * np.linspace(0, 1, len(x)) ** 0.7) ** 3, 0.45)


@sound
def swing_heavy():
    x = noise(0.42)
    return peak(band(x, 160, 1400) * np.sin(np.pi * np.linspace(0, 1, len(x)) ** 1.3) ** 3, 0.55)


@sound
def hit():
    bones = modes([410, 690, 1130, 1720], [30, 38, 50, 60], [1, 0.8, 0.6, 0.4], 0.25)
    return peak(mix((0, 1.1, band(noise(0.16), 200, 3500) * decay(0.16, 32)), (0, 0.7, bones), (0, 0.9, np.sin(sweep(210, 70, 0.16, 0.5)) * decay(0.16, 22))), 0.8)


@sound
def clang():
    metal = modes([523, 1187, 1911, 2743, 3891, 5210], [7, 9, 11, 14, 19, 26], [0.7, 1, 0.8, 0.7, 0.45, 0.3], 0.7)
    return peak(mix((0, 1, metal), (0, 1.2, band(noise(0.05), 2000, 9000) * decay(0.05, 80))), 0.6)


@sound
def shield_break():
    out = [(0, 1, clang()), (0.0, 1.2, taiko(1, 62)[:22000])]
    for k in range(6):
        out.append((0.07 + 0.075 * k, 0.4 / (k + 1) ** 0.5, modes(rng.uniform(700, 3800, 4), [18] * 4, [1, 0.7, 0.5, 0.4], 0.3)))
    return peak(mix(*out), 0.85)


@sound
def stomp():
    return peak(mix((0, 1, np.sin(sweep(300, 120, 0.16, 0.5)) * decay(0.16, 16)), (0, 0.6, band(noise(0.1), 300, 2600) * decay(0.1, 45)), (0.05, 0.6, np.sin(sweep(240, 520, 0.13)) * env(0.13, 0.01, 0.1))), 0.65)


@sound
def hurt():
    return peak(mix((0, 1, np.sin(sweep(300, 85, 0.32, 0.6)) * decay(0.32, 9)), (0, 0.9, band(noise(0.25), 150, 1700) * decay(0.25, 17)), (0, 0.35, modes([311, 466], [9, 11], [1, 0.8], 0.35))), 0.8)


@sound
def death():
    wave = mix((0, 1, strings(hz("D3"), 2.2, 0.02, 1.6, 900)), (0.25, 1, strings(hz("C3"), 2.0, 0.05, 1.6, 800)), (0.5, 1, strings(hz("A2"), 2.2, 0.05, 1.9, 700)), (0, 1.0, taiko(1, 48)), (0.5, 0.8, taiko(1, 42)))
    return peak(reverb(np.vstack([wave, wave]), 0.5, 1.8, 3000), 0.75)


@sound
def bones():
    out = []
    for _ in range(11):
        f = rng.uniform(380, 1500)
        out.append((rng.uniform(0, 0.42) ** 1.2, rng.uniform(0.4, 1), modes([f, f * 1.7, f * 2.6], [34, 44, 60], [1, 0.6, 0.4], 0.15)))
    out.append((0, 1.0, band(noise(0.2), 120, 900) * decay(0.2, 20)))
    return peak(mix(*out), 0.65)


@sound
def slam():
    return peak(mix((0, 1.4, taiko(1, 44)), (0, 0.9, band(noise(0.5), 60, 1300) * decay(0.5, 10)), (0.02, 0.4, band(noise(0.35), 1400, 5000) * decay(0.35, 18))), 0.9)


@sound
def rock_break():
    out = [(0, 1.4, taiko(1, 50)), (0, 1, band(noise(0.7), 90, 2200) * decay(0.7, 7))]
    for _ in range(16):
        s = rng.uniform(0.05, 0.12)
        out.append((rng.uniform(0.03, 0.75), rng.uniform(0.2, 0.7), band(noise(s), rng.uniform(150, 600), rng.uniform(900, 3200)) * decay(s, 45)))
    return peak(mix(*out), 0.9)


@sound
def crumble():
    out = []
    for k in range(20):
        s = rng.uniform(0.04, 0.1)
        out.append((k * 0.032 + rng.uniform(0, 0.02), 0.3 + 0.04 * k, band(noise(s), 200, 1900) * decay(s, 45)))
    return peak(mix(*out), 0.6)


@sound
def gate_open():
    out = [(0, 0.6, band(noise(0.95), 70, 380) * env(0.95, 0.1, 0.3))]
    for k in range(13):
        out.append((0.068 * k, rng.uniform(0.35, 0.6), modes(rng.uniform(600, 2600, 4), [28] * 4, [1, 0.7, 0.6, 0.4], 0.16)))
    out.append((0.9, 0.8, clang()[:20000]))
    return peak(mix(*out), 0.6)


@sound
def gate_close():
    return peak(mix((0, 1.3, taiko(1, 55)), (0, 1.0, clang()), (0.06, 0.5, clang())), 0.85)


def _chime(notes, gap, seconds=1.4):
    wave = mix(*[(gap * k, 0.8, bell(hz(n), seconds)) for k, n in enumerate(notes)])
    return reverb(np.vstack([wave, wave]), 0.45, 1.6, 7000)


@sound
def pickup():
    notes = ["D4", "F4", "A4", "D5", "E5", "A5"]
    wave = mix(*[(0.1 * k, 0.6, pluck(hz(n), 1.6, 0.8)) for k, n in enumerate(notes)], (0.5, 0.7, choir(hz("D4"), 2.0, 0.2, 1.2)), (0.5, 0.7, choir(hz("A4"), 2.0, 0.2, 1.2)),
               (0.5, 0.6, choir(hz("F#4"), 2.0, 0.25, 1.2)), (0.5, 0.7, bell(hz("D5"), 2.0)), (0.5, 0.6, brass(hz("D3"), 1.6)))
    return peak(reverb(np.vstack([wave, wave]), 0.4, 1.8, 6000), 0.75)


@sound
def ember():
    return peak(_chime(["A5", "D6", "F#6"], 0.065, 1.0), 0.5)


@sound
def heart():
    return peak(_chime(["F5", "A5"], 0.09, 0.8), 0.45)


@sound
def checkpoint():
    flame = band(noise(1.2), 180, 1700) * env(1.2, 0.1, 0.95)
    wave = mix((0, 0.8, flame), (0.1, 0.8, choir(hz("D4"), 2.2, 0.25, 1.4)), (0.1, 0.8, choir(hz("A3"), 2.2, 0.25, 1.4)), (0.15, 0.6, bell(hz("D5"), 2.0)), (0.3, 0.5, bell(hz("A5"), 1.8)))
    return peak(reverb(np.vstack([wave, wave]), 0.4, 1.8, 5000), 0.65)


@sound
def flame_on():
    """La fiamma prende: un soffio che sale e una nota calda."""
    breath = band(noise(0.7), 220, 2400) * env(0.7, 0.08, 0.5)
    wave = mix((0, 1, breath), (0, 0.5, np.sin(sweep(110, 260, 0.35)) * env(0.35, 0.04, 0.25)), (0.06, 0.5, choir(hz("A4"), 1.1, 0.12, 0.8)), (0.1, 0.35, bell(hz("D5"), 1.1)))
    return peak(reverb(np.vstack([wave, wave]), 0.3, 1.2, 5000), 0.5)


@sound
def flame_out():
    """La fiamma muore: uno sbuffo secco e il sibilo dello stoppino."""
    puff = band(noise(0.22), 120, 1500) * decay(0.22, 18)
    hiss = band(noise(0.8), 2600, 8500) * decay(0.8, 6.5)
    return peak(mix((0, 1.1, puff), (0, 0.6, np.sin(sweep(300, 80, 0.2, 0.5)) * decay(0.2, 16)), (0.05, 0.5, hiss)), 0.55)


def _air(seconds, low, high, swell):
    """Aria che corre: rumore con il centro che si muove, diverso a destra e a sinistra."""
    sides = []
    for side in range(2):
        dull, bright = band(noise(seconds), low, high * 0.5), band(noise(seconds), high * 0.4, high)
        x = np.linspace(0, 1, len(dull))
        flutter = 1 + 0.25 * np.sin(2 * np.pi * (5.3 + side) * x * seconds) * x
        sides.append((dull + bright * swell(x) * 0.6) * swell(x) * flutter)
    return np.vstack(sides)


@sound
def wind_warn():
    """Il vento prende la rincorsa: sale per un secondo, con un fischio lontano."""
    air = _air(1.15, 140, 1500, lambda x: np.clip(x / 0.85, 0, 1) ** 1.8 * np.clip((1 - x) / 0.12, 0, 1))
    whistle = np.sin(sweep(420, 760, 1.15))
    n = min(air.shape[1], len(whistle))
    x = np.linspace(0, 1, n)
    return peak(air[:, :n] + 0.05 * whistle[:n] * x ** 3 * np.clip((1 - x) / 0.12, 0, 1), 0.42)


@sound
def gust():
    """La raffica: arriva di colpo, spinge per poco più di un secondo e lascia una coda."""
    air = _air(1.9, 90, 3000, lambda x: np.clip(x / 0.06, 0, 1) * np.where(x < 0.6, 1.0, np.clip((1 - x) / 0.4, 0, 1) ** 1.8))
    return peak(air, 0.7)


@sound
def charge():
    x = time_axis(0.3)
    return peak(modes([1480, 2220, 2960], [10, 12, 15], [1, 0.6, 0.4], 0.3) + 0.3 * np.sin(sweep(500, 1500, 0.3)) * env(0.3, 0.15, 0.1)[:len(x)], 0.35)


@sound
def dart():
    """Il dardo parte: uno strappo d'aria e una scintilla di vetro."""
    rush = band(noise(0.3), 700, 5200) * env(0.3, 0.02, 0.26)
    glass = modes([1175, 1760, 2637], [9, 12, 16], [1, 0.6, 0.35], 0.4)
    return peak(mix((0, 0.8, rush), (0, 0.5, np.sin(sweep(900, 320, 0.18)) * decay(0.18, 15)), (0.01, 0.55, glass)), 0.45)


@sound
def lume():
    """Il lume si alza: tre note che salgono su un respiro di coro."""
    notes = mix(*[(0.07 * k, 0.7, bell(hz(n), 1.6)) for k, n in enumerate(("D5", "A5", "E6"))],
                (0, 0.6, choir(hz("A4"), 1.6, 0.2, 1.1)), (0, 0.4, band(noise(0.6), 400, 2600) * env(0.6, 0.2, 0.4)))
    return peak(reverb(np.vstack([notes, notes]), 0.45, 1.8, 6500), 0.5)


@sound
def reveal():
    """La pietra nascosta si ricompone: granelli che si rincorrono e un fondo che si posa."""
    grains = [(0.05 * k + rng.uniform(0, 0.02), 0.45, bell(hz(n), 0.7)) for k, n in enumerate(("A5", "D6", "E6", "A6", "F6", "D6"))]
    low = np.sin(sweep(90, 147, 0.5)) * env(0.5, 0.2, 0.3)
    wave = mix(*grains, (0.1, 0.7, low), (0, 0.5, choir(hz("D4"), 1.4, 0.3, 0.9)))
    return peak(reverb(np.vstack([wave, wave]), 0.45, 1.6, 7000), 0.42)


def _toll(note, seconds, weight, wet, level):
    """Una campana della città: due bronzi appena scordati, il colpo del batacchio e il fondo."""
    wave = mix((0, 1.0, bell(hz(note), seconds)), (0, 0.5, bell(hz(note) * 1.003, seconds)), (0, weight, sub(hz(note) / 2, 1.2, 0.01, 0.9)),
               (0, 0.25, band(noise(0.08), 900, 5200) * decay(0.08, 40)))
    return peak(reverb(np.vstack([wave, wave]), wet, 2.6, 5000), level)


@sound
def bell_gold():
    return _toll("A4", 4.0, 0.25, 0.35, 0.7)


@sound
def bell_azure():
    return _toll("E4", 4.4, 0.35, 0.35, 0.75)


@sound
def bell_red():
    return _toll("A3", 5.0, 0.5, 0.4, 0.8)


@sound
def bell_dull():
    """La campana imbavagliata: un tonfo di stoffa su bronzo, che muore subito."""
    return peak(mix((0, 1, bell(hz("A3"), 0.5) * decay(0.5, 14)), (0, 0.9, band(noise(0.2), 80, 600) * decay(0.2, 26))), 0.5)


def _flow(rising):
    """L'acqua che si muove: un soffio basso che si apre salendo e si chiude scendendo, con i gorgoglii."""
    seconds = 3.4
    way = time_axis(seconds) / seconds
    way = way if rising else 1 - way
    low, high = band(noise(seconds), 60, 420), band(noise(seconds), 380, 1900)
    parts = [(0, 1.0, (low * 1.2 + high * (0.15 + 0.6 * way)) * env(seconds, 0.35, 0.9))]
    for _ in range(26):
        at, f = rng.uniform(0.1, seconds - 0.35), rng.uniform(180, 520)
        parts.append((at, rng.uniform(0.1, 0.35), np.sin(sweep(f, f * rng.uniform(1.5, 2.2), 0.09)) * env(0.09, 0.01, 0.05)))
    return peak(mix(*parts), 0.55)


@sound
def water_up():
    return _flow(True)


@sound
def water_down():
    return _flow(False)


@sound
def splash():
    wave = mix((0, 1, band(noise(0.7), 250, 3200) * decay(0.7, 7)), (0, 0.8, np.sin(sweep(300, 90, 0.25)) * decay(0.25, 10)),
               (0.12, 0.5, band(noise(0.5), 700, 5000) * decay(0.5, 9)))
    return peak(reverb(np.vstack([wave, wave]), 0.15, 1.2, 5000), 0.6)


@sound
def bubbles():
    wave = mix(*[(0.05 * k, 0.6, np.sin(sweep(260 + 60 * (k % 5), 620 + 90 * (k % 4), 0.08)) * env(0.08, 0.01, 0.05)) for k in range(16)])
    return peak(reverb(np.vstack([wave, wave]), 0.15, 1.2, 5000), 0.5)


def _voice(syllables, buzz=1.0):
    """Una voce buffa: un ronzio filtrato su due formanti. Ogni sillaba è (inizio, durata, da, a, formanti)."""
    parts = []
    for at, seconds, f0, f1, (low, high) in syllables:
        phase = sweep(f0, f1, seconds)
        saw = sum(np.sin(phase * k) / k for k in range(1, 18)) + buzz * 0.12 * noise(seconds)
        parts.append((at, 1.0, (band(saw, low * 0.8, low * 1.25) * 1.2 + band(saw, high * 0.85, high * 1.18)) * env(seconds, 0.012, seconds * 0.45)))
    return mix(*parts)


@sound
def goblin_laugh():
    wave = _voice([(0.0, 0.10, 420, 520, (800, 2100)), (0.13, 0.10, 460, 560, (800, 2100)), (0.26, 0.10, 500, 600, (850, 2200)), (0.39, 0.20, 560, 380, (700, 1900))])
    return peak(reverb(np.vstack([wave, wave]), 0.12, 1.2, 5000), 0.55)


@sound
def goblin_cry():
    wave = _voice([(0.0, 0.42, 900, 340, (900, 2300))])
    return peak(reverb(np.vstack([wave, wave]), 0.12, 1.2, 5000), 0.55)


@sound
def orc_growl():
    wave = mix((0, 1, _voice([(0.0, 0.75, 105, 62, (320, 900))], 2.5)), (0, 0.6, band(noise(0.75), 60, 260) * env(0.75, 0.08, 0.4)))
    return peak(reverb(np.vstack([wave, wave]), 0.15, 1.6, 4000), 0.75)


@sound
def fuse():
    """La miccia: uno sfrigolio che non sta fermo."""
    s = 1.3
    flicker = np.interp(time_axis(s), np.linspace(0, s, 60), rng.uniform(0.35, 1.0, 60))
    return peak(band(noise(s), 2600, 9000) * flicker * env(s, 0.03, 0.25), 0.3)


@sound
def blast():
    wave = mix((0, 1.2, np.sin(sweep(150, 34, 0.7, 0.4)) * decay(0.7, 6)), (0, 1.0, band(noise(0.9), 60, 1500) * decay(0.9, 7)),
               (0, 0.6, band(noise(0.12), 1500, 8000) * decay(0.12, 30)))
    return peak(reverb(np.vstack([wave, wave]), 0.25, 1.6, 3500), 0.85)


@sound
def chain_break():
    """Un anello che cede, poi la catena che cade."""
    parts = [(0, 1.0, clang()), (0, 0.8, np.sin(sweep(180, 60, 0.3, 0.5)) * decay(0.3, 12))]
    for k in range(9):
        parts.append((0.16 + 0.07 * k + rng.uniform(0, 0.03), 0.5 / (1 + 0.2 * k), modes(rng.uniform(600, 2600, 4), [20] * 4, [1, 0.8, 0.5, 0.4], 0.28)))
    wave = mix(*parts)
    return peak(reverb(np.vstack([wave, wave]), 0.3, 2.0, 5000), 0.75)


@sound
def bell_great():
    """La campana grande: la prima ora dopo cent'anni. Un la profondissimo, con i bronzi della città sopra."""
    wave = mix((0, 1.0, bell(hz("A2"), 9.0)), (0, 0.6, bell(hz("A2") * 1.004, 9.0)), (0, 0.9, sub(hz("A1"), 3.5, 0.01, 2.5)), (0.02, 0.22, bell(hz("E4"), 6.0)),
               (0.03, 0.16, bell(hz("A4"), 5.0)), (0, 0.35, band(noise(0.14), 300, 3000) * decay(0.14, 26)))
    return peak(reverb(np.vstack([wave, wave]), 0.55, 4.5, 4000), 0.9)


@sound
def orb():
    wave = np.sin(sweep(260, 620, 0.45) + 2.2 * np.sin(sweep(90, 40, 0.45))) * env(0.45, 0.06, 0.3)
    return peak(mix((0, 1, wave), (0, 0.6, band(noise(0.45), 500, 2600) * env(0.45, 0.1, 0.3))), 0.45)


@sound
def orb_pop():
    return peak(mix((0, 1, band(noise(0.3), 250, 3500) * decay(0.3, 16)), (0, 0.8, np.sin(sweep(700, 140, 0.2)) * decay(0.2, 14))), 0.5)


@sound
def leap():
    return peak(mix((0, 1, band(noise(0.3), 400, 2600) * env(0.3, 0.12, 0.15)), (0, 0.4, modes([620, 930], [18, 22], [1, 0.7], 0.2))), 0.45)


@sound
def roar():
    s = 2.1
    x = time_axis(s)
    growl = np.sin(sweep(95, 46, s, 0.8) + 3.5 * np.sin(2 * np.pi * 31 * x) + 1.5 * np.sin(2 * np.pi * 73 * x))
    wave = band(growl + 0.7 * band(noise(s), 80, 1000) * (0.6 + 0.4 * np.sin(2 * np.pi * 27 * x)), 40, 1500) * env(s, 0.14, 1.3)
    return peak(reverb(np.vstack([wave, wave]), 0.6, 2.0, 2500), 0.9)


@sound
def wave():
    s = 1.0
    return peak(mix((0, 1.2, taiko(1, 40)), (0, 1, band(noise(s), 60, 800) * env(s, 0.05, 0.8))), 0.7)


@sound
def ui_move():
    return peak(pluck(hz("A4"), 0.25, 0.4), 0.25)


@sound
def ui_accept():
    wave = mix((0, 1, pluck(hz("D4"), 0.7, 0.6)), (0.06, 1, pluck(hz("A4"), 0.7, 0.6)))
    return peak(wave, 0.4)


@sound
def victory():
    wave = mix(*[(0, 0.7, brass(hz(n), 2.6)) for n in ("D3", "A3", "D4", "F#4")], *[(0.5, 0.8, choir(hz(n), 3.2, 0.4, 2.0)) for n in ("D4", "A4", "F#4")], (0, 1.2, taiko(1, 46)), (0.5, 1.0, bell(hz("D4"), 3.5)))
    return peak(reverb(np.vstack([wave, wave]), 0.6, 2.6, 5000), 0.85)


# ---------------------------------------------------------------- l'arena

def _wide(wave, wet, seconds=1.8, bright=4000):
    return reverb(np.vstack([wave, wave]), wet, seconds, bright)


def _dirty(x, drive=3.0):
    """Una voce che graffia."""
    return np.tanh(x / (np.abs(x).max() + 1e-9) * drive)


def _beast(seconds, f0, f1, rough, attack, release):
    """La gola del Divoratore: due corde basse che battono fra loro, aria e ghiaia."""
    x = time_axis(seconds)
    wobble = 1 + 0.05 * np.sin(2 * np.pi * 5.3 * x) + 0.03 * np.sin(2 * np.pi * 11 * x)
    a = np.cumsum(np.gradient(sweep(f0, f1, seconds, 0.8)) * wobble)
    throat = sum(np.sin(a * k + 0.6 * k) / k ** 0.7 for k in range(1, 22)) + sum(np.sin(a * 0.503 * k) / k ** 0.8 for k in range(1, 26))
    gravel = band(noise(seconds), 90, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * rough * x)) ** 2
    shape = band(throat, 60, 420) + 1.3 * band(throat, 420, 780) + 0.8 * band(throat, 1100, 1700)
    return _dirty(shape / np.abs(shape).max() + 0.55 * gravel / np.abs(gravel).max(), 2.6) * env(seconds, attack, release)


@sound
def arena_roar():
    s = 2.4
    wave = mix((0, 1.0, _beast(s, 78, 41, 29, 0.10, 1.5)), (0, 0.55, _beast(s, 156, 70, 37, 0.16, 1.3)), (0, 0.5, sub(38, s, 0.1, 1.4)))
    return peak(_wide(wave, 0.5, 2.6, 2600), 0.95)


@sound
def arena_growl():
    s = 0.8
    return peak(_wide(mix((0, 1, _beast(s, 62, 92, 24, 0.12, 0.35)), (0, 0.4, sub(44, s, 0.1, 0.4))), 0.25, 1.4, 2400), 0.7)


@sound
def arena_quake():
    s = 1.5
    boom = np.sin(sweep(120, 27, s, 0.35)) * decay(s, 3.2)
    crash = band(noise(s), 40, 2600) * decay(s, 5.5)
    rocks = mix(*[(0.05 + 0.7 * rng.uniform(0, 1) ** 1.5, rng.uniform(0.15, 0.6), band(noise(0.16), 200, 2400) * decay(0.16, 32)) for _ in range(20)])
    return peak(_wide(_dirty(mix((0, 1.5, boom), (0, 0.9, crash), (0, 0.7, band(noise(0.1), 900, 7000) * decay(0.1, 34)), (0, 0.8, rocks)), 2.2), 0.3, 2.0, 3200), 0.95)


@sound
def arena_slash():
    s = 0.26
    x = noise(s)
    air = band(x, 900, 6500) * np.sin(np.pi * np.linspace(0, 1, len(x)) ** 0.55) ** 3
    ring = modes([2150, 3240, 4710], [16, 20, 26], [1, 0.7, 0.4], s) * env(s, 0.03, 0.18)
    return peak(mix((0, 1, air), (0.03, 0.22, ring)), 0.5)


@sound
def arena_scythe():
    s = 0.6
    x = noise(s)
    shape = np.sin(np.pi * np.linspace(0, 1, len(x)) ** 1.1) ** 2.5
    return peak(_wide(mix((0, 1.2, band(x, 110, 1300) * shape), (0, 0.5, band(x, 1800, 5200) * shape ** 2), (0, 0.5, np.sin(sweep(90, 190, s)) * shape)), 0.2, 1.2), 0.75)


@sound
def arena_dash():
    s = 0.26
    x = noise(s)
    return peak(mix((0, 1, band(x, 500, 5200) * env(s, 0.02, 0.22)), (0, 0.35, np.sin(sweep(900, 260, s)) * env(s, 0.01, 0.2))), 0.42)


@sound
def arena_perfect():
    notes = [(0, "A5"), (0.05, "D6"), (0.10, "F6")]
    wave = mix((0, 0.5, np.sin(sweep(300, 1500, 0.22)) * env(0.22, 0.08, 0.1)), *[(d, 0.7, bell(hz(n), 1.4)) for d, n in notes], (0, 0.6, band(noise(0.4), 3000, 9000) * env(0.4, 0.15, 0.2)))
    return peak(_wide(wave, 0.45, 2.0, 7000), 0.6)


@sound
def arena_ready():
    wave = mix(*[(0.055 * k, 0.6, pluck(hz(n), 1.0, 0.8)) for k, n in enumerate(("D4", "A4", "D5", "F5", "A5"))], (0, 0.5, np.sin(sweep(110, 440, 0.4)) * env(0.4, 0.2, 0.2)), (0.2, 0.7, bell(hz("D5"), 1.6)))
    return peak(_wide(wave, 0.4, 1.8, 6500), 0.7)


@sound
def arena_fury():
    s = 1.0
    x = noise(s)
    rise = np.linspace(0, 1, len(x)) ** 2
    wave = mix((0, 1.0, _dirty(sum(np.sin(sweep(55 * k, 220 * k, s, 1.4)) / k for k in range(1, 9)), 2) * rise), (0, 0.9, band(x, 400, 6000) * rise), (0, 0.8, choir(hz("D4"), s, 0.4, 0.2)), (0, 0.8, choir(hz("A4"), s, 0.5, 0.2)), (0, 0.9, taiko(1, 50)))
    return peak(_wide(wave, 0.35, 1.8, 5500), 0.85)


@sound
def arena_raise():
    s = 1.2
    dig = mix(*[(rng.uniform(0, 0.8), rng.uniform(0.3, 0.8), band(noise(0.2), 120, 1500) * decay(0.2, 22)) for _ in range(16)])
    moan = choir(hz("D3"), s, 0.3, 0.6) + choir(hz("D#3"), s, 0.4, 0.6)
    return peak(_wide(mix((0, 1, dig), (0, 1.3, moan), (0, 0.8, sub(48, s, 0.2, 0.6))), 0.5, 2.2, 2600), 0.75)


@sound
def arena_rise():
    s = 1.9
    x = noise(s)
    rise = np.linspace(0, 1, len(x)) ** 1.6
    voices = mix(*[(0, 0.9, choir(hz(n), s, 1.0, 0.15)) for n in ("D3", "A3", "D4", "F#4", "A4")])
    wave = mix((0, 1.1, voices * rise[:len(voices)] if len(voices) <= len(rise) else voices[:len(rise)] * rise), (0, 0.8, band(x, 300, 7000) * rise ** 1.5), (0, 0.7, np.sin(sweep(60, 720, s, 1.3)) * rise))
    return peak(_wide(wave, 0.4, 2.0, 6000), 0.85)


# ---------------------------------------------------------------- musiche

#: Il tema: (battito, nota, durata). Otto battute di 4/4.
THEME = [(0, "D4", 3), (3, "A4", 1), (4, "F4", 2.5), (6.5, "E4", 1.5), (8, "D4", 2), (10, "C4", 1), (11, "D4", 1), (12, "A3", 4),
         (16, "A#3", 2), (18, "D4", 1), (19, "F4", 1), (20, "A4", 2.5), (22.5, "G4", 1.5), (24, "F4", 2), (26, "E4", 2), (28, "D4", 4)]
CHORDS = [("D", ("D3", "A3", "F4")), ("A#", ("A#2", "F3", "D4")), ("F", ("F3", "C4", "A4")), ("A", ("A2", "E3", "C#4")),
          ("G", ("G2", "D3", "A#3")), ("F", ("F3", "C4", "A4")), ("A#", ("A#2", "F3", "D4")), ("D", ("D3", "A3", "F4"))]


def up(note, octaves=1):
    return note[:-1] + str(int(note[-1]) + octaves)


@sound
def surface():
    """Il bosco: arpa che cammina, archi larghi, il tema al flauto nella seconda metà."""
    tr = Track(84, 64)
    for bar in range(16):
        root, notes = CHORDS[bar % 8]
        at = bar * 4
        for k, n in enumerate(notes):
            tr.add(at, strings(hz(n), 4 * tr.beat + 1.2, 0.9, 1.2, 1300), 0.30, -0.4 + 0.4 * k)
        tr.add(at, sub(hz(root + "2"), 3.7 * tr.beat, 0.05, 0.8), 0.34)
        run = [notes[0], notes[1], notes[2], up(notes[0]), up(notes[1]), up(notes[0]), notes[2], notes[1]]
        for k, n in enumerate(run):
            tr.add(at + k * 0.5, pluck(hz(n), 1.7, 0.45), 0.24 if k % 4 else 0.3, 0.5 if k % 2 else -0.3)
        if bar >= 8:
            tr.add(at, taiko(0.6, 52), 0.35)
            tr.add(at + 2.5, taiko(0.4, 60), 0.25, 0.3)
    for at, n, long in THEME:
        tr.add(32 + at, flute(hz(up(n)), long * tr.beat + 0.1), 0.30, 0.15)
        tr.add(at + 32, strings(hz(n), long * tr.beat + 0.3, 0.15, 0.4, 2200), 0.18, -0.2)
    return tr.finish(0.5, 3.2, 4500, 0.11)


@sound
def dungeon():
    """La cripta: un bordone, gocce, campane lontane e un coro che accenna il tema."""
    tr = Track(56, 48)
    for bar in range(12):
        at = bar * 4
        root = ("D", "D", "A#", "A", "D", "D", "G", "A", "D", "D#", "D", "A")[bar]
        tr.add(at, strings(hz(root + "2"), 4 * tr.beat + 2, 1.6, 2, 420), 0.55, -0.2)
        tr.add(at, sub(hz(root + "1") if hz(root + "1") > 40 else hz(root + "2"), 4 * tr.beat, 0.8, 1.6), 0.32)
        if bar % 2 == 0:
            tr.add(at + 1, bell(hz(("D4", "A3", "F4", "E4", "C4", "D4")[bar // 2]), 5), 0.32, 0.5 if bar % 4 else -0.5)
        for _ in range(2):
            n = ("D6", "F6", "A6", "A#5", "E6")[rng.integers(5)]
            tr.add(at + rng.uniform(0, 4), pluck(hz(n), 0.8, 0.9), 0.10, rng.uniform(-0.8, 0.8))
        if bar % 4 == 3:
            tr.add(at + 2, taiko(0.7, 42), 0.5)
    for at, n, long in THEME[:8]:
        tr.add(24 + at, choir(hz(n), long * tr.beat + 0.8, 0.5, 0.9), 0.34, 0.1)
    return tr.finish(0.9, 4.2, 3000, 0.10)


@sound
def boss():
    """Il Re: tamburi in corsa, archi ostinati, ottoni sul tema."""
    tr = Track(138, 64)
    roots = ["D", "D", "A#", "A#", "G", "G", "A", "A", "D", "D", "F", "F", "G", "D#", "A", "A"]
    for bar in range(16):
        at, root = bar * 4, roots[bar]
        low = root + "2"
        third = {"D": "F3", "A#": "D3", "G": "A#2", "A": "C#3", "F": "A3", "D#": "G3"}[root]
        for k in range(8):
            n = (low, low, up(low), low, third, low, up(low), third)[k]
            tr.add(at + k * 0.5, strings(hz(n), 0.22, 0.01, 0.08, 2600), 1.05 if k % 4 == 0 else 0.75, -0.35)
            tr.add(at + k * 0.5, tick(), 0.12 if k % 2 else 0.05, 0.5)
        tr.add(at, sub(hz(low), 3.8 * tr.beat, 0.01, 0.3), 0.36)
        for b, g in ((0, 1.0), (1.5, 0.6), (2, 0.8), (3, 0.6), (3.5, 0.75)):
            tr.add(at + b, taiko(g, 52 if b in (0, 2) else 68), 0.62, 0.2 if b % 1 else -0.1)
        if bar % 4 == 3:
            for k in range(4):
                tr.add(at + 3 + k * 0.25, taiko(0.5 + 0.12 * k, 80), 0.5, 0.4)
        for n in (third, up(low)):
            tr.add(at, choir(hz(up(n)), 4 * tr.beat, 0.12, 0.4), 0.22, 0.3)
    for at, n, long in THEME:
        for d, g in ((0, 0.42), (-1, 0.36)):
            tr.add(at + 32, brass(hz(up(n, d)), long * tr.beat), g, 0.15)
    for at, n in ((0, "D3"), (2, "F3"), (4, "E3"), (8, "D3"), (10, "F3"), (12, "A3"), (16, "G3"), (20, "D3"), (24, "A3"), (26, "C#4"), (28, "A3")):
        tr.add(at, brass(hz(n), 1.8 * tr.beat), 0.42, 0.1)
    return tr.finish(0.32, 2.2, 5000, 0.15)


@sound
def city():
    """La città sommersa: il tema del regno, lento, su vetri che gocciolano e campane lontane."""
    tr = Track(66, 64)
    tolls = ("A4", "E4", "A3")
    for bar in range(16):
        root, notes = CHORDS[bar % 8]
        at = bar * 4
        for k, n in enumerate(notes):
            tr.add(at, strings(hz(n), 4 * tr.beat + 2, 1.6, 2.0, 760), 0.30, -0.45 + 0.45 * k)
        tr.add(at, sub(hz(root + "2"), 4 * tr.beat, 0.6, 1.4), 0.30)
        for k, n in enumerate((notes[0], notes[2], notes[1], notes[2], notes[0], notes[1])):
            tr.add(at + k * 0.66 + (0.02 if k % 2 else 0), pluck(hz(up(n)), 1.9, 0.75), 0.13 if k % 3 else 0.18, 0.6 if k % 2 else -0.6)
        if bar % 3 == 1:
            tr.add(at + 2, bell(hz(tolls[bar // 3 % 3]), 6), 0.20, 0.7 if bar % 2 else -0.7)
        if bar % 4 == 2:
            tr.add(at + 1.5, pluck(hz("D6"), 1.2, 0.95), 0.10, 0.3)
            tr.add(at + 1.83, pluck(hz("A6"), 1.2, 0.95), 0.08, 0.4)
    for at, n, long in THEME:
        tr.add(at + 32, flute(hz(up(n)), long * tr.beat + 0.1), 0.22, 0.1)
        tr.add(at + 32, choir(hz(n), long * tr.beat + 0.8, 0.45, 0.9), 0.20, -0.15)
    return tr.finish(0.85, 4.2, 3800, 0.105)


@sound
def ringer():
    """Il Campanaro: i tamburi del Re, con i rintocchi sul primo tempo."""
    tr = Track(132, 64)
    roots = ["D", "D", "F", "A", "D", "D", "A#", "A", "G", "G", "D", "D", "A#", "F", "A", "A"]
    thirds = {"D": "F3", "A#": "D3", "G": "A#2", "A": "C#3", "F": "A3"}
    for bar in range(16):
        at, root = bar * 4, roots[bar]
        low, third = root + "2", thirds[root]
        for k in range(8):
            n = (low, third, low, up(low), low, third, up(low), third)[k]
            tr.add(at + k * 0.5, strings(hz(n), 0.2, 0.01, 0.08, 2300), 1.0 if k % 4 == 0 else 0.68, -0.35)
        tr.add(at, sub(hz(low), 3.8 * tr.beat, 0.01, 0.3), 0.36)
        for b, g in ((0, 1.1), (0.75, 0.55), (1.5, 0.75), (2, 0.95), (3, 0.6), (3.5, 0.8)):
            tr.add(at + b, taiko(g, 46 if b in (0, 2) else 64), 0.64, 0.2 if b % 1 else -0.1)
        tr.add(at, bell(hz(up(low, 1 if bar % 2 else 2)), 3.2), 0.34 if bar % 2 == 0 else 0.22, 0.4 if bar % 4 else -0.4)
        if bar % 4 == 3:
            for k in range(4):
                tr.add(at + 3 + k * 0.25, taiko(0.5 + 0.12 * k, 84), 0.5, 0.4)
        tr.add(at, choir(hz(up(third)), 4 * tr.beat, 0.12, 0.4), 0.18, 0.3)
    for at, n, long in THEME:
        tr.add(at + 32, brass(hz(n), long * tr.beat), 0.46, 0.1)
        tr.add(at + 32, brass(hz(up(n, -1)), long * tr.beat), 0.32, -0.1)
    return tr.finish(0.36, 2.4, 4800, 0.15)


@sound
def arena():
    """Il Divoratore: corde sporche che galoppano, tamburi doppi, coro che martella e il tema del regno rovesciato in battaglia."""
    tr = Track(158, 96)
    roots = ["D", "D", "D#", "D", "A#", "A", "D", "D", "G", "G", "D", "D", "D#", "D#", "A", "A", "D", "F", "G", "A#", "D", "C", "A#", "A"]
    fifth = {"D": "A2", "D#": "A#2", "A#": "F3", "A": "E3", "G": "D3", "F": "C3", "C": "G2"}

    def chug(note, long, open_string=False):
        f = hz(note)
        x = time_axis(long)
        saw = sum(np.sin(2 * np.pi * f * k * x * (1 + d)) / k for k in range(1, 16) for d in (-0.003, 0.003))
        return band(_dirty(saw * (1 if open_string else np.exp(-x * 16)), 5.0), 70, 2600 if open_string else 1500) * env(long, 0.004, 0.06) * 0.5

    for bar in range(24):
        at, root = bar * 4, roots[bar]
        low = root + "2" if root in ("D", "D#", "C", "F") else root + "1"
        low = low if hz(low) > 50 else up(low)
        gallop = (0, 0.5, 0.75, 1, 1.5, 1.75, 2, 2.5, 2.75, 3, 3.25, 3.5, 3.75)
        for k, b in enumerate(gallop):
            tr.add(at + b, chug(low, 0.5 * tr.beat if b in (0, 1, 2, 3) else 0.24 * tr.beat), 0.62 if b in (0, 2) else 0.48, -0.3 if k % 2 else 0.3)
        for n in (low, fifth[root]):
            tr.add(at, chug(n, 1.6 * tr.beat, True), 0.24, -0.45 if n == low else 0.45)
        tr.add(at, sub(hz(low), 3.7 * tr.beat, 0.01, 0.3), 0.38)
        for b, g in ((0, 1.15), (0.5, 0.5), (0.75, 0.55), (1, 0.9), (1.75, 0.55), (2, 1.05), (2.5, 0.55), (3, 0.95), (3.5, 0.6), (3.75, 0.65)):
            tr.add(at + b, taiko(g, 48 if b in (0, 2) else 66), 0.58, 0.25 if b % 1 else -0.1)
        for b in (1, 3):
            tr.add(at + b, band(noise(0.22), 350, 6500) * decay(0.22, 20), 0.34, 0.05)
        for k in range(8):
            tr.add(at + k * 0.5, tick(), 0.13 if k % 2 else 0.07, 0.55)
        if bar % 4 == 3:
            for k in range(8):
                tr.add(at + 2 + k * 0.25, taiko(0.45 + 0.08 * k, 92 - 5 * k), 0.5, 0.5 - 0.14 * k)
        # Il coro grida sui tempi forti.
        chant = (0, 1.5, 3) if bar % 2 == 0 else (0, 1, 2, 3)
        for b in chant:
            for n in (up(low, 2), up(fifth[root], 1)):
                tr.add(at + b, choir(hz(n), 0.62 * tr.beat, 0.02, 0.12), 0.26, 0.3 if b % 2 else -0.3)
        if bar % 8 == 0:
            tr.add(at, bell(hz(up(low, 1)), 3.0), 0.30, 0.4)
    # Archi acuti che corrono nella parte centrale, poi il tema negli ottoni.
    runs = {"G": ("G4", "A#4", "D5", "A#4"), "D": ("D5", "A4", "F4", "A4"), "D#": ("D#5", "A#4", "G4", "A#4"), "A": ("E5", "C#5", "A4", "C#5")}
    for bar in range(8, 16):
        for k in range(16):
            tr.add(bar * 4 + k * 0.25, strings(hz(runs[roots[bar]][k % 4]), 0.13, 0.005, 0.05, 4200), 0.42 if k % 4 == 0 else 0.30, 0.35)
    for at, n, long in THEME:
        for d, g in ((0, 0.46), (-1, 0.40)):
            tr.add(at + 64, brass(hz(up(n, d)), long * tr.beat), g, 0.15)
        tr.add(at + 64, choir(hz(up(n)), long * tr.beat, 0.06, 0.3), 0.26, -0.2)
    for at, n in ((0, "D3"), (3, "F3"), (4, "D#3"), (8, "D#3"), (11, "D3"), (16, "A#3"), (20, "A3"), (24, "D4"), (27, "C4"), (28, "A3")):
        tr.add(at, brass(hz(n), 1.4 * tr.beat), 0.46, 0.1)
    return tr.finish(0.24, 1.9, 5600, 0.16)


@sound
def title():
    """Il titolo: quasi solo il tema, al coro, sopra un accordo che respira."""
    tr = Track(60, 32)
    for bar in range(8):
        root, notes = CHORDS[bar]
        for k, n in enumerate(notes):
            tr.add(bar * 4, strings(hz(n), 4 * tr.beat + 2, 1.6, 2, 1000), 0.34, -0.4 + 0.4 * k)
        tr.add(bar * 4, sub(hz(root + "2"), 4 * tr.beat, 0.5, 1.4), 0.3)
        tr.add(bar * 4 + 2, pluck(hz(up(notes[2])), 2.4, 0.3), 0.16, 0.5)
        tr.add(bar * 4 + 3, pluck(hz(up(notes[1])), 2.4, 0.3), 0.14, -0.5)
    for at, n, long in THEME:
        tr.add(at, choir(hz(n), long * tr.beat + 0.7, 0.35, 0.8), 0.4, 0)
    return tr.finish(0.8, 4.0, 4200, 0.11)


@sound
def ending():
    """Il finale: lo stesso tema in maggiore. Il sole può tramontare."""
    major = {"F": "F#", "C": "C#", "A#": "B"}
    lift = lambda n: major.get(n[:-1], n[:-1]) + n[-1]
    chords = [("D", ("D3", "A3", "F#4")), ("G", ("G2", "D3", "B3")), ("D", ("D3", "A3", "F#4")), ("A", ("A2", "E3", "C#4")),
              ("B", ("B2", "F#3", "D4")), ("G", ("G2", "D3", "B3")), ("A", ("A2", "E3", "C#4")), ("D", ("D3", "A3", "F#4"))]
    tr = Track(66, 64)
    for bar in range(16):
        root, notes = chords[bar % 8]
        at = bar * 4
        for k, n in enumerate(notes):
            tr.add(at, strings(hz(n), 4 * tr.beat + 1.6, 1.0, 1.6, 1500), 0.32, -0.4 + 0.4 * k)
        tr.add(at, sub(hz(root + "2"), 3.8 * tr.beat, 0.1, 1.0), 0.32)
        for k, n in enumerate((notes[0], notes[1], notes[2], up(notes[1]), notes[2], notes[1])):
            tr.add(at + k * 0.66, pluck(hz(n), 2.0, 0.4), 0.2, 0.4 if k % 2 else -0.4)
    for at, n, long in THEME:
        n = lift(n)
        tr.add(at, flute(hz(up(n)), long * tr.beat + 0.1), 0.26, 0.1)
        tr.add(at + 32, choir(hz(n), long * tr.beat + 0.7, 0.25, 0.7), 0.36, -0.1)
        tr.add(at + 32, strings(hz(up(n)), long * tr.beat + 0.4, 0.2, 0.5, 2600), 0.2, 0.2)
    return tr.finish(0.6, 3.6, 4800, 0.12)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if names == ["--list"]:
    print("NOMI " + " ".join(SOUNDS))
else:
    for name in names or SOUNDS:
        rng.bit_generator.state = np.random.default_rng(sum(map(ord, name))).bit_generator.state
        save(name, SOUNDS[name]())

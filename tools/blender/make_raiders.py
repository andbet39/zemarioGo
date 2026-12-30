"""I predoni della città: due goblin e tre orchi sullo scheletro KayKit.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_raiders.py -- [predoni]
Tutti insieme, con importazione in Godot: tools/blender/build.sh
Lo stesso corpo veste più mostri: cambiano attrezzi, copricapo e colori, così si distinguono dalla sagoma.
"""
import contextlib
import io
import math
import random
import sys
from pathlib import Path
from types import SimpleNamespace

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sculpt_kit import *  # noqa: E402,F403

ROOT = Path(__file__).resolve().parents[2]
KNIGHT = ROOT / "KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"
OUT = ROOT / "assets/raiders"
PIECES = {}

PINK = srgb('ac675a')
DARK = srgb('201829')
HAIR = srgb('2b2440')
KELP = srgb('3f7a55')
ROPE = srgb('c6a570')
BRASS = srgb('d49742')
BRASS_DARK = srgb('885432')
GLASS = srgb('58c7c9')
CORAL = srgb('e8664f')
WOOD = srgb('8a5a42')
WOOL = srgb('a9744f')
IRON = srgb('5e6479')
IRON_LIGHT = srgb('9ea6b8')
RUST = srgb('8f4f39')
TOOTH = srgb('eedfb9')
SAIL = srgb('d8c5a4')
WHITE = srgb('dfe7d8')
BOMB = srgb('30324a')
STRAW = srgb('c79a5a')
STRAW_DARK = srgb('8d6239')
BELL = srgb('6f8f7c')
BELL_DARK = srgb('3c5a58')


def palette(**colors):
    return SimpleNamespace(**{name: srgb(value) for name, value in colors.items()})


THIEF = palette(skin='839a45', skin_dark='4b6a33', skin_light='a9b84e', leather='7a4a34', leather_dark='4c2d2c', leather_light='a56b45',
                cloth='3f7f86', cloth_dark='23495e')
BOMBER = palette(skin='a09a45', skin_dark='66602f', skin_light='c4b957', leather='4d4457', leather_dark='2f2839', leather_light='75677a',
                 cloth='b2473a', cloth_dark='6d2838')
ANCHOR = palette(skin='5f8a76', skin_dark='31504f', skin_light='93b393', leather='6e4335', leather_dark='432829', leather_light='9a6343', loin='b23b3f')
CHARGER = palette(skin='8a7a58', skin_dark='4c3d3d', skin_light='b8a37c', leather='56485a', leather_dark='33293b', leather_light='7d6b7c', loin='d0902f')
RINGER = palette(skin='68739a', skin_dark='33365a', skin_light='a0a9c8', leather='5b3d4d', leather_dark='352338', leather_light='8c6272', loin='6b3f92')


def piece(function):
    PIECES[function.__name__] = function
    return function


# ---------------------------------------------------------------- goblin

def goblin_arm_w(p):
    """Pesi del braccio: spalla, avambraccio, mano."""
    a = smooth((abs(p.x) - 0.394) / 0.12)
    b = smooth((abs(p.x) - 0.69) / 0.06)
    return {'upperarm.l': 1 - a, 'lowerarm.l': a * (1 - b), 'hand.l': a * b}


def leg_w(p):
    """Pesi della gamba: coscia, stinco, piede."""
    a = smooth((0.36 - p.z) / 0.12)
    b = smooth((0.19 - p.z) / 0.08)
    return {'upperleg.l': 1 - a, 'lowerleg.l': a * (1 - b), 'foot.l': a * b}


def goblin_head(look):
    """Larga, bassa, tirata in avanti, con il naso che scende e un ghigno storto."""
    h = ball((0, -0.03, 1.6), (0.47, 0.43, 0.37), look.skin, 'head', 9, 0.12)
    h.warp(lambda p: (p.x * (0.6 + 0.4 * smooth((p.z - 1.22) / 0.34)), p.y - 0.1 * smooth((1.55 - p.z) / 0.3),
            p.z - 0.05 * smooth(-(p.y + 0.1) / 0.3) * smooth((1.6 - p.z) / 0.3)))
    h.brush((0.17, -0.44, 1.71), (0.2, 0.2, 0.1), (0, -0.1, 0.0)).brush((0.19, -0.44, 1.59), (0.13, 0.2, 0.1), (-0.01, 0.1, 0))
    h.brush((0.33, -0.28, 1.47), (0.17, 0.2, 0.13), (0.07, -0.06, 0.03)).brush((0, -0.48, 1.27), (0.15, 0.2, 0.13), (0, -0.1, -0.05), False)
    h.brush((0, -0.45, 1.4), (0.26, 0.2, 0.08), (0, -0.05, 0.0), False).brush((0.0, -0.42, 1.73), (0.05, 0.2, 0.1), (0, 0.05, 0), False)
    h.grad(1.15, 1.75, look.skin_dark, 0.75).paint((0, -0.5, 1.36), (0.36, 0.3, 0.24), look.skin_light, 0.55, False).paint((0.36, -0.32, 1.48), 0.17,
            srgb('b98a45'), 0.5)
    h.paint((0.19, -0.46, 1.6), (0.16, 0.2, 0.12), look.skin_dark, 0.95)
    on = On(h)
    head = [h]
    b = on.front(0, 1.6)
    nose = loft([b + V(0, 0.05, 0.05), b + V(0, -0.07, 0.0), b + V(0, -0.18, -0.05), b + V(0, -0.27, -0.12), b + V(0, -0.32, -0.2)],
            [(0.038, 0.045), (0.048, 0.052), (0.058, 0.062), (0.066, 0.066), (0.05, 0.05)], look.skin, 'head', 10, (0, 0.3, 1),
            colors=[look.skin, look.skin, mix(look.skin, PINK, 0.25), mix(look.skin, PINK, 0.5), mix(look.skin, PINK, 0.6)])
    nose.brush((0, b.y - 0.15, b.z + 0.02), (0.08, 0.07, 0.06), (0, -0.02, 0.028), False)
    head.append(nose)
    for s in (1, -1):
        head.append(ball((s * 0.056, b.y - 0.11, b.z - 0.085), (0.046, 0.062, 0.04), mix(look.skin, PINK, 0.25), 'head', 3, 0))
    ear = loft([(0.36, 0.0, 1.6), (0.5, 0.05, 1.66), (0.68, 0.15, 1.74), (0.84, 0.25, 1.79), (0.98, 0.34, 1.79)],
            [(0.05, 0.1), (0.045, 0.15), (0.035, 0.14), (0.026, 0.085), (0.012, 0.02)], look.skin, 'head', 10, (0, 0, 1),
            colors=[look.skin, look.skin, mix(look.skin, look.skin_dark, 0.2), mix(look.skin, PINK, 0.3), mix(look.skin, PINK, 0.5)])
    inner = loft([(0.43, -0.022, 1.62), (0.54, 0.035, 1.67), (0.69, 0.125, 1.73), (0.83, 0.224, 1.775)],
            [(0.02, 0.045), (0.02, 0.1), (0.018, 0.085), (0.01, 0.03)], PINK, 'head', 8, (0, 0, 1),
            colors=[mix(PINK, DARK, 0.5), mix(PINK, DARK, 0.25), PINK, PINK])
    ring = torus((0.8, 0.22, 1.66), 0.045, 0.045, 0.013, BRASS, 'head', 10, 5, tilt=Quaternion((1, 0, 0), 1.4).to_matrix())
    head += [ear, inner, ear.mirror(), inner.mirror(), ring]
    mz = lambda x: 1.385 + 0.9 * x * x + 0.1 * x
    path = [on.front(x, mz(x), 0.004) for x in (-0.3, -0.24, -0.16, -0.08, 0, 0.08, 0.16, 0.24, 0.3)]
    head.append(loft(path, [(0.012, 0.012)] + [(0.022, 0.026)] * 7 + [(0.012, 0.012)], DARK, 'head', 6, (0, 0, 1)))
    lip = [on.front(x, mz(x) - 0.045, 0.0) for x in (-0.24, -0.16, -0.08, 0, 0.08, 0.16, 0.24)]
    head.append(loft(lip, [(0.02, 0.02)] + [(0.034, 0.028)] * 5 + [(0.02, 0.02)], look.skin_light, 'head', 7, (0, 0, 1)))
    for x, l, up in ((-0.2, 0.085, 1), (-0.1, 0.055, -1), (-0.03, 0.045, -1), (0.05, 0.05, -1), (0.13, 0.06, -1), (0.21, 0.1, 1)):
        a = on.front(x, mz(x) - 0.01 * up, 0.012)
        head.append(cone(a - V(0, 0, 0.012 * up), a + V(0.01 * (1 if x > 0 else -1), -0.012, l * up), 0.021, TOOTH, 'head', 6))
    eyes = []
    pup = []
    for s in (1, -1):
        e = V(s * 0.195, on.front(0.195, 1.6).y + 0.03, 1.605)
        eyes.append(ball(e, (0.112, 0.092, 0.102), srgb('ffd23c'), 'head', 5, 0))
        lid = ball(e, (0.126, 0.108, 0.114), mix(look.skin, look.skin_dark, 0.35), 'head', 6, 0)
        tilt = -0.42 * s
        lid.clip(e + V(0, 0, 0.034), (-tilt, -0.1, 1))
        head.append(lid)
        low = ball(e, (0.124, 0.102, 0.112), mix(look.skin, look.skin_dark, 0.55), 'head', 6, 0)
        low.clip(e + V(0, 0, -0.052), (0, -0.15, -1))
        head.append(low)
        pup.append(ball(e + V(-s * 0.014, -0.085, -0.006), (0.02, 0.014, 0.058), DARK, 'head', 4, 0))
    return head, eyes, pup


def goggles(look):
    """Il ladro: calotta di cuoio con gli occhialoni da palombaro."""
    worn = []
    cap = ball((0, -0.03, 1.6), (0.492, 0.452, 0.395), look.leather, 'head', 9, 0.12)
    cap.brush((0.17, -0.44, 1.71), (0.2, 0.2, 0.1), (0, -0.1, 0.0)).clip((0, 0, 1.735), (0, 0.24, 1))
    cap.grad(1.7, 2.0, look.leather_dark, 0.6)
    worn.append(cap)
    onc = On(ball((0, -0.03, 1.6), (0.495, 0.455, 0.398), look.leather, 'head', 9, 0.12))
    seam = [onc.away((0, -0.03, 1.6), (0, math.cos(t), math.sin(t)), 0.004) for t in (2.35, 2.1, 1.85, 1.57, 1.2, 0.8, 0.45, 0.2)]
    worn.append(loft(seam, [(0.022, 0.018)] * 8, look.leather_light, 'head', 6, (1, 0, 0)))
    band = []
    for i in range(25):
        a = math.tau * i / 24
        d = V(math.cos(a), math.sin(a), 0)
        band.append(onc.away((0, -0.03, 1.752 - 0.1 * d.y), (d.x, d.y, -0.02 * d.y), 0.006))
    worn.append(loft(band, [(0.022, 0.034)] * 25, look.leather_dark, 'head', 6, (0, 0, 1), dome=False))
    for s in (1, -1):
        g = onc.away((0, -0.03, 1.62), (s * 0.3, -1, 0.66), 0.012)
        d = (g - V(0, 0.05, 1.5)).normalized()
        q = V(0, 0, 1).rotation_difference(d).to_matrix()
        worn.append(loft([g - d * 0.05, g + d * 0.055, g + d * 0.075], [(0.118, 0.118), (0.118, 0.118), (0.098, 0.098)], BRASS, 'head', 12, (1, 0, 0),
                dome=False, colors=[BRASS_DARK, BRASS, mix(BRASS, (1, 1, 1), 0.25)]))
        worn.append(ball(g + d * 0.066, (0.082, 0.082, 0.082), GLASS, 'head', 4, 0).warp(lambda p, g=g,
                d=d: p - d * (p - (g + d * 0.066)).dot(d) * 0.62))
    return worn


def hood(look):
    """Il bombarolo: un cappuccio a punta, bruciacchiato, con le orecchie che escono dai lati."""
    center, tilt = V(0, -0.03, 1.60), V(0, 0.80, 0.60)
    shell = lambda: ball(center, (0.535, 0.505, 0.45), look.cloth, 'head', 9, 0.05)
    cap, edge = shell(), V(0, -0.23, 1.73)
    cap.brush((0, 0.02, 2.02), (0.34, 0.34, 0.2), (0, 0.02, 0.12), False)
    cap.clip(edge, tilt).grad(1.45, 2.05, look.cloth_dark, 0.7)
    worn, on = [cap], On(shell())
    side = V(0, 0.60, -0.80)
    rim = [on.away(edge, V(1, 0, 0) * math.cos(a) + side * math.sin(a), 0.004) for a in (math.tau * i / 28 for i in range(29))]
    worn.append(loft(rim, [(0.034, 0.042)] * 29, look.cloth_dark, 'head', 6, (0, 1, 0.2), dome=False))
    tip = [(0, 0.02, 1.98), (0, 0.07, 2.17), (0.01, 0.16, 2.34), (0.03, 0.29, 2.44), (0.05, 0.42, 2.41)]
    worn.append(loft(tip, [(0.26, 0.26), (0.175, 0.175), (0.115, 0.115), (0.07, 0.07), (0.035, 0.035)], look.cloth, 'head', 10, (1, 0, 0),
                     colors=[look.cloth, look.cloth, mix(look.cloth, look.cloth_dark, 0.4), look.cloth_dark, DARK]))
    for x, z, turn in ((0.20, 1.98, 0.3), (-0.26, 1.88, -0.4)):
        spot = on.away(center, (x, -0.06, z - center.z), 0.012)
        facing = V(0, -1, 0).rotation_difference((spot - center).normalized()) @ Quaternion((0, 1, 0), turn)
        worn.append(slab(spot, (0.15, 0.026, 0.13), look.leather_light, 'head', 0.3, facing))
    return worn


def goblin_body(look):
    """Spalle strette, pancetta, gilet rattoppato, corda e conchiglia alla cintura."""
    tor = loft([(0, 0.02, 0.5), (0, -0.01, 0.62), (0, -0.035, 0.76), (0, -0.02, 0.92), (0, 0.0, 1.07), (0, -0.01, 1.2)],
            [(0.2, 0.17), (0.25, 0.215), (0.262, 0.235), (0.235, 0.2), (0.2, 0.165), (0.11, 0.11)], look.skin, body_w, 16, (0, 1, 0), 2.2,
            colors=[look.skin_dark, look.skin, look.skin_light, look.skin, look.skin, look.skin_dark])
    tor.paint((0, -0.24, 0.76), (0.2, 0.2, 0.2), look.skin_light, 0.8, False)
    ont = On(tor)
    body = [tor, ball((0, -0.262, 0.735), (0.022, 0.02, 0.026), look.skin_dark, 'spine', 3, 0)]
    vest = open_vest([(0.185, 0.165, 1.165, 0.0, 0.75), (0.235, 0.2, 1.09, 0.0, 0.55), (0.262, 0.228, 0.95, -0.01, 0.38),
            (0.285, 0.258, 0.8, -0.03, 0.42), (0.295, 0.27, 0.655, -0.02, 0.58)], look.leather, body_w, 24, 2.2, 0.032,
            [look.leather_light, look.leather, look.leather, mix(look.leather, look.leather_dark, 0.4), look.leather_dark], 0.012, 3)
    body.append(vest)
    onv = On(vest)
    for x, z, cl, r in ((0.225, 0.8, look.cloth, 0.1), (-0.235, 0.95, look.leather_light, -0.2), (-0.2, 0.73, srgb('9a4a46'), 0.15)):
        q = onv.away((0, 0, z), (x, -0.16, 0), 0.004)
        d = (q - V(0, 0, z)).normalized()
        m = V(0, -1, 0).rotation_difference(d) @ Quaternion((0, 1, 0), r)
        body.append(slab(q, (0.1, 0.022, 0.095), cl, 'spine', 0.3, m))
        for u, w in ((-0.04, 0.035), (0.04, -0.035)):
            body.append(slab(q + m @ V(u, -0.012, w), (0.035, 0.012, 0.012), ROPE, 'spine', 0.3, m))
    body.append(torus((0, -0.012, 0.635), 0.285, 0.262, 0.032, ROPE, 'hips', 26, 6, 0.12))
    body.append(torus((0, -0.012, 0.588), 0.28, 0.256, 0.028, mix(ROPE, look.leather_dark, 0.25), 'hips', 26, 6, 0.12))
    k = V(0.1, -0.285, 0.61)
    body += [ball(k, (0.055, 0.045, 0.05), ROPE, 'hips', 4, 0),
            loft([k, k + V(0.02, -0.03, -0.08), k + V(0.01, -0.02, -0.17)], [(0.02, 0.02), (0.022, 0.022), (0.03, 0.026)], ROPE, 'hips', 6,
            (1, 0, 0)), loft([k, k + V(-0.03, -0.03, -0.06), k + V(-0.045, -0.02, -0.12)], [(0.02, 0.02), (0.02, 0.02), (0.028, 0.024)],
            mix(ROPE, look.leather_dark, 0.2), 'hips', 6, (1, 0, 0))]
    sh = []
    for i in range(5):
        a = (i - 2) * 0.42
        q = V(-0.13, -0.29, 0.6)
        sh.append(loft([q, q + V(math.sin(a) * 0.05, -0.018, -math.cos(a) * 0.05), q + V(math.sin(a) * 0.085, -0.006, -math.cos(a) * 0.085)],
                [(0.012, 0.012), (0.02, 0.022), (0.02, 0.012)], CORAL if i % 2 else mix(CORAL, (1, 0.9, 0.8), 0.35), 'hips', 6, (0, 1, 0)))
    body += sh
    pants = rings([(0.262, 0.235, 0.62, -0.01), (0.285, 0.25, 0.52, 0.0), (0.27, 0.225, 0.425, 0.0)], look.cloth, 'hips', 22, 2.5, 0.03, 0.0, 5,
            colors=[look.cloth, look.cloth, look.cloth_dark])
    body.append(pants)
    body.append(slab((0, 0, 0.47), (0.42, 0.36, 0.1), look.cloth_dark, 'hips', 0.3))
    return tor, vest, body


def goblin_leg(look):
    """Gambe corte e piedoni nudi."""
    L = [loft([(0.155, 0, 0.52), (0.17, -0.005, 0.4), (0.172, -0.01, 0.3)], [(0.115, 0.12), (0.12, 0.125), (0.11, 0.115)], look.cloth, leg_w, 12,
            (0, 1, 0), colors=[look.cloth, look.cloth, look.cloth_dark]),
            loft([(0.171, -0.005, 0.33), (0.171, 0.005, 0.22), (0.171, 0.02, 0.12)], [(0.07, 0.075), (0.062, 0.066), (0.072, 0.075)], look.skin,
            leg_w, 10, (0, 1, 0), colors=[look.skin, look.skin, look.skin_dark]),
            loft([(0.171, 0.095, 0.062), (0.172, 0.02, 0.082), (0.178, -0.1, 0.072), (0.184, -0.2, 0.055)],
            [(0.062, 0.05), (0.078, 0.075), (0.098, 0.062), (0.105, 0.048)], look.skin, 'foot.l', 12, (0, 0, 1), 2.4,
            colors=[look.skin_dark, look.skin, look.skin, look.skin_light])]
    for i, (x, l, r) in enumerate(((0.112, 0.3, 0.044), (0.184, 0.325, 0.04), (0.252, 0.285, 0.036))):
        L += [loft([(x * 0.97 + 0.004, -0.18, 0.05), (x, -l + 0.03, 0.052), (x, -l, 0.04)], [(r, r), (r * 1.05, r * 1.05), (r * 0.8, r * 0.75)],
                look.skin, 'toes.l', 8, (0, 0, 1), colors=[look.skin, look.skin_light, look.skin_light]),
                cone((x, -l - 0.005, 0.045), (x, -l - 0.075, 0.02), 0.022, TOOTH, 'toes.l', 6)]
    return L


def goblin_arm(look):
    """Braccia sottili, fasce ai polsi, manone."""
    w = goblin_arm_w
    A = [loft([(0.2, 0, 1.105), (0.3, 0.005, 1.107), (0.4, 0.012, 1.107), (0.455, 0.014, 1.107), (0.55, 0.01, 1.107), (0.66, 0, 1.107),
            (0.76, 0, 1.107)], [(0.085, 0.085), (0.075, 0.078), (0.058, 0.062), (0.062, 0.064), (0.07, 0.074), (0.056, 0.06), (0.05, 0.052)],
            look.skin, w, 10, (0, 0, 1),
            colors=[look.skin, look.skin, look.skin, mix(look.skin, look.skin_dark, 0.3), look.skin, look.skin,
            mix(look.skin, look.skin_dark, 0.4)])]
    for i, x in enumerate((0.6, 0.645, 0.69, 0.73)):
        A.append(torus((x, 0.003 * (-1) ** i, 1.107), 0.066 - 0.003 * i, 0.068 - 0.003 * i, 0.026, mix(look.cloth, (1, 1, 1), 0.12 * (i % 2)),
                'lowerarm.l', 12, 5, tilt=Quaternion((0, 1, 0), math.pi / 2 + 0.12 * (-1) ** i).to_matrix()))
    A.append(ball((0.835, 0, 1.108), (0.085, 0.105, 0.068), look.skin, 'hand.l', 5, 0.35))
    for y, r in ((-0.075, 0.04), (0.0, 0.043), (0.075, 0.04)):
        A.append(loft([(0.86, y, 1.125), (0.945, y, 1.118), (0.968, y, 1.055), (0.93, y, 1.005), (0.87, y, 1.008)],
                [(r, r)] * 4 + [(r * 0.8, r * 0.8)], look.skin, 'hand.l', 8, (0, 1, 0),
                colors=[look.skin, look.skin, look.skin_light, look.skin_light, look.skin_dark]))
    A.append(loft([(0.81, -0.075, 1.08), (0.845, -0.135, 1.045), (0.9, -0.13, 1.01)], [(0.043, 0.043), (0.042, 0.042), (0.032, 0.032)], look.skin,
            'hand.l', 8, (0, 0, 1), colors=[look.skin, look.skin_light, look.skin_light]))
    return A


def sack(look, tor, vest):
    """Il sacco del ladro, a tracolla."""
    back = []
    q = V(0.0, 0.42, 0.93)
    sack = ball(q, (0.3, 0.25, 0.32), srgb('b48a5e'), 'chest', 8, 0.05)
    sack.warp(lambda p: (p.x * (1 - 0.55 * smooth((p.z - 1.1) / 0.2)), p.y - 0.08 * smooth((p.z - 1.05) / 0.25),
            p.z + 0.1 * smooth((p.z - 1.12) / 0.14)))
    rnd = random.Random(4)
    for _ in range(7):
        d = V(rnd.uniform(-1, 1), rnd.uniform(-0.2, 1), rnd.uniform(-1, 0.5)).normalized()
        sack.brush(q + d * 0.27, 0.15, d * rnd.uniform(-0.03, 0.05), False)
    sack.grad(0.62, 1.1, srgb('6f4c3e'), 0.75)
    back.append(sack)
    top = q + V(0, -0.075, 0.315)
    back += [torus((top.x, top.y, top.z), 0.105, 0.09, 0.024, ROPE, 'chest', 14, 6, 0.12),
            rings([(0.08, 0.07, top.z, top.y), (0.12, 0.1, top.z + 0.07, top.y), (0.15, 0.13, top.z + 0.12, top.y)], srgb('c39a6a'), 'chest', 12,
            2, 0.02, 0.03, 8)]
    pq = On(sack).away(q, (0.75, 0.5, -0.15), 0.004)
    d = (pq - q).normalized()
    back.append(slab(pq, (0.14, 0.022, 0.13), look.leather, 'chest', 0.3, V(0, -1, 0).rotation_difference(d)))
    os = On(tor, vest)
    fr = V(0, 0, 0.95)
    back.append(strap(os, fr, [((0, 0, 1.0), (0.6, 1, 0.5)), ((0, 0, 1.05), (0.75, 0.35, 0.9)), ((0, 0, 1.05), (0.55, -0.4, 0.75)),
                ((0, 0, 1.0), (0.2, -1, 0.25)), ((0, 0, 0.92), (-0.35, -1, -0.0)), ((0, 0, 0.84), (-0.9, -0.5, -0.05)),
                ((0, 0, 0.8), (-0.9, 0.5, 0.0)), ((0, 0, 0.82), (-0.4, 1, 0))], 0.055, 0.016, look.leather_dark, body_w, out=0.008))
    return back


def bomb_shape(center, r, bone, up=(0, 0, 1), lit=False):
    """Una bomba: palla di ferro, collo d'ottone e miccia. Accesa, ha la punta di fuoco."""
    center, up = V(*center), V(*up).normalized()
    side = up.orthogonal().normalized()
    fuse = [center + up * r * 1.15, center + up * r * 1.5 + side * r * 0.12, center + up * r * 1.75 + side * r * 0.5]
    parts = [ball(center, r, BOMB, bone, 5, 0).paint(center + V(-0.3, -0.6, 0.6) * r, r * 0.8, mix(BOMB, (1, 1, 1), 0.35), 0.9, False),
             loft([center + up * r * 0.85, center + up * r * 1.18], [(r * 0.36,) * 2, (r * 0.32,) * 2], BRASS, bone, 8, side, dome=False),
             loft(fuse, [(r * 0.10,) * 2] * 3, ROPE, bone, 5, side)]
    if lit:
        parts.append(ball(fuse[-1], r * 0.24, (1.0, 0.45, 0.08), bone, 3, 0))
    return parts


def basket(look, tor, vest):
    """La gerla del bombarolo: vimini fino sopra le spalle, piena di bombe."""
    tilt = Matrix.Translation((0, 0.33, 0.60)) @ Matrix.Rotation(-0.16, 4, 'X')
    shape = [(0.37, 0.29, 0.86, 0.13), (0.32, 0.25, 0.55, 0.12), (0.26, 0.21, 0.26, 0.11), (0.20, 0.17, 0.02, 0.10)]
    parts = [rings(shape, STRAW, 'chest', 20, 2.6, 0.035, colors=[STRAW, STRAW, mix(STRAW, STRAW_DARK, 0.5), STRAW_DARK]),
             slab((0, 0.10, 0.03), (0.32, 0.26, 0.05), STRAW_DARK, 'chest', 0.3), slab((0, 0.13, 0.70), (0.56, 0.42, 0.05), DARK, 'chest', 0.3)]
    for i, (rx, ry, z, y) in enumerate(((0.385, 0.305, 0.86, 0.13), (0.355, 0.28, 0.66, 0.123), (0.325, 0.255, 0.46, 0.117), (0.285, 0.228, 0.26, 0.11))):
        parts.append(torus((0, y, z), rx, ry, 0.036 if i == 0 else 0.022, STRAW_DARK if i else mix(STRAW, (1, 1, 1), 0.2), 'chest', 22, 5, 0.14))
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        path = [V(math.cos(a) * (rx + 0.012), y + math.sin(a) * (ry + 0.012), z) for rx, ry, z, y in shape]
        parts.append(loft(path, [(0.022, 0.014)] * 4, mix(STRAW, STRAW_DARK, 0.6), 'chest', 5, (math.cos(a), math.sin(a), 0.01), dome=False))
    for x, y, z, r, up in ((-0.19, 0.10, 0.90, 0.145, (-0.3, 0, 1)), (0.17, 0.05, 0.92, 0.15, (0.2, -0.1, 1)), (0.0, 0.25, 0.93, 0.15, (0, 0.4, 1)),
                           (0.0, 0.12, 1.12, 0.14, (0.25, 0.1, 1))):
        parts += bomb_shape((x, y, z), r, 'chest', up)
    for shape_ in parts:
        shape_.move(tilt)
    on = On(tor, vest)
    for s in (1, -1):
        parts.append(strap(on, V(0, 0, 0.95), [((0, 0, 1.0), (s * 0.55, 1, 0.45)), ((0, 0, 1.05), (s * 0.75, 0.3, 0.9)), ((0, 0, 1.05), (s * 0.7, -0.5, 0.7)),
                                               ((0, 0, 0.95), (s * 0.75, -0.9, 0.05)), ((0, 0, 0.85), (s * 0.95, 0.0, -0.1)), ((0, 0, 0.85), (s * 0.5, 1, 0.0))],
                           0.06, 0.018, look.leather_dark, body_w, out=0.008))
    return parts


def hook():
    """L'uncino da pescatore, nella mano destra."""
    z = 1.049
    x = -0.883
    hk = [loft([(x, 0.16, z), (x, -0.05, z), (x, -0.36, z)], [(0.026, 0.026), (0.03, 0.03), (0.026, 0.026)], srgb('6a4438'), 'handslot.r', 8,
            (0, 0, 1)), loft([(x, -0.3, z), (x, -0.37, z)], [(0.042, 0.042), (0.04, 0.04)], BRASS, 'handslot.r', 8, (0, 0, 1)),
            loft([(x, -0.36, z), (x, -0.52, z + 0.0), (x, -0.66, z + 0.06), (x, -0.7, z + 0.17), (x, -0.62, z + 0.27), (x, -0.5, z + 0.27),
            (x, -0.44, z + 0.19)], [(0.028, 0.028), (0.03, 0.032), (0.028, 0.036), (0.026, 0.038), (0.022, 0.034), (0.017, 0.024), (0.004, 0.004)],
            IRON, 'handslot.r', 8, (1, 0, 0), colors=[IRON, IRON, IRON_LIGHT, IRON_LIGHT, IRON_LIGHT, IRON_LIGHT, (1, 1, 1)])]
    for i in range(3):
        hk.append(torus((x, -0.1 + 0.055 * i - 0.02, z), 0.033, 0.033, 0.014, ROPE, 'handslot.r', 10, 5,
                tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix()))
    return hk


def goblin(look, worn, load, tool):
    """Un goblin vestito di `worn` in testa e `load` sulla schiena."""
    tor, vest, body = goblin_body(look)
    head, eyes, pupils = goblin_head(look)
    arm, leg = goblin_arm(look), goblin_leg(look)
    parts = [body + load(look, tor, vest), head + worn(look), arm, [x.mirror() for x in arm], leg, [x.mirror() for x in leg]]
    return parts, eyes, pupils, tool


@piece
def thief():
    build('thief', *goblin(THIEF, goggles, sack, hook()))


@piece
def bomber():
    build('bomber', *goblin(BOMBER, hood, basket, bomb_shape((-0.883, -0.06, 1.12), 0.17, 'handslot.r', (0, -0.35, 1), True)))


# ---------------------------------------------------------------- orchi

#: Quanto si allargano le spalle e si allunga l'avambraccio.
SHOULDER, FOREARM = 0.135, 0.07
ELBOW_X, WRIST_X, HAND_X, ARM_Z = 0.454 + SHOULDER + 0.03, 0.72 + SHOULDER + FOREARM, 0.883 + SHOULDER + FOREARM, 1.137


def broad(eb):
    """Allarga le spalle dello scheletro e abbassa la testa: le animazioni poi devono solo girare le ossa."""
    for s, k in (('l', 1), ('r', -1)):
        for b, d in (('upperarm', SHOULDER), ('lowerarm', SHOULDER + 0.02), ('wrist', SHOULDER + FOREARM), ('hand', SHOULDER + FOREARM),
                ('handslot', SHOULDER + FOREARM)):
            e = eb[f'{b}.{s}']
            e.use_connect = False
        for b, d, t in (('upperarm', SHOULDER, SHOULDER + 0.03), ('lowerarm', SHOULDER + 0.03, SHOULDER + FOREARM),
                ('wrist', SHOULDER + FOREARM, SHOULDER + FOREARM), ('hand', SHOULDER + FOREARM, SHOULDER + FOREARM),
                ('handslot', SHOULDER + FOREARM, SHOULDER + FOREARM)):
            e = eb[f'{b}.{s}']
            e.head.x += k * d
            e.tail.x += k * t
            e.head.z += 0.03
            e.tail.z += 0.03
        for b in ('upperleg', 'lowerleg', 'foot', 'toes'):
            e = eb[f'{b}.{s}']
            e.head.x += k * 0.05
            e.tail.x += k * 0.05
    h = eb['head']
    h.use_connect = False
    h.head.y -= 0.17
    h.tail.y -= 0.17
    h.head.z -= 0.02
    h.tail.z -= 0.02


def arm_w(p):
    a = smooth((abs(p.x) - ELBOW_X + 0.08) / 0.16)
    b = smooth((abs(p.x) - WRIST_X + 0.03) / 0.06)
    return {'upperarm.l': 1 - a, 'lowerarm.l': a * (1 - b), 'hand.l': a * b}


def orc_torso(look):
    """Un masso con la gobba."""
    tor = loft([(0, 0.03, 0.47), (0, -0.015, 0.6), (0, -0.045, 0.76), (0, -0.02, 0.92), (0, 0.03, 1.07), (0, 0.07, 1.2), (0, 0.06, 1.31),
            (0, -0.02, 1.385)], [(0.28, 0.25), (0.355, 0.33), (0.395, 0.365), (0.425, 0.345), (0.455, 0.325), (0.43, 0.29), (0.31, 0.235),
            (0.18, 0.16)], look.skin, body_w, 20, (0, 1, 0), 2.35,
            colors=[look.skin_dark, look.skin, look.skin, look.skin, look.skin, look.skin, mix(look.skin, look.skin_dark, 0.2), look.skin_dark])
    tor.brush((0.18, -0.33, 1.03), (0.24, 0.25, 0.17), (0.01, -0.075, 0.015)).brush((0, 0.34, 1.22), (0.36, 0.25, 0.22), (0, 0.1, 0.05),
            False).brush((0, -0.4, 0.72), (0.3, 0.3, 0.2), (0, -0.04, -0.02), False).brush((0, -0.36, 0.98), (0.05, 0.2, 0.2), (0, 0.05, 0), False)
    tor.paint((0, -0.42, 0.76), (0.32, 0.3, 0.26), look.skin_light, 0.9, False).paint((0.18, -0.38, 1.04), (0.2, 0.2, 0.14), look.skin_light, 0.55)
    ont = On(tor)
    body = [tor, ball(ont.front(0, 0.7, -0.005), (0.026, 0.02, 0.032), look.skin_dark, 'spine', 3, 0)]
    for s in (1, -1):
        body.append(ball(ont.front(s * 0.235, 1.0, -0.004), (0.026, 0.014, 0.024), PINK, 'chest', 3, 0))
    body.append(ball((0, -0.1, 1.335), (0.24, 0.22, 0.15), look.skin, 'chest', 6, 0.1))
    for s in (1, -1):
        body.append(loft([(s * 0.12, -0.02, 1.36), (s * 0.28, 0.03, 1.32), (s * 0.42, 0.03, 1.22)], [(0.13, 0.11), (0.15, 0.13), (0.12, 0.12)],
                look.skin, 'chest', 10, (0, 0, 1)))
    return tor, ont, body


def orc_head(look):
    """Testa piccola e bassa, mandibola enorme."""
    C = V(0, -0.27, 1.485)
    h = ball(C, (0.275, 0.285, 0.27), look.skin, 'head', 8, 0.22)
    h.warp(lambda p: (p.x * (1 - 0.16 * smooth((p.z - 1.5) / 0.2)), p.y + 0.05 * smooth((p.z - 1.52) / 0.2), p.z))
    h.brush((0.12, -0.55, 1.565), (0.18, 0.2, 0.07), (0, -0.075, 0.005)).brush((0.12, -0.55, 1.488), (0.1, 0.2, 0.07),
            (0, 0.075, 0)).brush((0.2, -0.45, 1.37), (0.12, 0.15, 0.09), (0.035, -0.04, 0)).brush((0, -0.52, 1.565), (0.04, 0.2, 0.06),
            (0, 0.03, -0.01), False)
    h.grad(1.25, 1.6, look.skin_dark, 0.5).paint((0.12, -0.56, 1.49), (0.12, 0.2, 0.075), look.skin_dark, 1)
    jaw = ball((0, -0.335, 1.315), (0.285, 0.265, 0.135), look.skin, 'head', 8, 0.38)
    jaw.brush((0, -0.6, 1.3), (0.24, 0.2, 0.13), (0, -0.055, 0.015), False).brush((0.25, -0.25, 1.31), (0.14, 0.2, 0.1),
            (0.03, 0, 0)).brush((0, -0.62, 1.235), (0.1, 0.2, 0.06), (0, -0.03, -0.015), False)
    jaw.grad(1.19, 1.38, look.skin_dark, 0.55).paint((0, -0.62, 1.33), (0.26, 0.2, 0.09), look.skin_light, 0.8, False)
    onh = On(h, jaw)
    head = [h, jaw]
    mz = lambda x: 1.392 - 0.35 * x * x
    pts = [onh.front(x, mz(x) + 0.004, -0.003) for x in (-0.24, -0.18, -0.1, 0, 0.1, 0.18, 0.24)]
    head.append(loft(pts, [(0.01, 0.01)] + [(0.016, 0.017)] * 5 + [(0.01, 0.01)], DARK, 'head', 6, (0, 0, 1)))
    for x, l, r in ((-0.1, 0.042, 0.021), (-0.035, 0.034, 0.02), (0.04, 0.038, 0.02), (0.105, 0.042, 0.021)):
        a = onh.front(x, 1.385, 0.004)
        head.append(cone(a - V(0, 0, 0.02), a + V(0, -0.008, l), r, TOOTH, 'head', 6))
    for s in (1, -1):
        a = onh.front(s * 0.19, 1.37, 0.0)
        t = loft([a + V(0, 0.02, -0.03), a + V(s * 0.02, -0.035, 0.02), a + V(s * 0.055, -0.05, 0.075), a + V(s * 0.07, -0.035, 0.135),
                a + V(s * 0.062, -0.015, 0.18)], [(0.04, 0.04), (0.044, 0.044), (0.036, 0.036), (0.021, 0.021), (0.004, 0.004)], TOOTH, 'head', 8,
                (0, 1, 0), dome=False, colors=[mix(TOOTH, look.leather_light, 0.6), mix(TOOTH, look.leather_light, 0.2), TOOTH, TOOTH, (1, 1, 0.9)])
        head.append(t)
        if s > 0:
            head.append(torus(a + V(s * 0.038, -0.043, 0.048), 0.044, 0.044, 0.013, BRASS, 'head', 12, 5,
                    tilt=Quaternion((0, 1, 0), 0.32).to_matrix()))
    n = onh.front(0, 1.452)
    head.append(ball(n + V(0, -0.015, 0.01), (0.066, 0.06, 0.05), mix(look.skin, PINK, 0.35), 'head', 5, 0.1))
    for s in (1, -1):
        head += [ball(n + V(s * 0.05, -0.01, -0.008), (0.04, 0.044, 0.034), mix(look.skin, PINK, 0.4), 'head', 4, 0),
                ball(n + V(s * 0.032, -0.056, -0.02), (0.017, 0.015, 0.013), DARK, 'head', 3, 0)]
    eyes = []
    pup = []
    for s in (1, -1):
        e = V(s * 0.122, onh.front(0.122, 1.495).y + 0.018, 1.497)
        eyes.append(ball(e, (0.068, 0.056, 0.056), srgb('ffb02e'), 'head', 4, 0))
        pup.append(ball(e + V(-s * 0.008, -0.052, -0.002), (0.016, 0.01, 0.023), DARK, 'head', 3, 0))
        lid = ball(e, (0.078, 0.066, 0.066), mix(look.skin, look.skin_dark, 0.45), 'head', 5, 0)
        lid.clip(e + V(0, 0, 0.018), (s * 0.42, -0.1, 1))
        head.append(lid)
        br = [onh.front(s * x, z, 0.004) for x, z in ((0.025, 1.537), (0.085, 1.552), (0.15, 1.58), (0.21, 1.592))]
        head.append(loft(br, [(0.026, 0.022), (0.034, 0.028), (0.03, 0.024), (0.014, 0.012)], mix(look.skin, look.skin_dark, 0.55), 'head', 7,
                (0, 0, 1)))
        ear = loft([(s * 0.24, -0.22, 1.485), (s * 0.33, -0.16, 1.515), (s * 0.44, -0.08, 1.545), (s * 0.53, 0.0, 1.555)],
                [(0.034, 0.055), (0.03, 0.075), (0.02, 0.05), (0.006, 0.01)], look.skin, 'head', 9, (0, 0, 1),
                colors=[look.skin, look.skin, mix(look.skin, PINK, 0.3), mix(look.skin, PINK, 0.5)])
        inn = loft([(s * 0.285, -0.207, 1.5), (s * 0.35, -0.168, 1.52), (s * 0.44, -0.098, 1.543)], [(0.012, 0.028), (0.012, 0.045), (0.008, 0.018)],
                mix(PINK, DARK, 0.25), 'head', 7, (0, 0, 1))
        head += [ear, inn]
    for z in (1.525,):
        head.append(torus((-0.44, -0.085, z - 0.045), 0.034, 0.034, 0.011, BRASS, 'head', 10, 5, tilt=Quaternion((1, 0, 0), 1.35).to_matrix()))
    sc = [onh.front(x, z, 0.003) for x, z in ((0.165, 1.655), (0.145, 1.61), (0.13, 1.565))]
    head.append(loft(sc, [(0.007, 0.007), (0.012, 0.01), (0.007, 0.007)], PINK, 'head', 6, (1, 0, 0)))
    sc = [onh.front(x, z, 0.003) for x, z in ((0.135, 1.405), (0.15, 1.375), (0.18, 1.34))]
    head.append(loft(sc, [(0.007, 0.007), (0.012, 0.01), (0.007, 0.007)], PINK, 'head', 6, (1, 0, 0)))
    for x in (-0.1, 0, 0.1):
        p_ = [onh.front(x, z, 0.002) for z in (1.335, 1.3, 1.26, 1.235)]
        head.append(loft(p_, [(0.02, 0.006), (0.02, 0.006), (0.017, 0.006), (0.01, 0.005)], WHITE, 'head', 6, (0, 1, 0)))
    return head, eyes, pup


def topknot(look):
    """Coda di capelli e alghe."""
    C = V(0, -0.27, 1.485)
    worn = []
    hair = ball(C, (0.285, 0.295, 0.285), HAIR, 'head', 8, 0.22)
    hair.warp(lambda p: (p.x * (1 - 0.16 * smooth((p.z - 1.5) / 0.2)), p.y + 0.05 * smooth((p.z - 1.52) / 0.2), p.z))
    hair.clip((0, -0.27, 1.655), (0, 0.42, 1))
    hair.clip((0, 0, 1.555), (0, 0, 1))
    worn.append(hair)
    b = V(0, -0.13, 1.75)
    worn += [loft([b + V(0, -0.02, -0.05), b + V(0, 0.03, 0.05), b + V(0, 0.07, 0.1)], [(0.075, 0.075), (0.062, 0.062), (0.07, 0.07)], HAIR, 'head',
            9, (1, 0, 0)), torus(b + V(0, 0.035, 0.045), 0.062, 0.062, 0.022, BRASS, 'head', 14, 6, tilt=Quaternion((1, 0, 0), -0.45).to_matrix())]
    for dx, l, r, cl in ((0, 0.44, 0.07, HAIR), (0.075, 0.36, 0.048, mix(HAIR, KELP, 0.15)), (-0.075, 0.38, 0.05, HAIR), (0.035, 0.47, 0.026, KELP),
            (-0.05, 0.43, 0.024, mix(KELP, HAIR, 0.3))):
        q = b + V(dx * 0.4, 0.07, 0.1)
        worn.append(loft([q, q + V(dx * 0.8, 0.1, 0.05), q + V(dx * 1.3, 0.2, -0.02), q + V(dx * 1.6, 0.25, -0.18), q + V(dx * 1.5, 0.22, -l)],
                [(r * 0.8, r * 0.8), (r * 1.1, r * 1.1), (r * 1.15, r), (r * 0.8, r * 0.7), (r * 0.15, r * 0.15)], cl, 'head', 8, (1, 0, 0)))
    return worn


def flap(look, y0, sgn, wide, long, seed):
    """Un lembo di vela a righe del gonnellino."""
    rnd = random.Random(seed)
    nx, nz = (8, 5)
    v = []
    f = []
    cs = []
    for side in (0, 1):
        for j in range(nz + 1):
            for i in range(nx + 1):
                u = i / nx * 2 - 1
                z = 0.58 - long * j / nz - (rnd.uniform(-0.03, 0.035) if j == nz else 0)
                w = wide * (1 + 0.12 * j / nz)
                y = y0 + sgn * (0.05 * math.sin(j / nz * 2.2) + 0.018 * math.sin(u * 7) * j / nz) - sgn * (0.1 * u * u) - sgn * side * 0.022
                v.append(V(u * w, y, z))
                cs.append(mix(look.loin if i % 4 in (1, 2) else SAIL, look.leather_dark, 0.28 * j / nz))
    m = (nx + 1) * (nz + 1)
    for side in (0, 1):
        for j in range(nz):
            for i in range(nx):
                q = [side * m + j * (nx + 1) + i, side * m + j * (nx + 1) + i + 1, side * m + (j + 1) * (nx + 1) + i + 1,
                        side * m + (j + 1) * (nx + 1) + i]
                f.append(tuple(q if (side == 0) == (sgn > 0) else reversed(q)))
    s = Shape(v, f, SAIL, 'hips')
    s.c = cs
    return s


def orc_gear(look, ont):
    """Cinghie, anello, cintura con un oblò, gonnellino."""
    body = []
    a0 = V(0, 0, 1.0)
    for s in (1, -1):
        body.append(strap(ont, a0, [((0, 0, 1.15), (s * 0.42, 1, 0.55)), ((0, 0, 1.2), (s * 0.72, 0.35, 0.9)), ((0, 0, 1.2), (s * 0.66, -0.35, 0.75)),
                ((0, 0, 1.12), (s * 0.45, -1, 0.18)), ((0, 0, 1.0), (s * 0.12, -1, -0.02)), ((0, 0, 0.95), (-s * 0.04, -1, -0.05))], 0.075, 0.02,
                look.leather_dark if s > 0 else look.leather, body_w, out=0.01))
        body.append(strap(ont, a0, [((0, 0, 0.94), (s * 0.04, -1, -0.03)), ((0, 0, 0.88), (s * 0.42, -1, -0.06)),
                ((0, 0, 0.82), (s * 0.95, -0.5, -0.05)), ((0, 0, 0.8), (s, 0.35, -0.02)), ((0, 0, 0.86), (s * 0.5, 1, 0.03)),
                ((0, 0, 0.98), (0, 1, 0.1))], 0.07, 0.022, look.leather, body_w, out=0.022))
    r0 = ont.front(0, 0.945, 0.035)
    body += [torus(r0, 0.07, 0.07, 0.022, BRASS, 'chest', 16, 6, tilt=Quaternion((1, 0, 0), math.pi / 2 - 0.08).to_matrix())]
    belt = rings([(0.385, 0.365, 0.655, -0.02), (0.392, 0.372, 0.6, -0.015), (0.385, 0.36, 0.545, -0.01)], look.leather_dark, 'hips', 24, 2.35, 0.04)
    body.append(belt)
    k = V(0, -0.405, 0.6)
    q = Quaternion((1, 0, 0), math.pi / 2).to_matrix()
    body += [torus(k, 0.105, 0.105, 0.03, BRASS, 'hips', 18, 7, tilt=q), ball(k + V(0, 0.01, 0), (0.09, 0.022, 0.09), GLASS, 'hips', 5, 0)]
    for i in range(6):
        t = math.tau * (i + 0.5) / 6
        body.append(ball(k + V(math.cos(t) * 0.105, -0.028, math.sin(t) * 0.105), (0.017, 0.014, 0.017), mix(BRASS, (1, 1, 1), 0.4), 'hips', 2, 0))
    for s in (1, -1):
        for x, y, rz in ((0.3, -0.27, 0.75), (0.37, -0.02, 1.5)):
            body.append(slab((s * x, y, 0.6), (0.07, 0.03, 0.085), BRASS_DARK, 'hips', 0.25, Quaternion((0, 0, 1), s * rz)))
    body += [flap(look, -0.36, -1, 0.17, 0.33, 3), flap(look, 0.335, 1, 0.21, 0.36, 5)]
    for s in (1, -1):
        for i, (x, y, rz) in enumerate(((0.285, -0.255, 0.72), (0.365, -0.05, 1.38), (0.335, 0.17, 2.05))):
            body.append(slab((s * x, y, 0.44), (0.17, 0.032, 0.23), mix(look.leather, look.leather_light, 0.35 * (i % 2)), 'hips', 0.35,
                    Quaternion((0, 0, 1), s * rz) @ Quaternion((1, 0, 0), -0.1), 1.0))
            for dz in (-0.075,):
                body.append(ball((s * (x + 0.018 * math.sin(rz)), y - 0.022 * math.cos(rz), 0.44 + dz), (0.018, 0.018, 0.018), BRASS, 'hips', 2, 0))
    body.append(loft([(0, 0.0, 0.44), (0, 0, 0.52), (0, 0, 0.6)], [(0.29, 0.25), (0.33, 0.3), (0.34, 0.32)], look.leather_dark, 'hips', 16, (0, 1, 0),
            2.3))
    body += barnacles(ont, (0.12, 0.42, 1.2), (0.12, 0.05, 0.09), 8, 0.034, 'chest', 4)
    return body


def orc_leg(look):
    """Gambe corte e tozze, stivali legati."""
    x = 0.221
    L = [loft([(x - 0.02, 0, 0.52), (x, -0.005, 0.4), (x, -0.01, 0.3)], [(0.155, 0.165), (0.15, 0.16), (0.125, 0.135)], look.leather_dark, leg_w,
            12, (0, 1, 0)), loft([(x, 0.0, 0.31), (x, 0.01, 0.22), (x, 0.015, 0.12)], [(0.115, 0.12), (0.12, 0.125), (0.11, 0.118)], look.leather,
            leg_w, 12, (0, 1, 0), 2.3, colors=[look.leather_light, look.leather, look.leather]),
            torus((x, 0, 0.315), 0.125, 0.13, 0.03, SAIL, leg_w, 16, 6, 0.2),
            loft([(x, 0.13, 0.07), (x, 0.03, 0.095), (x + 0.004, -0.1, 0.085), (x + 0.01, -0.24, 0.07)],
            [(0.1, 0.062), (0.122, 0.092), (0.138, 0.08), (0.128, 0.062)], look.leather, 'foot.l', 12, (0, 0, 1), 2.7,
            colors=[look.leather_dark, look.leather, look.leather, look.leather]),
            loft([(x + 0.006, -0.185, 0.074), (x + 0.01, -0.255, 0.07), (x + 0.01, -0.3, 0.06)], [(0.142, 0.074), (0.136, 0.068), (0.105, 0.05)],
            IRON, 'toes.l', 12, (0, 0, 1), 2.7, colors=[IRON_LIGHT, IRON, IRON]),
            slab((x + 0.005, -0.085, 0.018), (0.215, 0.36, 0.034), look.leather_dark, 'foot.l', 0.3)]
    for z, t in ((0.27, 0.12), (0.225, -0.14), (0.18, 0.1)):
        L.append(torus((x, 0.008, z), 0.124, 0.13, 0.014, ROPE, leg_w, 14, 5, tilt=Quaternion((0, 1, 0), t).to_matrix()))
    return L


def fist(look, S=1.42):
    """Il pugno chiuso."""
    m = lambda p: V(HAND_X + (p[0] - 0.883) * S, p[1] * S, 1.079 + (p[2] - 1.049) * S)
    A = [ball(m((0.835, 0, 1.108)), (0.085 * S, 0.108 * S, 0.068 * S), look.skin, 'hand.l', 5, 0.4)]
    for y, r in ((-0.078, 0.042), (0.0, 0.045), (0.078, 0.042)):
        A.append(loft([m(p) for p in ((0.86, y, 1.125), (0.945, y, 1.118), (0.968, y, 1.055), (0.93, y, 1.005), (0.87, y, 1.008))],
                [(r * S, r * S)] * 4 + [(r * S * 0.8,) * 2], look.skin, 'hand.l', 8, (0, 1, 0),
                colors=[look.skin, look.skin_light, look.skin_light, look.skin, look.skin_dark]))
    A.append(loft([m(p) for p in ((0.81, -0.075, 1.08), (0.845, -0.138, 1.045), (0.9, -0.135, 1.01))],
            [(0.046 * S,) * 2, (0.045 * S,) * 2, (0.034 * S,) * 2], look.skin, 'hand.l', 8, (0, 0, 1),
            colors=[look.skin, look.skin_light, look.skin_light]))
    return A


def orc_arm(look):
    """Il braccio nudo, con il pugno."""
    A = [loft([(0.34, 0, ARM_Z), (0.42, 0.0, ARM_Z + 0.005), (0.52, 0.005, ARM_Z), (ELBOW_X, 0.014, ARM_Z), (ELBOW_X + 0.09, 0.012, ARM_Z),
            (ELBOW_X + 0.18, 0.004, ARM_Z), (WRIST_X, 0, ARM_Z), (WRIST_X + 0.05, 0, ARM_Z)],
            [(0.17, 0.165), (0.175, 0.172), (0.15, 0.15), (0.118, 0.122), (0.15, 0.15), (0.14, 0.14), (0.1, 0.102), (0.09, 0.09)], look.skin,
            arm_w, 14, (0, 0, 1), colors=[look.skin, look.skin, look.skin, mix(look.skin, look.skin_dark, 0.35), look.skin, look.skin,
            mix(look.skin, look.skin_dark, 0.25), look.skin])]
    A[0].paint((0.44, -0.05, ARM_Z + 0.17), (0.17, 0.2, 0.1), look.skin_light, 0.5, False)
    return A + fist(look)


def barrel_pad(look, bare):
    """Lo spallaccio di doghe di botte e il polso fasciato di corda."""
    A = []
    for i in range(5):
        t = -1.36 + i * 0.68
        q = Quaternion((1, 0, 0), -t)
        pts = [V(x, 0, 0) + q @ V(0, 0, r) for x, r in ((0.27, 0.225), (0.37, 0.255), (0.49, 0.248), (0.6, 0.205))]
        A.append(loft([p + V(0, 0, ARM_Z) for p in pts], [(0.078, 0.022), (0.086, 0.024), (0.084, 0.024), (0.07, 0.022)],
                mix(WOOD, WOOL, 0.5 * (i % 2)), 'upperarm.l', 8, q @ V(0, 0, 1), 3.0,
                colors=[mix(WOOD, WOOL, 0.5 * (i % 2)), WOOD, mix(WOOD, WOOL, 0.3), mix(WOOD, look.leather_dark, 0.3)]))
    for x, r in ((0.335, 0.274), (0.54, 0.254)):
        A.append(loft([V(x, math.sin(t) * r, ARM_Z + math.cos(t) * r) for t in [-1.6 + 0.32 * k for k in range(11)]], [(0.024, 0.01)] * 11,
                IRON, 'upperarm.l', 6, (0, 0, 1) if 0 else (0.0, 0.3, 1), 3))
    on = On(bare, *A)
    A += barnacles(on, (0.43, -0.12, ARM_Z + 0.22), (0.09, 0.08, 0.05), 6, 0.032, 'upperarm.l', 7)
    for x in (WRIST_X - 0.12, WRIST_X - 0.075, WRIST_X - 0.03):
        A.append(torus((x, 0, ARM_Z), 0.128 - (x - WRIST_X + 0.12) * 0.2, 0.128 - (x - WRIST_X + 0.12) * 0.2, 0.026, ROPE, 'lowerarm.l', 14,
                6, 0.12, tilt=Quaternion((0, 1, 0), math.pi / 2 + 0.08).to_matrix()))
    return A


def studded_cuff(look):
    """Bracciale di cuoio con le borchie e tatuaggio a onde."""
    A = []
    for x in (0.475, 0.515, 0.555):
        A.append(loft([(x, -0.15 * math.cos(t), ARM_Z + 0.15 * math.sin(t)) for t in (-0.7, -0.35, 0, 0.35, 0.7, 1.05, 1.4)],
                [(0.005, 0.012)] * 7, WHITE, 'upperarm.l', 6, (1, 0, 0)))
    A.append(loft([(WRIST_X - 0.15, 0, ARM_Z), (WRIST_X - 0.05, 0, ARM_Z), (WRIST_X + 0.005, 0, ARM_Z)],
            [(0.158, 0.158), (0.14, 0.14), (0.122, 0.122)], look.leather, 'lowerarm.l', 12, (0, 0, 1), dome=False,
            colors=[look.leather_light, look.leather, look.leather_dark]))
    for x, r in ((WRIST_X - 0.14, 0.158), (WRIST_X - 0.01, 0.128)):
        A.append(torus((x, 0, ARM_Z), r, r, 0.016, BRASS, 'lowerarm.l', 16, 5, tilt=Quaternion((0, 1, 0), math.pi / 2).to_matrix()))
    for i in range(4):
        t = math.tau * (i + 0.5) / 4
        d = V(0, math.cos(t), math.sin(t))
        p = V(WRIST_X - 0.075, 0, ARM_Z) + d * 0.14
        A.append(cone(p, p + d * 0.075, 0.026, IRON_LIGHT, 'lowerarm.l', 6))
    return A


def ram_helm(look):
    """La testa d'ariete dello sfondatore: fronte di ferro sporgente e due grandi corna arrotolate."""
    center = V(0, -0.27, 1.485)
    cap = ball(center, (0.315, 0.325, 0.31), IRON, 'head', 8, 0.2)
    cap.clip((0, -0.27, 1.60), (0, 0.10, 1)).grad(1.55, 1.8, mix(IRON, DARK, 0.4), 0.6)
    brow = ball((0, -0.56, 1.685), (0.245, 0.155, 0.135), IRON_LIGHT, 'head', 7, 0.45)
    brow.brush((0, -0.72, 1.68), (0.12, 0.2, 0.2), (0, -0.06, 0), False).grad(1.56, 1.74, IRON, 0.8)
    worn = [cap, brow, loft([(0, -0.70, 1.62), (0, -0.60, 1.83), (0, -0.30, 1.86), (0, 0.0, 1.74)], [(0.05, 0.035)] * 4, BRASS, 'head', 6, (1, 0, 0))]
    for x in (-0.17, 0.17):
        worn.append(ball((x, -0.675, 1.69), (0.032, 0.03, 0.032), BRASS, 'head', 3, 0))
    # Le corna: una spirale che va indietro, scende e torna in avanti accanto alla guancia.
    horn, thick, tint = [], [], []
    turns = 17
    for i in range(turns + 1):
        t = i / turns
        a = 1.05 + t * 6.2
        reach = 0.31 * (1 - 0.60 * t)
        horn.append(V(0.20 + 0.14 * smooth(t * 3) + 0.16 * t, -0.10 - math.cos(a) * reach, 1.53 + math.sin(a) * reach))
        r = (0.115 * (1 - t) ** 0.7 + 0.016) * (1.07 if i % 2 else 0.95)
        thick.append((r, r))
        tint.append(mix(mix(SAIL, STRAW_DARK, 0.75 * (1 - t)), DARK, 0.0 if i % 2 else 0.22))
    curl = loft(horn, thick, SAIL, 'head', 9, (1, 0.05, 0), dome=True, colors=tint)
    return worn + [curl, curl.mirror()]


def iron_pad(look):
    """Spallaccio di ferro battuto con tre punte: è con questo che sfonda."""
    x, z = 0.43, ARM_Z
    dome = ball((x, 0, z + 0.02), (0.275, 0.30, 0.285), IRON, 'upperarm.l', 7, 0.15)
    dome.clip((x, 0, z - 0.02), (-0.15, 0, 1)).grad(z - 0.05, z + 0.32, mix(IRON, RUST, 0.6), 0.8)
    dome.paint((x, -0.08, z + 0.30), 0.22, IRON_LIGHT, 0.8, False)
    parts = [dome, torus((x, 0, z - 0.01), 0.275, 0.30, 0.03, BRASS, 'upperarm.l', 20, 5, tilt=Quaternion((0, 1, 0), 0.15).to_matrix())]
    on = On(dome)
    for y, up in ((-0.55, 0.8), (0.0, 1.0), (0.55, 0.8)):
        base = on.away((x, 0, z), (0.25, y, up))
        out = (base - V(x, 0, z)).normalized()
        parts.append(cone(base - out * 0.02, base + out * 0.17, 0.06, IRON_LIGHT, 'upperarm.l', 7))
    for i in range(3):
        parts.append(torus((WRIST_X - 0.13 + 0.055 * i, 0, z), 0.150 - 0.012 * i, 0.150 - 0.012 * i, 0.03, IRON if i % 2 else IRON_LIGHT, 'lowerarm.l', 14, 5,
                           tilt=Quaternion((0, 1, 0), math.pi / 2).to_matrix()))
    return parts


def broken_bell(look):
    """La campana rotta che il Campanaro porta sulla gobba, legata con le catene."""
    profile = [(0.09, 0.80), (0.26, 0.74), (0.33, 0.50), (0.38, 0.22), (0.50, 0.02), (0.57, -0.05)]
    bronze = rings([(r, r, z, 0) for r, z in profile], BELL, 'chest', 26, 2.0, 0.05, 0.07, 6,
                   colors=[BELL_DARK, BELL, BELL, mix(BELL, BELL_DARK, 0.35), mix(BELL, BRASS, 0.35), mix(BRASS, BELL, 0.4)])
    # Manca uno spicchio: è caduta dal campanile.
    bronze.cut(lambda m: not (m.z < 0.34 - 1.1 * abs(math.atan2(m.x + 0.05, m.y)) and m.y > 0))
    parts = [bronze]
    for r, z in ((0.35, 0.47), (0.405, 0.18)):
        parts.append(torus((0, 0, z), r, r, 0.022, BRASS, 'chest', 24, 5))
    parts.append(torus((0, 0, 0.90), 0.085, 0.085, 0.032, BRASS_DARK, 'chest', 12, 6, tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix()))
    crack = [(-0.18, 0.345, 0.42), (-0.13, 0.372, 0.33), (-0.17, 0.375, 0.27)]
    parts.append(loft(crack, [(0.010, 0.010), (0.016, 0.012), (0.012, 0.012)], DARK, 'chest', 5, (0, 1, 0)))
    m = Matrix.Translation((0, 0.33, 1.27)) @ Matrix.Rotation(-0.62, 4, 'X')
    for shape in parts:
        shape.move(m)
    return parts


def chains(look, ont):
    """Le catene che tengono la campana, e tre campanelle alla cintura."""
    parts = []
    for s in (1, -1):
        path = [ont.away(V(0, 0, z), d, 0.045) for z, d in ((1.2, (s * 0.7, 0.4, 0.9)), (1.18, (s * 0.7, -0.4, 0.75)), (1.1, (s * 0.5, -1, 0.15)), (1.0, (s * 0.2, -1, -0.05)))]
        for a, b in zip(path, path[1:]):
            for k in range(3):
                at, along = a.lerp(b, (k + 0.5) / 3), (b - a).normalized()
                turn = V(0, 1, 0).rotation_difference(along) @ Quaternion((0, 1, 0), (k % 2) * math.pi / 2)
                parts.append(torus(at, 0.030, 0.052, 0.014, IRON_LIGHT if k % 2 else IRON, 'chest', 8, 4, tilt=turn.to_matrix()))
    for x in (-0.24, 0.24):
        y = -0.36
        parts.append(rings([(0.02, 0.02, 0.55, y), (0.045, 0.045, 0.53, y), (0.055, 0.055, 0.47, y), (0.075, 0.075, 0.43, y)], BRASS, 'hips', 10, 2.0, 0.015))
        parts.append(ball((x, y, 0.42), 0.022, IRON, 'hips', 2, 0))
        parts[-2].move(Matrix.Translation((x, 0, 0)))
    return parts


def bell_crown(look):
    """La corona del capo: il bordo rotto di una campana, con le schegge in su."""
    crown = rings([(0.295, 0.305, 1.755, -0.245), (0.285, 0.295, 1.70, -0.25), (0.28, 0.29, 1.635, -0.255)], BRASS, 'head', 16, 2.2, 0.035,
                  colors=[mix(BRASS, CORAL, 0.1), mix(BRASS, BRASS_DARK, 0.3), BRASS_DARK])
    for i, p in enumerate(crown.v):
        k = i % 16
        if i < 16 or i >= 16 * 5:
            crown.v[i] = p + V(0, 0, 0.11 if k % 4 == 0 else 0.03 if k % 2 else -0.03)
    return [crown, torus((0, -0.255, 1.655), 0.285, 0.295, 0.02, BRASS, 'head', 20, 5)]


def clapper():
    """Il battaglio, nella mano destra: un'asta di ferro con la pera in fondo."""
    x, z, w = -HAND_X, 1.079, 'handslot.r'
    A = [loft([(x, 0.42, z), (x, 0.0, z), (x, -0.45, z), (x, -0.85, z)], [(0.05, 0.05), (0.048, 0.048), (0.055, 0.055), (0.075, 0.075)], IRON, w, 8, (0, 0, 1),
              colors=[IRON, RUST, IRON, mix(IRON, RUST, 0.5)]),
         loft([(x, -0.80, z), (x, -0.95, z), (x, -1.12, z), (x, -1.28, z), (x, -1.38, z)], [(0.09, 0.09), (0.17, 0.17), (0.235, 0.235), (0.20, 0.20), (0.10, 0.10)], IRON, w, 12,
              (0, 0, 1), colors=[IRON, IRON, IRON_LIGHT, mix(IRON, RUST, 0.4), RUST]),
         loft([(x, -1.36, z), (x, -1.50, z)], [(0.085, 0.085), (0.095, 0.095)], IRON_LIGHT, w, 9, (0, 0, 1)),
         torus((x, 0.54, z), 0.12, 0.12, 0.032, IRON_LIGHT, w, 16, 6, tilt=Quaternion((0, 1, 0), math.pi / 2).to_matrix()),
         torus((x, -0.86, z), 0.11, 0.11, 0.03, BRASS, w, 14, 5, tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix())]
    for i in range(5):
        A.append(torus((x, 0.10 - 0.05 * i, z), 0.056, 0.056, 0.02, ROPE, w, 10, 5, tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix()))
    return A


def anchor():
    """L'ancora, nella mano destra."""
    x, z = (-HAND_X, 1.079)
    w = 'handslot.r'
    A = [loft([(x, 0.42, z), (x, 0.0, z), (x, -0.62, z), (x, -1.12, z)], [(0.042, 0.042), (0.044, 0.044), (0.05, 0.05), (0.064, 0.064)], IRON, w, 8,
            (0, 0, 1), colors=[IRON, RUST, IRON, mix(IRON, RUST, 0.4)])]
    A.append(torus((x, 0.52, z), 0.095, 0.095, 0.024, IRON_LIGHT, w, 16, 6, tilt=Quaternion((0, 1, 0), math.pi / 2).to_matrix()))
    A.append(loft([(x, -0.36, z - 0.3), (x, -0.36, z), (x, -0.36, z + 0.3)], [(0.036, 0.036), (0.052, 0.052), (0.036, 0.036)], WOOD, w, 8, (1, 0, 0),
            colors=[WOOL, WOOD, WOOL]))
    for s in (1, -1):
        A.append(ball((x, -0.36, z + s * 0.32), (0.052, 0.052, 0.052), IRON, w, 3, 0.2))
        arc = [(0, -1.16), (0.17, -1.13), (0.33, -1.03), (0.45, -0.87)]
        A.append(loft([(x, y, z + s * q) for q, y in arc], [(0.075, 0.075), (0.066, 0.07), (0.054, 0.058), (0.036, 0.038)], IRON, w, 9, (1, 0, 0),
                colors=[IRON, IRON, mix(IRON, RUST, 0.5), IRON_LIGHT]))
        t = V(x, -0.8, z + s * 0.485)
        A.append(loft([t + V(0, -0.2, -s * 0.1), t + V(0, -0.08, -s * 0.02), t + V(0, 0.08, s * 0.045)], [(0.1, 0.03), (0.115, 0.034), (0.01, 0.01)],
                IRON_LIGHT, w, 8, (0, 0.4, s), 3, dome=False, colors=[IRON, IRON_LIGHT, (1, 1, 1)]))
    A.append(cone((x, -1.14, z), (x, -1.32, z), 0.066, IRON_LIGHT, w, 8))
    on = On(*A)
    A += barnacles(on, (x, -1.1, z - 0.1), (0.06, 0.1, 0.16), 7, 0.036, w, 9) + barnacles(on, (x, -0.75, z + 0.05), (0.05, 0.12, 0.05), 4, 0.028, w,
            3)
    for i in range(4):
        A.append(torus((x, 0.1 - 0.045 * i, z), 0.05, 0.05, 0.018, ROPE, w, 10, 5, tilt=Quaternion((1, 0, 0), math.pi / 2).to_matrix()))
    A += [loft([(x, -0.6, z - 0.05), (x + 0.02, -0.58, z - 0.17), (x - 0.01, -0.6, z - 0.28), (x + 0.015, -0.59, z - 0.36)],
            [(0.03, 0.01), (0.036, 0.01), (0.026, 0.009), (0.006, 0.005)], KELP, w, 6, (1, 0, 0)),
            loft([(x, -0.68, z - 0.05), (x - 0.015, -0.69, z - 0.14), (x + 0.01, -0.68, z - 0.24)], [(0.026, 0.01), (0.03, 0.01), (0.006, 0.005)],
            mix(KELP, (1, 1, 1), 0.15), w, 6, (1, 0, 0))]
    return A


def orc(look, worn, left, right, load, tool):
    """Un orco: `worn` in testa, `left` e `right` sulle braccia, `load` in più sul busto."""
    tor, ont, body = orc_torso(look)
    head, eyes, pupils = orc_head(look)
    leg, arm = orc_leg(look), orc_arm(look)
    parts = [body + orc_gear(look, ont) + load(look, ont), head + worn(look), arm + left(look, arm[0]),
             [x.mirror() for x in arm + right(look, arm[0])], leg, [x.mirror() for x in leg]]
    return parts, eyes, pupils, tool, broad


@piece
def anchor_orc():
    build('anchor_orc', *orc(ANCHOR, topknot, barrel_pad, lambda look, _: studded_cuff(look),
                             lambda _, ont: barnacles(ont, (0.12, 0.42, 1.2), (0.12, 0.05, 0.09), 8, 0.034, 'chest', 4), anchor()))


@piece
def charger():
    pad = lambda look, _: iron_pad(look)
    build('charger', *orc(CHARGER, ram_helm, pad, pad, lambda _, ont: [], []))


@piece
def ringer():
    cuff = lambda look, _: studded_cuff(look)
    build('ringer', *orc(RINGER, bell_crown, cuff, cuff, lambda look, ont: broken_bell(look) + chains(look, ont), clapper()))


# ---------------------------------------------------------------- esportazione

#: Triangoli di ogni predone, attrezzo compreso: il limite del gioco è 9.000.
MOST = 8600


def to_srgb(x):
    x = min(max(x, 0.0), 1.0)
    return x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def triangles(item):
    return sum(len(p.vertices) - 2 for p in item.data.polygons)


def slim(item, ratio):
    """Toglie triangoli tenendo colori e pesi delle ossa."""
    bpy.context.view_layer.objects.active = item
    less = item.modifiers.new("Less", "DECIMATE")
    less.ratio = ratio
    item.modifiers.move(len(item.modifiers) - 1, 0)
    bpy.ops.object.modifier_apply(modifier=less.name)


def skeleton(edit):
    """Lo scheletro del cavaliere KayKit, senza il cavaliere."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with contextlib.redirect_stdout(io.StringIO()):
        bpy.ops.import_scene.gltf(filepath=str(KNIGHT))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for item in [o for o in bpy.data.objects if o is not rig]:
        bpy.data.objects.remove(item)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    rig.animation_data_clear()
    if edit is not None:
        bpy.context.view_layer.objects.active = rig
        rig.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        edit(rig.data.edit_bones)
        bpy.ops.object.mode_set(mode="OBJECT")
    rig.name = "Rig_Medium"
    return rig


def build(name, parts, eyes, pupils, tool, edit=None):
    """Monta il predone sullo scheletro, lo alleggerisce e lo esporta: corpo, occhi e, se c'è, l'attrezzo in mano."""
    rig = skeleton(edit)
    occlusion([shape for part in parts for shape in part])
    if tool:
        occlusion(tool, far=0.25)
    paint = bpy.data.materials.new("raider")
    home = bpy.context.scene.collection
    label = "".join(word.capitalize() for word in name.split("_"))
    items = [make(f"{label}_Body", [shape for part in parts for shape in part] + pupils, paint, home, rig), make(f"{label}_Eyes", eyes, paint, home, rig)]
    if tool:
        items.append(make(f"{label}_Tool", tool, paint, home, rig))
    before = sum(map(triangles, items))
    for item in items:
        if before > MOST:
            slim(item, MOST / before)
        colors = item.data.color_attributes["Color"]
        for point in colors.data:
            r, g, b, a = point.color
            point.color = (to_srgb(r), to_srgb(g), to_srgb(b), a)
        item.data.color_attributes.active_color = colors
        item.data.color_attributes.render_color_index = 0
    OUT.mkdir(parents=True, exist_ok=True)
    with contextlib.redirect_stdout(io.StringIO()):
        bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_animations=False, export_texcoords=False, export_vertex_color="ACTIVE",
                                  export_all_vertex_colors=False, export_skins=True)
    print(f"PEZZO {name}: da {before} a {sum(map(triangles, items))} triangoli")


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in names or PIECES:
    PIECES[name]()

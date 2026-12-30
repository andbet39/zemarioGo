"""Le animazioni dell'arena per lo scheletro Rig_Medium di KayKit: la furia di Arthur e l'orda che esce da terra.

Uso: source tools/env.sh
     $BLENDER -b --factory-startup --python-exit-code 1 --python tools/blender/make_arena_moves.py

Qui si muove tutto il corpo, gambe comprese. Guarda -Y, la sua destra è -X. Personaggi con la testa grande e le gambe
corte: le pose sono spinte oltre il vero, altrimenti dall'alto non si leggono.
"""
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from puppet_kit import Puppet, export  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
KNIGHT = ROOT / "KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"
OUT = ROOT / "assets/arena"

# Pronto a colpire: basso, di tre quarti, la lama davanti.
HERO = dict(at=(0, 0.02, -0.075), lean=(8, -18, 0), spine=(6, -6, 0), chest=(6, -8, 0), head=(-14, 30, 0),
            rh=(-0.50, -0.34, 0.78), rw=(0.35, -0.85, 0.55), lh=(0.46, -0.30, 0.86), lw=(-0.3, -0.8, 0.5), grip=-0.24,
            lf=(0.05, -0.13, 0), rf=(-0.07, 0.15, 0), lfr=(0, 10), rfr=(0, -40))
DEAD = dict(at=(0, 0, -0.05), lean=(14, 0, 0), spine=(12, 0, 0), chest=(10, 0, 0), head=(-22, 0, 8),
            rh=(-0.42, -0.60, 1.12), rw=(-0.2, -0.6, 0.7), lh=(0.40, -0.66, 0.98), lw=(0.2, -0.6, 0.7), lf=(0.04, -0.06, 0), rf=(-0.04, 0.08, 0))
PIVOT = (0, 0, 1.05)


def heroes(p):
    S = HERO
    p.clip("Pronto", 1.2, [
        (0.0, "io", {}),
        (0.6, "io", dict(at=(0, 0.02, -0.105), chest=(10, -8, 0), head=(-17, 30, 0), rh=(-0.50, -0.33, 0.73), lh=(0.47, -0.28, 0.81))),
        (1.2, "io", S),
    ], loop=True)

    # Tre colpi di fila: ognuno parte dalla fine di quello prima. Impatto a 0.10, 0.10, 0.20.
    p.clip("Spada_1", 0.36, [
        (0.0, "io", dict(at=(-0.04, 0.10, -0.10), lean=(4, -34, -6), spine=(0, -24, 0), chest=(-4, -30, 0), head=(-6, 70, 0),
                         rh=(-0.62, 0.46, 1.18), rw=(-0.15, 0.95, 0.35), lh=(0.30, -0.62, 1.05), lf=(0.05, -0.12, 0.05))),
        (0.04, "io", {}),
        (0.10, "in", dict(at=(0.0, -0.24, -0.14), lean=(16, 6, 4), spine=(14, 10, 0), chest=(10, 14, 0), head=(-26, -14, 0),
                          rh=(-0.12, -0.86, 0.92), rw=(0.05, -1, 0.0), lh=(0.62, 0.05, 1.10), lf=(0.10, -0.42, 0), rf=(-0.05, 0.22, 0.02), rfr=(30, -20))),
        (0.17, "out", dict(at=(0.06, -0.24, -0.13), lean=(12, 34, 8), spine=(10, 30, 0), chest=(6, 38, 0), head=(-18, -58, 0),
                           rh=(0.52, -0.42, 0.98), rw=(0.92, 0.35, 0.15), lh=(0.50, 0.44, 1.05))),
        (0.24, "io", dict(rh=(0.54, -0.36, 1.00), rw=(0.85, 0.50, 0.2))),
        (0.36, "io", {**S, "at": (0, -0.05, -0.09)}),
    ])
    p.clip("Spada_2", 0.36, [
        (0.0, "io", dict(at=(0.05, -0.02, -0.13), lean=(10, 34, 8), spine=(8, 30, 0), chest=(4, 40, 0), head=(-14, -62, 0),
                         rh=(0.50, -0.30, 0.86), rw=(0.75, 0.62, -0.1), lh=(0.46, 0.46, 1.05), lf=(0.10, -0.30, 0))),
        (0.04, "io", {}),
        (0.10, "in", dict(at=(-0.02, -0.28, -0.10), lean=(12, -2, -4), spine=(8, -6, 0), chest=(4, -10, 0), head=(-22, 10, 0),
                          rh=(-0.18, -0.86, 1.10), rw=(-0.08, -1, 0.25), lh=(0.40, 0.42, 1.1), rf=(-0.10, -0.32, 0), rfr=(0, -10), lf=(0.06, 0.12, 0.02), lfr=(28, 10))),
        (0.17, "out", dict(at=(-0.07, -0.26, -0.05), lean=(4, -36, -8), spine=(0, -28, 0), chest=(-8, -34, 0), head=(-10, 62, 0),
                           rh=(-0.74, -0.02, 1.48), rw=(-0.62, 0.45, 0.65), lh=(0.52, -0.40, 0.95))),
        (0.24, "io", dict(rh=(-0.74, 0.05, 1.50), rw=(-0.5, 0.62, 0.6))),
        (0.36, "io", {**S, "at": (0, -0.05, -0.09)}),
    ])
    # Salta girando su se stesso e chiude con un fendente dall'alto.
    p.clip("Spada_3", 0.56, [
        (0.0, "io", dict(at=(0, 0.02, -0.17), lean=(8, -40, 0), spine=(8, -26, 0), chest=(2, -34, 0), head=(-8, 60, 0), rh=(-0.66, 0.40, 1.02), rw=(-0.4, 0.9, 0.1), lh=(0.30, -0.6, 1.0), spin=0.0)),
        (0.06, "io", dict(at=(0, 0.02, -0.19))),
        (0.20, "out", dict(at=(0, -0.18, 0.34), lean=(14, 0, 0), spine=(6, 0, 0), chest=(4, -10, 0), head=(-10, 20, 0), rh=(-0.86, -0.18, 1.12), rw=(-0.95, -0.25, 0.05), lh=(0.80, 0.0, 1.25),
                           lf=(0.06, -0.10, 0.40), rf=(-0.06, 0.22, 0.52), lfr=(30, 0), rfr=(60, 0), spin=235.0)),
        (0.30, "in", dict(at=(0, -0.34, -0.15), lean=(22, 0, 0), spine=(18, 0, 0), chest=(14, 8, 0), head=(-34, 0, 0), rh=(-0.06, -0.86, 0.62), rw=(0.06, -1, -0.15), lh=(0.62, 0.20, 1.2),
                          lf=(0.12, -0.44, 0), rf=(-0.10, 0.26, 0.0), lfr=(0, 8), rfr=(26, -20), spin=360.0)),
        (0.42, "io", dict(at=(0, -0.33, -0.17))),
        (0.56, "io", {**S, "spin": 360.0}),
    ])

    # Il martello: salta, si inarca, e pianta tutto il peso. Impatto a 0.34.
    p.clip("Martello", 0.74, [
        (0.0, "io", dict(two=1.0, at=(0, 0.06, -0.17), lean=(10, -20, 0), chest=(6, -20, 0), rh=(-0.50, 0.30, 0.95), rw=(-0.3, 0.9, 0.1))),
        (0.07, "io", dict(at=(0, 0.06, -0.19))),
        (0.22, "out", dict(at=(0, -0.10, 0.62), lean=(-16, 0, 0), spine=(-16, 0, 0), chest=(-20, 0, 0), head=(16, 0, 0), rh=(-0.20, 0.22, 1.66), rw=(0.05, 0.85, 0.1),
                           lf=(0.02, 0.10, 0.62), rf=(-0.02, 0.26, 0.72), lfr=(40, 0), rfr=(62, 0))),
        (0.26, "io", dict(at=(0, -0.14, 0.60))),
        (0.34, "in", dict(at=(0, -0.36, -0.19), lean=(30, 0, 0), spine=(26, 0, 0), chest=(20, 0, 0), head=(-40, 0, 0), rh=(-0.12, -0.80, 0.42), rw=(0.02, -1, -0.10),
                          lf=(0.12, -0.36, 0), rf=(-0.12, 0.10, 0), lfr=(0, 12), rfr=(20, -20))),
        (0.38, "out", dict(at=(0, -0.36, -0.13), rh=(-0.12, -0.80, 0.50))),
        (0.50, "io", dict(at=(0, -0.36, -0.18), rh=(-0.12, -0.80, 0.43))),
        (0.74, "io", {**S, "two": 0.0}),
    ])

    # La furia: capriola in aria con il martello rovente, poi il mondo si spacca. Impatto a 0.92.
    p.clip("Furia", 1.7, [
        (0.0, "io", dict(two=1.0, at=(0, 0.02, -0.08), rh=(-0.42, -0.20, 1.0), rw=(-0.1, -0.2, 1))),
        (0.26, "io", dict(at=(0, 0.06, -0.20), lean=(16, 0, 0), spine=(14, 0, 0), chest=(12, 0, 0), head=(6, 0, 0), rh=(-0.24, -0.46, 0.85), rw=(0.02, -0.1, 1), tremble=0.008)),
        (0.36, "io", dict(at=(0, 0.06, -0.21), tremble=0.012)),
        (0.62, "out", dict(at=(0, -0.10, 2.30), lean=(-10, 0, 0), spine=(-16, 0, 0), chest=(-18, 0, 0), head=(6, 0, 0), rh=(-0.14, -0.10, 1.80), rw=(0.02, 0.6, 0.8), tremble=0,
                           lf=(0.0, -0.06, 2.45), rf=(0.0, 0.20, 2.38), lfr=(50, 0), rfr=(70, 0), flip=0.0)),
        (0.80, "io", dict(at=(0, -0.10, 2.38), rh=(-0.16, 0.20, 1.68), rw=(0.03, 0.95, -0.1), lean=(-18, 0, 0), chest=(-24, 0, 0), flip=360.0)),
        (0.92, "in", dict(at=(0, -0.30, -0.22), lean=(32, 0, 0), spine=(28, 0, 0), chest=(22, 0, 0), head=(-30, 0, 0), rh=(-0.12, -0.80, 0.40), rw=(0.02, -1, -0.10),
                          lf=(0.16, -0.34, 0), rf=(-0.14, 0.16, 0), lfr=(0, 14), rfr=(30, -24))),
        (0.97, "out", dict(at=(0, -0.30, -0.15), rh=(-0.12, -0.80, 0.50))),
        (1.35, "io", dict(at=(0, -0.30, -0.20), rh=(-0.12, -0.80, 0.42))),
        (1.7, "io", {**S, "two": 0.0, "flip": 360.0}),
    ])

    # La capriola: raccolto a palla, un giro intero.
    ball = dict(at=(0, 0, -0.10), lean=(34, 0, 0), spine=(34, 0, 0), chest=(30, 0, 0), head=(30, 0, 0), rh=(-0.40, -0.36, 0.52), rw=(-0.5, 0.5, 0.2), lh=(0.34, -0.40, 0.50), lw=(-0.5, -0.5, 0.2),
                lf=(0.02, -0.20, 0.30), rf=(-0.02, -0.16, 0.30), lfr=(40, 0), rfr=(40, 0))
    p.clip("Capriola", 0.34, [
        (0.0, "io", dict(at=(0, -0.05, -0.14), lean=(24, 0, 0), flip=0.0)),
        (0.06, "io", {**ball, "flip": 50.0}),
        (0.24, "lin", dict(flip=310.0)),
        (0.34, "out", {**S, "at": (0, 0, -0.16), "flip": 360.0}),
    ])

    p.clip("Sbalzo", 0.42, [
        (0.0, "io", dict(at=(0, 0.10, 0.06), lean=(-26, 0, 0), spine=(-20, 0, 0), chest=(-16, 0, 0), head=(26, 0, 0), rh=(-0.74, -0.40, 1.15), rw=(-0.4, -0.7, 0.6), lh=(0.74, -0.42, 1.2), lf=(0.05, -0.34, 0.22), rf=(-0.05, -0.22, 0.14))),
        (0.16, "out", dict(at=(0, 0.16, -0.02), chest=(-10, 0, 0))),
        (0.28, "io", dict(at=(0, 0.10, -0.17), lean=(18, 0, 0), spine=(16, 0, 0), chest=(10, 0, 0), head=(-20, 0, 0), lf=(0.08, -0.10, 0), rf=(-0.08, 0.20, 0), rh=(-0.52, -0.2, 0.7), lh=(0.40, -0.42, 0.42))),
        (0.42, "io", S),
    ])

    p.clip("Trionfo", 2.4, [
        (0.0, "io", {}),
        (0.30, "io", dict(at=(0, 0.02, -0.16), lean=(14, 0, 0), chest=(14, -10, 0), rh=(-0.36, -0.44, 0.66), rw=(0.4, -0.6, -0.4))),
        (0.46, "burst", dict(at=(0, 0, 0.03), lean=(-6, 0, 0), spine=(-8, 0, 0), chest=(-14, -8, 0), head=(-16, 8, 0), rh=(-0.34, -0.10, 1.82), rw=(-0.05, -0.05, 1), lh=(0.60, 0.05, 0.72), lw=(0, -0.6, -0.4), lf=(0.05, -0.05, 0), rf=(-0.05, 0.05, 0))),
        (1.4, "io", dict(chest=(-17, -8, 0), rh=(-0.34, -0.10, 1.80))),
        (2.4, "io", dict(chest=(-14, -8, 0), rh=(-0.34, -0.10, 1.82))),
    ])


def horde(p):
    # Una mano, poi l'altra, poi tutto il resto: si tira su dal pavimento.
    p.clip("Risveglio", 1.15, [
        (0.0, "io", dict(at=(0, 0.05, -2.6), carry=0.0, lean=(0, 0, 0), spine=(4, 0, 0), chest=(4, 0, 0), head=(10, 0, 0), rh=(-0.30, -0.20, -0.45), rw=(0, -0.2, 1), lh=(0.30, -0.20, -0.45), lw=(0, -0.2, 1),
                         lf=(0, 0, -1.9), rf=(0, 0, -1.9))),
        (0.16, "burst", dict(at=(0, 0.05, -2.0), rh=(-0.30, -0.22, 0.42))),
        (0.28, "in", dict(rh=(-0.42, -0.50, 0.08), rw=(-0.3, -0.9, 0))),
        (0.36, "burst", dict(at=(0, 0.05, -1.6), lh=(0.32, -0.26, 0.40))),
        (0.48, "in", dict(lh=(0.44, -0.50, 0.08), lw=(0.3, -0.9, 0), at=(0, 0.02, -1.15))),
        (0.80, "io", dict(at=(0, -0.05, -0.32), lean=(34, 0, 0), spine=(24, 0, 0), chest=(16, 0, 0), head=(-46, 0, 14), lf=(0.10, -0.12, -0.10), rf=(-0.05, 0.10, -0.40), tremble=0.012)),
        (0.95, "io", dict(at=(0, -0.05, -0.18), rf=(-0.06, 0.12, 0), lf=(0.10, -0.12, 0), tremble=0.0)),
        (1.15, "io", {**DEAD, "carry": 1.0}),
    ])

    # Corre male, con le braccia avanti e la testa che ciondola.
    keys = []
    n = 8
    for i in range(n + 1):
        q = i / n

        def foot(u, out):
            u %= 1.0
            if u < 0.5:
                return (out, -0.26 + 1.04 * u, 0), (0, 0)
            t = (u - 0.5) * 2
            return (out, 0.26 - 0.52 * t, 0.20 * math.sin(math.pi * t)), (50 * (1 - t) - 10 * t, 0)
        (lf, lr), (rf, rr) = foot(q, 0.03), foot(q + 0.5, -0.03)
        w, c = math.sin(math.tau * q), math.cos(math.tau * q)
        keys.append((q * 0.46, "lin", dict(
            at=(0.05 * w, -0.05, -0.05 + 0.05 * math.cos(2 * math.tau * (q - 0.35))), lean=(20, -12 * c, 9 * w), spine=(12, 8 * c, -4 * w), chest=(8, 14 * c, -8 * w), head=(-26 + 8 * c, -10 * c, 22 * w),
            rh=(-0.34, -0.72 - 0.14 * c, 1.16 + 0.10 * w), rw=(-0.1, -0.7, 0.7), lh=(0.34, -0.72 + 0.14 * c, 1.10 - 0.12 * w), lw=(0.1, -0.7, 0.7), lf=lf, rf=rf, lfr=lr, rfr=rr)))
    p.clip("Barcollo", 0.46, keys, loop=True)

    # Alza gli artigli, si ferma, e ti si butta addosso. Impatto a 0.62.
    p.clip("Zampata", 0.95, [
        (0.0, "io", {}),
        (0.30, "io", dict(at=(0, 0.14, -0.10), lean=(-12, -20, 0), spine=(-10, -14, 0), chest=(-12, -20, 0), head=(-6, 40, 0), rh=(-0.62, 0.20, 1.72), rw=(-0.2, -0.2, 1), lh=(0.52, -0.40, 1.25), rf=(-0.05, 0.22, 0))),
        (0.52, "io", dict(at=(0, 0.18, -0.13), rh=(-0.62, 0.28, 1.74), tremble=0.012)),
        (0.62, "in", dict(at=(0, -0.36, -0.16), lean=(30, 10, 0), spine=(24, 10, 0), chest=(16, 16, 0), head=(-40, -14, 0), rh=(0.05, -0.90, 0.62), rw=(0.3, -0.9, -0.3), lh=(0.62, 0.05, 1.0), lf=(0.08, -0.40, 0), tremble=0.0)),
        (0.74, "io", dict(at=(0, -0.34, -0.18), rh=(0.20, -0.80, 0.50))),
        (0.95, "io", DEAD),
    ])

    # Sbalzato in aria: braccia e gambe dove capita.
    p.clip("Volo", 0.5, [
        (0.0, "io", dict(at=(0, 0, 0.25), lean=(-34, 0, 10), spine=(-22, 0, 0), chest=(-16, 0, 0), head=(-20, 0, 20), rh=(-0.80, -0.30, 1.45), rw=(-0.6, -0.2, 0.7), lh=(0.80, -0.35, 1.35), lw=(0.6, -0.2, 0.7), lf=(0.12, -0.36, 0.42), rf=(-0.10, -0.20, 0.28))),
        (0.25, "io", dict(at=(0, 0, 0.25), rh=(-0.78, -0.10, 1.10), lh=(0.74, -0.05, 1.62), lf=(0.10, -0.16, 0.26), rf=(-0.12, -0.38, 0.44), head=(10, 0, -20))),
        (0.5, "io", dict(at=(0, 0, 0.25), lean=(-34, 0, 10), rh=(-0.80, -0.30, 1.45), lh=(0.80, -0.35, 1.35), lf=(0.12, -0.36, 0.42), rf=(-0.10, -0.20, 0.28), head=(-20, 0, 20))),
    ], loop=True)

    # Esulta col padrone: braccia al cielo.
    p.clip("Adora", 0.9, [
        (0.0, "io", dict(lean=(-6, 0, 0), chest=(-14, 0, 0), head=(-20, 0, 6), rh=(-0.42, -0.24, 1.62), rw=(0, -0.2, 1), lh=(0.42, -0.24, 1.62), lw=(0, -0.2, 1))),
        (0.45, "io", dict(at=(0, 0, -0.13), lean=(10, 0, 0), chest=(4, 0, 0), head=(-26, 0, -6), rh=(-0.42, -0.44, 1.38), lh=(0.42, -0.44, 1.38))),
        (0.9, "io", dict(at=(0, 0, -0.05), lean=(-6, 0, 0), chest=(-14, 0, 0), head=(-20, 0, 6), rh=(-0.42, -0.24, 1.62), lh=(0.42, -0.24, 1.62))),
    ], loop=True)


def write(name, stance, clips):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(KNIGHT))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in [o for o in bpy.data.objects if o is not rig]:
        bpy.data.objects.remove(o)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    rig.animation_data_clear()
    clips(Puppet(rig, PIVOT, stance))
    OUT.mkdir(parents=True, exist_ok=True)
    export(OUT / f"{name}.glb")


write("hero_moves", HERO, heroes)
write("horde_moves", DEAD, horde)

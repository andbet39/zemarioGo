"""Le animazioni del Divoratore di Soli. Guarda -Y, la sua destra è -X. Tempi in secondi.

Regola di ogni colpo: raccoglie, si ferma un istante, e il colpo vero dura due o tre fotogrammi.
I tempi d'impatto servono al gioco: sono in arena/arena_boss.gd, e il test controlla che coincidano.
"""
import math

DRAG = dict(rh=(-2.15, 0.05, 1.55), rw=(-0.55, 0.78, -0.46), lh=(2.10, -1.35, 1.95), lw=(-0.2, -0.75, 0.6), two=0.0, grip=-0.95)

STANCE = dict(
    pivot=(0, -0.05, 3.3), pads=("pad.l", "pad.r"), knee_out=0.25,
    dangles=((("cape1", "cape2", "cape3", "cape4"), (0, 1, 0)), (("loin1", "loin2"), (0, -1, 0))),
    stance=dict(at=(0, 0.05, -0.32), lean=(6, -8, 0), spine=(10, 0, 0), chest=(12, -6, 0), head=(-14, 12, 0), jaw=6,
                lf=(0.22, -0.42, 0), rf=(-0.25, 0.42, 0), lfr=(0, 8), rfr=(0, -28), **DRAG))

S = {k: v for k, v in STANCE["stance"].items()}


def write(p):
    p.clip("Attesa", 2.4, [
        (0.0, "io", {}),
        (0.9, "io", dict(at=(0.03, 0.05, -0.42), spine=(13, 0, 0), chest=(17, -4, 2), head=(-18, 8, -3), jaw=17, rh=(-2.18, 0.02, 1.42), lh=(2.2, -1.25, 1.75))),
        (1.3, "io", dict(at=(0.04, 0.05, -0.40), chest=(16, -4, 2), head=(-15, 4, -5), jaw=13)),
        (2.4, "io", S),
    ], loop=True)

    p.clip("Passo", 1.0, stride(1.0, 0.95, 0.62), loop=True)

    p.clip("Ruggito", 1.9, [
        (0.0, "io", {}),
        (0.42, "io", dict(at=(0, 0.12, -0.78), lean=(16, 0, 0), spine=(24, 0, 0), chest=(26, 0, 0), head=(12, 0, 0), jaw=0,
                          rh=(-1.25, -1.35, 1.9), rw=(0.35, -0.9, 0.25), lh=(1.0, -1.45, 2.5), lw=(-0.8, -0.3, 0.5))),
        (0.50, "io", dict(at=(0, 0.14, -0.84))),
        (0.66, "burst", dict(at=(0, -0.10, 0.02), lean=(-8, 0, 0), spine=(-14, 0, 0), chest=(-26, 0, 0), head=(-26, 0, 0), jaw=52,
                             rh=(-3.05, 0.05, 3.5), rw=(-0.75, -0.25, 0.75), lh=(3.05, 0.0, 3.4), lw=(0.2, -0.5, 0.9), tremble=0.05)),
        (1.35, "io", dict(at=(0, -0.16, -0.05), chest=(-30, 5, 0), head=(-24, -8, 0), jaw=58, tremble=0.035)),
        (1.55, "io", dict(tremble=0.0, jaw=30, chest=(-10, 0, 0), head=(-20, 0, 0))),
        (1.9, "io", {**S, "tremble": 0.0}),
    ])

    # L'arma torna indietro sopra la testa, si ferma, e viene giù in tre fotogrammi. Impatto a 1.00.
    p.clip("Mannaia", 2.0, [
        (0.0, "io", {}),
        (0.40, "io", dict(at=(-0.25, 0.42, -0.42), lean=(-4, -24, -4), spine=(-6, -14, 0), chest=(-8, -18, 0), head=(4, 46, 0), jaw=10,
                          rh=(-1.55, 0.55, 4.3), rw=(-0.25, 0.75, 0.62), two=1.0, lf=(0.30, -0.55, 0.0), rf=(-0.35, 0.62, 0))),
        (0.72, "out", dict(at=(-0.12, 0.62, -0.16), lean=(-12, -12, 0), spine=(-14, -6, 0), chest=(-20, -8, 0), head=(20, 20, 0), jaw=34,
                           rh=(-0.55, 0.85, 5.15), rw=(0.12, 0.90, -0.25), lf=(0.32, -0.55, 0.60), lfr=(-18, 6))),
        (0.88, "io", dict(at=(-0.10, 0.72, -0.12), chest=(-25, -8, 0), rh=(-0.52, 1.0, 5.1), rw=(0.12, 0.85, -0.45), jaw=40, tremble=0.02)),
        (1.00, "snap", dict(at=(0, -0.95, -0.80), lean=(24, 0, 0), spine=(26, 0, 0), chest=(24, 4, 0), head=(-34, 0, 0), jaw=50, carry=0.0, tremble=0,
                            rh=(-0.30, -3.05, 0.70), rw=(0.03, -1, -0.12), lf=(0.40, -1.50, 0), lfr=(0, 6), rf=(-0.45, 0.72, 0.05), rfr=(30, -20))),
        (1.08, "out", dict(at=(0, -0.92, -0.62), rh=(-0.30, -3.02, 0.84), chest=(20, 4, 0), jaw=44)),
        (1.18, "io", dict(at=(0, -0.95, -0.84), rh=(-0.30, -3.05, 0.72), chest=(26, 4, 0), jaw=30)),
        (1.46, "io", dict(at=(0, -0.90, -0.80), chest=(24, -4, 0), head=(-30, 10, 0), jaw=18)),
        (1.64, "in", dict(at=(-0.1, -0.30, -0.62), lean=(8, -14, 0), spine=(8, -8, 0), chest=(4, -16, 0), head=(-10, 20, 0), rh=(-1.3, -1.9, 1.75), rw=(-0.4, -0.9, 0.35), lf=(0.3, -0.9, 0.2))),
        (2.0, "io", {**S, "carry": 1.0, "two": 0.0}),
    ])

    # Da destra a sinistra, bassa, con tutto il corpo che la segue. Il filo passa davanti a 0.80.
    p.clip("Falciata", 1.6, [
        (0.0, "io", {}),
        (0.42, "io", dict(at=(-0.38, 0.30, -0.55), lean=(6, -34, -6), spine=(8, -26, 0), chest=(6, -30, 0), head=(-10, 74, 0), jaw=8,
                          rh=(-2.35, 1.75, 2.35), rw=(-0.15, 0.95, 0.30), lh=(1.35, -1.75, 2.6), lw=(-0.7, -0.5, 0.5), lf=(0.25, -0.60, 0))),
        (0.66, "io", dict(at=(-0.46, 0.36, -0.66), chest=(6, -36, 0), rh=(-2.25, 1.95, 2.25), rw=(0.05, 0.98, 0.22), jaw=16, tremble=0.015)),
        (0.80, "in", dict(at=(-0.05, -0.45, -0.72), lean=(14, 4, 0), spine=(14, 6, 0), chest=(12, 8, 0), head=(-26, 0, 0), jaw=46, tremble=0,
                          rh=(-1.35, -2.65, 1.45), rw=(-0.42, -1, -0.10), lh=(2.7, -0.2, 2.9), lw=(0.4, 0.3, 0.8), lf=(0.42, -0.95, 0), rf=(-0.3, 0.55, 0.05), rfr=(20, -20))),
        (0.90, "lin", dict(at=(0.28, -0.40, -0.66), lean=(10, 34, 4), spine=(12, 26, 0), chest=(8, 30, 0), head=(-16, -40, 0),
                           rh=(1.55, -2.35, 1.75), rw=(0.94, -0.45, 0.0), lh=(2.6, 1.2, 2.8))),
        (1.06, "out", dict(at=(0.36, -0.22, -0.58), lean=(6, 42, 6), chest=(4, 40, 0), rh=(2.0, -1.35, 2.35), rw=(0.72, 0.72, 0.15), jaw=22)),
        (1.24, "io", dict(at=(0.34, -0.18, -0.60))),
        (1.6, "io", S),
    ])

    # Il rovescio: da sinistra a destra. Passa davanti a 0.56.
    p.clip("Rovescio", 1.4, [
        (0.0, "io", dict(at=(0.36, -0.10, -0.60), lean=(6, 42, 6), spine=(10, 26, 0), chest=(4, 40, 0), head=(-10, -52, 0), rh=(1.95, -1.25, 2.45), rw=(0.70, 0.74, 0.2),
                         lh=(2.5, 1.0, 2.6), lf=(0.42, -0.95, 0))),
        (0.36, "io", dict(at=(0.42, 0.10, -0.74), chest=(2, 46, 0), rh=(1.75, -0.95, 2.6), rw=(0.45, 0.88, 0.25), jaw=14, tremble=0.015)),
        (0.56, "in", dict(at=(0.05, -0.55, -0.70), lean=(14, 0, 0), spine=(14, 0, 0), chest=(14, -4, 0), head=(-28, 0, 0), jaw=50, tremble=0,
                          rh=(-0.75, -2.75, 1.35), rw=(-0.1, -1, -0.10), rf=(-0.35, -0.5, 0), rfr=(0, -10))),
        (0.66, "lin", dict(at=(-0.35, -0.45, -0.62), lean=(8, -34, -4), spine=(8, -24, 0), chest=(4, -30, 0), head=(-14, 40, 0), rh=(-2.9, -1.35, 1.9), rw=(-1, 0.05, 0.1))),
        (0.80, "out", dict(at=(-0.42, -0.3, -0.52), rh=(-2.95, -0.1, 2.4), rw=(-0.6, 0.85, 0.2), jaw=24)),
        (1.4, "io", S),
    ])

    # Si schiaccia e parte: i piedi lasciano terra a 0.50.
    p.clip("Balzo", 0.7, [
        (0.0, "io", {}),
        (0.36, "io", dict(at=(0, 0.18, -1.05), lean=(26, 0, 0), spine=(22, 0, 0), chest=(16, 0, 0), head=(-44, 0, 0), jaw=8,
                          rh=(-1.9, 0.9, 1.75), rw=(-0.3, 0.9, 0.15), lh=(1.9, 0.9, 1.7), lw=(0, 0.3, 1))),
        (0.46, "io", dict(at=(0, 0.20, -1.12))),
        (0.58, "burst", dict(at=(0, -0.05, 0.35), lean=(-6, 0, 0), spine=(-10, 0, 0), chest=(-16, 0, 0), head=(-10, 0, 0), jaw=44,
                             rh=(-0.7, -0.5, 5.35), rw=(0.05, 0.5, 0.86), two=1.0, lf=(0.05, 0.25, 0.35), rf=(-0.05, 0.4, 0.30), lfr=(50, 0), rfr=(55, 0))),
        (0.7, "io", dict(lf=(0.1, 0.0, 0.8), rf=(-0.1, 0.5, 0.65))),
    ])
    p.clip("InAria", 0.8, [
        (0.0, "io", dict(at=(0, 0.1, 0.2), lean=(-8, 0, 0), spine=(-14, 0, 0), chest=(-22, 0, 0), head=(24, 0, 0), jaw=50, two=1.0, rh=(-0.55, 0.75, 5.1), rw=(0.05, 0.95, -0.2),
                         lf=(0.25, -0.35, 1.25), rf=(-0.2, 0.45, 0.95), lfr=(25, 0), rfr=(50, 0))),
        (0.4, "io", dict(at=(0, 0.1, 0.26), chest=(-26, 0, 0), jaw=56, lf=(0.25, -0.30, 1.35))),
        (0.8, "io", dict(at=(0, 0.1, 0.2), chest=(-22, 0, 0), jaw=50, lf=(0.25, -0.35, 1.25))),
    ], loop=True)
    # Comincia già a terra: il gioco la fa partire all'impatto.
    p.clip("Schianto", 1.3, [
        (0.0, "io", dict(at=(0, -0.55, -1.18), lean=(28, 0, 0), spine=(26, 0, 0), chest=(24, 0, 0), head=(-20, 0, 0), jaw=30, carry=0.0, two=1.0,
                         rh=(-0.25, -2.95, 0.62), rw=(0.02, -1, -0.10), lf=(0.62, -0.95, 0), rf=(-0.62, 0.30, 0), lfr=(0, 20), rfr=(22, -30))),
        (0.09, "out", dict(at=(0, -0.50, -0.96), chest=(18, 0, 0), rh=(-0.25, -2.92, 0.82), jaw=48)),
        (0.22, "io", dict(at=(0, -0.55, -1.12), chest=(24, 0, 0), rh=(-0.25, -2.95, 0.64), jaw=26)),
        (0.55, "io", dict(at=(0, -0.52, -1.08), head=(-34, 0, 0))),
        (0.85, "io", dict(at=(-0.1, -0.2, -0.75), lean=(12, -8, 0), spine=(12, -6, 0), chest=(12, -12, 0), rh=(-1.4, -1.8, 1.4), rw=(-0.6, -0.7, -0.2), two=0.3)),
        (1.3, "io", {**S, "two": 0.0, "carry": 1.0}),
    ])

    p.clip("TurbineVia", 0.8, [
        (0.0, "io", {}),
        (0.55, "io", dict(at=(-0.2, 0.15, -0.85), lean=(8, -40, -8), spine=(8, -30, 0), chest=(6, -34, 0), head=(-12, 60, 0), jaw=12,
                          rh=(-2.1, 1.9, 2.0), rw=(0.1, 1, 0.12), lh=(1.0, -1.9, 2.5), lw=(-0.8, -0.4, 0.3), tremble=0.0)),
        (0.8, "io", dict(at=(-0.24, 0.18, -0.95), chest=(6, -42, 0), jaw=20, tremble=0.02)),
    ])
    whirl = dict(at=(0, -0.05, -0.62), lean=(10, 0, -9), spine=(8, 0, -8), chest=(6, 0, -6), head=(-20, 26, 0), jaw=46, rh=(-2.75, -0.55, 1.95), rw=(-1, -0.12, -0.04),
                 lh=(2.75, 0.35, 3.0), lw=(0.3, 0.3, 0.9), lf=(0.28, -0.35, 0), rf=(-0.28, 0.35, 0), lfr=(18, 0), rfr=(18, 0))
    p.clip("Turbine", 0.6, [
        (0.0, "lin", {**whirl, "spin": 0.0}),
        (0.15, "lin", dict(spin=90.0, at=(0.05, -0.05, -0.56), lf=(0.28, -0.35, 0.18), rf=(-0.28, 0.35, 0))),
        (0.30, "lin", dict(spin=180.0, at=(0, 0.0, -0.62), lf=(0.28, -0.35, 0), rf=(-0.28, 0.35, 0.18))),
        (0.45, "lin", dict(spin=270.0, at=(-0.05, -0.05, -0.56), lf=(0.28, -0.35, 0.18), rf=(-0.28, 0.35, 0))),
        (0.60, "lin", dict(spin=360.0, at=(0, -0.05, -0.62), lf=(0.28, -0.35, 0), rf=(-0.28, 0.35, 0))),
    ], loop=True)

    p.clip("Evocazione", 2.1, [
        (0.0, "io", {}),
        (0.45, "io", dict(at=(0, 0.1, 0.0), lean=(-6, 0, 0), spine=(-8, 0, 0), chest=(-14, -6, 0), head=(-20, 0, 0), jaw=22,
                          rh=(-1.15, -0.9, 4.25), rw=(0.08, 0.1, 1), lh=(1.6, -1.6, 1.5), lw=(-0.6, -0.6, 0.2), lf=(0.3, -0.45, 0.4))),
        (0.60, "io", dict(at=(0, 0.12, 0.04), rh=(-1.15, -0.9, 4.4))),
        (0.70, "snap", dict(at=(0, -0.2, -0.72), lean=(14, 0, 0), spine=(16, 0, 0), chest=(16, -6, 0), head=(-10, 0, 0), jaw=36,
                            rh=(-1.35, -1.55, 2.32), rw=(0.02, 0.02, 1), lh=(1.7, -1.9, 1.0), lw=(-0.9, -0.2, -0.2), lf=(0.38, -0.75, 0))),
        (0.95, "io", dict(at=(0, -0.2, -0.76), lh=(1.75, -1.95, 0.95), tremble=0.01)),
        # La mano sale come se tirasse su i morti dal pavimento.
        (1.55, "io", dict(at=(0, 0.05, -0.18), lean=(-4, 0, 0), spine=(-10, 0, 0), chest=(-22, 8, 0), head=(-34, 0, 0), jaw=56, lh=(2.35, -1.25, 4.25), lw=(-0.7, -0.6, -0.2), rh=(-1.4, -1.5, 1.80), tremble=0.04)),
        (1.75, "io", dict(tremble=0.02)),
        (2.1, "io", {**S, "tremble": 0.0}),
    ])

    # Cede: è il momento di colpirlo.
    knees = dict(at=(0, 0.05, -1.02), lean=(8, 0, 0), spine=(16, 4, 0), chest=(14, 6, 0), head=(18, -10, 6), jaw=26, carry=0.0, tremble=0.0, two=0.0,
                 rh=(-1.9, -1.1, 0.75), rw=(-0.55, -0.85, -0.16), lh=(1.55, -1.75, 0.42), lw=(-0.95, -0.2, 0.1),
                 lf=(0.10, 0.98, 0.10), rf=(-0.10, 0.98, 0.10), lfr=(62, 0), rfr=(62, 0))
    p.clip("Crollo", 0.9, [
        (0.0, "io", {}),
        (0.12, "burst", dict(at=(0.1, 0.55, -0.15), lean=(-16, 0, 8), spine=(-18, 0, 6), chest=(-24, 10, 0), head=(-34, 0, 8), jaw=58, rh=(-2.9, 0.1, 3.4), rw=(-0.8, 0.3, 0.6),
                             lh=(2.9, 0.0, 3.5), lw=(0.3, -0.2, 1), lf=(0.3, 0.2, 0.25), rf=(-0.3, 0.85, 0))),
        (0.32, "io", dict(at=(-0.1, 0.62, -0.25), lean=(-10, 0, -8), head=(-20, 10, -10))),
        (0.62, "in", {**knees, "at": (0, 0.05, -1.12), "chest": (22, 6, 0)}),
        (0.70, "out", dict(at=(0, 0.05, -0.98), chest=(12, 6, 0))),
        (0.9, "io", knees),
    ])
    p.clip("Scoperto", 1.4, [
        (0.0, "io", knees),
        (0.7, "io", dict(at=(0.06, 0.05, -1.10), spine=(20, 4, 0), chest=(20, 4, 3), head=(24, -4, -6), jaw=40, lh=(1.55, -1.75, 0.42))),
        (1.4, "io", knees),
    ], loop=True)
    p.clip("Rialzo", 0.9, [
        (0.0, "io", knees),
        (0.25, "io", dict(at=(0, 0.0, -1.18), chest=(26, 0, 0), head=(26, 0, 0), jaw=4, tremble=0.02)),
        (0.45, "burst", dict(at=(0, -0.05, -0.35), lean=(0, 0, 0), spine=(-6, 0, 0), chest=(-16, 0, 0), head=(-26, 0, 0), jaw=54, carry=1.0, rh=(-2.9, -0.4, 2.7), rw=(-0.7, -0.2, 0.7),
                             lh=(2.8, -0.5, 2.8), lw=(0.2, -0.4, 0.9), lf=(0.3, -0.5, 0), rf=(-0.3, 0.45, 0), lfr=(0, 8), rfr=(0, -28), tremble=0.03)),
        (0.62, "io", dict(tremble=0.0)),
        (0.9, "io", S),
    ])

    # L'eclissi: si solleva, le braccia aperte, il sole che gli esce dal petto.
    hung = dict(at=(0, 0.1, 1.5), lean=(-12, 0, 0), spine=(-14, 0, 0), chest=(-24, 0, 0), head=(-30, 0, 0), jaw=54, rh=(-2.95, 0.2, 3.75), rw=(-0.55, -0.2, 0.85), lh=(2.95, 0.2, 3.75), lw=(0.4, -0.4, 0.85),
                lf=(-0.15, 0.35, 1.42), rf=(0.12, 0.62, 1.62), lfr=(58, 0), rfr=(66, 0), tremble=0.02)
    p.clip("EclissiVia", 1.1, [
        (0.0, "io", {}),
        (0.45, "io", dict(at=(0, 0.1, -0.85), lean=(20, 0, 0), spine=(24, 0, 0), chest=(24, 0, 0), head=(20, 0, 0), jaw=0, rh=(-1.2, -1.3, 2.3), rw=(0.3, -0.8, 0.5), lh=(1.0, -1.4, 2.5), lw=(-0.8, -0.3, 0.5), tremble=0.03)),
        (0.80, "burst", hung),
        (1.1, "io", dict(at=(0, 0.1, 1.62))),
    ])
    p.clip("Eclissi", 1.6, [
        (0.0, "io", {**hung, "at": (0, 0.1, 1.62)}),
        (0.8, "io", dict(at=(0, 0.1, 1.38), chest=(-28, 0, 0), jaw=60, rh=(-2.95, 0.3, 3.55), lh=(2.95, 0.3, 3.55), lf=(-0.15, 0.40, 1.22), rf=(0.12, 0.66, 1.42))),
        (1.6, "io", {**hung, "at": (0, 0.1, 1.62)}),
    ], loop=True)
    p.clip("EclissiFine", 0.9, [
        (0.0, "io", {**hung, "tremble": 0.0}),
        (0.20, "in", dict(at=(0, -0.1, -0.95), lean=(16, 0, 0), spine=(18, 0, 0), chest=(20, 0, 0), head=(-12, 0, 0), jaw=20, rh=(-2.2, -0.6, 1.3), rw=(-0.5, -0.8, -0.2), lh=(2.0, -1.2, 0.9), lw=(-0.6, -0.6, 0.2),
                          lf=(0.35, -0.5, 0), rf=(-0.35, 0.45, 0), lfr=(0, 8), rfr=(0, -20))),
        (0.32, "out", dict(at=(0, -0.1, -0.75))),
        (0.9, "io", S),
    ])

    # La nascita. Il pavimento è a zero: le mani escono prima di lui e lo tirano su.
    p.clip("Nascita", 3.6, [
        (0.0, "io", dict(at=(0, 0.2, -7.4), carry=0.0, lean=(0, 0, 0), spine=(4, 0, 0), chest=(6, 0, 0), head=(10, 0, 0), jaw=0, rh=(-1.5, -0.8, -5.2), rw=(0.1, 0.2, 1), lh=(1.5, -0.8, -2.6), lw=(-0.7, -0.4, 0.4),
                         lf=(0, 0, -6.2), rf=(0, 0, -6.2), lfr=(20, 0), rfr=(20, 0))),
        (0.30, "io", dict(at=(0, 0.2, -6.8), tremble=0.02, lh=(1.4, -0.8, -1.4))),
        (0.42, "burst", dict(at=(0, 0.1, -6.0), lh=(1.35, -1.0, 1.15), lw=(-0.6, -0.8, 0.1), spine=(4, 8, 0))),
        (0.66, "io", dict(lh=(1.40, -1.15, 1.25))),
        (0.80, "snap", dict(at=(0.1, 0.0, -5.75), lh=(1.75, -1.75, 0.34), lw=(-0.95, -0.25, 0.05))),
        (1.10, "io", dict(at=(0.12, 0.0, -5.6), tremble=0.03, rh=(-1.5, -0.9, -4.0))),
        (1.22, "burst", dict(at=(0, 0.0, -4.95), rh=(-1.5, -0.9, 1.35), rw=(0.05, 0.25, 1), spine=(4, -8, 0))),
        (1.42, "io", dict(rh=(-1.5, -0.9, 1.5), rw=(0.02, 0.45, 0.9))),
        (1.56, "snap", dict(at=(0, 0.0, -4.7), rh=(-1.75, -1.65, 0.42), rw=(-0.22, -1, -0.04))),
        (1.80, "io", dict(at=(0, 0.05, -4.6), tremble=0.03, head=(26, 0, 0))),
        (2.35, "io", dict(at=(0, 0.0, -2.75), lean=(8, 0, 0), spine=(18, 4, 0), chest=(20, 4, 0), head=(-10, 0, 0), jaw=16, tremble=0.03, lf=(0.05, -0.2, -2.3), rf=(-0.05, 0.2, -2.7))),
        (2.70, "io", dict(at=(0.18, -0.05, -1.55), lean=(22, 6, 0), spine=(24, 6, 0), chest=(20, 4, 0), head=(-34, 0, 0), jaw=26, lf=(0.45, -0.95, 0.35), lfr=(-10, 10), rf=(-0.05, 0.6, -1.6))),
        (2.84, "in", dict(at=(0.16, -0.12, -1.35), lf=(0.45, -0.95, 0.0), lfr=(0, 10))),
        (3.15, "io", dict(at=(0, -0.05, -1.05), lean=(20, 0, 0), spine=(22, 0, 0), chest=(20, 0, 0), rf=(-0.35, 0.45, 0.25), rfr=(20, -20), tremble=0.015)),
        (3.6, "io", {**S, "carry": 1.0, "tremble": 0.0, "at": (0, 0.05, -0.62), "chest": (20, -6, 0), "head": (-6, 8, 0)}),
    ])

    p.clip("Morte", 3.2, [
        (0.0, "io", dict(carry=0.0)),
        (0.10, "burst", dict(at=(0.1, 0.70, -0.10), lean=(-18, 0, 8), spine=(-20, 0, 6), chest=(-26, 14, 0), head=(-36, 0, 12), jaw=60, rh=(-2.9, 0.6, 3.6), rw=(-0.8, 0.4, 0.5), lh=(2.9, 0.4, 3.6),
                             lw=(0.3, -0.2, 1), lf=(0.3, 0.3, 0.3), rf=(-0.3, 0.95, 0))),
        (0.45, "io", dict(at=(-0.2, 0.60, -0.45), lean=(6, 10, -8), spine=(18, 10, -8), chest=(22, 14, 0), head=(16, -10, -8), jaw=34, lh=(0.35, -1.05, 2.75), lw=(-0.9, 0.0, 0.4), rh=(-2.3, -0.4, 1.35),
                          rw=(-0.7, -0.6, -0.35), lf=(0.3, -0.2, 0), tremble=0.02)),
        (0.95, "io", dict(at=(0.25, 0.45, -0.55), lean=(8, -6, 10), chest=(26, 6, 0), head=(20, 8, 10))),
        (1.22, "in", {**knees, "at": (0, 0.05, -1.14), "lh": (0.35, -1.25, 2.0), "lw": (-0.9, 0.0, 0.4), "tremble": 0.02}),
        (1.32, "out", dict(at=(0, 0.05, -0.98))),
        (1.65, "io", dict(at=(0, 0.05, -1.08), chest=(28, 0, 0), head=(26, 0, 0), jaw=8)),
        # Il sole se ne va da lui.
        (1.95, "burst", dict(at=(0, 0.0, -0.72), lean=(-10, 0, 0), spine=(-20, 0, 0), chest=(-32, 0, 0), head=(-40, 0, 0), jaw=66, rh=(-2.95, 0.5, 2.95), rw=(-0.8, 0.2, -0.5), lh=(2.95, 0.5, 2.95),
                             lw=(0.3, 0.2, 1), tremble=0.04)),
        (3.0, "lin", dict(at=(0, 0.0, -0.55), chest=(-38, 0, 0), jaw=70, tremble=0.11)),
        (3.2, "lin", dict(tremble=0.15)),
    ])


def stride(seconds, reach, lift):
    """Il passo sul posto: ogni piede sta a terra metà del tempo e scorre indietro; il bacino cade sul piede d'appoggio."""
    keys = []
    n = 12

    def foot(q, out):
        q %= 1.0
        if q < 0.5:
            return (out, -reach + reach * 4 * q, 0), (0, 0)
        t = (q - 0.5) * 2
        s = t * t * (3 - 2 * t)
        return (out, reach - 2 * reach * s, lift * math.sin(math.pi * t) ** 0.8), (34 * (1 - t) - 24 * t * math.sin(math.pi * t), 0)

    for i in range(n + 1):
        q = i / n
        (lf, lr), (rf, rr) = foot(q, 0.12), foot(q + 0.5, -0.12)
        side = math.sin(math.tau * q)
        drop = math.cos(2 * math.tau * (q - 0.10))
        keys.append((q * seconds, "lin", dict(
            at=(0.20 * side, -0.10, -0.36 - 0.13 * drop), lean=(12, -9 * math.cos(math.tau * q), 5 * side), spine=(12, 5 * math.cos(math.tau * q), -4 * side),
            chest=(12 - 4 * drop, 12 * math.cos(math.tau * q), -4 * side), head=(-24 + 5 * drop, -6 * math.cos(math.tau * q), 3 * side), jaw=14 + 7 * drop,
            lf=lf, rf=rf, lfr=lr, rfr=rr,
            rh=(-2.2, 0.15 + 0.22 * math.cos(math.tau * q), 1.55 - 0.07 * drop), rw=(-0.45, 0.85, -0.44),
            lh=(2.15, -0.75 + 0.75 * math.cos(math.tau * (q + 0.5)), 1.7 + 0.2 * abs(side)), lw=(-0.2, -0.75, 0.6))))
    return keys

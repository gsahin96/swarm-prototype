"""The twelve heroes and the commander. All share the rig of CharacterRig.offsets, because every motion was made for it.
Weapons sit in the fists and point along +Z; the archer's bow must keep its tips where HeroView ties the string."""
from sculpt import *
from monsters import (ease, skirt_weights, cape_weights, robe, flap, feet, fists, horn, arc3, sword, staff, humanoid, skull, SIDES, BONE, IRON, WOOD, LEATHER, GOLD)

STEEL = col("b9c2d2")
FACE = col("f0b98e")


def face(m, skin=FACE, size=1.0, eye=col("2a2230"), nose=True, tris=260, at=(0, 0.0, 0)):
    h = m.at[HEAD] + at
    s = size
    p = [ball(h + (0, 0.15 * s, 0), (0.165 * s, 0.185 * s, 0.175 * s)), ball(h + (0, 0.05 * s, 0.045 * s), (0.125 * s, 0.1 * s, 0.12 * s)),
         cap(h + (0.09 * s, 0.205 * s, 0.13 * s), h + (-0.09 * s, 0.205 * s, 0.13 * s), 0.035 * s), cap(m.at[CHEST] + (0, 0.16, 0), h, 0.075, 0.075, CHEST)]
    if nose:
        p.append(cap(h + (0, 0.16 * s, 0.16 * s), h + (0, 0.105 * s, 0.2 * s), 0.02 * s, 0.032 * s, None, mix(skin, col("d8785a"), 0.25)))
    m.blob(p, skin, HEAD, k=0.04, voxel=0.014, tris=tris)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.012), (0.03 * s, 0), (0, 0.012)], 7, (0.8, 1.2)), h + (0.066 * s * side, 0.15 * s, 0.163 * s), turn(90, 14 * side)), eye, HEAD, angle=60, ao=False)


def belt(m, tone, buckle=GOLD, r=0.19, y=0.07, squash=0.8):
    h = m.at[HIPS]
    m.solid(move(lathe([(r, -0.04), (r + 0.018, 0), (r, 0.04)], 14, (1, squash)), h + (0, y, 0)), tone, HIPS)
    m.solid(move(chunk((0.1, 0.09, 0.03), 0.012), h + (0, y, (r + 0.015) * squash)), buckle, HIPS)


def boots(m, tone, cuff=None, r=0.08, top=0.5):
    for side, _, _, _, l, sh, foot in SIDES:
        a, b = m.at[sh], m.at[foot]
        y = -0.38 * top
        m.solid(move(lathe([(0.082, -0.36), (0.09, -0.24), (0.105, y), (0.1, y + 0.02)], 9), a), tone, sh, angle=50)
        if cuff is not None:
            m.solid(move(lathe([(0.1, y - 0.03), (0.122, y), (0.1, y + 0.05)], 9), a), cuff, sh, angle=40)
    feet(m, dark(tone, 0.12), r, 0.2, 60)


def bracers(m, tone, trim=None, r=0.07):
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(r, -0.11), (r * 1.35, 0.07), (r * 1.2, 0.09)], 9), m.at[a] + (0, -0.13, 0)), tone, a, angle=40)
        if trim is not None:
            m.solid(move(lathe([(r * 1.38, -0.02), (r * 1.5, 0), (r * 1.38, 0.02)], 9), m.at[a] + (0, -0.06, 0)), trim, a)


def pauldron(m, tone, trim, r=0.17, layers=2, lift=0.05, out=0.02):
    for side, part in ((-1, R_ARM), (1, L_ARM)):
        j = m.at[part]
        for n in range(layers):
            q = r * (1 - 0.14 * n)
            y = lift - 0.085 * n
            m.solid(move(lathe([(q, -0.05), (q * 0.98, 0.02), (q * 0.66, 0.1), (0, 0.13)], 10), j + (out * side, y, 0), turn(0, 0, -16 * side)), light(tone, 0.08) if n == 0 else tone, part, angle=45)
            m.solid(move(lathe([(q * 0.99, -0.062), (q * 1.06, -0.045), (q * 0.99, -0.025)], 10), j + (out * side, y, 0), turn(0, 0, -16 * side)), trim, part)


def cape(m, tone, top=0.52, bottom=0.86, low=0.24, back=0.34, ragged=0.0, folds=4, inner=None, seed=1, edge=None, rows=8, cols=11):
    y0 = m.at[CHEST][1] + 0.19

    def paint(v):
        c = np.outer(0.86 + 0.22 * np.sin(v[:, 0] * 17 + 0.5), tone)
        if edge is not None:
            c[v[:, 1] < low + 0.09 + ragged] = edge
        return c
    m.solid(sheet(cloak(top, bottom, y0, low, -0.17, -back, rows=rows, cols=cols, folds=folds, depth=0.045, ragged=ragged, seed=seed), 0.026), paint, CHEST, angle=60, weights=cape_weights(m))


def hood(m, tone, trim=None, point=0.36, open_=(0.135, 0.165, 0.16), size=1.0, tris=330):
    h = m.at[HEAD]
    s = size
    p = [ball(h + (0, 0.17 * s, -0.035), (0.225 * s, 0.235 * s, 0.225 * s)), cap(h + (0, 0.3 * s, -0.12), h + (0, 0.3 * s + point * 0.25, -0.12 - point * 0.75), 0.13 * s, 0.03), ball(h + (0, -0.02, -0.03), (0.215 * s, 0.12, 0.18 * s))]
    m.blob(p, tone, HEAD, k=0.08, voxel=0.016, tris=tris, cuts=[ball(h + (0, 0.14 * s, 0.185), open_)], cut_k=0.02, cut_color=trim)


def hair(m, prims, tone, tris=240, bone=HEAD, k=0.05):
    m.blob(prims, tone, bone, k=k, voxel=0.015, tris=tris)


def beard(m, tone, long=0.26, wide=0.12, tris=170):
    h = m.at[HEAD]
    m.blob([ball(h + (0, 0.045, 0.1), (wide, 0.075, 0.085)), cap(h + (0, 0.02, 0.13), h + (0, -long, 0.15), wide * 0.72, 0.015), cap(h + (0.075, 0.085, 0.16), h + (-0.075, 0.085, 0.16), 0.028)], tone, HEAD, k=0.05, voxel=0.014, tris=tris,
           cuts=[ball(h + (0, 0.055, 0.205), (0.045, 0.016, 0.04))])


def mage():
    """Small, thin and very old: more hat, beard and staff than man. He has a skeleton of his own, like the barbarian."""
    o = rig(hip=0.84, spine=0.13, chest=0.21, head=0.225, shoulder=0.175, lift=0.1, upper=0.27, fore=0.26, leg=0.085, thigh=0.37, shin=0.36, lean=0.035)
    o[CAPE], o[HEM] = (0, 0.15, -0.1), (0, -0.5, -0.05)
    m = Model("mage", o)
    blue, deep, trim = col("2f56d8"), col("1d2f8c"), col("f2bd4a")
    humanoid(m, blue, blue, deep, arm=(0.06, 0.054, 0.062), leg=(0.07, 0.055, 0.045), torso=(0.15, 0.17, 0.112), waist=(0.112, 0.094), tris=480)
    robe(m, blue, m.at[HIPS][1] + 0.08, 0.035, 0.122, 0.3, folds=6, depth=0.1, seg=30, rows=7, flare=1.7, hem=trim, hold=0.3)
    flap(m, deep, 0, 0.14, 0.15, m.at[HIPS][1] + 0.05, 0.13, 0.0, 1, 0.11, trim)
    belt(m, trim, col("7fe8ff"), 0.125)
    c, h = m.at[CHEST], m.at[HEAD]
    for a in (R_FORE, L_FORE):                          # sleeves far too wide for such arms: they hang open at the wrist
        y = m.at[a][1]
        m.solid(move(lathe([(0.056, 0.1), (0.085, -0.04), (0.135, -0.19), (0.155, -0.235), (0.0, -0.13)], 12, (1, 1.15)), m.at[a] + (0, -0.02, -0.015)), lambda v, y=y: np.where((v[:, 1] < y - 0.2)[:, None], trim, blue), a, angle=40)
    fists(m, FACE, 0.052, 46)
    feet(m, LEATHER, 0.058, 0.17, 44)
    # The cloak: narrow at the neck, long, and it comes after him.
    cape(m, deep, 0.3, 0.74, 0.1, 0.42, 0.05, 4, seed=4, edge=trim)
    m.solid(move(lathe([(0.235, -0.1), (0.225, -0.03), (0.16, 0.07), (0.085, 0.14)], 16, (1, 0.8)), c + (0, 0.125, -0.005)), lambda v: np.where((v[:, 1] < c[1] + 0.06)[:, None], trim, deep), CHEST, angle=60)
    m.solid(move(blade([(0, -0.065, 0), (0, 0, 0), (0, 0.065, 0)], [0, 0.05, 0], None, 0.025, (0, 0, 1)), c + (0, 0.1, 0.185)), col("9cf0ff"), CHEST, glow=0.7)
    face(m, size=0.94)
    white = col("f3f1ee")
    beard(m, white, 0.5, 0.11, 210)
    hair(m, [ball(h + (0, 0.1, -0.08), (0.17, 0.17, 0.13)), ball(h + (0.12, 0.0, -0.05), (0.062, 0.15, 0.085)), ball(h + (-0.12, 0.0, -0.05), (0.062, 0.15, 0.085))], white, 150)
    for side in (-1, 1):
        m.solid(blade([h + (0.02 * side, 0.2, 0.17), h + (0.08 * side, 0.225, 0.175), h + (0.17 * side, 0.2, 0.13)], [0.014, 0.026, 0.0], None, 0.022, (0, 0, 1)), white, HEAD, ao=False)
    # The hat: a broad brim that dips, a tall cone that has given way twice, a band and stars.
    seg = 22
    v, f = [], []
    for ring_, (r, y) in enumerate(((0.165, 0.0), (0.3, -0.012), (0.43, 0.0), (0.43, -0.022), (0.29, -0.036), (0.165, -0.03))):
        for i in range(seg):
            a = math.tau * i / seg
            dip = 0.06 * math.sin(a * 2 + 0.7) * (r / 0.43) ** 2 - 0.06 * (r / 0.43) ** 2 * max(0, math.cos(a))
            v.append((math.sin(a) * r, y + dip, math.cos(a) * r))
    for q in range(5):
        for i in range(seg):
            j = (i + 1) % seg
            f.append((q * seg + i, q * seg + j, (q + 1) * seg + j, (q + 1) * seg + i))
    hat = h + (0, 0.25, -0.01)
    tilt = turn(-7)
    m.solid(move((np.array(v), f), hat, tilt), lambda q: np.where((np.hypot(q[:, 0], q[:, 2] - hat[2]) > 0.4)[:, None], trim, blue), HEAD, angle=50)
    m.solid(tube([hat + (0, -0.02, 0), hat + (0, 0.19, -0.02), hat + (0.01, 0.41, -0.07), hat + (0.03, 0.6, -0.17), hat + (0.1, 0.7, -0.33), hat + (0.16, 0.63, -0.47), hat + (0.18, 0.52, -0.54)], [0.2, 0.158, 0.115, 0.078, 0.052, 0.03, 0.0], 14), blue, HEAD, angle=60)
    m.solid(move(lathe([(0.195, -0.035), (0.207, 0), (0.183, 0.045)], 16), hat + (0, 0.04, 0), tilt), trim, HEAD)
    m.solid(move(lathe([(0, -0.036), (0.034, 0), (0, 0.036)], 7), hat + (0.18, 0.5, -0.545)), trim, HEAD, glow=0.3)
    for a, y, s in ((20, 0.16, 1.0), (-60, 0.22, 0.7), (150, 0.18, 0.8), (70, 0.34, 0.6)):
        r = turn(0, a)
        m.solid(move(blade([(0, -0.05 * s, 0), (0, 0, 0.004), (0, 0.05 * s, 0)], [0, 0.036 * s, 0], None, 0.015, (0, 0, 1)), hat + r @ np.array((0, y, 0.174 - 0.13 * y)), r), col("ffe28a"), HEAD, glow=0.6)
    # The staff is longer than he is: a root that closes round a crystal.
    staff(m, R_HAND, -0.74, 0.86, 0.027, col("7a4c2c"), 0.016)
    j = m.at[R_HAND] + (0, 0, 1.08)
    m.solid(move(lathe([(0, -0.2), (0.115, -0.03), (0.1, 0.07), (0, 0.23)], 6), j, ALONG_Z), col("6fe6ff"), R_HAND, angle=10, glow=0.9)
    for n in range(3):
        r = turn(0, 0, n * 120 + 30)
        m.solid(move(horn([(0, 0.0, -0.27), (0, 0.13, -0.17), (0, 0.18, 0.0), (0, 0.12, 0.17), (0, 0.05, 0.2)], 0.03, 5), j, r), col("7a4c2c"), R_HAND, angle=60)
    m.solid(move(lathe([(0.03, -0.03), (0.05, 0), (0.03, 0.03)], 8), j + (0, 0, -0.25), ALONG_Z), trim, R_HAND)
    # A book at the hip, nearly as wide as he.
    m.solid(move(chunk((0.06, 0.19, 0.15), 0.014), m.at[HIPS] + (0.165, -0.06, 0.02), turn(0, -8, -8)), col("8a2f3a"), HIPS)
    m.solid(move(chunk((0.042, 0.16, 0.155), 0.008), m.at[HIPS] + (0.167, -0.06, 0.026), turn(0, -8, -8)), col("f0e6cc"), HIPS)
    return m.finish()


def archer():
    m = Model("archer")
    green, deep, leather, red = col("2f8f45"), col("1f5e35"), col("7c4f2c"), col("cc2f22")
    humanoid(m, green, FACE, col("5a4230"), arm=(0.08, 0.066, 0.055), leg=(0.1, 0.08, 0.065), torso=(0.215, 0.19, 0.145), waist=(0.16, 0.13), tris=620)
    robe(m, deep, m.at[HIPS][1] + 0.07, 0.6, 0.18, 0.31, folds=6, depth=0.08, seg=20, rows=4, ragged=0.07, hem=light(green, 0.15), hold=0.3)
    belt(m, leather)
    c, h = m.at[CHEST], m.at[HEAD]
    m.solid(move(lathe([(0.19, -0.2), (0.235, -0.04), (0.24, 0.08), (0.17, 0.17)], 12, (1, 0.72)), c + (0, 0.03, 0)), leather, CHEST, angle=45)
    m.solid(tube([c + (0.2, 0.17, 0.02), c + (0.05, 0.05, 0.175), c + (-0.16, -0.17, 0.12)], 0.026, 5), dark(leather, 0.4), CHEST, angle=60)
    m.solid(tube([c + (-0.2, 0.17, -0.08), c + (0.0, 0.0, -0.17), c + (0.17, -0.17, -0.08)], 0.026, 5), dark(leather, 0.4), CHEST, angle=60)
    bracers(m, leather, GOLD, 0.064)
    boots(m, leather, light(leather, 0.2), 0.075, 0.45)
    fists(m, dark(leather, 0.2), 0.064, 50)
    cape(m, red, 0.46, 0.72, 0.42, 0.34, 0.1, 3, seed=3)
    m.solid(move(lathe([(0.31, -0.07), (0.27, 0.03), (0.15, 0.11)], 16, (1, 0.8)), c + (0, 0.16, -0.01)), red, CHEST, angle=60)
    m.solid(move(lathe([(0, -0.01), (0.045, 0), (0, 0.02)], 8), c + (0.12, 0.17, 0.2), turn(70)), GOLD, CHEST)
    face(m, eye=col("245a34"))
    hair(m, [ball(h + (0, 0.21, 0.06), (0.16, 0.1, 0.12)), ball(h + (0.12, 0.13, 0.07), (0.05, 0.1, 0.06)), ball(h + (-0.12, 0.13, 0.07), (0.05, 0.1, 0.06))], col("d98f3a"), 120)
    hood(m, green, light(green, 0.25), 0.42, (0.14, 0.165, 0.17))
    m.solid(blade([h + (-0.19, 0.24, -0.02), h + (-0.25, 0.42, -0.12), h + (-0.24, 0.55, -0.3), h + (-0.2, 0.58, -0.42)], [0.015, 0.05, 0.05, 0], None, 0.012, (1, 0.2, 0)), col("f4ece0"), HEAD, angle=60)
    m.solid(blade([h + (-0.18, 0.22, -0.03), h + (-0.22, 0.34, -0.14), h + (-0.21, 0.42, -0.28)], [0.012, 0.035, 0], None, 0.012, (1, 0.2, 0)), red, HEAD, angle=60)
    # Quiver, mouth at the right shoulder.
    lean = turn(0, 0, 20)
    q = c + (-0.1, 0.14, -0.28)
    m.solid(move(lathe([(0.07, -0.3), (0.085, -0.28), (0.1, 0.24), (0.115, 0.29), (0.09, 0.29), (0.085, 0.2), (0, 0.2)], 10), q, lean), lambda v: np.where((v[:, 1] > q[1] + 0.2)[:, None], GOLD, dark(leather, 0.1)), CHEST, angle=40)
    for n, (x, z) in enumerate(((0.03, 0.02), (-0.03, 0.03), (0.0, -0.035), (-0.04, -0.02))):
        base = q + lean @ np.array((x, 0.18, z))
        tip = q + lean @ np.array((x * 1.4, 0.4 + 0.03 * (n % 2), z * 1.4))
        m.solid(tube([base, tip], 0.01, 4), col("d8b888"), CHEST)
        for a in (0, 90):
            m.solid(move(blade([(0, -0.1, 0), (0, -0.05, 0), (0, 0.02, 0)], [0.0, 0.032, 0.026], None, 0.006, (0, 0, 1)), tip, lean @ turn(0, a + 20 * n)), (col("f4f0e6"), red)[n % 2], CHEST, ao=False)
    # The bow: tips at (0, 0.29, +-0.72) from the fist, where HeroView ties the string.
    j = m.at[L_HAND]
    pts, rad = [], []
    for n in range(-6, 7):
        a = n * 0.18
        pts.append(j + (0, 0.62 - math.cos(a) * 0.62 - 0.03, math.sin(a) * 0.72 / math.sin(1.08)))
        rad.append(0.034 - 0.003 * abs(n))
    m.solid(tube(pts, rad, 6, 1.5, (1, 0, 0)), lambda v: np.where((np.abs(v[:, 2] - j[2]) > 0.57)[:, None], GOLD, col("8f5a2c")), L_HAND, angle=60)
    for way in (-1, 1):
        m.solid(horn([j + (0, 0.25, 0.7 * way), j + (0, 0.33, 0.76 * way), j + (0, 0.36, 0.7 * way)], 0.03, 5), GOLD, L_HAND)
        m.solid(blade([j + (0, 0.02, 0.2 * way), j + (0, -0.09, 0.3 * way), j + (0, -0.05, 0.44 * way)], [0.02, 0.045, 0], None, 0.012, (1, 0, 0)), light(green, 0.15), L_HAND)
    m.solid(tube([j + (0, -0.03, -0.09), j + (0, -0.03, 0.09)], 0.042, 7), dark(leather, 0.3), L_HAND)
    return m.finish()


def plate(m, tone, trim, r=0.25):
    c = m.at[CHEST]
    m.solid(move(lathe([(0.185, -0.23), (r * 0.98, -0.05), (r * 1.06, 0.08), (r * 0.85, 0.18), (0.12, 0.23)], 14, (1, 0.74)), c + (0, 0.02, 0)), tone, CHEST, angle=50)
    m.solid(blade([c + (0, 0.17, 0.17), c + (0, 0.05, 0.215), c + (0, -0.18, 0.155)], [0.06, 0.065, 0.02], None, 0.02, (0, 0, 1)), trim, CHEST, angle=20)
    m.solid(move(lathe([(0.13, -0.03), (0.15, 0.0), (0.12, 0.05)], 12), c + (0, 0.22, 0)), trim, CHEST)


def greaves(m, tone, trim):
    for side, _, _, _, l, sh, foot in SIDES:
        a, b = m.at[sh], m.at[foot]
        m.solid(move(lathe([(0.085, -0.34), (0.105, -0.2), (0.115, -0.06), (0.1, 0.0)], 9), a), tone, sh, angle=45)
        m.solid(move(chunk((0.13, 0.14, 0.09), 0.03, 0.7), a + (0, 0.0, 0.075)), trim, sh)
        m.solid(move(lathe([(0.12, -0.18), (0.13, 0.0), (0.12, 0.06)], 9), m.at[l] + (0.01 * side, -0.14, 0)), tone, l, angle=45)
        m.solid(move(chunk((0.16, 0.11, 0.3), 0.04, 0.8), b + (0, -0.012, 0.055)), tone, foot, angle=30)


def warrior():
    m = Model("warrior")
    steel, dim, orange, gold = col("c6cfdf"), col("4a5068"), col("f0701c"), col("f4bd48")
    humanoid(m, dim, dim, dim, arm=(0.09, 0.075, 0.07), leg=(0.105, 0.085, 0.07), tris=520)
    plate(m, steel, gold)
    pauldron(m, steel, gold, 0.185, 3)
    bracers(m, steel, gold, 0.076)
    greaves(m, steel, gold)
    fists(m, dark(steel, 0.25), 0.075, 60)
    belt(m, dark(LEATHER, 0.1), gold, 0.195)
    robe(m, orange, m.at[HIPS][1] + 0.05, 0.56, 0.18, 0.29, folds=8, depth=0.08, seg=24, rows=4, hem=gold, hold=0.35)
    cape(m, orange, 0.52, 0.92, 0.2, 0.42, 0.0, 4, edge=gold)
    # Helmet: face plate with a slit, nose guard, and a crest like a comb.
    h = m.at[HEAD]
    m.blob([ball(h + (0, 0.16, -0.01), (0.2, 0.215, 0.215)), slab(h + (0, 0.04, 0.09), (0.12, 0.09, 0.1), 0.05), ball(h + (0, -0.02, -0.02), (0.17, 0.08, 0.16))], steel, HEAD, k=0.04, voxel=0.014, tris=330)
    m.solid(move(chunk((0.27, 0.05, 0.05), 0.012), h + (0, 0.155, 0.185)), col("16141f"), HEAD, ao=False)
    for side in (-1, 1):
        m.solid(move(chunk((0.05, 0.025, 0.02), 0.006), h + (0.06 * side, 0.155, 0.207)), col("ffd27a"), HEAD, glow=0.7)
    m.solid(blade([h + (0, 0.36, 0.1), h + (0, 0.2, 0.212), h + (0, 0.0, 0.2)], [0.035, 0.03, 0.02], None, 0.022, (0, 0, 1)), gold, HEAD)
    m.solid(move(lathe([(0.205, -0.025), (0.217, 0), (0.205, 0.025)], 16, (1, 1.07)), h + (0, 0.21, -0.01), turn(-4)), gold, HEAD)
    crest = [h + (0, 0.37, 0.13), h + (0, 0.5, 0.04), h + (0, 0.53, -0.12), h + (0, 0.43, -0.28), h + (0, 0.22, -0.36), h + (0, 0.02, -0.34)]
    m.solid(tube(crest, [0.035, 0.095, 0.115, 0.105, 0.08, 0.0], 6, 0.42, (1, 0, 0)), lambda v: np.outer(0.9 + 0.2 * np.sin(v[:, 2] * 40), orange), HEAD, angle=60)
    # Sword and round shield.
    j = m.at[R_HAND]
    spine = [j + (0, 0, 0.18 + 1.12 * t) for t in np.linspace(0, 1, 6)]
    m.solid(blade(spine, [0.075, 0.075, 0.072, 0.07, 0.062, 0], None, 0.024), lambda v: np.where((np.abs(v[:, 0] - j[0]) > 0.012)[:, None], col("ffffff"), col("aebbd4")), R_HAND, angle=20, glow=0.05)
    m.solid(tube([j + (0, -0.2, 0.2), j + (0, -0.1, 0.16), j + (0, 0.1, 0.16), j + (0, 0.2, 0.2)], [0.018, 0.034, 0.034, 0.018], 6), gold, R_HAND)
    m.solid(tube([j + (0, 0, -0.13), j + (0, 0, 0.16)], 0.027, 6), col("7a2f1c"), R_HAND)
    m.solid(move(lathe([(0, -0.045), (0.045, 0), (0, 0.045)], 7), j + (0, 0, -0.16)), gold, R_HAND)
    k = m.at[L_FORE] + (0.115, -0.16, 0.02)
    flat = turn(0, 0, -90)
    m.solid(move(lathe([(0.0, 0.1), (0.13, 0.09), (0.3, 0.055), (0.43, 0.0), (0.43, -0.03), (0, -0.01)], 20), k, flat),
            lambda v: np.where((np.sin(np.arctan2(v[:, 1] - k[1], v[:, 2] - k[2]) * 2) > 0)[:, None], orange, col("f6e7cf")), L_FORE, angle=40)
    m.solid(move(lathe([(0.41, -0.03), (0.455, -0.012), (0.45, 0.022), (0.41, 0.02)], 20), k, flat), gold, L_FORE, angle=30)
    m.solid(move(lathe([(0.12, 0.07), (0.1, 0.13), (0, 0.17)], 10), k, flat), steel, L_FORE, angle=50)
    return m.finish()


def priest():
    m = Model("priest")
    white, gold, red = col("f2ead8"), col("f6bd45"), col("b8283a")
    humanoid(m, white, white, col("9a8468"), arm=(0.085, 0.085, 0.1), torso=(0.225, 0.2, 0.15), waist=(0.18, 0.14), tris=480)
    robe(m, white, m.at[HIPS][1] + 0.08, 0.08, 0.19, 0.44, folds=8, depth=0.08, seg=32, rows=6, hem=gold)
    belt(m, red, gold)
    c, h = m.at[CHEST], m.at[HEAD]
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.08, 0.06), (0.105, -0.06), (0.155, -0.18), (0.0, -0.13)], 12), m.at[a] + (0, -0.08, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.215)[:, None], gold, white), a, angle=40)
    fists(m, FACE, 0.066, 50)
    feet(m, LEATHER, 0.075, 0.19, 50)
    # Stole, golden collar, cloak, tall hat with a sun.
    for side in (-1, 1):
        g = np.array([[(x * 0.055 + 0.125 * side, y, z) for x in (-1, 1)] for y, z in ((c[1] + 0.2, 0.1), (c[1] + 0.05, 0.185), (c[1] - 0.18, 0.17), (m.at[HIPS][1], 0.19), (0.58, 0.29))])
        m.solid(sheet(g, 0.024), lambda v: np.where((v[:, 1] < 0.7)[:, None], gold, red), CHEST, angle=60, weights=lambda v: {CHEST: ease(1.05, 1.25, v[:, 1]), HIPS: 1 - ease(1.05, 1.25, v[:, 1])})
    m.solid(move(lathe([(0.33, -0.08), (0.3, 0.02), (0.19, 0.11), (0.12, 0.13)], 18, (1, 0.78)), c + (0, 0.14, -0.01)), lambda v: np.where((v[:, 1] > c[1] + 0.13)[:, None], white, gold), CHEST, angle=60)
    cape(m, red, 0.5, 0.86, 0.16, 0.4, 0.0, 4, edge=gold, seed=6)
    face(m)
    beard(m, col("a5784f"), 0.13, 0.12, 130)
    hair(m, [ball(h + (0, 0.13, -0.07), (0.18, 0.16, 0.13)), ball(h + (0.14, 0.1, 0.0), (0.045, 0.09, 0.08)), ball(h + (-0.14, 0.1, 0.0), (0.045, 0.09, 0.08))], col("a5784f"), 120)
    m.solid(move(lathe([(0.185, -0.03), (0.2, 0.05), (0.235, 0.22), (0.19, 0.38), (0.0, 0.56)], 16, (1, 0.82)), h + (0, 0.26, -0.01), turn(-5)), white, HEAD, angle=60)
    m.solid(move(lathe([(0.195, -0.045), (0.21, 0), (0.2, 0.045)], 16, (1, 0.85)), h + (0, 0.27, -0.005), turn(-5)), gold, HEAD)
    m.solid(move(blade([(0, 0.05, 0), (0, 0.2, 0.012), (0, 0.42, -0.07)], [0.028, 0.034, 0.02], None, 0.025, (0, 0, 1)), h + (0, 0.26, 0.175)), gold, HEAD, glow=0.2)
    m.solid(move(blade([(-0.1, 0, 0), (0, 0, 0), (0.1, 0, 0)], [0.024, 0.03, 0.024], None, 0.025, (0, 0, 1)), h + (0, 0.5, 0.185)), gold, HEAD, glow=0.2)
    # The staff carries a small sun.
    staff(m, R_HAND, -0.65, 0.98, 0.031, gold)
    j = m.at[R_HAND] + (0, 0, 1.17)
    m.solid(move(lathe([(0, -0.1), (0.09, -0.05), (0.11, 0), (0.09, 0.05), (0, 0.1)], 12), j), col("fff3b0"), R_HAND, angle=60, glow=1.0)
    m.solid(move(lathe([(0.19, -0.018), (0.215, 0), (0.19, 0.018), (0.172, 0)], 18), j), gold, R_HAND, angle=30)
    for n in range(12):
        r = turn(0, n * 30)
        tall = 0.17 if n % 2 == 0 else 0.1
        m.solid(move(blade([(0, 0, 0.2), (0, 0, 0.2 + tall * 0.4), (0, 0, 0.2 + tall)], [0.035, 0.026, 0], None, 0.015, (0, 1, 0)), j, r), gold, R_HAND, angle=20, glow=0.35)
    return m.finish()


def rogue():
    m = Model("rogue")
    dark_, violet, leather = col("3a2c58"), col("8b46d8"), col("5c3b30")
    humanoid(m, dark_, dark_, col("2c2640"), arm=(0.075, 0.066, 0.056), leg=(0.095, 0.075, 0.062), torso=(0.205, 0.19, 0.14), waist=(0.15, 0.125), tris=600)
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    m.solid(move(lathe([(0.17, -0.2), (0.215, -0.03), (0.225, 0.08), (0.16, 0.16)], 12, (1, 0.72)), c + (0, 0.02, 0)), leather, CHEST, angle=45)
    for side in (-1, 1):
        m.solid(tube([c + (0.2 * side, 0.15, 0.04), c + (0.02 * side, 0.0, 0.18), c + (-0.16 * side, -0.16, 0.12)], 0.022, 5), light(leather, 0.15), CHEST, angle=60)
    for n in range(3):                                    # throwing knives across the chest
        p = c + (0.1 - 0.075 * n, 0.09 - 0.062 * n, 0.19)
        m.solid(move(blade([(0, 0.05, 0), (0, 0, 0), (0, -0.09, 0)], [0.012, 0.022, 0], None, 0.012, (0, 0, 1)), p, turn(0, 0, 20)), STEEL, CHEST)
    robe(m, dark_, hp[1] + 0.06, 0.55, 0.165, 0.27, folds=5, depth=0.12, seg=20, rows=4, ragged=0.12, hem=violet, hold=0.3)
    belt(m, violet, STEEL, 0.17)
    for side in (-1, 1):
        m.solid(move(chunk((0.09, 0.11, 0.07), 0.02), hp + (0.17 * side, 0.0, 0.05)), light(leather, 0.1), HIPS)
    pauldron(m, violet, STEEL, 0.13, 2, 0.04)
    bracers(m, leather, violet, 0.062)
    boots(m, leather, violet, 0.072, 0.4)
    fists(m, dark(dark_, 0.3), 0.064, 50)
    face(m, eye=col("ff5a8a"))
    m.blob([ball(h + (0, 0.045, 0.05), (0.15, 0.1, 0.145)), cap(h + (0, 0.1, 0.14), h + (0, 0.02, 0.17), 0.06)], violet, HEAD, k=0.04, voxel=0.014, tris=120)
    hood(m, dark_, violet, 0.36, (0.13, 0.14, 0.17))
    for side in (-1, 1):
        m.solid(move(blade([(-0.04, 0, 0), (0, 0.006, 0), (0.045, 0.02, 0)], [0.006, 0.018, 0.006], None, 0.015, (0, 0, 1)), h + (0.066 * side, 0.155, 0.186), None, (side, 1, 1)), col("ff6a9a"), HEAD, glow=1.0)
    # A long split scarf instead of a cape.
    m.solid(move(lathe([(0.24, -0.06), (0.25, 0.0), (0.16, 0.08)], 14, (1, 0.85)), c + (0, 0.18, 0.0)), violet, CHEST, angle=60)
    for side in (-1, 1):
        g = cloak(0.13, 0.2, c[1] + 0.2, 0.5 + 0.1 * side, -0.17, -0.36, rows=7, cols=5, folds=1, depth=0.05, curl=0.05, ragged=0.1, seed=4 + side)
        g[:, :, 0] += 0.1 * side + 0.09 * side * np.linspace(0, 1, 7)[:, None]
        m.solid(sheet(g, 0.022), light(violet, 0.05) if side > 0 else dark(violet, 0.15), CHEST, angle=60, weights=cape_weights(m))
    for hand in (R_HAND, L_HAND):
        j = m.at[hand]
        spine = [j + (0, 0.05 * t * t, 0.12 + 0.6 * t) for t in np.linspace(0, 1, 5)]
        m.solid(blade(spine, [0.045, 0.06, 0.055, 0.04, 0], None, 0.018), lambda v, x=j[0]: np.where((np.abs(v[:, 0] - x) > 0.009)[:, None], col("ffffff"), col("9fb0d0")), hand, angle=20)
        m.solid(tube([j + (0, -0.09, 0.15), j + (0, 0, 0.1), j + (0, 0.09, 0.15)], [0.012, 0.028, 0.012], 5), GOLD, hand)
        m.solid(tube([j + (0, 0, -0.1), j + (0, 0, 0.1)], 0.024, 5), violet, hand)
        m.solid(move(lathe([(0, -0.03), (0.03, 0), (0, 0.03)], 6), j + (0, 0, -0.12)), GOLD, hand)
    return m.finish()


def great_axe(m, hand, steel, grip):
    """One axe for both hands, as long as a man: two crescents, so that either way he swings an edge goes first."""
    j = m.at[hand]
    far = 1.16
    m.solid(tube([j + (0, 0, -0.52), j + (0, 0, 0.3), j + (0, 0, 1.46)], [0.036, 0.034, 0.042], 7), WOOD, hand)
    for z, long in ((0.0, 0.12), (-0.4, 0.09)):
        m.solid(tube([j + (0, 0, z - long), j + (0, 0, z + long)], 0.046, 7), grip, hand)
    m.solid(move(lathe([(0, -0.07), (0.07, -0.03), (0.075, 0.03), (0.04, 0.07)], 8), j + (0, 0, -0.55), ALONG_Z), dark(steel, 0.25), hand)
    m.solid(move(lathe([(0.055, -0.24), (0.095, -0.18), (0.1, 0.0), (0.095, 0.18), (0.055, 0.24)], 8), j + (0, 0, far), ALONG_Z), dark(steel, 0.35), hand, angle=45)
    for z in (-0.19, 0.19):
        m.solid(move(lathe([(0.095, -0.025), (0.115, 0), (0.095, 0.025)], 8), j + (0, 0, far + z), ALONG_Z), GOLD, hand)
    m.solid(move(lathe([(0.05, -0.02), (0.06, 0.04), (0, 0.24)], 6), j + (0, 0, 1.46), ALONG_Z), steel, hand, angle=50)
    ys, wide = [0.06, 0.16, 0.28, 0.4, 0.49, 0.56, 0.595], [0.13, 0.12, 0.19, 0.36, 0.43, 0.3, 0.0]
    for up in (-1, 1):
        def tone(v, up=up):
            y, z = (v[:, 1] - j[1]) * up, np.abs(v[:, 2] - j[2] - far)
            edge = 0.595 - 0.42 * np.clip(z / 0.43, 0, 1) ** 2.0 * 0.3
            return np.where((y > edge - 0.075)[:, None], col("ffffff"), np.where((y < 0.3)[:, None], dark(steel, 0.22), steel))
        m.solid(blade([j + (0, y * up, far) for y in ys], wide, None, 0.062), tone, hand, angle=22, glow=0.03)
        for side in (-1, 1):                              # a rune let into each face
            m.solid(move(chunk((0.02, 0.2, 0.045), 0.008), j + (0.052 * side, 0.3 * up, far)), GOLD, hand, ao=False)
            m.solid(move(chunk((0.02, 0.045, 0.15), 0.008), j + (0.05 * side, 0.33 * up, far)), GOLD, hand, ao=False)


def barbarian():
    """A head taller than the others and half as wide again: he has a skeleton of his own, and CharacterRig and HeroMotion read it from the mesh."""
    o = rig(hip=0.87, spine=0.17, chest=0.29, head=0.19, shoulder=0.4, lift=0.12, upper=0.32, fore=0.3, leg=0.17, thigh=0.38, shin=0.36, lean=0.07)
    o[CAPE], o[HEM] = (0, 0.2, -0.24), (0, -0.52, -0.06)
    m = Model("barbarian", o)
    skin, fur, red, steel, hide = col("e39a6c"), col("6a4630"), col("d8371c"), col("c2cbd9"), col("5a3d2a")
    c, h, hp, sp = m.at[CHEST], m.at[HEAD], m.at[HIPS], m.at[SPINE]
    extra = [ball(c + (0, -0.1, 0.02), (0.3, 0.2, 0.21), CHEST, skin), ball(sp + (0, 0.0, 0.05), (0.235, 0.17, 0.19), SPINE, skin)]
    for side, a, f, *_ in SIDES:
        extra += [ball(c + (0.15 * side, 0.05, 0.14), (0.18, 0.13, 0.1), CHEST, skin), cap(c + (0.05 * side, 0.2, -0.02), m.at[a] + (-0.04 * side, 0.09, -0.02), 0.13, 0.12, CHEST, skin),
                  ball(m.at[a] + (0.02 * side, -0.01, 0.0), (0.17, 0.17, 0.165), a, skin), ball(m.at[a] + (0.02 * side, -0.17, 0.025), (0.14, 0.15, 0.14), a, skin), ball(m.at[f] + (0.005 * side, -0.1, 0.01), (0.135, 0.16, 0.135), f, skin)]
    humanoid(m, skin, skin, col("5a4334"), arm=(0.15, 0.115, 0.095), leg=(0.165, 0.125, 0.1), torso=(0.35, 0.25, 0.215), waist=(0.245, 0.2), tris=1100, extra=extra)
    for side in (-1, 1):                                  # war paint
        m.solid(tube([c + (0.3 * side, 0.13, 0.17), c + (0.16 * side, 0.02, 0.25), c + (0.04 * side, -0.14, 0.235)], [0.016, 0.032, 0.01], 4, 0.4, (0, 0, 1)), red, CHEST, ao=False)
        a = m.at[R_ARM if side < 0 else L_ARM]
        for y in (-0.15, -0.21):
            m.solid(move(lathe([(0.147, -0.016), (0.157, 0), (0.147, 0.016)], 10), a + (0.02 * side, y, 0.02)), red, R_ARM if side < 0 else L_ARM, ao=False)
    k = np.random.default_rng(3)

    def pelt(at, r, y, long, count, bone, tone, squash=0.8, weights=None, wide=1.0):
        for n in range(count):
            a = 360.0 * n / count
            q = turn(0, a)
            m.solid(move(blade([(0, 0.05, -0.03), (0, 0, 0.03), (0, -long * (0.8 + 0.4 * k.uniform()), 0.035)], [0.055 * wide, 0.075 * wide, 0], None, 0.035, (0, 0.35, 1)), at + (0, y, 0) + (q @ np.array((0, 0, r))) * (1, 1, squash), q), np.asarray(tone) * (0.8 + 0.35 * k.uniform()), bone, angle=30, weights=weights)
    m.solid(move(lathe([(0.47, -0.06), (0.46, 0.05), (0.3, 0.17), (0.2, 0.2)], 18, (1, 0.72)), c + (0, 0.17, -0.03)), fur, CHEST, angle=60)
    pelt(c + (0, 0.14, -0.03), 0.455, 0.0, 0.2, 22, CHEST, fur, 0.74, None, 1.15)
    pelt(c + (0, 0.25, -0.03), 0.36, 0.0, 0.15, 16, CHEST, light(fur, 0.12), 0.74)
    cape(m, fur, 0.78, 0.98, 0.5, 0.42, 0.16, 3, seed=8, rows=6, cols=11)
    # Iron on the shoulder that goes first, with three tusks.
    j = m.at[R_ARM]
    for n in range(2):
        q = 0.235 * (1 - 0.13 * n)
        m.solid(move(lathe([(q, -0.06), (q * 0.98, 0.03), (q * 0.66, 0.13), (0, 0.17)], 11), j + (-0.03, 0.07 - 0.11 * n, 0), turn(0, 0, 18)), steel if n == 0 else dark(steel, 0.18), R_ARM, angle=45)
        m.solid(move(lathe([(q * 0.99, -0.075), (q * 1.07, -0.055), (q * 0.99, -0.03)], 11), j + (-0.03, 0.07 - 0.11 * n, 0), turn(0, 0, 18)), GOLD, R_ARM)
    for z in (-0.12, 0.0, 0.12):
        m.solid(horn([j + (-0.1, 0.17 - abs(z) * 0.3, z), j + (-0.2, 0.26 - abs(z) * 0.4, z * 1.2), j + (-0.24, 0.4 - abs(z) * 0.5, z * 1.3)], 0.045, 6), col("f4e6c6"), R_ARM, angle=60)
    m.solid(move(lathe([(0.27, -0.065), (0.3, 0), (0.27, 0.065)], 16, (1, 0.84)), hp + (0, 0.09, 0)), dark(LEATHER, 0.1), HIPS)
    m.solid(move(lathe([(0, 0.05), (0.1, 0.035), (0.115, 0)], 10), hp + (0, 0.09, 0.235), ALONG_Z), GOLD, HIPS)
    robe(m, fur, hp[1] + 0.05, 0.5, 0.27, 0.41, folds=8, depth=0.12, seg=24, rows=4, ragged=0.1, hold=0.3)
    flap(m, red, 0, 0.27, 0.28, hp[1] + 0.03, 0.36, 0.09, 3, 0.08)
    boots(m, hide, None, 0.12, 0.3)
    for side, _, _, _, l, sh, foot in SIDES:              # wrapped in fur to the knee
        m.solid(move(lathe([(0.115, -0.3), (0.145, -0.2), (0.15, -0.08), (0.13, -0.03)], 10), m.at[sh]), fur, sh, angle=50)
        pelt(m.at[sh] + (0, -0.04, 0), 0.135, 0.0, 0.13, 10, sh, light(fur, 0.08), 1.0)
    bracers(m, hide, steel, 0.125)
    fists(m, skin, 0.115, 80)
    face(m, skin, 1.0)
    beard(m, red, 0.27, 0.17, 230)
    for side in (-1, 1):                                  # plaits
        m.solid(tube([h + (0.13 * side, 0.06, 0.1), h + (0.17 * side, -0.08, 0.15), h + (0.14 * side, -0.27, 0.19)], [0.05, 0.043, 0.0], 6), red, HEAD, angle=60)
        m.solid(move(lathe([(0.04, -0.016), (0.05, 0), (0.04, 0.016)], 7), h + (0.16 * side, -0.13, 0.16)), GOLD, HEAD)
    hair(m, [ball(h + (0, 0.12, -0.09), (0.19, 0.18, 0.14)), cap(h + (0, 0.05, -0.14), h + (0, -0.16, -0.2), 0.16, 0.08)], red, 170)
    m.solid(move(lathe([(0.2, -0.03), (0.205, 0.04), (0.17, 0.14), (0.0, 0.22)], 14, (1, 1.05)), h + (0, 0.2, -0.01), turn(-5)), steel, HEAD, angle=50)
    m.solid(move(lathe([(0.205, -0.035), (0.222, 0), (0.205, 0.035)], 14, (1, 1.05)), h + (0, 0.205, -0.01), turn(-5)), GOLD, HEAD)
    m.solid(blade([h + (0, 0.42, 0.02), h + (0, 0.35, 0.17), h + (0, 0.19, 0.225)], [0.02, 0.028, 0.02], None, 0.02, (0, 0.5, 1)), GOLD, HEAD)
    m.both(horn([h + (-0.17, 0.24, 0), h + (-0.36, 0.24, 0.02), h + (-0.5, 0.36, 0.05), h + (-0.5, 0.58, 0.13)], 0.085, 8), col("f4e6c6"), HEAD, HEAD, angle=60)
    great_axe(m, R_HAND, steel, red)
    return m.finish()


def necromancer():
    m = Model("necromancer")
    cloth, deep, ghost, bone = col("2f5a52"), col("16302e"), col("4dffb0"), col("eee6cc")
    humanoid(m, cloth, cloth, deep, arm=(0.08, 0.08, 0.095), torso=(0.21, 0.19, 0.14), waist=(0.165, 0.13), tris=460)
    robe(m, cloth, m.at[HIPS][1] + 0.08, 0.06, 0.18, 0.45, folds=8, depth=0.12, seg=32, rows=6, ragged=0.09, hem=col("49b48c"))
    flap(m, deep, 0, 0.19, 0.24, m.at[HIPS][1] + 0.05, 0.18, 0.1, 4, 0.13)
    c, h = m.at[CHEST], m.at[HEAD]
    m.blob([ring(c + (0, 0.13 - 0.085 * n, 0.015), 0.19 * (0.95, 1, 0.92)[n], 0.022, CHEST, rot=turn(8), squash=(1, 1, 1.28)) for n in range(3)] + [cap(c + (0, 0.16, 0.16), c + (0, -0.1, 0.165), 0.028, 0.02, CHEST)], bone, CHEST, k=0.015, voxel=0.013, tris=300)
    m.solid(move(lathe([(0.175, -0.04), (0.19, 0), (0.175, 0.04)], 14, (1, 0.8)), m.at[HIPS] + (0, 0.08, 0)), dark(bone, 0.3), HIPS)
    m.solid(move(lathe([(0, 0.04), (0.055, 0.02), (0.06, 0)], 7), m.at[HIPS] + (0, 0.08, 0.145), ALONG_Z), ghost, HIPS, glow=0.9)
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.075, 0.06), (0.1, -0.06), (0.16, -0.19), (0.0, -0.13)], 12), m.at[a] + (0, -0.08, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.225)[:, None], col("49b48c"), cloth), a, angle=40)
    fists(m, bone, 0.062, 50)
    feet(m, deep, 0.07, 0.19, 40)
    cape(m, deep, 0.52, 0.92, 0.12, 0.42, 0.18, 4, seed=9)
    # High collar, skulls on the shoulders, a skull for a face under the hood.
    for n in range(7):
        a = (n - 3) * 32 + 180
        r = turn(0, a)
        m.solid(move(blade([(0, 0, 0), (0, 0.14, 0.05), (0, 0.32 - 0.03 * abs(n - 3), 0.12)], [0.08, 0.075, 0], None, 0.02, (0, 0.3, 1)), c + (0, 0.15, -0.01) + r @ np.array((0, 0, 0.18)), r), cloth if n % 2 else light(cloth, 0.12), CHEST, angle=30)
    for side, part in ((-1, R_ARM), (1, L_ARM)):
        skull(m, bone, 0.72, (0.05 * side, 0.06, 0.02), eye=ghost, jaw=False, tris=150, glow=1.0, bone_id=part)
        m.solid(horn([m.at[part] + (0.11 * side, 0.13, 0), m.at[part] + (0.2 * side, 0.24, -0.02), m.at[part] + (0.2 * side, 0.38, 0.0)], 0.04, 6), dark(bone, 0.1), part, angle=60)
    skull(m, light(bone, 0.2), 0.92, (0, 0.14, 0.03), eye=ghost, tris=260)
    hood(m, cloth, col("49b48c"), 0.36, (0.15, 0.18, 0.18), 1.06)
    # A scythe with a ghostly edge.
    staff(m, R_HAND, -0.7, 1.12, 0.03, col("5a4638"), 0.012)
    j = m.at[R_HAND] + (0, 0, 1.08)
    pts = [j + (0, 0.06, 0.02), j + (0, -0.12, 0.05), j + (0, -0.34, 0.0), j + (0, -0.54, -0.14), j + (0, -0.68, -0.36)]
    m.solid(blade(pts, [0.05, 0.075, 0.075, 0.055, 0.0], [0.05, 0.05, 0.045, 0.035, 0.0], 0.022), lambda v: mix(np.tile(col("d8e0e0"), (len(v), 1)), np.tile(ghost, (len(v), 1)), ease(j[1] - 0.05, j[1] - 0.5, v[:, 1])[:, None]), R_HAND, angle=20, glow=0.45)
    m.solid(move(lathe([(0, -0.08), (0.055, 0), (0, 0.08)], 6), j, ALONG_Z), bone, R_HAND)
    return m.finish()


def shaman():
    m = Model("shaman")
    hide, blue, cream, wolf, skin = col("a8703f"), col("2f6ff0"), col("f2e4c4"), col("8089a0"), col("b87a50")
    humanoid(m, hide, skin, col("6b472c"), arm=(0.088, 0.075, 0.062), leg=(0.105, 0.08, 0.066), torso=(0.225, 0.2, 0.15), waist=(0.175, 0.14), tris=620)
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    robe(m, hide, hp[1] + 0.07, 0.42, 0.19, 0.36, folds=6, depth=0.08, seg=24, rows=5, ragged=0.03, hem=cream, hold=0.4)
    for n in range(8):                                    # tasselled strips
        a = n * 45
        r = turn(0, a)
        m.solid(move(chunk((0.075, 0.34, 0.025), 0.01, 0.8), hp + (0, -0.2, 0) + r @ np.array((0, 0, 0.3)) * (1, 1, 0.86), r @ turn(-20)), (blue, cream)[n % 2], HIPS, weights=skirt_weights(m, 0.4))
    belt(m, blue, GOLD, 0.2)
    m.solid(move(lathe([(0.2, -0.02), (0.235, 0.0), (0.2, 0.02)], 14, (1, 0.74)), c + (0, 0.04, 0)), cream, CHEST)
    m.solid(move(lathe([(0.21, -0.02), (0.24, 0.0), (0.21, 0.02)], 14, (1, 0.74)), c + (0, 0.1, 0)), blue, CHEST)
    for n in range(5):                                    # necklace of teeth
        a = (n - 2) * 24
        r = turn(0, a)
        m.solid(move(horn([(0, 0, 0), (0, -0.05, 0.01), (0, -0.1, 0)], 0.022, 5), c + (0, 0.1, 0) + r @ np.array((0, 0, 0.23)) * (1, 1, 0.8), r), cream, CHEST)
    bracers(m, wolf, blue, 0.072)
    boots(m, col("6b472c"), wolf, 0.078, 0.5)
    fists(m, skin, 0.068, 50)
    # The wolf: its head is his hood, its pelt his cloak.
    cape(m, wolf, 0.5, 0.74, 0.34, 0.36, 0.16, 3, seed=11)
    m.solid(move(lathe([(0.35, -0.07), (0.32, 0.03), (0.17, 0.12)], 16, (1, 0.8)), c + (0, 0.16, -0.02)), wolf, CHEST, angle=60)
    k = np.random.default_rng(5)
    for n in range(16):
        r = turn(0, n * 22.5)
        m.solid(move(blade([(0, 0.05, -0.03), (0, 0, 0.03), (0, -0.12 - 0.05 * k.uniform(), 0.03)], [0.045, 0.06, 0], None, 0.025, (0, 0.35, 1)), c + (0, 0.13, -0.02) + (r @ np.array((0, 0, 0.335))) * (1, 1, 0.8), r), wolf * (0.8 + 0.4 * k.uniform()), CHEST, angle=30)
    face(m, skin)
    m.solid(tube([h + (-0.14, 0.13, 0.14), h + (0, 0.115, 0.205), h + (0.14, 0.13, 0.14)], [0.012, 0.02, 0.012], 4, 0.4, (0, 0, 1)), blue, HEAD, ao=False)
    m.blob([ball(h + (0, 0.2, -0.04), (0.215, 0.2, 0.215)), cap(h + (0, 0.33, 0.06), h + (0, 0.3, 0.29), 0.115, 0.065), ball(h + (0, 0.0, -0.07), (0.2, 0.13, 0.15))], wolf, HEAD, k=0.06, voxel=0.015, tris=380, cuts=[ball(h + (0, 0.1, 0.2), (0.15, 0.145, 0.16))], cut_color=light(wolf, 0.4))
    m.solid(move(lathe([(0, -0.025), (0.032, 0), (0, 0.025)], 7), h + (0, 0.315, 0.35)), col("20202a"), HEAD)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.018), (0.024, 0), (0, 0.018)], 6), h + (0.062 * side, 0.375, 0.2)), col("60f0ff"), HEAD, glow=1.0)
        m.solid(blade([h + (0.1 * side, 0.36, -0.02), h + (0.135 * side, 0.46, -0.02), h + (0.15 * side, 0.55, -0.04)], [0.05, 0.045, 0], None, 0.03, (0.3 * side, 0, 1)), light(wolf, 0.08), HEAD, angle=30)
        m.solid(move(horn([(0, 0, 0), (0, -0.04, 0.0), (0, -0.075, 0.0)], 0.016, 4), h + (0.045 * side, 0.255, 0.32)), cream, HEAD)
        for n in range(2):
            m.solid(blade([h + (0.19 * side, 0.2, -0.06), h + ((0.27 + 0.05 * n) * side, 0.36, -0.14 - 0.05 * n), h + ((0.3 + 0.07 * n) * side, 0.52 - 0.08 * n, -0.28 - 0.06 * n)], [0.015, 0.04, 0], None, 0.012, (1, 0.2, 0)), (blue, col("ff8a2a"))[n], HEAD, angle=60)
    # Staff: a carved face, a crackling stone, two feathers.
    staff(m, R_HAND, -0.62, 0.9, 0.036, WOOD, 0.012)
    j = m.at[R_HAND] + (0, 0, 0.92)
    m.solid(move(chunk((0.16, 0.18, 0.3), 0.035), j), col("8a5a34"), R_HAND, angle=30)
    m.solid(move(chunk((0.18, 0.04, 0.05), 0.01), j + (0, 0.02, 0.06)), cream, R_HAND)
    for side in (-1, 1):
        m.solid(move(chunk((0.03, 0.05, 0.05), 0.01), j + (0.085 * side, 0.03, -0.02)), blue, R_HAND, glow=0.6)
        m.solid(blade([j + (0.05 * side, -0.06, -0.1), j + (0.12 * side, -0.2, -0.16), j + (0.13 * side, -0.36, -0.2)], [0.012, 0.035, 0], None, 0.01, (1, 0, 0.2)), (blue, col("ff8a2a"))[side > 0], R_HAND, angle=60)
    m.solid(move(lathe([(0, -0.13), (0.1, 0), (0.06, 0.09), (0, 0.17)], 6), j + (0, 0, 0.3), ALONG_Z), col("7fe4ff"), R_HAND, angle=10, glow=1.0)
    for n in range(3):
        r = turn(0, 0, n * 120)
        m.solid(move(horn([(0, 0.04, 0.1), (0, 0.13, 0.2), (0, 0.13, 0.32), (0, 0.07, 0.42)], 0.028, 5), j, r), col("8a5a34"), R_HAND, angle=60)
    return m.finish()


def druid():
    m = Model("druid")
    moss, bark, leaf, antler = col("5c8a30"), col("7a5434"), col("a8dc3c"), col("f0dcae")
    cloth = col("d9bd88")                                 # pale linen, or he would vanish in the grass
    humanoid(m, bark, bark, col("5a4028"), arm=(0.085, 0.08, 0.09), torso=(0.22, 0.195, 0.15), waist=(0.175, 0.14), tris=480)
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    robe(m, cloth, hp[1] + 0.08, 0.12, 0.185, 0.42, folds=7, depth=0.1, seg=28, rows=6, ragged=0.08, hem=leaf)
    k = np.random.default_rng(6)

    def leaves(centre, r, y, count, size, bone, squash=0.8, tilt=0.0, weights=None):
        for n in range(count):
            q = turn(0, 360.0 * n / count + 8 * k.normal())
            s = size * (0.85 + 0.3 * k.uniform())
            m.solid(move(blade([(0, 0.04, -0.02), (0, -0.05 * s / 0.2, 0.03), (0, -0.13 * s / 0.2, 0.04 + tilt), (0, -s, 0.03 + tilt)], [0.02, 0.075 * s / 0.2, 0.06 * s / 0.2, 0], None, 0.014, (0, 0.35, 1)), centre + (0, y, 0) + (q @ np.array((0, 0, r))) * (1, 1, squash), q),
                    mix(moss, leaf, k.uniform()), bone, angle=30, weights=weights)
    leaves(hp, 0.2, 0.05, 11, 0.24, HIPS, 0.82, 0.05, skirt_weights(m, 0.5))
    belt(m, dark(bark, 0.3), leaf)
    cape(m, col("8c5a34"), 0.48, 0.8, 0.2, 0.38, 0.18, 4, seed=13, edge=leaf)
    for y, r, n, s in ((0.06, 0.32, 14, 0.2), (0.14, 0.26, 12, 0.18), (0.2, 0.18, 10, 0.15)):
        leaves(c, r, y, n, s, CHEST, 0.8, 0.02)
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.075, 0.06), (0.1, -0.06), (0.14, -0.18), (0.0, -0.13)], 11), m.at[a] + (0, -0.08, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.215)[:, None], leaf, bark), a, angle=40)
    fists(m, FACE, 0.066, 50)
    feet(m, bark, 0.078, 0.2, 50)
    face(m, eye=col("4a7a20"))
    grey = col("e4ded0")
    beard(m, grey, 0.36, 0.13, 210)
    hood(m, cloth, leaf, 0.36, (0.15, 0.175, 0.17), 1.02)
    # Antlers wide enough to know him by, a few leaves caught in them.
    main = [h + (-0.12, 0.32, 0.0), h + (-0.26, 0.46, -0.04), h + (-0.42, 0.58, -0.02), h + (-0.48, 0.78, 0.04)]
    m.both(tube(main, [0.045, 0.036, 0.028, 0.0], 6), antler, HEAD, HEAD, angle=60)
    for a, b in ((main[1], (-0.2, 0.7, 0.02)), (main[2], (-0.62, 0.66, 0.05)), (main[1], (-0.34, 0.5, 0.16)), (main[2], (-0.36, 0.76, -0.1))):
        m.both(horn([a, mix(a, h + b, 0.55) + (0, -0.01, 0), h + b], 0.027, 5), antler, HEAD, HEAD, angle=60)
    for p in ((-0.26, 0.46, -0.04), (-0.44, 0.62, 0.0), (0.3, 0.5, -0.03)):
        m.solid(move(blade([(0, 0, 0), (0, 0.05, 0.03), (0, 0.13, 0.02)], [0.01, 0.045, 0], None, 0.01, (0, 0.3, 1)), h + p, turn(20, 90 * k.uniform())), leaf, HEAD, ao=False)
    # A living branch: roots around a seed of light.
    staff(m, R_HAND, -0.65, 0.86, 0.036, bark, 0.02)
    j = m.at[R_HAND] + (0, 0, 1.06)
    m.solid(move(lathe([(0, -0.12), (0.085, -0.03), (0.09, 0.03), (0, 0.13)], 8), j, ALONG_Z), col("d8ff5a"), R_HAND, angle=50, glow=1.0)
    for n in range(5):
        r = turn(0, 0, n * 72)
        m.solid(move(horn([(0, 0.02, -0.24), (0, 0.13, -0.1), (0.04, 0.15, 0.05), (0.05, 0.06, 0.19)], 0.03, 5), j, r), bark, R_HAND, angle=60)
        m.solid(move(blade([(0, 0.13, -0.06), (0, 0.22, 0.0), (0.02, 0.33, 0.03)], [0.012, 0.055, 0], None, 0.012, (0, 0, 1)), j, r), leaf, R_HAND, angle=30)
    return m.finish()


def kite(m, k, bone, white, gold, blue):
    """A tall shield seen from +X. The paladin's hangs on a bone of its own, so that HeroView can hide it while it flies."""
    shape = [(0.0, 0.55), (0.17, 0.52), (0.31, 0.42), (0.37, 0.18), (0.35, -0.08), (0.24, -0.36), (0.0, -0.66), (-0.24, -0.36), (-0.35, -0.08), (-0.37, 0.18), (-0.31, 0.42), (-0.17, 0.52)]
    n = len(shape)

    def plate_(rows, last=None):
        v, f = [], []
        for grow, out in rows:
            for x, y in shape:
                v.append((out - 0.055 * (x * grow) ** 2 * 4, y * grow, x * grow))
        for r in range(len(rows) - 1):
            for i in range(n):
                q = (i + 1) % n
                f.append((r * n + i, r * n + q, (r + 1) * n + q, (r + 1) * n + i))
        f.append(tuple(range(n)))
        f.append(tuple((len(rows) - 1) * n + i for i in reversed(range(n))))
        return np.array(v, float) + k, f
    m.solid(plate_([(1.0, -0.04), (1.03, -0.01), (1.0, 0.025), (0.9, 0.03)]), gold, bone, angle=35)
    m.solid(plate_([(0.9, -0.01), (0.9, 0.03), (0.55, 0.062), (0.12, 0.08)]), lambda v: np.where((v[:, 1] < k[1] - 0.12)[:, None], blue, white), bone, angle=60)
    m.solid(move(blade([(0, -0.52, 0), (0, 0.1, 0.0), (0, 0.44, 0)], [0.0, 0.052, 0.036], None, 0.022, (1, 0, 0)), k + (0.074, 0, 0)), gold, bone, angle=20, glow=0.1)
    m.solid(move(blade([(0, 0.13, -0.29), (0, 0.13, 0), (0, 0.13, 0.29)], [0.03, 0.045, 0.03], None, 0.022, (1, 0, 0)), k + (0.066, 0, 0)), gold, bone, angle=20, glow=0.1)
    m.solid(move(lathe([(0.075, 0.0), (0.062, 0.04), (0, 0.062)], 10), k + (0.085, 0.13, 0), turn(0, 0, -90)), col("ffe9a0"), bone, angle=50, glow=0.45)


def paladin():
    m = Model("paladin")
    white, gold, blue, dim = col("cfd5e2"), col("eaa92e"), col("2a52c8"), col("454860")
    humanoid(m, dim, dim, dim, arm=(0.092, 0.078, 0.072), leg=(0.11, 0.088, 0.072), torso=(0.24, 0.2, 0.155), tris=520)
    plate(m, white, gold, 0.265)
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    # A sun on the breastplate.
    m.solid(move(lathe([(0, 0.05), (0.05, 0.045), (0.062, 0.0)], 12), c + (0, 0.05, 0.19), ALONG_Z), col("fff0a8"), CHEST, glow=0.5)
    for n in range(8):
        r = turn(0, 0, n * 45)
        m.solid(move(blade([(0, 0.06, 0), (0, 0.085, 0), (0, 0.125 if n % 2 else 0.15, 0)], [0.022, 0.018, 0], None, 0.02, (0, 0, 1)), c + (0, 0.05, 0.215), r), gold, CHEST, angle=20, glow=0.15)
    # Shoulders like the wings of a gate: three plates each, the top one swept up.
    pauldron(m, white, gold, 0.2, 3, 0.06, 0.03)
    for side, part in ((-1, R_ARM), (1, L_ARM)):
        j = m.at[part]
        m.solid(blade([j + (0.02 * side, 0.1, 0.1), j + (0.09 * side, 0.27, 0.04), j + (0.2 * side, 0.36, -0.1)], [0.05, 0.075, 0], None, 0.024, (1, 0.4 * side, 0.2)), gold, part, angle=25)
    bracers(m, white, gold, 0.08)
    greaves(m, white, gold)
    fists(m, dark(gold, 0.25), 0.076, 60)
    belt(m, dark(LEATHER, 0.1), gold, 0.2)
    robe(m, blue, hp[1] + 0.05, 0.4, 0.185, 0.34, folds=8, depth=0.08, seg=26, rows=5, hem=gold, hold=0.35)
    # A long tabard in front with the same sun.
    flap(m, white, 0, 0.215, 0.26, hp[1] + 0.05, 0.3, 0.0, 1, 0.12, gold)
    m.solid(move(lathe([(0, 0.02), (0.045, 0.015), (0.05, 0)], 10), hp + (0, -0.2, 0.31), turn(80)), gold, HIPS, weights=skirt_weights(m, 0.3), glow=0.3)
    cape(m, blue, 0.56, 0.98, 0.14, 0.44, 0.0, 4, edge=gold, seed=15)
    # Open helmet with two short wings and a halo behind the head.
    face(m, eye=col("2a4a9a"))
    beard(m, col("c98f4a"), 0.06, 0.125, 120)
    m.blob([ball(h + (0, 0.19, -0.03), (0.205, 0.205, 0.22)), ball(h + (0, 0.02, -0.08), (0.185, 0.13, 0.13))], white, HEAD, k=0.05, voxel=0.015, tris=280, cuts=[ball(h + (0, 0.09, 0.2), (0.135, 0.135, 0.14))], cut_color=gold)
    m.solid(move(lathe([(0.206, -0.024), (0.222, 0), (0.206, 0.024)], 16, (1, 1.06)), h + (0, 0.25, -0.03), turn(-8)), gold, HEAD)
    m.solid(blade([h + (0, 0.42, -0.12), h + (0, 0.41, 0.06), h + (0, 0.27, 0.2)], [0.02, 0.034, 0.022], None, 0.026, (0, 1, 0.6)), gold, HEAD)
    for side in (-1, 1):
        for n in range(3):
            a = h + (0.2 * side, 0.2 + 0.035 * n, 0.0)
            m.solid(blade([a, a + ((0.06 + 0.02 * n) * side, 0.1 + 0.04 * n, -0.07), a + ((0.07 + 0.035 * n) * side, 0.17 + 0.085 * n, -0.2)], [0.02, 0.045, 0], None, 0.014, (1, 0.2, 0.3 * side)), light(gold, 0.25 * n), HEAD, angle=30)
    ringed = [h + (math.sin(a) * 0.3, 0.27 + math.cos(a) * 0.3, -0.2) for a in np.linspace(0, math.tau, 25)]
    m.solid(tube(ringed, 0.013, 5), col("f6cf6a"), HEAD, angle=60, glow=0.45)
    # The mace: eight flanges around a burning core.
    j = m.at[R_HAND]
    staff(m, R_HAND, -0.24, 0.72, 0.032, dark(LEATHER, 0.15))
    top = j + (0, 0, 0.86)
    m.solid(move(lathe([(0.05, -0.2), (0.075, -0.17), (0.05, -0.13)], 10), top, ALONG_Z), gold, R_HAND)
    m.solid(move(lathe([(0, -0.13), (0.085, -0.07), (0.095, 0.03), (0.06, 0.11), (0, 0.15)], 10), top, ALONG_Z), col("ffdf80"), R_HAND, angle=60, glow=0.7)
    for n in range(8):
        r = turn(0, 0, n * 45)
        m.solid(move(blade([(0, 0.05, -0.17), (0, 0.13, -0.09), (0, 0.175, 0.02), (0, 0.13, 0.1), (0, 0.03, 0.2)], [0.02, 0.055, 0.075, 0.05, 0.0], None, 0.018, (1, 0, 0)), top, r), white if n % 2 else gold, R_HAND, angle=25)
    m.solid(move(lathe([(0, -0.05), (0.045, 0), (0, 0.04)], 8), j + (0, 0, -0.27), ALONG_Z), gold, R_HAND)
    kite(m, m.at[L_FORE] + (0.12, -0.17, 0.03), L_WING, white, gold, blue)
    return m.finish()


def monk():
    m = Model("monk")
    skin, saffron, red, dim, bead = col("d99a68"), col("f08a1e"), col("a3261c"), col("4a3428"), col("5a3018")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    extra = [ball(c + (0.085, 0.05, 0.09), (0.11, 0.09, 0.07), CHEST, skin), ball(c + (-0.085, 0.05, 0.09), (0.11, 0.09, 0.07), CHEST, skin)]
    humanoid(m, skin, skin, saffron, arm=(0.092, 0.076, 0.062), leg=(0.125, 0.11, 0.07), torso=(0.225, 0.2, 0.145), waist=(0.165, 0.135), shin=saffron, tris=760, extra=extra)
    # A robe over one shoulder, crossing the chest.
    v = []
    for t in np.linspace(0, 1, 9):
        a = math.radians(-60 + 300 * t)
        v.append(c + (0.235 * math.sin(a) * (1 - 0.1 * math.cos(a)), 0.13 - 0.17 * (1 - math.cos(a - 0.9)) * 0.9, 0.185 * math.cos(a)))
    m.solid(tube(v, [0.075, 0.09, 0.1, 0.1, 0.1, 0.1, 0.1, 0.09, 0.075], 7, 0.42, (0, 1, 0)), lambda q: np.outer(0.92 + 0.12 * np.sin(q[:, 1] * 50), saffron), CHEST, angle=70)
    m.solid(tube([c + (0.2, 0.16, 0.05), c + (0.22, 0.2, -0.03), c + (0.17, 0.12, -0.16)], [0.08, 0.1, 0.08], 7, 0.6), saffron, CHEST, angle=70)
    m.solid(move(lathe([(0.02, -0.012), (0.055, 0), (0.02, 0.012)], 9), c + (0.17, 0.12, 0.17), turn(75, 30)), GOLD, CHEST)
    robe(m, saffron, hp[1] + 0.07, 0.5, 0.18, 0.33, folds=7, depth=0.11, seg=24, rows=5, hem=red, hold=0.25)
    # A broad red sash with two long ends that fly behind him.
    m.solid(move(lathe([(0.175, -0.07), (0.197, 0), (0.175, 0.075)], 16, (1, 0.84)), hp + (0, 0.09, 0)), red, HIPS, angle=60)
    m.solid(move(chunk((0.1, 0.1, 0.06), 0.025), hp + (0.12, 0.09, 0.13), turn(0, 35)), red, HIPS)
    for side in (-1, 1):
        g = cloak(0.12, 0.17, hp[1] + 0.1, 0.32 + 0.08 * side, -0.15, -0.34, rows=6, cols=4, folds=1, depth=0.05, curl=0.04, ragged=0.05, seed=20 + side)
        g[:, :, 0] += 0.07 * side + 0.1 * side * np.linspace(0, 1, 6)[:, None]
        m.solid(sheet(g, 0.022), lambda q: np.where((q[:, 1] < 0.45)[:, None], GOLD, red), HIPS, angle=60, weights=cape_weights(m))
    # Prayer beads as big as walnuts.
    for n in range(17):
        a = math.tau * n / 17
        p = c + (0.19 * math.sin(a), 0.155 - 0.075 * (1 + math.cos(a)) * 0.9, 0.02 + 0.175 * math.cos(a))
        big = n == 0
        m.solid(move(lathe([(0, -0.04), (0.036, -0.02), (0.036, 0.02), (0, 0.04)], 7), p, None, 1.35 if big else 0.95), GOLD if big else light(bead, 0.1 * (n % 2)), CHEST, angle=70)
    # Bound forearms and shins, iron knuckles, bare toes.
    for a in (R_FORE, L_FORE):
        y = m.at[a]
        for n in range(4):
            m.solid(move(lathe([(0.071 - 0.004 * n, -0.024), (0.083 - 0.004 * n, 0), (0.071 - 0.004 * n, 0.024)], 9), y + (0, -0.08 - 0.047 * n, 0), turn(0, 0, 8 * (-1) ** n)), col("efe3c8"), a)
    fists(m, skin, 0.074, 60)
    for hand, side in ((R_HAND, -1), (L_HAND, 1)):
        j = m.at[hand]
        m.solid(move(lathe([(0.066, -0.032), (0.088, 0), (0.066, 0.032)], 10, (0.95, 1.05)), j + (0, -0.02, 0.012), turn(80)), GOLD, hand)
        for n in range(4):
            m.solid(move(lathe([(0.02, 0), (0.017, 0.03), (0, 0.05)], 6), j + (0, 0.045 - 0.032 * n, 0.07), ALONG_Z), light(GOLD, 0.3), hand, glow=0.35)
    for sh in (R_SHIN, L_SHIN):
        for n in range(4):
            m.solid(move(lathe([(0.086 - 0.005 * n, -0.03), (0.1 - 0.005 * n, 0), (0.086 - 0.005 * n, 0.03)], 9), m.at[sh] + (0, -0.15 - 0.058 * n, 0), turn(0, 0, 7 * (-1) ** n)), col("efe3c8"), sh)
    feet(m, skin, 0.07, 0.2, 60)
    # Shaven head, long ears, a red mark between the brows, a braid from the crown.
    face(m, skin, 1.0, tris=300)
    hair(m, [ball(h + (0, 0.185, -0.015), (0.178, 0.182, 0.188))], light(skin, 0.06), 150)
    for side in (-1, 1):
        m.solid(blade([h + (0.17 * side, 0.19, -0.01), h + (0.195 * side, 0.12, 0.0), h + (0.175 * side, 0.03, 0.02)], [0.03, 0.036, 0.012], None, 0.02, (1, 0, 0.3 * side)), dark(skin, 0.06), HEAD, angle=60)
        m.solid(move(lathe([(0.016, -0.01), (0.026, 0), (0.016, 0.01)], 7), h + (0.18 * side, 0.02, 0.02)), GOLD, HEAD)
        m.solid(blade([h + (0.03 * side, 0.215, 0.168), h + (0.08 * side, 0.238, 0.158), h + (0.135 * side, 0.225, 0.12)], [0.012, 0.018, 0.0], None, 0.018, (0, 0, 1)), col("30221c"), HEAD, ao=False)
    m.solid(move(lathe([(0, -0.01), (0.022, 0), (0, 0.01)], 8), h + (0, 0.27, 0.168), turn(75)), col("ff4a24"), HEAD, glow=0.8)
    m.solid(tube([h + (0, 0.35, -0.06), h + (0, 0.42, -0.13), h + (0, 0.37, -0.25), h + (0, 0.17, -0.3), h + (0.02, -0.07, -0.29)], [0.05, 0.047, 0.042, 0.034, 0.0], 7), col("241a18"), HEAD, angle=60)
    for y, z in ((0.405, -0.115), (0.1, -0.297)):
        m.solid(move(lathe([(0.042, -0.02), (0.055, 0), (0.042, 0.02)], 8), h + (0, y, z), turn(35 if y > 0.2 else 0)), red, HEAD)
    return m.finish()


def bard():
    m = Model("bard")
    rose, plum, cream, teal, gold = col("d83a78"), col("5a2350"), col("f4e6c8"), col("1f9a94"), col("f6c04a")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    humanoid(m, rose, cream, plum, arm=(0.085, 0.08, 0.066), leg=(0.1, 0.078, 0.064), torso=(0.212, 0.19, 0.145), waist=(0.158, 0.13), tris=600)
    # Doublet: slashed puffed sleeves, a laced front, a short skirt in two colours.
    m.solid(move(lathe([(0.168, -0.22), (0.22, -0.04), (0.23, 0.08), (0.165, 0.165)], 14, (1, 0.74)), c + (0, 0.02, 0)), lambda v: np.where((v[:, 0] > c[0])[:, None], rose, dark(rose, 0.18)), CHEST, angle=50)
    m.solid(blade([c + (0, 0.17, 0.155), c + (0, 0.02, 0.182), c + (0, -0.2, 0.135)], [0.05, 0.055, 0.03], None, 0.018, (0, 0, 1)), cream, CHEST, angle=20)
    for n in range(4):
        m.solid(tube([c + (-0.045, 0.12 - 0.075 * n, 0.187 - 0.01 * n), c + (0.045, 0.085 - 0.075 * n, 0.187 - 0.01 * n)], 0.01, 4), gold, CHEST)
    for side, part in ((-1, R_ARM), (1, L_ARM)):
        j = m.at[part]
        m.solid(move(lathe([(0.09, -0.19), (0.135, -0.12), (0.155, -0.02), (0.13, 0.07), (0, 0.13)], 12), j + (0.012 * side, 0, 0)), lambda v, q=j: np.where((np.sin(np.arctan2(v[:, 0] - q[0], v[:, 2] - q[2]) * 6) > 0)[:, None], rose, cream), part, angle=40)
        m.solid(move(lathe([(0.095, -0.02), (0.112, 0), (0.095, 0.02)], 10), j + (0.012 * side, -0.19, 0)), gold, part)
    robe(m, rose, hp[1] + 0.07, 0.58, 0.17, 0.32, folds=9, depth=0.12, seg=27, rows=4, hem=gold, hold=0.35)
    belt(m, plum, gold, 0.172)
    bracers(m, plum, gold, 0.062)
    boots(m, plum, cream, 0.074, 0.42)
    fists(m, FACE, 0.064, 50)
    # Ruffled collar, a short teal cape over one shoulder.
    seg = 26
    v, f = [], []
    for row, (r, y) in enumerate(((0.1, 0.02), (0.235, 0.035), (0.1, 0.055))):
        for i in range(seg):
            a = math.tau * i / seg
            v.append((math.sin(a) * r, y + (0.028 * math.cos(a * 13) if row == 1 else 0), math.cos(a) * r * 0.9))
    for row in range(2):
        for i in range(seg):
            n = (i + 1) % seg
            f.append((row * seg + i, row * seg + n, (row + 1) * seg + n, (row + 1) * seg + i))
    m.solid(move((np.array(v), f), c + (0, 0.19, 0.0)), cream, CHEST, angle=50)
    cape(m, teal, 0.5, 0.8, 0.36, 0.38, 0.0, 4, edge=gold, seed=23)
    m.solid(move(lathe([(0.33, -0.1), (0.31, 0.0), (0.2, 0.09)], 12, (1, 0.8), 200, 20), c + (0, 0.14, -0.01)), teal, CHEST, angle=60)
    m.solid(move(lathe([(0, -0.012), (0.042, 0), (0, 0.02)], 8), c + (0.13, 0.13, 0.19), turn(72)), gold, CHEST, glow=0.2)
    # Friendly face, curled moustache, a chin beard, wavy auburn hair.
    face(m, eye=col("2a6a70"))
    auburn = col("8a3f22")
    hair(m, [ball(h + (0, 0.15, -0.06), (0.187, 0.18, 0.15)), ball(h + (0.14, 0.03, -0.03), (0.062, 0.12, 0.085)), ball(h + (-0.14, 0.03, -0.03), (0.062, 0.12, 0.085)), ball(h + (0, 0.0, -0.13), (0.15, 0.1, 0.07)), ball(h + (0.09, 0.245, 0.11), (0.09, 0.05, 0.06))], auburn, 210)
    for side in (-1, 1):
        m.solid(tube([h + (0.008 * side, 0.082, 0.182), h + (0.06 * side, 0.066, 0.178), h + (0.105 * side, 0.082, 0.15), h + (0.118 * side, 0.115, 0.142)], [0.02, 0.022, 0.013, 0.0], 5), auburn, HEAD, ao=False)
        m.solid(blade([h + (0.03 * side, 0.225, 0.172), h + (0.075 * side, 0.243, 0.163), h + (0.12 * side, 0.225, 0.13)], [0.01, 0.015, 0.0], None, 0.016, (0, 0, 1)), auburn, HEAD, ao=False)
    m.solid(horn([h + (0, 0.02, 0.155), h + (0, -0.035, 0.17), h + (0, -0.085, 0.165)], 0.034, 6), auburn, HEAD, angle=60)
    # A big soft hat worn at a slant, with an enormous feather.
    slant = turn(-6, 0, 14)
    crown = h + (0.01, 0.28, -0.03)
    m.solid(move(lathe([(0.185, -0.03), (0.205, 0.0), (0.27, 0.05), (0.285, 0.09), (0.22, 0.15), (0, 0.175)], 18), crown, slant), rose, HEAD, angle=60)
    m.solid(move(lathe([(0.19, -0.035), (0.207, -0.005), (0.192, 0.025)], 16), crown, slant), gold, HEAD)
    quill = [crown + slant @ np.array(p) for p in ((-0.19, 0.02, 0.05), (-0.31, 0.2, -0.02), (-0.33, 0.37, -0.17), (-0.25, 0.46, -0.36), (-0.12, 0.42, -0.52))]
    m.solid(blade(quill, [0.015, 0.06, 0.085, 0.075, 0.0], None, 0.014, (1, 0.35, 0.1)), lambda q: np.outer(0.9 + 0.14 * np.sin(q[:, 2] * 45), cream), HEAD, angle=60)
    m.solid(blade([p + (0.02, -0.03, 0.01) for p in quill[:4]], [0.012, 0.045, 0.05, 0.0], None, 0.012, (1, 0.35, 0.1)), teal, HEAD, angle=60)
    # The lute: held by the neck in his left hand, the body before his belly. It belongs to the left fist and points along +Z.
    j = m.at[L_HAND]
    wood, face_ = col("a85f2a"), col("e8b878")
    m.blob([ball(j + (0, 0.0, -0.5), (0.1, 0.19, 0.24)), ball(j + (0, 0.0, -0.32), (0.07, 0.1, 0.16))], wood, L_HAND, k=0.08, voxel=0.016, tris=220, cuts=[slab(j + (-0.16, 0, -0.45), (0.13, 0.4, 0.6), 0.0)], cut_color=face_)
    m.solid(move(lathe([(0, 0.0), (0.055, 0.0), (0.066, -0.008)], 14), j + (-0.034, 0, -0.42), turn(0, 0, 90)), plum, L_HAND, ao=False)
    m.solid(move(lathe([(0.056, -0.004), (0.07, 0.004), (0.074, -0.006)], 14), j + (-0.032, 0, -0.42), turn(0, 0, 90)), gold, L_HAND, ao=False)
    m.solid(move(chunk((0.03, 0.16, 0.03), 0.008), j + (-0.035, 0, -0.62)), plum, L_HAND)
    m.solid(move(chunk((0.05, 0.062, 0.56), 0.014), j + (-0.012, 0, 0.0)), dark(wood, 0.25), L_HAND, angle=30)
    m.solid(move(chunk((0.05, 0.085, 0.17), 0.014), j + (0.02, 0, 0.33), turn(0, 25)), dark(wood, 0.35), L_HAND, angle=30)
    for n in range(4):
        m.solid(tube([j + (-0.043, -0.027 + 0.018 * n, -0.62), j + (-0.043, -0.02 + 0.0135 * n, 0.26)], 0.0045, 3), cream, L_HAND, ao=False, glow=0.25)
    for side in (-1, 1):
        for n in range(2):
            m.solid(tube([j + (0.02, 0.03 * side, 0.3 + 0.06 * n), j + (0.02, 0.085 * side, 0.3 + 0.06 * n)], [0.009, 0.017], 5), gold, L_HAND)
    return m.finish()


def commander():
    m = Model("commander")
    steel, blue, gold = col("d6dcea"), col("2550c0"), col("ffc648")
    humanoid(m, col("33406a"), col("33406a"), col("33406a"), tris=460)
    plate(m, steel, gold)
    pauldron(m, gold, steel, 0.18, 2)
    bracers(m, steel, gold, 0.076)
    greaves(m, steel, gold)
    fists(m, dark(steel, 0.2), 0.072, 50)
    belt(m, gold, steel, 0.195)
    robe(m, blue, m.at[HIPS][1] + 0.05, 0.5, 0.18, 0.31, folds=8, depth=0.08, seg=24, rows=4, hem=gold, hold=0.35)
    cape(m, blue, 0.54, 0.98, 0.14, 0.44, 0.0, 4, edge=gold)
    face(m)
    h = m.at[HEAD]
    beard(m, col("6a4a30"), 0.1, 0.12, 120)
    m.blob([ball(h + (0, 0.19, -0.03), (0.2, 0.2, 0.215)), ball(h + (0, 0.02, -0.08), (0.18, 0.12, 0.13))], steel, HEAD, k=0.05, voxel=0.015, tris=260, cuts=[ball(h + (0, 0.1, 0.2), (0.14, 0.13, 0.14))], cut_color=gold)
    m.solid(move(lathe([(0.2, -0.02), (0.215, 0), (0.2, 0.02)], 16, (1, 1.06)), h + (0, 0.25, -0.03), turn(-8)), gold, HEAD)
    plume = [h + (0, 0.38, 0.08), h + (0, 0.56, 0.0), h + (0, 0.62, -0.18), h + (0, 0.5, -0.36), h + (0, 0.28, -0.46)]
    m.solid(tube(plume, [0.03, 0.09, 0.11, 0.09, 0.0], 6, 0.5, (1, 0, 0)), col("f4f6ff"), HEAD, angle=60)
    j = m.at[R_HAND]
    staff(m, R_HAND, -0.7, 1.25, 0.03, WOOD)
    m.solid(blade([j + (0, 0, 1.22), j + (0, 0, 1.36), j + (0, 0, 1.68)], [0.04, 0.085, 0], None, 0.03), steel, R_HAND, angle=20)
    g = np.array([[(0.015 * math.sin(z * 9 + y * 4), -0.03 - y * (0.5 - 0.1 * abs(z - 0.9)), z) for z in np.linspace(0.66, 1.18, 5)] for y in np.linspace(0, 1, 6)]) + j
    m.solid(sheet(g, 0.02), lambda v: np.where((v[:, 1] < j[1] - 0.44)[:, None], gold, blue), R_HAND, angle=60)
    m.solid(move(blade([(0, -0.1, 0), (0, 0, 0), (0, 0.1, 0)], [0, 0.07, 0], None, 0.03, (1, 0, 0)), j + (0, -0.24, 0.92)), gold, R_HAND)
    return m.finish()


ALL = [mage, archer, warrior, priest, rogue, barbarian, necromancer, shaman, druid, paladin, monk, bard, commander]

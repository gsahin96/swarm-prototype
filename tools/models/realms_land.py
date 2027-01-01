"""The other three newer maps (the forest of mushrooms, the fortress of clockwork, the cathedral) and the floors on which the
nine kings are fought. See realms.py for the kit they share."""
from realms import *
from realms import beam, gear, shroom, crystal, gothic_arch, candle, barrel, box, rope, ring_mesh, rock_isle
from sites import mosaic
from monsters import ease


def _adder(out):
    def add(name, make, **kw):
        d = Model(name)
        make(d)
        kw.setdefault("noise", 0.05)
        out.append(d.finish(floor=False, **kw))
    return add


def bark(v):
    return np.outer(0.78 + 0.3 * (np.sin(np.arctan2(v[:, 0], v[:, 2]) * 9 + v[:, 1] * 1.4) > 0), BARK)


def roots(m, n, r0, r1, thick, seed=0, high=0.5):
    k = np.random.default_rng(seed)
    for i in range(n):
        a = math.tau * (i + 0.5 * k.uniform()) / n
        b = a + 0.5 * (k.uniform() - 0.5)
        m.solid(horn([(math.sin(a) * r0 * 0.5, high, math.cos(a) * r0 * 0.5), (math.sin(a) * r0, high * 0.45, math.cos(a) * r0), (math.sin(b) * (r0 + r1) / 2, 0.1, math.cos(b) * (r0 + r1) / 2), (math.sin(b) * r1, -0.06, math.cos(b) * r1)], thick, 6), BARK * (0.85 + 0.25 * k.uniform()), 0, angle=60)


# --- Mantar Ormanı -----------------------------------------------------------------------------------------------------

def wood():
    out = []
    m = Model("rock_wood_0")
    shroom(m, (0, 0, 0), 1.35, 0.85, VIOLET, 1, 0.5, 0.08)
    shroom(m, (0.55, 0, 0.55), 0.75, 0.46, col("b46ae8"), 2, 0.5, 0.1)
    shroom(m, (-0.6, 0, 0.45), 0.55, 0.36, AZURE, 3, 0.5, 0.1)
    shroom(m, (-0.35, 0, -0.62), 0.6, 0.34, VIOLET, 4, 0.5)
    for i in range(6):
        tuft(m, (0.8 * math.sin(i * 1.05), 0, 0.8 * math.cos(i * 1.05)), 7, 0.34, FERNY, i)
    out.append(m.finish(**SHADY))
    m = Model("rock_wood_1")
    boulder(m, (0, 0.34, 0), (0.95, 0.95, 0.86), col("6f6a66"), 5, FERNY, 36, 0.3)
    boulder(m, (0.62, 0.1, 0.5), (0.42, 0.36, 0.4), col("6f6a66"), 6, FERNY, cap_at=0.25)
    boulder(m, (-0.66, 0.08, 0.42), (0.36, 0.3, 0.34), col("6f6a66"), 7, FERNY, cap_at=0.25)
    for i in range(3):
        shroom(m, (0.5 - 0.36 * i, 0.9 - 0.2 * abs(i - 1), 0.32), 0.24, 0.15, col("e8823a"), 8 + i, 0.2, spots=3, seg=8)
    out.append(m.finish(**SHADY))
    m = Model("rock_wood_2")                       # the stump of a tree that was wider than a house
    m.solid(lathe([(0.9, 0), (0.74, 0.35), (0.7, 0.85), (0.74, 0.95), (0.62, 0.95), (0, 0.9)], 16), lambda v: np.where((v[:, 1] > 0.88)[:, None], col("c0986a") * (0.85 + 0.2 * (np.sin(np.hypot(v[:, 0], v[:, 2]) * 30) > 0))[:, None], bark(v)), 0, angle=35)
    roots(m, 7, 0.75, 1.1, 0.17, 3, 0.3)
    m.solid(move(horn([(0, 0, 0), (0.05, 0.4, 0), (-0.05, 0.9, 0.05)], 0.2, 6), (-0.52, 0.85, -0.3)), BARK, 0)
    for i in range(4):
        shroom(m, (0.74 * math.sin(i * 0.5), 0.3 + 0.16 * (i % 2), 0.74 * math.cos(i * 0.5)), 0.12, 0.17, AZURE, 20 + i, 0.6, spots=2, seg=8)
    out.append(m.finish(**SHADY))
    m = Model("rock_wood_3")                       # a knot of roots around something that glows
    for i in range(6):
        a = i * 1.05
        pts = [(0.95 * math.sin(a), -0.05, 0.95 * math.cos(a)), (0.75 * math.sin(a + 0.4), 0.75, 0.75 * math.cos(a + 0.4)), (0.15 * math.sin(a + 1.2), 1.15 + 0.1 * (i % 2), 0.15 * math.cos(a + 1.2)), (0.7 * math.sin(a + 2.3), 0.6, 0.7 * math.cos(a + 2.3)), (0.9 * math.sin(a + 2.7), -0.05, 0.9 * math.cos(a + 2.7))]
        m.solid(tube(pts, [0.17, 0.14, 0.11, 0.12, 0.15], 7), BARK * (0.85 + 0.06 * i), 0, angle=60)
    m.solid(move(lathe([(0, -0.34), (0.3, -0.1), (0.3, 0.12), (0, 0.36)], 9), (0, 0.5, 0)), col("8affc0"), 0, angle=50, glow=1.0)
    for i in range(4):
        tuft(m, (0.9 * math.sin(i * 1.6), 0, 0.9 * math.cos(i * 1.6)), 6, 0.3, FERNY, 30 + i)
    out.append(m.finish(**SHADY))

    m = Model("wall_wood_0")                       # roots that rise and dive
    for i in range(7):
        x = (i - 3) * L / 7
        h = 0.75 + 0.5 * ((i * 3) % 4) / 3
        m.solid(tube([(x - 0.95, -0.15, 0.1), (x - 0.5, h * 0.75, 0.14 * (-1) ** i), (x + 0.1, h, 0), (x + 0.65, h * 0.55, -0.16 * (-1) ** i), (x + 1.0, -0.15, 0.05)], [0.24, 0.21, 0.17, 0.18, 0.22], 7), BARK * (0.82 + 0.08 * (i % 4)), 0, angle=60)
    for i in range(8):
        x = (i - 3.5) * L / 8.2
        tuft(m, (x, 0, 0.35 * (-1) ** i), 7, 0.5, FERNY, i, 0.03)
    for i in range(4):
        shroom(m, (-2.7 + 1.8 * i, 0, 0.42), 0.34 + 0.1 * (i % 2), 0.22, (VIOLET, AZURE)[i % 2], 40 + i, 0.55, 0.1, 3, seg=9)
    out.append(m.finish(**SHADY))
    m = Model("wall_wood_1")                       # a hedge
    k = np.random.default_rng(6)
    crown = [((i * 1.22 - 3.05, 0.55 + 0.2 * k.uniform(), 0.12 * k.normal()), (0.85, 0.62 + 0.18 * k.uniform(), 0.55)) for i in range(6)]
    m.blob([ball(a, r) for a, r in crown], dark(FERNY, 0.3), 0, k=0.2, voxel=0.12, tris=260, blend=0.15)
    leaves(m, crown, 300, 0.26, col("47764a"), 8)
    for i in range(9):
        x = (i - 4) * 0.78
        m.solid(move(lathe([(0, -0.06), (0.075, 0), (0, 0.07)], 6), (x, 0.7 + 0.3 * math.sin(i * 2.0), 0.56)), (col("c49aff"), col("7fe0ff"))[i % 2], 0, glow=0.7, ao=False)
    out.append(m.finish(noise=0.1, tint=(0.55, 0.6, 0.85), reach=0.8, ground=0.6))
    m = Model("post_wood_0")                       # a crooked stump with lanterns growing on it
    m.solid(tube([(0, -0.1, 0), (0.08, 0.8, 0.05), (-0.12, 1.7, 0), (0.1, 2.5, 0.1), (0.4, 2.9, 0.15)], [0.46, 0.33, 0.28, 0.2, 0.06], 9), bark, 0, angle=60)
    m.solid(tube([(-0.1, 1.6, 0), (-0.55, 2.1, 0.1), (-0.8, 2.55, 0.0)], [0.16, 0.1, 0.04], 6), BARK, 0)
    roots(m, 5, 0.42, 0.85, 0.16, 9, 0.25)
    for i, (x, y, z) in enumerate(((0.3, 1.1, 0.22), (-0.34, 0.8, 0.2), (0.26, 1.75, 0.16))):
        shroom(m, (x, y, z), 0.1, 0.2, (AZURE, VIOLET)[i % 2], 50 + i, 0.8, spots=2, seg=8)
    m.solid(tube([(-0.8, 2.55, 0), (-0.8, 2.2, 0.02)], 0.012, 3), LEATHER, 0)
    m.solid(move(lathe([(0, -0.17), (0.13, 0), (0, 0.17)], 8), (-0.8, 2.06, 0.02)), col("a8ffb0"), 0, glow=1.0)
    out.append(m.finish(**SHADY))
    m = Model("post_wood_1")                       # a standing stone with a rune
    v = [(sx * 0.42 * (1 - 0.35 * y / 2.0), y, sz * 0.3 * (1 - 0.3 * y / 2.0)) for sx in (-1, 1) for sz in (-1, 1) for y in (-0.1, 1.5)] + [(-0.2, 2.1, 0), (0.1, 2.0, 0.1), (0.05, 2.05, -0.1)]
    m.solid(move(hull(v), (0, 0, 0), turn(3, 0, 4)), lambda q: mix(np.tile(FERNY, (len(q), 1)), np.tile(col("77726e"), (len(q), 1)), ease(0.1, 0.7, q[:, 1])[:, None]), 0, angle=18)
    for a, b in (((0, 0.6), (0, 1.5)), ((0, 1.5), (0.16, 1.25)), ((0, 1.1), (-0.16, 0.9))):
        beam(m, (a[0], a[1], 0.285), (b[0], b[1], 0.25), 0.05, 0.05, col("b07aff"), 0, 1.0)
    for i in range(5):
        tuft(m, (0.5 * math.sin(i * 1.26), 0, 0.5 * math.cos(i * 1.26)), 6, 0.36, FERNY, 60 + i)
    out.append(m.finish(**SHADY))

    m = Model("far_wood_0")                        # tall dark trees
    k = np.random.default_rng(70)
    m.solid(tube([(0, -0.1, 0), (0.15, 1.4, 0.05), (-0.1, 2.8, 0), (0.1, 4.2, 0.1)], [0.5, 0.34, 0.27, 0.17], 8), bark, 0, angle=60)
    roots(m, 5, 0.5, 1.1, 0.2, 4, 0.35)
    crown = [((0.1, 4.9, 0), (1.5, 1.05, 1.45))] + [((math.sin(i * 1.26) * 1.2, 4.1 + 0.6 * k.uniform(), math.cos(i * 1.26) * 1.2), 0.85 + 0.2 * k.uniform()) for i in range(5)]
    tone = col("2f6a55")
    m.blob([ball(a, r) for a, r in crown], dark(tone, 0.25), 0, k=0.2, voxel=0.2, tris=240, blend=0.2)
    leaves(m, crown, 300, 0.4, tone, 71)
    out.append(m.finish(noise=0.14, reach=1.2, ground=0.55, top=1.15, tint=(0.55, 0.6, 0.85)))
    m = Model("far_wood_1")
    shroom(m, (0, 0, 0), 3.3, 1.75, VIOLET, 5, 0.45, 0.06, 8, seg=16)
    shroom(m, (1.3, 0, 0.8), 1.7, 0.85, AZURE, 6, 0.5, 0.12, 5)
    shroom(m, (-1.2, 0, 0.7), 1.2, 0.62, col("c46ae0"), 7, 0.5, 0.12, 4)
    out.append(m.finish(noise=0.07, reach=1.2, tint=(0.55, 0.6, 0.85)))
    m = Model("far_wood_2")
    crown = [((math.sin(i * 1.3) * 0.7, 0.55 + 0.2 * k.uniform(), math.cos(i * 1.3) * 0.6), 0.6 + 0.2 * k.uniform()) for i in range(5)]
    m.blob([ball(a, r) for a, r in crown], dark(col("2f6a55"), 0.25), 0, k=0.15, voxel=0.12, tris=160, blend=0.15)
    leaves(m, crown, 180, 0.28, col("3f7f5a"), 72)
    shroom(m, (0.9, 0, 0.9), 0.7, 0.4, AZURE, 8, 0.6, 0.1, 3, seg=9)
    out.append(m.finish(noise=0.12, reach=0.8, ground=0.6, tint=(0.55, 0.6, 0.85)))

    m = Model("big_wood_0")                        # an old one who watches
    m.solid(tube([(0, -0.3, 0), (0.2, 2.2, 0), (-0.2, 5.0, 0), (0.2, 7.6, 0.2), (0.1, 9.0, 0.2)], [2.1, 1.5, 1.35, 1.0, 0.6], 14), bark, 0, angle=60)
    roots(m, 9, 2.0, 4.6, 0.7, 5, 1.3)
    for s in (-1, 1):
        m.solid(move(lathe([(0, -0.16), (0.32, 0), (0, 0.16)], 8), (0.55 * s, 4.3, 1.28), ALONG_Z), col("9affc0"), 0, glow=1.0)
        m.solid(tube([(0.15 * s, 4.75, 1.38), (0.6 * s, 4.85, 1.35), (1.1 * s, 4.55, 1.05)], [0.16, 0.2, 0.06], 6), dark(BARK, 0.25), 0)
        m.solid(tube([(0.9 * s, 6.3, 0), (2.4 * s, 7.8, 0.4), (3.6 * s, 8.2, 0.2), (4.6 * s, 9.3, 0.3)], [0.55, 0.36, 0.25, 0.08], 7), BARK, 0, angle=60)
    m.solid(move(lathe([(0, 0.1), (0.52, 0.04), (0.6, 0)], 12, (1, 0.5)), (0, 3.2, 1.34), ALONG_Z), col("1f1a1a"), 0)
    crown = [((0, 10.0, 0), (3.0, 1.9, 2.6)), ((-3.6, 9.2, 0.2), (1.9, 1.3, 1.7)), ((3.8, 9.5, 0.3), (2.0, 1.3, 1.7)), ((-1.6, 11.2, -0.6), 1.5), ((1.7, 11.3, -0.4), 1.5)]
    m.blob([ball(a, r) for a, r in crown], dark(col("2f6a55"), 0.25), 0, k=0.5, voxel=0.4, tris=420, blend=0.4)
    leaves(m, crown, 700, 0.62, col("3a8062"), 75)
    out.append(m.finish(noise=0.08, reach=1.6, tint=(0.55, 0.6, 0.85)))
    m = Model("big_wood_1")                        # houses in mushrooms
    for i, (x, z, h, r, tone) in enumerate(((0, 0, 5.2, 3.0, col("c0483a")), (-3.6, 1.2, 3.2, 1.9, VIOLET), (3.4, 1.0, 3.9, 2.1, col("d8813a")))):
        m.solid(move(lathe([(r * 0.5, 0), (r * 0.42, h * 0.5), (r * 0.44, h)], 14), (x, 0, z)), STEMMY, 0, angle=60)
        m.solid(move(lathe([(r * 0.44, 0.05), (r * 0.98, -0.25 * r)], 18), (x, h, z)), mix(STEMMY, tone, 0.35), 0, flip=True, glow=0.3)
        m.solid(move(lathe([(r * 0.98, -0.25 * r), (r, -0.12 * r), (r * 0.8, r * 0.35), (r * 0.4, r * 0.6), (0, r * 0.68)], 18), (x, h, z)), tone, 0, angle=70)
        for q in range(7):
            b, d = q * 2.4 + i, 0.3 + 0.08 * q
            m.solid(move(lathe([(0, -0.04 * r), (r * 0.12, 0), (0, 0.05 * r)], 7), (x + math.sin(b) * r * d, h + r * (0.66 - 0.75 * d * d), z + math.cos(b) * r * d)), col("fff0d8"), 0, ao=False)
        m.solid(move(chunk((r * 0.34, r * 0.6, 0.12), 0.05), (x, r * 0.3, z + r * 0.48)), SHIP, 0)
        for s in (-1, 1):
            m.solid(move(lathe([(0, 0.08), (r * 0.12, 0.05), (r * 0.14, 0)], 10), (x + 0.2 * r * s, h * 0.62, z + r * 0.38), ALONG_Z), LAMPLIT, 0, glow=1.0)
    out.append(m.finish(noise=0.06, reach=1.4, tint=(0.55, 0.6, 0.85)))

    add = _adder(out)

    def fern(d):
        for i in range(8):
            long = 0.42 - 0.08 * (i % 2)
            d.solid(move(blade([(0, 0.02, 0.02), (0, 0.2, long * 0.4), (0, 0.22, long * 0.75), (0, 0.1, long)], [0.015, 0.075, 0.055, 0.0], None, 0.006, (0, 1, 0)), (0, 0, 0), turn(0, i * 45 + 10 * (i % 2))), lambda v: np.outer(0.75 + 0.35 * (np.sin(np.hypot(v[:, 0], v[:, 2]) * 60) > 0), FERNY), 0, angle=80, ao=False)

    def caps(d, tones, seed, glow):
        k = np.random.default_rng(seed)
        for i in range(5):
            a, r = i * 2.4, 0.05 + 0.05 * i
            shroom(d, (math.sin(a) * r, 0, math.cos(a) * r), 0.1 + 0.12 * k.uniform(), 0.05 + 0.045 * k.uniform(), tones[i % len(tones)], seed + i, glow, 0.1, 2, seg=8)

    def snail(d):
        d.solid(tube([(0, 0.02, -0.2), (0, 0.04, 0.0), (0, 0.05, 0.16), (0, 0.13, 0.22)], [0.0, 0.05, 0.045, 0.035], 6), col("c8b88a"), 0, angle=60)
        d.solid(move(lathe([(0, -0.07), (0.09, -0.04), (0.12, 0), (0.09, 0.04), (0, 0.07)], 10), (0, 0.13, 0.0), turn(0, 0, 90)), lambda v: np.where((np.sin(np.arctan2(v[:, 1] - 0.13, v[:, 2]) * 3 + np.hypot(v[:, 1] - 0.13, v[:, 2]) * 60) > 0)[:, None], VIOLET, col("6a4ac0")), 0, angle=60, glow=0.15)
        for s in (-1, 1):
            d.solid(tube([(0.01 * s, 0.14, 0.23), (0.04 * s, 0.21, 0.26)], [0.01, 0.014], 4), col("c8b88a"), 0, ao=False)
    add("decor_wood_0", lambda d: [tuft(d, (0, 0, 0), 9, 0.34, FERNY, 1, 0.026), tuft(d, (0.16, 0, 0.08), 6, 0.25, light(FERNY, 0.1), 2, 0.022)], ground=0.95)
    add("decor_wood_1", fern, ground=0.9, top=1.1)
    add("decor_wood_2", lambda d: [boulder(d, (0.22 * i - 0.2, 0.02, 0.14 * (i % 2)), (0.16 - 0.03 * i, 0.12 - 0.02 * i, 0.14), col("6f6a66"), 5 + i, FERNY, cap_at=0.5) for i in range(3)])
    add("decor_wood_3", lambda d: caps(d, (VIOLET, AZURE, col("c46ae0")), 3, 0.8), ground=0.95)
    add("decor_wood_4", lambda d: caps(d, (col("d8402a"), col("e87a3a")), 14, 0.0), ground=0.9)
    add("decor_wood_5", snail, ground=0.9)

    m = Model("site_wood_0")                       # the great tree, hollow, with a spring of light in it
    m.solid(move(tube([(0, -0.3, 0), (0.15, 2.0, 0), (-0.1, 4.2, -0.2), (0.2, 6.2, -0.4)], [3.0, 2.2, 1.7, 1.1], 16), (0, 0, -1.5)), lambda v: bark(v - np.array((0, 0, -1.5))), 0, angle=60)
    for i in range(9):
        a = math.tau * (i + 0.3) / 9
        if math.cos(a) > 0.9:
            continue
        m.solid(move(horn([(math.sin(a) * 1.8, 1.5, math.cos(a) * 1.8), (math.sin(a) * 2.9, 0.7, math.cos(a) * 2.9), (math.sin(a + 0.2) * 3.9, 0.16, math.cos(a + 0.2) * 3.9), (math.sin(a + 0.3) * 4.9, -0.1, math.cos(a + 0.3) * 4.9)], 0.62, 7), (0, 0, -1.5)), BARK * (0.85 + 0.03 * i), 0, angle=60)
    m.solid(move(lathe([(0, 0.02), (0.7, 0.06), (0.95, 0.0)], 14, (1, 1.45)), (0.05, 1.5, 0.92), turn(80)), col("c9b0ff"), 0, glow=1.0)
    m.solid(move(ring_mesh(0.98, 0.16, 16), (0.05, 1.5, 0.9), turn(80) @ np.diag((1.0, 1.0, 1.45))), dark(BARK, 0.15), 0, angle=60)
    for s in (-1, 1):
        m.solid(tube([(0.8 * s, 5.2, -1.8), (2.3 * s, 6.4, -1.6), (3.6 * s, 6.9, -1.8)], [0.5, 0.3, 0.1], 7), BARK, 0)
        shroom(m, (5.4 * s, 0, 2.8), 1.1, 0.62, (VIOLET, AZURE)[s > 0], 20 + s, 0.7, 0.05)
        shroom(m, (5.0 * s, 0, 3.4), 0.5, 0.3, col("c46ae0"), 23 + s, 0.7, 0.1, 3)
    crown = [((0, 7.6, -2.6), (2.9, 1.3, 2.0)), ((-3.3, 7.2, -2.4), (1.6, 1.0, 1.4)), ((3.4, 7.3, -2.5), (1.6, 1.0, 1.4))]
    m.blob([ball(a, r) for a, r in crown], dark(col("2f6a55"), 0.25), 0, k=0.5, voxel=0.35, tris=260, blend=0.3)
    leaves(m, crown, 420, 0.52, col("3a8062"), 76)
    for i in range(7):
        shroom(m, (2.3 * math.sin(i * 0.9 - 2.6), 0.9 + 0.35 * (i % 3), -1.5 + 2.3 * math.cos(i * 0.9 - 2.6)), 0.12, 0.34, AZURE, 30 + i, 0.8, spots=2, seg=9)
    out.append(m.finish(noise=0.07, reach=1.0, tint=(0.55, 0.6, 0.85)))

    m = Model("site_wood_1")                       # the garden of giant mushrooms
    shroom(m, (-3.6, 0, -3.2), 2.4, 1.9, VIOLET, 1, 0.5, 0.04, 8, seg=16)
    shroom(m, (3.8, 0, -2.2), 3.1, 2.4, AZURE, 2, 0.5, 0.03, 9, seg=18)
    shroom(m, (0.2, 0, 3.9), 1.7, 1.6, col("d85ac8"), 3, 0.5, 0.03, 7, seg=16)
    k = np.random.default_rng(4)
    for i in range(13):
        a, r = i * 2.4, 2.0 + 0.36 * i
        if min(math.hypot(math.sin(a) * r - x, math.cos(a) * r - z) for x, z in ((-3.6, -3.2), (3.8, -2.2), (0.2, 3.9))) > 1.4:
            shroom(m, (math.sin(a) * r, 0, math.cos(a) * r), 0.16 + 0.14 * k.uniform(), 0.12 + 0.08 * k.uniform(), (VIOLET, AZURE, col("d85ac8"))[i % 3], 40 + i, 0.8, 0.1, 2, seg=8)
    out.append(m.finish(noise=0.07, reach=1.0, tint=(0.55, 0.6, 0.85)))

    m = Model("site_wood_2")                       # the house of a witch, and her cauldron
    m.solid(move(lathe([(2.45, 0), (2.25, 0.6), (2.15, 2.0), (2.3, 2.1)], 12), (0, 0, -1.6)), lambda v: np.where((v[:, 1] < 0.55)[:, None], col("77726e"), col("a08a68")), 0, angle=30)
    for i in range(12):
        a = math.tau * i / 12
        m.solid(move(chunk((0.16, 1.6, 0.14), 0.02), (2.2 * math.sin(a), 1.3, -1.6 + 2.2 * math.cos(a)), turn(0, math.degrees(a), 0)), SHIP, 0)
    m.solid(move(tube([(0, 1.9, 0), (0.1, 2.6, 0), (0.35, 3.8, -0.1), (0.95, 5.0, -0.1), (1.7, 5.3, 0.1)], [3.0, 2.3, 1.1, 0.45, 0.06], 14), (0, 0, -1.6)), lambda v: np.outer(0.8 + 0.28 * (np.sin(v[:, 1] * 11) > 0), col("5a3f78")), 0, angle=50)
    m.solid(move(chunk((0.85, 1.35, 0.14), 0.06), (0, 0.72, 0.62)), dark(SHIP, 0.1), 0)
    for s in (-1, 1):
        m.solid(move(chunk((0.5, 0.5, 0.1), 0.04), (1.15 * s, 1.35, 0.32), turn(0, 32 * s)), LAMPLIT, 0, glow=1.0)
    m.solid(move(chunk((0.5, 1.3, 0.5), 0.05), (-1.3, 3.4, -2.3), turn(0, 0, 6)), col("77726e"), 0, angle=25)
    m.solid(move(lathe([(0.35, 0), (0.72, 0.28), (0.78, 0.62), (0.62, 0.8), (0.7, 0.88), (0.55, 0.84), (0.5, 0.74)], 14), (5.2, 0.16, 1.6)), SOOT, 0, angle=40)
    m.solid(move(lathe([(0.56, 0), (0.3, 0.05), (0, 0.07)], 12), (5.2, 0.9, 1.6)), col("8aff6a"), 0, glow=1.0, ao=False)
    for i in range(6):
        a = i * 1.05
        beam(m, (5.2 + 0.2 * math.sin(a), 0.08, 1.6 + 0.2 * math.cos(a)), (5.2 + 0.85 * math.sin(a), 0.05, 1.6 + 0.85 * math.cos(a)), 0.13, 0.13, dark(SHIP, 0.3), i)
    m.solid(tube([(-4.6, 0, 3.2), (-4.55, 1.5, 3.2), (-4.3, 2.3, 3.25), (-3.8, 2.5, 3.3)], [0.13, 0.1, 0.08, 0.03], 6), BARK, 0)
    roots(m, 1, 0.1, 0.1, 0.01, 1, 0.01) if False else None
    boulder(m, (-4.6, 0.1, 3.2), (0.6, 0.3, 0.5), col("6f6a66"), 50, FERNY)
    m.solid(tube([(-3.8, 2.5, 3.3), (-3.8, 2.0, 3.3)], 0.015, 3), LEATHER, 0)
    m.solid(move(lathe([(0, -0.26), (0.2, -0.1), (0.2, 0.1), (0, 0.24)], 8), (-3.8, 1.76, 3.3)), col("ff9a3a"), 0, glow=1.0)
    for i in range(5):
        shroom(m, (-3.2 + 0.5 * i, 0, 1.6 + 0.3 * (i % 2)), 0.25, 0.17, col("d8402a"), 60 + i, 0.0, 0.1, 3, seg=8)
    out.append(m.finish(noise=0.07, reach=0.9, tint=(0.55, 0.6, 0.85)))

    m = Model("fairy_ring")
    k = np.random.default_rng(12)
    for i in range(16):
        a = math.tau * i / 16
        r = 2.6 + 0.18 * k.normal()
        shroom(m, (math.sin(a) * r, 0, math.cos(a) * r), 0.3 + 0.22 * k.uniform(), 0.2 + 0.1 * k.uniform(), (VIOLET, AZURE, col("e87ad8"))[i % 3], i, 0.85, 0.08, 3, seg=9)
    mosaic(m, [(0.5, 0.9, 10, (col("7a7470"),)), (1.1, 1.7, 14, (col("7a7470"), col("8a847e")))], 0.03, 3, 0.03, 0.15)
    m.solid(move(lathe([(0, 0.06), (0.4, 0.05), (0.45, 0.02)], 12), (0, 0, 0)), col("c9b0ff"), 0, glow=0.9, ao=False)
    out.append(m.finish(**SHADY))
    return out


# --- Çark Kalesi -------------------------------------------------------------------------------------------------------

def pipe(m, pts, r=0.12, tone=COPPER, rings=True):
    m.solid(tube(pts, r, 8), tone, 0, angle=60)
    if rings:
        for a, b in zip(pts, pts[1:]):
            p = (np.asarray(a, float) + np.asarray(b, float)) / 2
            d = np.asarray(b, float) - np.asarray(a, float)
            d /= np.linalg.norm(d)
            s = np.cross(d, (0.3, 0.5, 0.8))
            s /= np.linalg.norm(s)
            m.solid(move(lathe([(r * 1.1, -0.05), (r * 1.35, -0.03), (r * 1.35, 0.03), (r * 1.1, 0.05)], 8), p, np.stack([np.cross(d, s), d, s], axis=1)), BRASS, 0, angle=40)


def dial(m, at, r, rot=None, face=col("f0e6cc"), glow=0.35, hour=1.1, minute=4.2):
    """A clock face looking along +Y before `rot`."""
    at = np.asarray(at, float)
    R = np.eye(3) if rot is None else rot
    m.solid(move(lathe([(r * 1.12, -0.1 * r), (r * 1.12, 0.06 * r), (r * 0.98, 0.09 * r), (r * 0.96, 0.02 * r), (0, 0.02 * r)], 24), at, R), lambda v: np.where((np.linalg.norm(v - at, axis=1) > r * 0.985)[:, None], BRASS, face), 0, angle=30, glow=0.0)
    m.solid(move(lathe([(r * 0.95, 0.03 * r), (0, 0.03 * r)], 24), at, R), face, 0, glow=glow)
    for i in range(12):
        t = turn(0, 30 * i)
        m.solid(move(chunk((r * (0.07 if i % 3 else 0.11), r * 0.03, r * (0.12 if i % 3 else 0.2)), 0.0), at + R @ t @ np.array((0, r * 0.05, r * 0.8)), R @ t), SOOT, 0, ao=False)
    for a, long, w in ((hour, 0.5, 0.09), (minute, 0.78, 0.06)):
        t = turn(0, math.degrees(a))
        m.solid(move(blade([(0, 0, -0.1 * r), (0, 0, long * r * 0.7), (0, 0, long * r)], [w * r * 0.5, w * r, 0.0], None, 0.02 * r, (0, 1, 0)), at + R @ np.array((0, r * 0.08, 0)), R @ t), SOOT, 0, ao=False)


def gears():
    out = []
    m = Model("rock_gears_0")
    for i, (x, y, z, r, rx, rz) in enumerate(((0, 0.14, 0, 0.92, 4, 3), (0.2, 0.38, -0.1, 0.72, -7, 8), (-0.3, 0.66, 0.15, 0.55, 16, -12), (0.55, 0.62, 0.4, 0.42, 62, 24))):
        gear(m, (x, y, z), r, 0.2, 11 - i, (BRASS, STEEL, COPPER, BRASS)[i], turn(rx, 30 * i, rz), hole=0.56)
    gear(m, (-0.42, 1.05, -0.35), 0.5, 0.14, 9, STEEL, turn(74, 30, 0))
    out.append(m.finish(**OILY))
    m = Model("rock_gears_1")                      # a tank that leaks light
    m.solid(move(lathe([(0, -0.95), (0.5, -0.88), (0.66, -0.66), (0.66, 0.66), (0.5, 0.88), (0, 0.95)], 14), (0, 0.72, 0), turn(0, 25, 90)), COPPER, 0, angle=40)
    for x in (-0.5, 0.0, 0.5):
        R = turn(0, 25)
        m.solid(move(lathe([(0.67, -0.06), (0.71, -0.04), (0.71, 0.04), (0.67, 0.06)], 14), R @ np.array((x, 0, 0)) + (0, 0.72, 0), turn(0, 25, 90)), BRASS, 0, angle=40)
    for s in (-1, 1):
        block(m, turn(0, 25) @ np.array((0.5 * s, 0.14, 0)), (0.26, 0.3, 1.2), STEEL, 3 + s, turn(0, 25), 0.03, 0.0)
    m.solid(move(lathe([(0, 0.1), (0.2, 0.08), (0.24, 0)], 10), (0.28, 0.78, 0.62), ALONG_Z), col("ffb03a"), 0, glow=1.0)
    pipe(m, [(0.1, 1.3, 0), (0.1, 1.7, 0), (0.55, 1.75, -0.2)], 0.1)
    out.append(m.finish(**OILY))
    m = Model("rock_gears_2")                      # springs and plates
    block(m, (0, 0.34, 0), (1.3, 0.68, 1.1), STEEL, 5, turn(0, 14), 0.05, 0.0)
    for i in range(3):
        x = -0.4 + 0.42 * i
        pts = [(x + 0.15 * math.sin(t), 0.66 + 0.045 * t, 0.05 * i + 0.15 * math.cos(t)) for t in np.linspace(0, 12 + 3 * i, 26)]
        m.solid(tube(pts, 0.032, 5), BRASS, 0, angle=60)
    for i in range(5):
        a = i * 1.26
        m.solid(move(chunk((0.6, 0.05, 0.42), 0.02), (0.82 * math.sin(a), 0.1 + 0.05 * (i % 2), 0.82 * math.cos(a)), turn(12, 72 * i, 6)), (COPPER, BRASS)[i % 2], 0)
    gear(m, (0.4, 0.45, 0.62), 0.44, 0.12, 9, BRASS, turn(72, 10))
    out.append(m.finish(**OILY))

    m = Model("wall_gears_0")
    block(m, (0, 0.12, 0), (L, 0.24, 0.55), STEEL, 1, None, 0.04, 0.0)
    for i in range(6):
        x = (i - 2.5) * L / 5.6
        m.solid(move(lathe([(0.12, 0), (0.09, 0.1), (0.09, 0.85), (0.14, 0.95)], 8), (x, 0.2, 0)), BRASS, 0, angle=40)
    for y, r in ((0.55, 0.07), (1.15, 0.12)):
        m.solid(tube([(-L / 2, y, 0), (L / 2, y, 0)], r, 8), COPPER, 0)
    for i in range(3):
        gear(m, ((i - 1) * 2.5, 0.66, 0.1), 0.42, 0.1, 10, (BRASS, STEEL)[i % 2], turn(90, 0, 0))
    out.append(m.finish(**OILY))
    m = Model("wall_gears_1")
    for i, (x, r, t) in enumerate(((-2.7, 0.95, 12), (-0.9, 0.8, 10), (0.9, 1.05, 13), (2.8, 0.85, 11))):
        gear(m, (x, 0.35 + 0.1 * (i % 2), 0.0), r, 0.3, t, (BRASS, COPPER, STEEL, BRASS)[i], turn(90, 0, 11 * i))
    block(m, (0, 0.14, -0.05), (L, 0.3, 0.7), dark(STEEL, 0.1), 7, None, 0.04, 0.0)
    out.append(m.finish(**OILY))
    m = Model("post_gears_0")                      # a pylon with a lamp
    block(m, (0, 0.2, 0), (1.1, 0.4, 1.1), STEEL, 8, None, 0.06, 0.0)
    m.solid(move(chunk((0.66, 2.0, 0.66), 0.05, 0.72), (0, 1.35, 0)), BRASS, 0, angle=25)
    for y in (0.75, 1.9):
        block(m, (0, y, 0), (0.78 - 0.08 * y, 0.12, 0.78 - 0.08 * y), COPPER, 9, None, 0.02, 0.0)
    gear(m, (0, 1.3, 0.3), 0.32, 0.08, 9, STEEL, turn(90))
    m.solid(move(lathe([(0.2, 0), (0.28, 0.1), (0.24, 0.5), (0, 0.66)], 9), (0, 2.36, 0)), col("ffc04a"), 0, glow=1.0, angle=40)
    for i in range(4):
        r = turn(0, 90 * i)
        m.solid(tube([r @ np.array((0, 2.36, 0.3)), r @ np.array((0, 2.75, 0.31)), (0, 3.1, 0)], 0.035, 5), IRON, 0)
    out.append(m.finish(**OILY))
    m = Model("post_gears_1")                      # a chimney
    m.solid(lathe([(0.5, 0), (0.44, 0.2), (0.3, 0.28), (0.27, 1.5), (0.38, 1.6), (0.4, 1.9), (0.3, 1.9), (0.26, 1.6)], 12), COPPER, 0, angle=35)
    for y in (0.6, 1.1):
        m.solid(move(lathe([(0.29, -0.05), (0.34, 0), (0.29, 0.05)], 12), (0, y, 0)), BRASS, 0, angle=40)
    m.solid(move(lathe([(0.27, 0), (0, 0.02)], 10), (0, 1.72, 0)), col("ff8a2a"), 0, glow=1.0)
    out.append(m.finish(**OILY))

    m = Model("far_gears_0")                       # a pylon out of the depths
    for i in range(4):
        block(m, (0, 1.2 + 2.3 * i, 0), (1.7 - 0.2 * i, 2.2, 1.7 - 0.2 * i), (STEEL, dark(BRASS, 0.2))[i % 2], 20 + i, turn(0, 8 * i), 0.08, 0.0)
    gear(m, (0, 9.6, 0), 1.9, 0.4, 13, BRASS)
    gear(m, (0, 10.3, 0), 1.2, 0.35, 10, COPPER, turn(0, 11))
    for s in (-1, 1):
        m.solid(move(chunk((0.4, 0.7, 0.1), 0.02), (0.35 * s, 7.9, 0.68)), col("ffb03a"), 0, glow=0.9)
    out.append(m.finish(noise=0.05, reach=1.0, tint=(0.76, 0.62, 0.6)))
    m = Model("far_gears_1")                       # chimneys
    for i, (x, z, h) in enumerate(((0, 0, 9.8), (1.0, 0.5, 8.2), (-0.8, 0.8, 7.0))):
        m.solid(move(lathe([(0.55, 0), (0.48, h - 0.6), (0.66, h - 0.4), (0.66, h), (0.45, h), (0.4, h - 0.5)], 10), (x, 0, z)), (COPPER, BRASS, STEEL)[i], 0, angle=35)
        m.solid(move(lathe([(0.42, 0), (0, 0.03)], 10), (x, h - 0.25, z)), col("ff7a24"), 0, glow=1.0)
    pipe(m, [(0, 4, 0.5), (1.0, 4.4, 1.0), (1.0, 6.5, 1.0)], 0.18)
    out.append(m.finish(noise=0.05, reach=1.0, tint=(0.76, 0.62, 0.6)))
    m = Model("far_gears_2")                       # a wheel on an axle
    m.solid(lathe([(0.4, 0), (0.34, 7.6), (0, 7.7)], 9), STEEL, 0, angle=35)
    gear(m, (0, 7.2, 0), 2.7, 0.5, 16, BRASS, turn(5, 0, 3))
    gear(m, (0, 4.6, 0), 1.8, 0.45, 12, COPPER, turn(-4, 12, 2))
    out.append(m.finish(noise=0.05, reach=1.0, tint=(0.76, 0.62, 0.6)))

    m = Model("big_gears_0")                       # the tower of the clock
    for i, (w, h, tone) in enumerate(((5.4, 9.0, STEEL), (4.8, 6.0, dark(BRASS, 0.15)))):
        block(m, (0, 4.5 + 7.4 * i, 0), (w, h, w), tone, 30 + i, None, 0.15, 0.0)
    block(m, (0, 9.0, 0), (5.9, 0.6, 5.9), BRASS, 33, None, 0.1, 0.0)
    block(m, (0, 15.1, 0), (5.6, 0.6, 5.6), BRASS, 34, None, 0.1, 0.0)
    dial(m, (0, 12.2, 2.45), 1.9, ALONG_Z)
    m.solid(move(lathe([(3.4, 0), (1.5, 2.2), (0.5, 3.0), (0, 5.0)], 4, start=45), (0, 15.4, 0)), COPPER, 0, angle=20)
    for s in (-1, 1):
        for q in range(3):
            m.solid(move(chunk((0.7, 1.3, 0.14), 0.04), (1.4 * s, 2.6 + 2.2 * q, 2.72)), col("ffb03a"), 0, glow=0.8)
        pipe(m, [(2.95 * s, 0, 1.0), (2.95 * s, 6, 1.0), (2.7 * s, 10.4, 1.0)], 0.3)
    gear(m, (0, 5.0, 2.8), 1.0, 0.25, 11, BRASS, turn(90))
    out.append(m.finish(noise=0.04, reach=1.4, tint=(0.76, 0.62, 0.6)))
    m = Model("big_gears_1")                       # two great wheels that lean on each other
    gear(m, (-2.3, 8.4, 0), 4.6, 1.0, 20, BRASS, turn(84, 0, 0), hole=0.66, spokes=6)
    gear(m, (4.2, 5.2, 0.4), 3.0, 0.9, 13, COPPER, turn(84, 0, 7), hole=0.6)
    for x, h in ((-2.3, 8.4), (4.2, 5.2)):
        for s in (-1, 1):
            beam(m, (x - 1.7 * s, 0, -0.9), (x, h, -0.9), 0.5, 0.5, STEEL, 40)
    out.append(m.finish(noise=0.04, reach=1.4, tint=(0.76, 0.62, 0.6)))

    add = _adder(out)

    def cog(d):
        gear(d, (0, 0.05, 0), 0.24, 0.05, 9, BRASS, turn(3, 0, 4))
        gear(d, (0.26, 0.04, 0.16), 0.14, 0.04, 8, COPPER, turn(-4, 9, 0))

    def nuts(d):
        k = np.random.default_rng(4)
        for i in range(6):
            a, r = i * 2.4, 0.06 + 0.05 * i
            d.solid(move(lathe([(0.02, -0.03), (0.055, -0.03), (0.055, 0.03), (0.02, 0.03)], 6), (math.sin(a) * r, 0.035, math.cos(a) * r), turn(20 * k.normal(), 60 * i, 20 * k.normal())), (STEEL, BRASS)[i % 2], 0, angle=20)

    def coil(d):
        d.solid(tube([(0.1 * math.sin(t), 0.03 + 0.012 * t, 0.02 * t - 0.2 + 0.1 * math.cos(t)) for t in np.linspace(0, 18, 30)], 0.016, 4), BRASS, 0, angle=60)

    def plate(d):
        d.solid(move(chunk((0.5, 0.03, 0.36), 0.01), (0, 0.03, 0), turn(3, 20, 4)), COPPER, 0, angle=25)
        for x in (-0.18, 0.18):
            for z in (-0.12, 0.12):
                d.solid(move(lathe([(0.025, 0), (0, 0.02)], 6), turn(3, 20, 4) @ np.array((x, 0.015, z)) + (0, 0.03, 0), turn(3, 20, 4)), BRASS, 0, ao=False)

    def sprout(d):
        pipe(d, [(-0.1, -0.05, 0), (-0.1, 0.18, 0), (0.08, 0.22, 0.05)], 0.045, COPPER)
        d.solid(move(lathe([(0, -0.02), (0.05, 0), (0, 0.03)], 6), (0.12, 0.225, 0.065)), col("ffb03a"), 0, glow=1.0)
        tuft(d, (0.05, 0, -0.1), 5, 0.18, col("8a8a4a"), 3)

    def hand(d):
        d.solid(blade([(0, 0.03, -0.3), (0.02, 0.035, 0.1), (0, 0.03, 0.34)], [0.02, 0.05, 0.0], None, 0.012, (0, 1, 0)), SOOT, 0, angle=40)
        d.solid(move(ring_mesh(0.055, 0.016, 10), (0, 0.03, -0.3)), SOOT, 0)
        nuts(d)
    add("decor_gears_0", cog)
    add("decor_gears_1", nuts)
    add("decor_gears_2", coil)
    add("decor_gears_3", sprout)
    add("decor_gears_4", plate)
    add("decor_gears_5", hand)

    m = Model("site_gears_0")                      # the winding tower: a key the size of a tree
    m.solid(move(lathe([(2.4, 0), (2.2, 0.5), (1.7, 0.6), (1.6, 2.6), (1.85, 2.8), (1.85, 3.1), (0, 3.1)], 16), (0, 0, -2)), BRASS, 0, angle=30)
    gear(m, (0, 0.75, -2), 2.35, 0.24, 18, STEEL, hole=0.72)
    m.solid(move(lathe([(0.34, 0), (0.3, 1.5), (0, 1.5)], 10), (0, 3.1, -2)), STEEL, 0, angle=35)
    for s in (-1, 1):
        m.solid(move(ring_mesh(0.95, 0.24, 18), (1.05 * s, 5.2, -2), turn(90)), COPPER, 0, angle=60)
    m.solid(move(chunk((0.7, 1.0, 0.4), 0.08), (0, 4.9, -2)), COPPER, 0)
    for i in range(5):
        a = (i - 2) * 0.5
        m.solid(move(chunk((0.42, 0.9, 0.12), 0.04), (1.62 * math.sin(a), 1.75, -2 + 1.62 * math.cos(a)), turn(0, math.degrees(a))), col("ffb03a"), 0, glow=0.85)
    for s in (-1, 1):
        x = 5.2 * s
        m.solid(move(lathe([(0.8, 0), (0.7, 0.3), (0.34, 0.4), (0.3, 1.5), (0.55, 1.7), (0, 1.8)], 12), (x, 0, 1.6)), STEEL, 0, angle=35)
        gear(m, (x, 1.1, 1.6), 0.75, 0.16, 11, BRASS, turn(0, 9 * s))
        pipe(m, [(x, 0.15, 1.2), (x * 0.75, 0.15, -0.6), (1.9 * s, 0.15, -1.4)], 0.13)
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.76, 0.62, 0.6)))

    m = Model("site_gears_1")                      # boilers
    for i, (x, z, r, h) in enumerate(((-0.6, -4.2, 1.5, 3.2), (0.6, 0.6, 1.5, 2.6), (-0.4, 5.2, 1.2, 1.9))):
        m.solid(move(lathe([(r * 1.05, 0), (r * 1.05, 0.25), (r, 0.3), (r, h * 0.8), (r * 0.72, h), (0, h * 1.08)], 16), (x, 0, z)), (COPPER, BRASS, COPPER)[i], 0, angle=35)
        for y in (0.45, h * 0.75):
            m.solid(move(lathe([(r, -0.07), (r * 1.05, -0.05), (r * 1.05, 0.05), (r, 0.07)], 16), (x, y, z)), STEEL, 0, angle=40)
        m.solid(move(chunk((0.85, 0.55, 0.16), 0.06), (x, 0.78, z + r * 0.98)), SOOT, 0)
        for q in range(4):
            m.solid(move(chunk((0.1, 0.38, 0.05), 0.0), (x - 0.28 + 0.19 * q, 0.78, z + r * 1.04)), col("ff7a24"), 0, glow=1.0)
        m.solid(move(lathe([(0.26, 0), (0.22, 1.0), (0.32, 1.1), (0.32, 1.3)], 9), (x - 0.4, h * 0.95, z - 0.3)), STEEL, 0, angle=35)
        dial(m, (x + 0.35, h * 0.58, z + r * 0.94), 0.26, turn(90, 20), hour=2 + i, minute=i)
    pipe(m, [(-0.6, 2.9, -3.4), (0.2, 3.4, -1.8), (0.6, 2.7, 0.0)], 0.2)
    pipe(m, [(0.9, 2.4, 1.2), (0.7, 2.9, 3.0), (-0.2, 2.0, 4.6)], 0.17)
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.76, 0.62, 0.6)))

    m = Model("site_gears_2")                      # giants that ran down
    rust = col("8f5a3a")
    c = np.array((0, 0, -3.6))                     # one sits
    block(m, c + (0, 1.15, 0), (1.9, 1.7, 1.3), rust, 50, turn(8), 0.12, 0.02)
    block(m, c + (0, 2.45, 0.25), (1.0, 0.85, 0.9), BRASS, 51, turn(22), 0.1, 0.0)
    for s in (-1, 1):
        m.solid(move(lathe([(0, 0.06), (0.13, 0.04), (0.15, 0)], 9), c + (0.22 * s, 2.5, 0.68), turn(112)), col("2a2420"), 0)
        m.solid(move(lathe([(0.5, -0.3), (0.55, 0), (0.4, 0.35), (0, 0.45)], 10), c + (1.2 * s, 1.75, 0)), COPPER, 0, angle=40)
        pipe(m, [c + (1.3 * s, 1.5, 0), c + (1.5 * s, 0.7, 0.5), c + (1.2 * s, 0.25, 1.3)], 0.2, STEEL)
        block(m, c + (0.55 * s, 0.35, 1.3), (0.6, 0.6, 1.7), rust, 52 + s, None, 0.08, 0.0)
    gear(m, c + (0, 1.3, 0.72), 0.5, 0.14, 11, BRASS, turn(98))
    c = np.array((-1.6, 0, 3.4))                   # one lies
    R = turn(0, 62)
    block(m, c + (0, 0.62, 0), (2.5, 1.2, 1.7), rust, 55, R @ turn(6, 0, 7), 0.12, 0.02)
    block(m, c + R @ np.array((1.75, 0.45, 0.2)), (0.9, 0.85, 0.9), BRASS, 56, R @ turn(14, 20, 40), 0.1, 0.0)
    gear(m, c + R @ np.array((-0.2, 1.25, 0.1)), 0.55, 0.16, 11, STEEL, R @ turn(6, 0, 7))
    for z in (-1, 1):
        pipe(m, [c + R @ np.array((0.7, 0.5, 0.9 * z)), c + R @ np.array((0.1, 0.3, 1.5 * z)), c + R @ np.array((-0.9, 0.2, 1.5 * z))], 0.2, STEEL)
    m.solid(move(chunk((0.62, 1.2, 0.5), 0.06), (4.2, 0.4, 1.2), turn(70, 30)), COPPER, 0)      # a hand of a third
    for q in range(4):
        m.solid(tube([(3.9 + 0.2 * q, 0.5, 1.7), (3.85 + 0.24 * q, 0.95, 2.05), (3.85 + 0.24 * q, 0.55, 2.3)], [0.1, 0.09, 0.06], 6), BRASS, 0)
    out.append(m.finish(noise=0.06, reach=0.9, tint=(0.76, 0.62, 0.6)))

    m = Model("site_gears_3")                      # the yard of the pendulum
    for x, z in ((-4.6, 0), (4.6, 0), (0, 5.2)):
        block(m, (x, 0.2, z), (1.6, 0.4, 1.6), STEEL, 60, None, 0.07, 0.0)
    for s in (-1, 1):
        beam(m, (4.6 * s, 0.3, 0), (4.2 * s, 5.2, 0), 0.8, 0.8, BRASS, 61)
        gear(m, (4.3 * s, 4.0, 0.5), 0.6, 0.16, 11, COPPER, turn(90))
    beam(m, (-4.6, 5.3, 0), (4.6, 5.3, 0), 0.7, 0.8, STEEL, 62)
    m.solid(tube([(0, 5.2, 0), (1.7, 1.9, 0)], 0.1, 6), BRASS, 0)
    m.solid(move(lathe([(0, -0.22), (0.9, -0.1), (1.0, 0), (0.9, 0.1), (0, 0.22)], 18), (1.85, 1.55, 0), turn(90)), BRASS, 0, angle=50, glow=0.08)
    dial(m, (0, 0.9, 5.2), 0.85, turn(32), glow=0.5)
    m.solid(move(lathe([(0.5, 0), (0.35, 0.8)], 10), (0, 0.3, 5.1)), STEEL, 0)
    for i in range(9):
        a = math.pi * i / 8
        m.solid(move(chunk((0.12, 0.05, 0.5), 0.0), (2.6 * math.cos(a), 0.04, 2.6 * math.sin(a)), turn(0, 90 - math.degrees(a))), BRASS, 0, ao=False)
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.76, 0.62, 0.6)))

    m = Model("clock_crank")                       # the wheel that sets the hand going
    m.solid(lathe([(1.5, 0), (1.4, 0.18), (0.7, 0.24), (0.6, 0.7), (0.75, 0.8), (0, 0.85)], 16), STEEL, 0, angle=30)
    gear(m, (0, 1.05, 0), 1.25, 0.2, 14, BRASS, hole=0.7, spokes=4)
    for i in range(4):
        a = i * 1.571 + 0.785
        m.solid(move(lathe([(0.09, 0), (0.07, 0.45), (0.13, 0.5), (0, 0.66)], 8), (1.02 * math.sin(a), 1.1, 1.02 * math.cos(a))), SHIP, 0, angle=40)
    m.solid(move(lathe([(0.24, 0), (0.28, 0.16), (0, 0.42)], 10), (0, 1.15, 0)), col("ffb03a"), 0, glow=1.0)
    out.append(m.finish(**OILY))
    m = Model("clock_hand")                        # lies along +Z from the middle of the map, 46 m long with its tail
    m.solid(move(blade([(0, 0, -9), (0, 0, -3), (0, 0, 8), (0, 0, 30), (0, 0, 40), (0, 0, 46)], [1.2, 0.5, 0.8, 0.6, 1.1, 0.0], None, 0.16, (0, 1, 0)), (0, 0.7, 0)), lambda v: np.where((np.abs(v[:, 0]) > 0.3)[:, None], BRASS, dark(BRASS, 0.35)), 0, angle=30, glow=0.18)
    m.solid(move(ring_mesh(1.6, 0.22, 20), (0, 0.72, 33)), BRASS, 0, angle=60, glow=0.2)
    m.solid(lathe([(1.5, 0.3), (1.5, 0.8), (1.1, 1.1), (0, 1.25)], 18), COPPER, 0, angle=35)
    out.append(m.finish(noise=0.0, reach=0.5, floor=False, tint=(0.76, 0.62, 0.6)))
    return out


# --- Kızıl Katedral ----------------------------------------------------------------------------------------------------

def rose(m, at, size, tone=ROSE, seed=0):
    at = np.asarray(at, float)
    for ring_, (n, r, y) in enumerate(((5, 1.0, 0.0), (4, 0.7, 0.2), (3, 0.4, 0.36))):
        for i in range(n):
            m.solid(move(blade([(0, 0, 0.1 * size), (0, 0.5 * size * (1 + ring_ * 0.2), r * size * 0.75), (0, 0.6 * size * (1 + ring_ * 0.25), r * size)], [0.12 * size, r * size * 0.55, r * size * 0.3], None, 0.05 * size, (0, 1, -0.4)), at + (0, y * size, 0), turn(0, 360 * i / n + 33 * ring_ + seed * 50)), np.asarray(tone) * (0.8 + 0.16 * ring_), 0, angle=70, ao=False)


def thorn_bush(m, at, r, seed=0, blooms=4):
    k = np.random.default_rng(seed)
    at = np.asarray(at, float)
    for i in range(9):
        a = i * 2.4
        b = a + 1.2 * k.normal()
        pts = [at + (math.sin(a) * r * 0.5, -0.05, math.cos(a) * r * 0.5), at + (math.sin(a) * r, r * 0.75, math.cos(a) * r), at + (math.sin(b) * r * 0.5, r * (1.2 + 0.2 * k.uniform()), math.cos(b) * r * 0.5), at + (math.sin(b) * r * 1.1, r * 0.45, math.cos(b) * r * 1.1)]
        m.solid(tube(pts, [0.06 * r + 0.02, 0.05 * r + 0.015, 0.04 * r + 0.01, 0.0], 5), col("4a3040"), 0, angle=60)
        for q in range(3):
            p = pts[0] + (pts[1] - pts[0]) * (0.3 + 0.3 * q)
            m.solid(move(horn([(0, 0, 0), (0, 0.05, 0.03), (0, 0.11, 0.04)], 0.025, 4), p, turn(0, 120 * q + 40 * i, 40)), col("6a4050"), 0, ao=False)
    crown = [(at + (math.sin(i * 2.1) * r * 0.45, r * 0.65, math.cos(i * 2.1) * r * 0.45), r * 0.55) for i in range(3)]
    leaves(m, crown, int(46 * r + 24), 0.24 * r + 0.06, col("3f5a40"), seed)
    for i in range(blooms):
        a = i * 2.4 + seed
        rose(m, at + (math.sin(a) * r * 0.6, r * (0.95 + 0.12 * (i % 2)), math.cos(a) * r * 0.6), 0.2 * r + 0.06, ROSE, i)


def gargoyle(m, at, s=1.0, tone=GOTH):
    at = np.asarray(at, float)
    m.blob([ball(at + np.array((0, 0.36, 0)) * s, np.array((0.26, 0.34, 0.24)) * s), ball(at + np.array((0, 0.76, 0.16)) * s, 0.18 * s), cap(at + np.array((0, 0.72, 0.28)) * s, at + np.array((0, 0.66, 0.42)) * s, 0.1 * s, 0.07 * s)] + [cap(at + np.array((0.2 * q, 0.5, 0.1)) * s, at + np.array((0.2 * q, 0.02, 0.3)) * s, 0.08 * s, 0.06 * s) for q in (-1, 1)] + [ball(at + np.array((0.24 * q, 0.16, -0.02)) * s, np.array((0.14, 0.18, 0.2)) * s) for q in (-1, 1)], tone, 0, k=0.06 * s, voxel=0.045 * s, tris=240)
    for q in (-1, 1):
        m.solid(horn([at + np.array((0.1 * q, 0.9, 0.12)) * s, at + np.array((0.2 * q, 1.08, 0.06)) * s, at + np.array((0.16 * q, 1.2, 0.14)) * s], 0.05 * s, 5), tone, 0)
        m.solid(blade([at + np.array((0.12 * q, 0.6, -0.16)) * s, at + np.array((0.5 * q, 1.05, -0.3)) * s, at + np.array((0.72 * q, 0.62, -0.34)) * s], [0.05 * s, 0.24 * s, 0.0], None, 0.03 * s, (0, 0, 1)), dark(tone, 0.1), 0, angle=40)
        m.solid(move(lathe([(0, -0.03 * s), (0.035 * s, 0), (0, 0.03 * s)], 5), at + np.array((0.075 * q, 0.8, 0.32)) * s), col("ff5a4a"), 0, glow=1.0)


def rose_window(m, at, r, rot=None, tone=GOTH, glow=0.7):
    at = np.asarray(at, float)
    R = ALONG_Z if rot is None else rot
    m.solid(move(ring_mesh(r, r * 0.12, 24), at, R), tone, 0, angle=60)
    m.solid(move(ring_mesh(r * 0.34, r * 0.06, 14), at, R), tone, 0, angle=60)
    for i in range(8):
        t = turn(0, 45 * i)
        m.solid(move(chunk((r * 0.07, r * 0.1, r * 0.66), 0.0), at + R @ t @ np.array((0, 0, r * 0.66)), R @ t), tone, 0)
        m.solid(move(blade([(0, 0, r * 0.38), (0, 0, r * 0.72), (0, 0, r * 0.94)], [r * 0.1, r * 0.24, r * 0.2], None, 0.02, (0, 1, 0)), at, R @ turn(0, 45 * i + 22.5)), (ROSE, col("e8a03a"), col("7a4ad0"), col("d8405a"))[i % 4], 0, glow=glow, ao=False)
    m.solid(move(lathe([(r * 0.3, 0.02), (0, 0.03)], 12), at, R), col("ffd87a"), 0, glow=1.0)


def cathedral():
    out = []
    m = Model("rock_cathedral_0")                  # an angel broken at the waist
    block(m, (0, 0.24, 0), (1.5, 0.48, 1.3), GOTH, 1, turn(0, 8), 0.07, 0.02)
    m.blob([cap((0, 0.45, 0), (0.05, 1.25, 0), 0.46, 0.25), ball((0.05, 1.42, 0.02), (0.27, 0.2, 0.2))] + [cap((0.4 * math.sin(a), 0.45, 0.4 * math.cos(a)), (0.1 * math.sin(a), 1.3, 0.1 * math.cos(a)), 0.08, 0.04) for a in np.linspace(0, 6, 7)], ASHEN, 0, k=0.1, voxel=0.055, tris=300)
    for s in (-1, 1):
        for q in range(3 if s > 0 else 2):
            m.solid(blade([(0.1 * s, 1.4, -0.16), (0.55 * s, 1.85 - 0.25 * q, -0.3), ((0.95 - 0.12 * q) * s, 1.25 - 0.28 * q, -0.34)], [0.06, 0.2, 0.0], None, 0.04, (0, 0, 1)), light(ASHEN, 0.05 * q), 0, angle=40)
    boulder(m, (0.72, 0.1, 0.6), (0.26, 0.28, 0.25), ASHEN, 4)
    thorn_bush(m, (-0.65, 0, 0.6), 0.34, 5, 3)
    out.append(m.finish(**DUSKY))
    m = Model("rock_cathedral_1")                  # a coffin of stone, its lid pushed aside
    block(m, (0, 0.36, 0), (1.0, 0.72, 1.85), GOTH, 6, None, 0.06, 0.0)
    block(m, (0.26, 0.82, 0.08), (1.08, 0.18, 1.95), ASHEN, 7, turn(0, 16, -6), 0.05, 0.0)
    m.solid(move(chunk((0.62, 0.05, 1.3), 0.0), (-0.16, 0.73, 0)), col("ff5a6a"), 0, glow=0.7)
    for z in (-0.5, 0, 0.5):
        m.solid(move(chunk((0.05, 0.4, 0.28), 0.02), (-0.51, 0.36, z)), dark(GOTH, 0.25), 0)
    beam(m, (0.3, 0.93, -0.5), (0.24, 0.93, 0.6), 0.1, 0.05, GOLD)
    beam(m, (0.02, 0.95, -0.15), (0.54, 0.9, -0.1), 0.1, 0.05, GOLD)
    for i in range(3):
        candle(m, (-0.72, 0, -0.5 + 0.5 * i), 0.2 + 0.08 * i, 0.045)
    out.append(m.finish(**DUSKY))
    m = Model("rock_cathedral_2")                  # roses
    thorn_bush(m, (0, 0, 0), 0.9, 8, 8)
    out.append(m.finish(**DUSKY))
    m = Model("rock_cathedral_3")                  # a piece of a tower with its gargoyle
    for i in range(3):
        block(m, (0.05 * i, 0.24 + 0.46 * i, 0), (1.35 - 0.16 * i, 0.46, 1.25 - 0.16 * i), GOTH, 10 + i, turn(0, 14 * i, 3 * i), 0.06, 0.03)
    gargoyle(m, (0.08, 1.36, 0.0), 0.95)
    boulder(m, (-0.75, 0.08, 0.5), (0.3, 0.24, 0.28), GOTH, 15)
    boulder(m, (0.72, 0.08, -0.5), (0.34, 0.26, 0.3), GOTH, 16)
    out.append(m.finish(**DUSKY))

    m = Model("wall_cathedral_0")                  # iron spikes on a low wall
    for i in range(6):
        block(m, ((i - 2.5) * L / 6, 0.3, 0), (L / 6.05, 0.6, 0.62), GOTH, 20 + i, None, 0.04, 0.01)
    for i in range(17):
        x = (i - 8) * L / 17.5
        m.solid(tube([(x, 0.55, 0), (x, 1.45, 0)], 0.032, 4), IRON, 0)
        m.solid(move(lathe([(0, 0), (0.06, 0.07), (0, 0.26)], 4), (x, 1.42, 0)), IRON, 0, angle=15)
    for y in (0.82, 1.28):
        m.solid(tube([(-L / 2, y, 0), (L / 2, y, 0)], 0.03, 4), IRON, 0)
    for i in range(4):
        rose(m, (-2.9 + 1.9 * i, 0.9 + 0.2 * (i % 2), 0.1), 0.13, ROSE, i)
    out.append(m.finish(**DUSKY))
    m = Model("wall_cathedral_1")                  # pointed arches
    for i in range(3):
        gothic_arch(m, ((i - 1) * 2.45, 0, 0), 1.7, 2.0, (GOTH, ASHEN)[i % 2], 0.34, 0.5, None, 30 + i)
    block(m, (0, 0.16, 0), (L, 0.32, 0.66), GOTH, 36, None, 0.05, 0.0)
    m.solid(move(chunk((1.55, 0.9, 0.05), 0.0), (0, 0.72, -0.05)), col("a8283c"), 0, glow=0.45)
    for s in (-1, 1):
        for q in range(3):
            candle(m, (2.45 * s + 0.22 * (q - 1), 0.32, 0.1), 0.16 + 0.07 * (q % 2), 0.04)
    out.append(m.finish(**DUSKY))
    m = Model("post_cathedral_0")                  # a buttress with a light in its spire
    block(m, (0, 0.5, 0), (1.15, 1.0, 1.15), GOTH, 40, None, 0.06, 0.0)
    block(m, (0, 1.5, 0), (0.86, 1.1, 0.86), ASHEN, 41, None, 0.05, 0.0)
    for i in range(4):
        r = turn(0, 90 * i)
        m.solid(move(chunk((0.34, 0.7, 0.06), 0.02), r @ np.array((0, 1.55, 0.42)), r), col("ffb85a"), 0, glow=0.8)
        m.solid(move(lathe([(0.12, 0), (0, 0.5)], 4, start=45), r @ np.array((0.4, 2.05, 0.4))), GOTH, 0, angle=15)
    m.solid(move(lathe([(0.66, 0), (0.1, 1.15), (0, 1.3)], 4, start=45), (0, 2.05, 0)), dark(GOTH, 0.1), 0, angle=15)
    m.solid(move(lathe([(0, -0.1), (0.1, 0), (0, 0.13)], 6), (0, 3.38, 0)), GOLD, 0, glow=0.3)
    out.append(m.finish(**DUSKY))
    m = Model("post_cathedral_1")
    block(m, (0, 0.55, 0), (0.95, 1.1, 0.95), GOTH, 44, None, 0.06, 0.0)
    block(m, (0, 1.18, 0), (1.15, 0.18, 1.15), ASHEN, 45, None, 0.04, 0.0)
    gargoyle(m, (0, 1.26, 0), 0.9, dark(GOTH, 0.08))
    out.append(m.finish(**DUSKY))

    m = Model("far_cathedral_0")                   # bare trees
    k = np.random.default_rng(50)
    tone = col("4a3e4c")
    m.solid(tube([(0, -0.1, 0), (0.2, 1.3, 0.1), (-0.1, 2.6, 0), (0.25, 3.8, 0.1)], [0.4, 0.28, 0.2, 0.09], 7), tone, 0, angle=60)
    for i in range(9):
        a, y = i * 2.4, 1.5 + 0.27 * i
        p = np.array((0.1 * math.sin(y * 1.6), y, 0.05))
        d = np.array((math.sin(a), 0.55, math.cos(a)))
        long = 1.7 - 0.11 * i
        e = p + d * long
        m.solid(tube([p, p + d * long * 0.5 + (0, 0.1, 0), e], [0.13, 0.08, 0.02], 5), tone, 0, angle=60)
        m.solid(tube([p + d * long * 0.5 + (0, 0.1, 0), p + d * long * 0.7 + (0.35 * math.cos(a), 0.4, -0.35 * math.sin(a))], [0.06, 0.012], 4), tone, 0)
        if i % 3 == 0:
            m.solid(tube([e, e + (0, -0.28, 0)], 0.01, 3), tone, 0)
            m.solid(move(lathe([(0, -0.14), (0.1, 0), (0, 0.14)], 6), e + (0, -0.4, 0)), col("ff5a5a"), 0, glow=0.9)
    roots(m, 5, 0.4, 1.0, 0.16, 6, 0.3)
    out.append(m.finish(noise=0.08, reach=1.0, tint=(0.62, 0.52, 0.82)))
    m = Model("far_cathedral_1")                   # graves
    for i in range(5):
        x, z = 1.5 * math.sin(i * 1.3), 1.5 * math.cos(i * 1.3)
        R = turn(6 * k.normal(), 14 * k.normal(), 7 * k.normal())
        if i % 2 == 0:
            m.solid(move(hull([(sx * 0.45, y, sz * 0.13) for sx in (-1, 1) for sz in (-1, 1) for y in (0, 0.95)] + [(0, 1.45, 0.1), (0, 1.45, -0.1)]), (x, 0, z), R), GOTH, 0, angle=20)
        else:
            beam(m, (x, 0, z), (x + 0.05, 1.6, z), 0.22, 0.18, ASHEN, i)
            beam(m, (x - 0.42, 1.12, z), (x + 0.48, 1.15, z), 0.18, 0.18, ASHEN, i)
        candle(m, (x + 0.3, 0, z + 0.4), 0.24, 0.05)
    out.append(m.finish(noise=0.06, reach=0.8, tint=(0.62, 0.52, 0.82)))
    m = Model("far_cathedral_2")                   # a wall with an empty window
    gothic_arch(m, (0, 0.8, 0), 1.7, 3.4, GOTH, 0.5, 0.8, None, 56)
    block(m, (0, 0.4, 0), (3.6, 0.8, 1.1), GOTH, 60, None, 0.08, 0.02)
    for x in (-1.75, 1.75):
        block(m, (x, 1.7 + 0.3 * (x > 0), 0), (0.8, 2.0, 0.9), ASHEN, 61, None, 0.07, 0.03)
    m.solid(move(chunk((0.14, 2.6, 0.14), 0.0), (0, 2.1, 0)), GOTH, 0)
    thorn_bush(m, (1.2, 0, 0.9), 0.5, 62, 3)
    out.append(m.finish(noise=0.06, reach=0.9, tint=(0.62, 0.52, 0.82)))

    m = Model("big_cathedral_0")                   # the front of the church, its rose window still lit
    block(m, (0, 4.2, 0), (7.6, 8.4, 1.8), GOTH, 70, None, 0.15, 0.0)
    m.solid((np.array([(-3.8, 8.4, 0.9), (3.8, 8.4, 0.9), (0, 12.6, 0.9), (-3.8, 8.4, -0.9), (3.8, 8.4, -0.9), (0, 12.6, -0.9)]), [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (2, 1, 4, 5), (1, 0, 3, 4)]), ASHEN, 0, angle=15)
    rose_window(m, (0, 6.9, 0.98), 1.9)
    gothic_arch(m, (0, 0, 0.9), 2.2, 4.0, ASHEN, 0.5, 0.7, None, 71)
    m.solid(move(chunk((2.1, 2.9, 0.1), 0.0), (0, 1.45, 0.93)), col("2a1a26"), 0)
    for s in (-1, 1):
        block(m, (4.7 * s, 5.4, 0), (2.2, 10.8, 2.2), GOTH, 72 + s, None, 0.12, 0.0)
        m.solid(move(lathe([(1.75, 0), (0.2, 4.2), (0, 4.6)], 4, start=45), (4.7 * s, 10.8, 0)), dark(GOTH, 0.15), 0, angle=15)
        for y in (3.0, 6.0, 8.8):
            m.solid(move(chunk((0.6, 1.5, 0.1), 0.03), (4.7 * s, y, 1.12)), col("c0304a") if y != 6.0 else col("ffb85a"), 0, glow=0.75)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.62, 0.52, 0.82)))
    m = Model("big_cathedral_1")                   # flying buttresses that hold nothing any more
    for i in range(3):
        x = (i - 1) * 3.6
        block(m, (x, 4.0 + 0.9 * (i == 1), 0), (1.2, 8.0 + 1.8 * (i == 1), 1.5), GOTH, 80 + i, None, 0.1, 0.02)
        m.solid(move(lathe([(0.9, 0), (0.1, 2.2), (0, 2.6)], 4, start=45), (x, 8.0 + 1.8 * (i == 1), 0)), dark(GOTH, 0.15), 0, angle=15)
        pts = [(x, 6.6 - 3.4 * (1 - math.cos(t)) , 0.8 + 3.0 * math.sin(t)) for t in np.linspace(0, 1.5, 7)]
        for a, b in zip(pts, pts[1:]):
            beam(m, a, b, 0.55, 0.6, ASHEN, i)
        block(m, (x, 1.7, 4.0), (0.9, 3.4, 1.0), GOTH, 84 + i, None, 0.08, 0.02)
        if i < 2:
            gothic_arch(m, (x + 1.8, 0.0, 0), 2.1, 6.0, ASHEN, 0.3, 0.9, None, 87 + i)
            m.solid(move(chunk((1.9, 3.0, 0.08), 0.0), (x + 1.8, 2.2, 0)), (col("b02a44"), col("6a3ab0"))[i], 0, glow=0.55)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.62, 0.52, 0.82)))

    add = _adder(out)

    def petals(d):
        k = np.random.default_rng(2)
        for i in range(9):
            a, r = i * 2.4, 0.05 + 0.04 * i
            d.solid(move(blade([(0, 0.01, -0.03), (0, 0.025, 0.01), (0, 0.012, 0.05)], [0.01, 0.035, 0.012], None, 0.004, (0, 1, 0)), (math.sin(a) * r, 0.005, math.cos(a) * r), turn(10 * k.normal(), 360 * k.uniform())), ROSE * (0.75 + 0.5 * k.uniform()), 0, angle=80, ao=False)

    def lights(d):
        for i in range(5):
            a, r = i * 2.4, 0.05 + 0.045 * i
            candle(d, (math.sin(a) * r, 0, math.cos(a) * r), 0.1 + 0.035 * ((i * 2) % 4), 0.03)

    def book(d):
        for s in (-1, 1):
            d.solid(move(chunk((0.2, 0.03, 0.28), 0.006), (0.1 * s, 0.045, 0), turn(0, 20, -9 * s)), col("e6dcc4"), 0, angle=30)
            d.solid(move(chunk((0.22, 0.014, 0.3), 0.004), (0.105 * s, 0.024, 0), turn(0, 20, -9 * s)), col("7a2030"), 0)
        petals(d)
    add("decor_cathedral_0", lambda d: [tuft(d, (0, 0, 0), 9, 0.32, col("5a6a50"), 1, 0.022, 0.7, col("8a8a6a")), tuft(d, (0.15, 0, 0.1), 6, 0.22, col("5a6a50"), 2, 0.02)], ground=0.95)
    add("decor_cathedral_1", petals)
    add("decor_cathedral_2", lambda d: [boulder(d, (0.24 * i - 0.2, 0.02, 0.14 * (i % 2)), (0.17 - 0.03 * i, 0.12 - 0.02 * i, 0.14), GOTH, 5 + i) for i in range(3)])
    add("decor_cathedral_3", lambda d: thorn_bush(d, (0, 0, 0), 0.24, 7, 2), ground=0.9)
    add("decor_cathedral_4", lights)
    add("decor_cathedral_5", book)

    m = Model("site_cathedral_0")                  # the altar
    for r0, y in ((5.6, 0.06), (4.2, 0.12), (3.0, 0.18)):
        m.solid(move(lathe([(r0, 0), (r0, y), (0, y)], 8, start=22.5), (0, 0, -2.6)), mix(GOTH, ASHEN, y * 4), 0, angle=20, ao=False)
    block(m, (0, 0.72, -3.4), (3.2, 1.2, 1.5), GOTH, 90, None, 0.08, 0.0)
    block(m, (0, 1.4, -3.4), (3.6, 0.2, 1.8), ASHEN, 91, None, 0.05, 0.0)
    m.solid(move(chunk((1.5, 0.05, 1.95), 0.0), (0, 1.5, -3.4)), ROSE, 0)
    m.solid(move(lathe([(0.22, 0), (0.08, 0.1), (0.07, 0.3), (0.3, 0.5), (0.36, 0.78), (0.3, 0.76), (0, 0.6)], 12), (0, 1.52, -3.3)), GOLD, 0, angle=45, glow=0.15)
    m.solid(move(lathe([(0.3, 0), (0, 0.05)], 12), (0, 2.22, -3.3)), col("ff3a4a"), 0, glow=1.0)
    gothic_arch(m, (0, 0.1, -5.0), 2.4, 5.4, ASHEN, 0.5, 0.6, None, 92)
    rose_window(m, (0, 3.5, -5.0), 1.0)
    for s in (-1, 1):
        for q in range(4):
            candle(m, (s * (0.75 + 0.27 * q), 1.5, -3.5 + 0.2 * (q % 2)), 0.25 + 0.1 * ((q * 2) % 3), 0.055)
        x = 6.0 * s
        m.solid(move(lathe([(0.8, 0), (0.7, 0.2), (0.25, 0.3), (0.2, 1.4), (0.5, 1.65), (0.56, 1.8), (0, 1.75)], 12), (x, 0, 1.2)), GOTH, 0, angle=35)
        for q in range(5):
            m.solid(move(horn([(0, 0, 0), (0.05, 0.24, 0), (-0.03, 0.6 - 0.05 * q, 0.02)], 0.15, 5), (x + 0.16 * math.sin(q * 1.26), 1.76, 1.2 + 0.16 * math.cos(q * 1.26)), turn(0, 72 * q)), mix(col("ff4a3a"), col("ffb84a"), 0.3 * (q % 3)), 0, angle=60, glow=1.0)
        thorn_bush(m, (3.4 * s, 0, -4.6), 0.75, 93 + s, 5)
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.62, 0.52, 0.82)))

    m = Model("site_cathedral_1")                  # the organ
    for s in (-1, 1):
        block(m, (2.2 * s, 0.8, -4.8), (2.6, 1.6, 1.7), SHIP, 100 + s, None, 0.07, 0.0)
    block(m, (0, 1.0, -4.9), (2.0, 2.0, 1.5), dark(SHIP, 0.15), 102, None, 0.07, 0.0)
    for i in range(15):
        t = (i - 7) / 7
        h = 2.1 + 2.6 * (1 - abs(t)) + 0.7 * (abs(t) > 0.72)
        m.solid(move(lathe([(0.05, 0), (0.15, 0.35), (0.16, h), (0.12, h), (0.11, h - 0.3)], 9), (3.1 * t, 1.6 + 0.3 * (1 - abs(t)), -4.9)), light(col("a8a0b4"), 0.15 * (i % 2)), 0, angle=40)
    for row in range(3):
        m.solid(move(chunk((1.7, 0.08, 0.28), 0.0), (0, 1.0 + 0.2 * row, -3.98 - 0.2 * row)), col("ece4d4"), 0)
        for q in range(9):
            m.solid(move(chunk((0.07, 0.05, 0.16), 0.0), (-0.72 + 0.18 * q, 1.06 + 0.2 * row, -4.02 - 0.2 * row)), SOOT, 0, ao=False)
    block(m, (0, 0.3, -3.0), (1.2, 0.14, 0.5), SHIP, 104, None, 0.03, 0.0)
    for s in (-1, 1):
        m.solid(move(lathe([(0.5, 0), (0.42, 0.12), (0.12, 0.2), (0.1, 1.5), (0.3, 1.6), (0, 1.62)], 10), (3.6 * s, 0, 3.6)), GOLD, 0, angle=35)
        for q in range(5):
            a = q * 1.26
            candle(m, (3.6 * s + 0.24 * math.sin(a), 1.6, 3.6 + 0.24 * math.cos(a)), 0.2 + 0.06 * (q % 2), 0.05)
    for i in range(6):                             # what is left of the benches
        x, z = (-1.9, 1.9)[i % 2], -0.6 + 1.5 * (i // 2)
        beam(m, (x - 1.2, 0.35, z), (x + 1.2, 0.35 - 0.1 * (i == 3), z + 0.1), 0.34, 0.09, SHIP, 110 + i) if i != 4 else None
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.62, 0.52, 0.82)))

    m = Model("site_cathedral_2")                  # mirrors that show something else
    for i, (x, z, a) in enumerate(((-4.6, -3.4, 40), (4.6, -3.4, -40), (-4.6, 4.2, 130), (4.6, 4.2, -130))):
        R = turn(0, a)
        gothic_arch(m, (x, 0.12, z), 0.9, 2.5, GOLD, 0.18, 0.26, R, 120 + i)
        m.solid(move(blade([(0, 0.0, 0), (0, 1.25, 0), (0, 2.3, 0)], [0.5, 0.5, 0.0], None, 0.02, (0, 0, 1)), (x, 0.14, z), R), lambda v: mix(np.tile(col("4a5ab0"), (len(v), 1)), np.tile(col("d8e8ff"), (len(v), 1)), np.clip(v[:, 1:2] / 2.4, 0, 1)), 0, angle=70, glow=0.55)
        block(m, (x, 0.1, z), (1.5, 0.2, 0.7), GOTH, 124 + i, R, 0.04, 0.0)
    for r0, y in ((1.3, 0.3), (0.9, 0.55)):
        m.solid(move(lathe([(r0, 0), (r0, y), (0, y)], 12), (0, 0, -5.0)), GOTH, 0, angle=25)
    gothic_arch(m, (0, 0.5, -5.0), 1.5, 3.8, GOLD, 0.24, 0.3, None, 130)
    m.solid(move(blade([(0, 0, 0), (0, 1.9, 0), (0, 3.6, 0)], [0.8, 0.8, 0.0], None, 0.02, (0, 0, 1)), (0, 0.52, -5.0)), lambda v: mix(np.tile(col("7a1f3a"), (len(v), 1)), np.tile(col("ffb0c0"), (len(v), 1)), np.clip(v[:, 1:2] / 4.0, 0, 1)), 0, angle=70, glow=0.6)
    k = np.random.default_rng(13)
    for i in range(16):
        a, r = i * 2.4, 0.9 + 0.3 * i ** 0.9
        m.solid(move(blade([(0, 0.02, -0.14), (0, 0.03, 0.02), (0, 0.02, 0.18)], [0.0, 0.1, 0.02], None, 0.006, (0, 1, 0)), (math.sin(a) * r * 0.7, 0.01, math.cos(a) * r * 0.7), turn(0, 360 * k.uniform())), col("c8d8ff"), 0, glow=0.4, ao=False)
    out.append(m.finish(noise=0.05, reach=0.8, tint=(0.62, 0.52, 0.82)))

    m = Model("site_cathedral_3")                  # the court of roses
    m.solid(lathe([(1.35, 0), (1.25, 0.35), (1.05, 0.4), (0.95, 0.3), (0, 0.3)], 12), GOTH, 0, angle=30)
    m.solid(move(lathe([(0.94, 0), (0, 0.02)], 12), (0, 0.33, 0)), col("c01f3a"), 0, glow=0.5, ao=False)
    m.blob([cap((0, 0.3, 0), (0, 1.3, 0), 0.36, 0.2), ball((0, 1.5, 0), (0.24, 0.22, 0.19)), ball((0, 1.95, 0.03), 0.16), cap((-0.2, 1.6, 0), (-0.42, 1.25, 0.2), 0.08, 0.06), cap((-0.42, 1.25, 0.2), (-0.1, 1.15, 0.42), 0.06, 0.05), cap((0.2, 1.6, 0), (0.42, 1.25, 0.2), 0.08, 0.06), cap((0.42, 1.25, 0.2), (0.1, 1.15, 0.42), 0.06, 0.05)], ASHEN, 0, k=0.08, voxel=0.045, tris=420)
    rose(m, (0, 1.22, 0.45), 0.24)
    for sx in (-1, 1):
        for sz in (-1, 1):
            thorn_bush(m, (5.4 * sx, 0, 5.4 * sz), 0.85, 140 + sx + 2 * sz, 7)
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        m.solid(move(chunk((0.7, 0.08, 0.42), 0.02), (3.1 * math.sin(a), 0.03, 3.1 * math.cos(a)), turn(0, math.degrees(a))), (GOTH, ASHEN)[i % 2], 0, angle=25, ao=False)
    out.append(m.finish(noise=0.05, reach=0.8, tint=(0.62, 0.52, 0.82)))

    m = Model("great_bell")                        # hangs in a frame; stand under it
    for s in (-1, 1):
        beam(m, (2.1 * s, 0, -0.9), (1.5 * s, 3.9, 0), 0.34, 0.34, SHIP, 150)
        beam(m, (2.1 * s, 0, 0.9), (1.5 * s, 3.9, 0), 0.34, 0.34, SHIP, 151)
        beam(m, (1.95 * s, 1.1, -0.7), (1.95 * s, 1.1, 0.7), 0.2, 0.2, dark(SHIP, 0.1), 152)
    beam(m, (-2.3, 3.95, 0), (2.3, 3.95, 0), 0.4, 0.4, SHIP, 153)
    out.append(m.finish(**DUSKY))
    m = Model("great_bell_bell")                   # the bell itself, swinging from y = 0 downwards
    down = -3.95
    m.solid(move(lathe([(1.25, 0), (1.3, 0.1), (1.05, 0.45), (0.85, 1.1), (0.7, 1.45), (0.35, 1.62), (0, 1.65)], 18), (0, 2.1 + down, 0)), lambda v: np.where((np.abs(v[:, 1] - 2.75 - down) < 0.1)[:, None], light(GOLD, 0.25), GOLD), 0, angle=45, glow=0.08)
    m.solid(move(lathe([(1.2, 0), (0.9, 0.5), (0.5, 1.2)], 18), (0, 2.12 + down, 0)), dark(GOLD, 0.55), 0, flip=True, angle=60)
    m.solid(tube([(0, 2.7 + down, 0), (0, 1.95 + down, 0), (0, 1.75 + down, 0)], [0.06, 0.17, 0.1], 8), IRON, 0)
    out.append(m.finish(noise=0.0, reach=0.6, floor=False, tint=(0.62, 0.52, 0.82)))
    return out


# --- the floors of the kings -------------------------------------------------------------------------------------------

def thrones():
    """Flat signs of tiles in the middle of each place, 9 m around; nobody trips over them."""
    out = []
    table = {"court": (MARBLE, col("4c5f74"), GOLD), "desert": (col("d8a468"), col("2f7f94"), GOLD), "vault": (col("a8c4dc"), col("2f5fa8"), col("bff4ff")), "keep": (col("6a5f66"), col("3c343c"), col("e0a040")),
             "isles": (PALE, col("4a9cc8"), GILT), "harbour": (QUAY, col("2a7a7a"), col("8affe0")), "wood": (col("8a7a62"), col("3f7a4c"), col("b98aff")), "gears": (BRASS, STEEL, col("ffc25a")), "cathedral": (ASHEN, col("453a68"), GOLD)}
    for no, (name, (stone, deep, shine)) in enumerate(table.items()):
        m = Model("throne_%s" % name)
        stone, deep, shine = stone * 0.74, deep * 0.8, shine * 0.8          # calm enough for warnings to be read on it
        lost = 0.05 if name in ("gears", "isles") else 0.1
        rings = [(0.0, 0.8, 8, (shine,)), (0.8, 1.9, 16, (deep, stone)), (1.9, 2.15, 32, (shine,)), (2.15, 4.0, 24, (stone, stone, deep)), (4.0, 4.3, 48, (shine, deep)), (4.3, 6.2, 28, (stone, light(stone, 0.08))), (6.2, 7.6, 36, (deep, stone, stone)), (7.6, 7.95, 60, (shine, stone)), (7.95, 9.4, 40, (stone, dark(stone, 0.1)))]
        mosaic(m, rings, 0.025, 200 + no, 0.02, lost, jitter=0.08)
        points = (6, 8, 6, 5, 4, 3, 7, 12, 8)[no]
        for i in range(points):
            t = turn(0, 360.0 * i / points)
            long = 5.6 if i % 2 == 0 or points < 7 else 3.9
            m.solid(move(blade([(0, 0, 2.1), (0, 0, long * 0.62), (0, 0, long)], [0.16, 0.5 if points < 9 else 0.3, 0.0], None, 0.012, (0, 1, 0)), (0, 0.055, 0), t), shine, 0, angle=60, ao=False, glow=0.25)
        out.append(m.finish(noise=0.03, ground=0.95, top=1.0, floor=False))
    return out


ALL = [wood, gears, cathedral, thrones]

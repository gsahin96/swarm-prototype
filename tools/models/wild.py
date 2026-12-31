"""More for the ground of the four maps (decor_*_3 to 5, never higher than 0.35 m) and the large things behind their walls."""
from sculpt import *
from monsters import ease, horn, arc3, skull, BONE, IRON, WOOD, LEATHER, GOLD
from places import block, boulder, column, ivy, tuft, MARBLE, SAND, FROST, BASALT, MOSS, LEAF, SNOW, ICE
from sites import WARM, COLD, HOT, GREEN, lamp


def ground_things():
    out = []

    def add(name, make, **kw):
        m = Model(name)
        make(m)
        kw.setdefault("noise", 0.05)
        out.append(m.finish(floor=False, **kw))

    def mushrooms(m):
        k = np.random.default_rng(1)
        for i in range(6):
            a, r = i * 2.4, 0.05 + 0.045 * i
            h = 0.12 + 0.12 * k.uniform()
            p = np.array((math.sin(a) * r, 0, math.cos(a) * r))
            m.solid(tube([p, p + (0.01, h * 0.6, 0), p + (0, h, 0)], [0.022, 0.018, 0.02], 6), col("f0e4cc"), 0, angle=60)
            w = 0.055 + 0.05 * k.uniform()
            red = (col("d8402a"), col("e87a3a"), col("b8502a"))[i % 3]
            m.solid(move(lathe([(w * 0.3, -0.008), (w, 0.0), (w * 0.85, w * 0.45), (0, w * 0.8)], 9), p + (0, h, 0)), red, 0, angle=60)
            for q in range(4):
                b = q * 1.7 + i
                m.solid(move(lathe([(0, -0.004), (0.011, 0), (0, 0.004)], 5), p + (math.sin(b) * w * 0.55, h + w * 0.58, math.cos(b) * w * 0.55)), col("fff4e0"), 0, ao=False)
    add("decor_court_3", mushrooms, ground=0.9)

    def fern(m):
        for i in range(8):
            r = turn(0, i * 45 + 10 * (i % 2))
            long = 0.42 - 0.08 * (i % 2)
            spine = [(0, 0.02, 0.02), (0, 0.2, long * 0.4), (0, 0.22, long * 0.75), (0, 0.1, long)]
            m.solid(move(blade(spine, [0.015, 0.075, 0.055, 0.0], None, 0.006, (0, 1, 0)), (0, 0, 0), r), lambda v: np.outer(0.75 + 0.35 * (np.sin(np.hypot(v[:, 0], v[:, 2]) * 60) > 0), col("4f8a34")), 0, angle=80, ao=False)
    add("decor_court_4", fern, ground=0.9, top=1.1)

    def bells(m):
        k = np.random.default_rng(3)
        tuft(m, (0, 0, 0), 6, 0.2, LEAF, 4, 0.018, 0.7)
        for i in range(7):
            a, r = i * 2.4, 0.04 + 0.03 * i
            h = 0.2 + 0.14 * k.uniform()
            p = np.array((math.sin(a) * r, 0, math.cos(a) * r))
            m.solid(tube([p * 0.6, p + (0, h, 0)], 0.007, 3), LEAF, 0, ao=False)
            for q in range(5):
                m.solid(move(lathe([(0, -0.02), (0.022 - 0.002 * q, 0), (0, 0.02)], 5), p + (0.012 * math.sin(q * 2.1), h * (0.5 + 0.12 * q), 0.012 * math.cos(q * 2.1))), (col("7a6aff"), col("a878ff"), col("5a8aff"))[i % 3], 0, ao=False)
    add("decor_court_5", bells, ground=0.95, top=1.1)

    def cactus(m):
        g = col("5f8f42")
        for x, z, r in ((0, 0, 0.13), (0.2, 0.08, 0.085), (-0.12, 0.16, 0.07)):
            m.solid(move(lathe([(r * 0.7, 0), (r, r * 0.7), (r * 0.8, r * 1.4), (0, r * 1.65)], 12), (x, 0, z)), lambda v, cx=x, cz=z: np.outer(0.82 + 0.3 * (np.sin(np.arctan2(v[:, 0] - cx, v[:, 2] - cz) * 6) > 0), g), 0, angle=60)
            m.solid(move(lathe([(0, 0), (0.035, 0.015), (0.045, 0.045), (0, 0.03)], 7), (x, r * 1.62, z)), col("ff5a8a"), 0, ao=False)
    add("decor_desert_3", cactus)

    def shards(m):
        k = np.random.default_rng(7)
        clay = col("b8643a")
        m.solid(move(lathe([(0.02, 0), (0.12, 0.05), (0.16, 0.16), (0.12, 0.26), (0.14, 0.3)], 10, arc=230), (0, 0.02, 0), turn(58, 40)), lambda v: np.where((np.sin(v[:, 1] * 60) > 0.6)[:, None], col("e8c890"), clay), 0, angle=50)
        for i in range(6):
            a, r = i * 2.4, 0.16 + 0.05 * i
            m.solid(move(chunk((0.09, 0.02, 0.07), 0.006, 0.8, 1, 0.01, i), (math.sin(a) * r, 0.015, math.cos(a) * r), turn(14 * k.normal(), 360 * k.uniform())), clay * (0.85 + 0.3 * k.uniform()), 0)
    add("decor_desert_4", shards)

    def brush(m):
        k = np.random.default_rng(9)
        for i in range(16):
            a = i * 2.4
            t = 0.2 + 0.5 * k.uniform()
            q = np.array((math.sin(a) * math.sin(t * 2), math.cos(t * 1.7), math.cos(a) * math.sin(t * 2)))
            m.solid(tube([(0, 0.02, 0), q * 0.14 + (0, 0.03, 0), q * 0.24 + (0.05 * math.sin(a + 1), 0.05, 0.05 * math.cos(a + 1)), q * 0.3 + (0.12 * math.sin(a + 1.5), 0.02, 0.12 * math.cos(a + 1.5))], [0.012, 0.009, 0.006, 0.0], 3), mix(col("8a6a3a"), col("c0a060"), k.uniform()), 0, ao=False)
    add("decor_desert_5", brush, ground=0.95)

    def frost_flower(m):
        for i in range(4):
            a, r = i * 2.4, 0.07 + 0.06 * i
            h = 0.16 + 0.05 * ((i * 2) % 3)
            p = np.array((math.sin(a) * r, 0, math.cos(a) * r))
            m.solid(tube([p, p + (0, h, 0)], 0.008, 4), col("5a90b0"), 0, ao=False)
            for q in range(6):
                m.solid(move(blade([(0, 0, 0), (0, 0.03, 0.05), (0, 0.02, 0.105)], [0.01, 0.026, 0.0], None, 0.006, (0, 1, 0)), p + (0, h, 0), turn(-8, 60 * q)), col("bff2ff"), 0, angle=60, ao=False, glow=0.25)
            m.solid(move(lathe([(0, -0.01), (0.02, 0), (0, 0.022)], 5), p + (0, h + 0.012, 0)), col("ffffff"), 0, ao=False, glow=0.9)
    add("decor_vault_3", frost_flower, ground=0.95)
    add("decor_vault_4", lambda m: [m.blob([ball((0, -0.12, 0), (0.55, 0.3, 0.42)), ball((0.32, -0.12, 0.2), (0.38, 0.24, 0.32)), ball((-0.34, -0.1, -0.12), (0.3, 0.22, 0.26))], col("dce8f4"), 0, k=0.15, voxel=0.05, tris=90)])

    def relic(m):
        steel = col("8fa6c0")
        m.solid(move(lathe([(0.14, -0.05), (0.145, 0.05), (0.1, 0.15), (0, 0.19)], 10), (0, 0.04, 0), turn(-28, 30, 12)), steel, 0, angle=45)
        m.solid(move(chunk((0.035, 0.16, 0.05), 0.01), (0.05, 0.1, 0.13), turn(-28, 30, 12)), dark(steel, 0.25), 0)
        m.solid(blade([(0.2, 0.32, -0.1), (0.3, 0.16, 0.02), (0.38, -0.02, 0.12)], [0.03, 0.036, 0.03], None, 0.01, (0.3, 0, 1)), light(steel, 0.3), 0, angle=20)
        m.solid(move(chunk((0.16, 0.03, 0.035), 0.008), (0.2, 0.32, -0.1), turn(0, 30, 50)), GOLD, 0)
        m.blob([ball((0.02, -0.06, 0.02), (0.3, 0.12, 0.26))], SNOW, 0, voxel=0.04, tris=50)
    add("decor_vault_5", relic)

    def skulls(m):
        skull(m, BONE, 0.85, np.array((0, 0.14, 0)) - m.at[HEAD], eye=col("2a1a14"), jaw=False, tris=130, glow=0.0, bone_id=HEAD)
        skull(m, dark(BONE, 0.12), 0.7, np.array((0.24, 0.11, 0.1)) - m.at[HEAD], eye=col("2a1a14"), tris=110, glow=0.0, bone_id=HEAD)
    add("decor_keep_3", skulls)

    def ash(m):
        m.blob([ball((0, -0.08, 0), (0.42, 0.2, 0.36)), ball((0.24, -0.08, 0.14), (0.26, 0.15, 0.24))], col("38323a"), 0, k=0.1, voxel=0.045, tris=80)
        k = np.random.default_rng(12)
        for i in range(8):
            a, r = i * 2.4, 0.06 + 0.035 * i
            boulder(m, (math.sin(a) * r, 0.09 - 0.12 * r, math.cos(a) * r), (0.045, 0.035, 0.04), (col("ff6a1e"), col("ffa03a"))[i % 2], 40 + i, glow=0.9)
    add("decor_keep_4", ash)

    def wreck(m):
        m.solid(blade([(-0.34, 0.05, -0.05), (0.05, 0.05, 0.02), (0.42, 0.03, 0.1)], [0.05, 0.055, 0.0], None, 0.014, (0, 1, 0)), light(IRON, 0.25), 0, angle=20)
        m.solid(move(chunk((0.05, 0.04, 0.26), 0.01), (-0.36, 0.05, -0.05), turn(0, -10)), GOLD, 0)
        m.solid(move(lathe([(0, 0.06), (0.14, 0.05), (0.24, 0.0), (0.24, -0.02), (0, -0.01)], 12), (0.1, 0.04, -0.26), turn(12, 0, 8)), col("4a3a34"), 0, angle=40)
        m.solid(move(lathe([(0.22, -0.015), (0.255, 0), (0.22, 0.015)], 12), (0.1, 0.045, -0.26), turn(12, 0, 8)), IRON, 0)
    add("decor_keep_5", wreck)
    return out


def horizon():
    out = []
    # Kadim Avlu: what is left of the palace, and an aqueduct walking away into the woods.
    m = Model("big_court_0")
    k = np.random.default_rng(1)
    pale = light(MARBLE, 0.05)
    for ring_ in range(11):
        n = 14
        for i in range(n):
            a = math.tau * (i + 0.5 * (ring_ % 2)) / n
            if ring_ > 7 + 3.2 * math.sin(a * 1.0 + 0.7) or (ring_ in (4, 5, 6) and i % 5 == 1):
                continue
            block(m, (math.sin(a) * 2.6, 0.35 + 0.72 * ring_, math.cos(a) * 2.6), (1.2, 0.73, 0.75), pale, ring_ * 15 + i, turn(0, math.degrees(a)), 0.06, 0.03)
    for y in (2.6, 6.2):
        m.solid(move(lathe([(2.95, -0.16), (3.15, 0), (2.95, 0.16)], 20), (0, y, 0)), light(MARBLE, 0.18), 0, angle=30)
    for i in range(9):
        block(m, (4.0 + 1.25 * (i % 5), 0.4 + 0.8 * (i // 5), 0.2 * (i % 2)), (1.3, 0.82, 0.9), pale, 200 + i, None, 0.06, 0.03)
    ivy(m, [(2.9 * math.sin(0.4 + 0.03 * i), 6.4 - 0.24 * i, 2.9 * math.cos(0.4 + 0.03 * i)) for i in range(25)], 5, 0.3)
    ivy(m, [(-2.4 + 0.05 * i, 4.6 - 0.2 * i, 2.1) for i in range(22)], 6, 0.3)
    out.append(m.finish(noise=0.07, reach=1.4))
    m = Model("big_court_1")
    for i in range(4):
        x = -6.0 + 4.0 * i
        block(m, (x, 2.0, 0), (1.15, 4.0, 1.3), pale, 230 + i, None, 0.08, 0.03)
        block(m, (x, 4.1, 0), (1.45, 0.35, 1.55), light(MARBLE, 0.15), 240 + i, None, 0.05, 0.02)
        if i < 3:
            for q in range(9):
                a = math.pi * q / 8
                block(m, (x + 2.0 - math.cos(a) * 1.6, 4.2 + math.sin(a) * 1.35, 0), (0.62, 0.55, 1.2), pale, 250 + i * 9 + q, turn(0, 0, 90 - math.degrees(a)), 0.05, 0.02)
            if i != 1:
                block(m, (x + 2.0, 6.1, 0), (4.1, 0.5, 1.4), light(MARBLE, 0.1), 290 + i, None, 0.06, 0.02)
    ivy(m, [(-5.6 + 0.1 * i, 5.8 - 0.25 * i, 0.7) for i in range(20)], 7, 0.28)
    ivy(m, [(2.4 + 0.07 * i, 5.6 - 0.22 * i, 0.7) for i in range(18)], 8, 0.28)
    out.append(m.finish(noise=0.07, reach=1.4))
    # Kızıl Çöl: a pyramid with its golden tip, and a minaret among roofs that the sand has taken.
    m = Model("big_desert_0")
    for row in range(10):
        w = 11.0 - 1.08 * row
        block(m, (0, 0.38 + 0.76 * row, 0), (w, 0.78, w), mix(SAND, light(SAND, 0.25), 0.5 * (row % 2)), 300 + row, None, 0.09, 0.0)
    m.solid(move(lathe([(0.95, 0), (0, 1.3)], 4, start=45), (0, 7.6, 0)), GOLD, 0, angle=10, glow=0.06)
    block(m, (0, 1.1, 5.4), (2.0, 2.2, 1.2), light(SAND, 0.15), 320, None, 0.08, 0.02)
    m.solid(move(chunk((1.05, 1.6, 0.2), 0.03), (0, 0.85, 6.0)), col("3a2418"), 0)
    m.blob([ball((-3.6, -0.6, 4.2), (4.6, 1.7, 3.2)), ball((4.4, -0.8, 3.6), (4.2, 1.8, 3.4))], light(SAND, 0.15), 0, k=0.8, voxel=0.35, tris=260)
    out.append(m.finish(noise=0.05, reach=1.6, tint=(0.78, 0.6, 0.62)))
    m = Model("big_desert_1")
    clay = col("d09a62")
    m.solid(lathe([(1.25, 0), (1.05, 2.5), (0.95, 5.0), (1.45, 5.3), (1.45, 5.6), (0.8, 5.65), (0.75, 7.0), (1.0, 7.1)], 14), clay, 0, angle=35)
    m.solid(move(lathe([(0.95, 0), (1.1, 0.4), (0.85, 1.0), (0.3, 1.5), (0.06, 2.0), (0, 2.5)], 14), (0, 7.1, 0)), col("2f8f9a"), 0, angle=50)
    m.solid(move(lathe([(0, 0), (0.16, 0.12), (0, 0.34)], 7), (0, 9.5, 0)), GOLD, 0, glow=0.06)
    for i in range(4):
        r = turn(0, 90 * i + 45)
        for y in (1.6, 3.6, 6.3):
            m.solid(move(chunk((0.34, 0.75, 0.2), 0.05), r @ np.array((0, y, 1.12 - 0.06 * y)), r), col("4a2c20"), 0)
    for x, z, w, h in ((3.4, 0.6, 3.2, 2.0), (-3.3, -0.4, 2.8, 2.7), (5.6, -1.2, 2.4, 3.0)):
        block(m, (x, h / 2, z), (w, h, 2.8), clay, 330 + int(x * 3), None, 0.12, 0.03)
        m.solid(move(lathe([(w * 0.42, 0), (w * 0.4, 0.35), (w * 0.26, 0.8), (0, 1.05)], 14), (x, h, z)), light(clay, 0.2), 0, angle=50)
        m.solid(move(chunk((0.5, 0.9, 0.2), 0.05), (x, h * 0.5, z + 1.4)), col("4a2c20"), 0)
    m.blob([ball((1.0, -0.9, 1.6), (6.4, 1.9, 2.6))], light(SAND, 0.15), 0, voxel=0.35, tris=170)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.78, 0.6, 0.62)))
    # Buz Mahzeni: a sealed gate for giants, and a waterfall that froze as it fell.
    m = Model("big_vault_0")
    for side in (-1, 1):
        for row in range(6):
            block(m, (3.4 * side, 0.55 + 1.05 * row, 0), (1.9, 1.08, 1.7), FROST, 340 + row + 9 * (side > 0), None, 0.09, 0.03)
        for row in range(5):
            m.solid(move(chunk((1.2, 1.0, 0.45), 0.04), (1.15 * side, 0.6 + 1.05 * row, 0.15)), col("5f7f9f") * (0.9 + 0.1 * (row % 2)), 0, angle=25)
        for q in range(4):
            y = 1.0 + 1.1 * q
            m.solid(move(blade([(-0.28, 0, 0), (0, 0.24, 0), (0.28, 0, 0)] if q % 2 else [(0, -0.3, 0), (0.05, 0, 0), (0, 0.3, 0)], [0.05, 0.07, 0.05], None, 0.05, (0, 0, 1)), (1.15 * side, y, 0.42)), col("6fe8ff"), 0, glow=0.95)
    block(m, (0, 6.9, 0), (9.6, 1.2, 2.0), light(FROST, 0.08), 360, None, 0.1, 0.03)
    skull(m, col("c4d8e8"), 5.0, np.array((0, 7.4, 1.1)) - m.at[HEAD], eye=col("6fe8ff"), jaw=False, tris=500, glow=0.9, bone_id=HEAD, socket=col("2a4258"))
    m.blob([ball((x, 7.6, 0), (1.5, 0.35, 1.1)) for x in (-3.4, -1.2, 1.4, 3.5)] + [ball((-3.0, 0.1, 1.2), (2.4, 0.7, 1.0)), ball((3.2, 0.1, 1.2), (2.2, 0.8, 1.0))], SNOW, 0, k=0.4, voxel=0.2, tris=320)
    for i in range(11):
        m.solid(move(horn([(0, 0, 0), (0, -0.5, 0), (0, -0.9 - 0.5 * ((i * 7) % 5) / 5, 0)], 0.14, 6), (-4.2 + 0.84 * i, 6.35, 0.95)), ICE, 0, angle=15, glow=0.15)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.55, 0.66, 0.95)))
    m = Model("big_vault_1")
    k = np.random.default_rng(6)
    for i in range(15):
        x = -4.2 + 0.6 * i
        tall = 6.2 + 1.6 * math.sin(i * 1.3) + 0.8 * k.uniform()
        z = 0.5 * math.sin(i * 0.9)
        m.solid(tube([(x, tall, z - 1.0), (x, tall - 0.3, z), (x + 0.1, tall * 0.5, z + 0.35), (x, 0, z + 0.9 + 0.3 * k.uniform())], [0.42, 0.55, 0.48, 0.75], 8), lambda v, t=tall: mix(np.tile(col("4f9ad0"), (len(v), 1)), np.tile(col("e4faff"), (len(v), 1)), np.clip(v[:, 1:2] / t, 0, 1)), 0, angle=45, glow=0.1)
    for side in (-1, 1):
        for i in range(4):
            boulder(m, (side * (5.0 + 0.6 * (i % 2)), 1.2 + 1.6 * i, -0.6), (1.7, 1.4, 1.5), dark(FROST, 0.1), 370 + i + 9 * (side > 0), SNOW, cap_at=0.4)
    m.blob([ball((0, -0.3, 1.8), (5.2, 0.9, 1.5)), ball((-2.4, -0.2, 2.6), (2.0, 0.7, 1.0))], SNOW, 0, k=0.4, voxel=0.25, tris=200)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.55, 0.66, 0.95)))
    # Kül Kalesi: a volcano that has not finished, and the skull of the dragon's father.
    m = Model("big_keep_0")
    k = np.random.default_rng(8)
    seg = 18
    v, f = [], []
    prof = ((6.4, -0.2), (4.8, 1.8), (3.4, 4.0), (2.2, 6.2), (1.5, 7.4), (1.0, 6.9))
    for r, y in prof:
        for i in range(seg):
            a = math.tau * i / seg
            w = r * (0.88 + 0.24 * k.uniform())
            v.append((math.sin(a) * w, y + 0.3 * k.normal() * (y > 0), math.cos(a) * w))
    for row in range(len(prof) - 1):
        for i in range(seg):
            q = (i + 1) % seg
            f.append((row * seg + i, row * seg + q, (row + 1) * seg + q, (row + 1) * seg + i))
    m.solid((np.array(v), f + [tuple((len(prof) - 1) * seg + i for i in range(seg)), tuple(reversed(range(seg)))]), lambda q: np.outer(0.85 + 0.3 * np.abs(np.sin(q[:, 1] * 3 + q[:, 0])), BASALT), 0, angle=18)
    m.solid(move(lathe([(0, 0.05), (1.1, 0)], 12), (0, 7.0, 0)), col("ff8a2a"), 0, glow=1.0)
    for a0, w in ((0.1, 0.5), (0.9, 0.35), (-0.8, 0.42), (2.6, 0.4), (-2.2, 0.36)):
        pts = []
        for t in np.linspace(0, 1, 9):
            r = np.interp(t, (0, 0.15, 0.4, 0.7, 1.0), (1.45, 2.05, 3.35, 4.8, 6.5)) + 0.16
            y = np.interp(t, (0, 0.15, 0.4, 0.7, 1.0), (7.45, 6.4, 4.2, 2.0, -0.1)) + 0.12
            a = a0 + 0.22 * math.sin(t * 9 + a0 * 3)
            pts.append((math.sin(a) * r, y, math.cos(a) * r))
        m.solid(tube(pts, [w * (0.6 + 0.7 * t) for t in np.linspace(0, 1, 9)], 6, 0.45), col("ff5a14"), 0, angle=70, glow=1.0)
    for i in range(7):
        m.solid(move(horn([(0, 0, 0), (0.2, 1.0, 0), (-0.1, 2.2 - 0.2 * i, 0.1)], 0.45, 6), (0.5 * math.sin(i), 7.0, 0.5 * math.cos(i)), turn(0, 50 * i)), mix(col("ff5a14"), col("ffc84a"), 0.3 * (i % 3)), 0, angle=60, glow=1.0)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.8, 0.5, 0.5)))
    m = Model("big_keep_1")
    old = col("7c6a60")
    m.blob([ball((0, 2.6, -0.8), (2.2, 1.9, 2.3)), cap((0, 2.2, 0.8), (0, 1.5, 4.2), 1.5, 0.85), ball((0.5, 1.75, 4.4), 0.45), ball((-0.5, 1.75, 4.4), 0.45), cap((1.3, 3.4, 0.2), (0.7, 2.7, 1.9), 0.5, 0.3), cap((-1.3, 3.4, 0.2), (-0.7, 2.7, 1.9), 0.5, 0.3)], old, 0, k=0.5, voxel=0.2, tris=1100,
           cuts=[ball((1.35, 2.6, 0.9), (0.75, 0.62, 0.8)), ball((-1.35, 2.6, 0.9), (0.75, 0.62, 0.8)), slab((0, 0.55, 3.0), (2.0, 0.42, 3.2), 0.1)], cut_k=0.1, cut_color=dark(old, 0.6))
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.32), (0.4, 0), (0, 0.32)], 8), (1.25 * side, 2.6, 0.85)), col("ff6a1e"), 0, glow=1.0)
        m.solid(horn([(1.3 * side, 4.0, -1.0), (2.5 * side, 5.1, -1.8), (3.2 * side, 6.3, -1.3), (3.0 * side, 7.4, -0.2)], 0.62, 9), dark(old, 0.2), 0, angle=60)
        m.solid(horn([(1.8 * side, 3.0, -1.2), (3.0 * side, 3.2, -2.0), (3.9 * side, 3.8, -1.8)], 0.42, 8), dark(old, 0.2), 0, angle=60)
        for i in range(7):
            m.solid(move(horn([(0, 0, 0), (0, -0.4, 0.03), (0, -0.85 + 0.06 * i, 0)], 0.17, 6), ((1.12 - 0.06 * i) * side, 1.15 - 0.03 * i, 1.0 + 0.55 * i)), light(old, 0.35), 0, angle=60)
    for i in range(9):
        boulder(m, (3.4 * math.sin(i * 0.8), 0.1, 1.2 + 3.0 * math.cos(i * 0.8)), (0.9, 0.7, 0.8), BASALT, 400 + i)
    out.append(m.finish(noise=0.05, reach=1.4, tint=(0.8, 0.5, 0.5)))
    return out


def cages():
    """What closes around whoever fights a king, instead of the Bone King's ribs. About 2.4 m high, bent inwards (+Z)."""
    out = []
    m = Model("cage_desert")
    m.solid(lathe([(0.36, -0.2), (0.33, 0.9), (0.26, 1.9), (0.0, 2.35)], 4, start=45), lambda v: np.where((np.sin(v[:, 1] * 9) > 0.86)[:, None], col("e8b45a"), mix(np.tile(col("b87a48"), (len(v), 1)), np.tile(col("e0b078"), (len(v), 1)), np.clip(v[:, 1:2] / 2.2, 0, 1))), 0, angle=20)
    m.solid(move(chunk((0.16, 0.16, 0.05), 0.02), (0, 1.25, 0.24), turn(0, 0, 45)), col("ff7a3a"), 0, glow=0.9)
    m.blob([ball((0, -0.1, 0), (0.75, 0.3, 0.7))], light(SAND, 0.15), 0, voxel=0.09, tris=60)
    out.append(m.finish(**WARM))
    m = Model("cage_vault")
    for x, z, h, lx, lz, r in ((0, 0, 2.5, 0, 0.35, 0.27), (0.32, -0.1, 1.6, 0.35, 0.1, 0.19), (-0.32, 0.05, 1.3, -0.35, 0.2, 0.17)):
        m.solid(tube([(x, -0.2, z), (x + lx * 0.4, h * 0.55, z + lz * 0.3), (x + lx, h, z + lz)], [r, r * 0.95, 0.0], 6), lambda v, t=h: mix(np.tile(col("3f8fd0"), (len(v), 1)), np.tile(col("e8fcff"), (len(v), 1)), np.clip(v[:, 1:2] / t, 0, 1)), 0, angle=10, glow=0.2)
    m.blob([ball((0, -0.1, 0), (0.7, 0.26, 0.55))], SNOW, 0, voxel=0.09, tris=50)
    out.append(m.finish(**COLD))
    m = Model("cage_keep")
    m.solid(tube([(0, -0.2, 0), (0, 0.8, -0.06), (0, 1.7, 0.08), (0, 2.45, 0.42)], [0.2, 0.17, 0.13, 0.0], 5), IRON, 0, angle=25)
    for y, a in ((0.7, 40), (1.15, -50), (1.6, 60)):
        r = turn(0, a)
        for side in (-1, 1):
            m.solid(move(horn([(0, 0, 0), (0.22 * side, 0.06, 0), (0.36 * side, 0.26, 0)], 0.07, 5), (0, y, 0), r), light(IRON, 0.1), 0, angle=40)
    for y in (0.42, 0.95, 1.42):
        m.solid(move(lathe([(0.17, -0.035), (0.205 - 0.03 * y, 0), (0.17, 0.035)], 8), (0, y, -0.02)), col("ff5a14"), 0, glow=1.0)
    for i in range(5):
        boulder(m, (0.34 * math.sin(i * 1.26), 0.0, 0.34 * math.cos(i * 1.26)), (0.2, 0.16, 0.18), BASALT, 500 + i)
    out.append(m.finish(**HOT))
    return out


ALL = [ground_things, horizon, cages]

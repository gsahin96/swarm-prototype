"""What the five newer maps are built from: islands in the sky, a drowned harbour, a forest of mushrooms, a fortress of clockwork
and a cathedral under a red moon. Same rules as places.py and wild.py: rocks fill a circle of radius 1, walls are 8.6 m long
along X with their front towards +Z, decor stays below 0.35 m, far_* and big_* stand beyond the edge."""
from sculpt import *
from monsters import ease, horn, arc3, skull, BONE, IRON, WOOD, LEATHER, GOLD
from places import block, boulder, column, ivy, leaves, tuft, STEP, MARBLE, MOSS, LEAF

L = STEP - 1.1
AIRY = dict(noise=0.06, tint=(0.6, 0.66, 0.92), reach=0.8)
DAMP = dict(noise=0.06, tint=(0.5, 0.66, 0.76), reach=0.8)
SHADY = dict(noise=0.07, tint=(0.55, 0.6, 0.85), reach=0.8)
OILY = dict(noise=0.05, tint=(0.76, 0.62, 0.6), reach=0.8)
DUSKY = dict(noise=0.05, tint=(0.62, 0.52, 0.82), reach=0.8)

PALE, SKYBLUE, MEADOW, GILT = col("dfe2ea"), col("6fe6f4"), col("63a077"), col("e0b258")
QUAY, WET, SHIP, WEED, CORAL, SAIL, LAMPLIT = col("8a9a9c"), col("54686c"), col("6f5439"), col("3f7050"), col("dd6f5c"), col("cfc3a4"), col("ffd27a")
BARK, FERNY, VIOLET, AZURE, STEMMY = col("5e4a3a"), col("4f8044"), col("8f5ce0"), col("46a6e6"), col("e6dcc8")
BRASS, COPPER, STEEL, SOOT = col("c0904a"), col("b0683e"), col("565b68"), col("34343c")
GOTH, ASHEN, ROSE, WAX, NIGHT = col("71687e"), col("978da4"), col("c0203a"), col("f2e6c4"), col("2f2a3a")


def beam(m, a, b, w, t, tone, seed=0, glow=0.0, angle=25):
    """A squared timber from a to b."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    long = np.linalg.norm(d)
    d = d / long
    side = np.cross((0, 1, 0), d)
    if np.linalg.norm(side) < 0.05:
        side = np.array((1.0, 0, 0))
    side /= np.linalg.norm(side)
    up = np.cross(d, side)
    rot = np.stack([side, up, d], axis=1)
    k = np.random.default_rng(seed)
    m.solid(move(chunk((w, t, long), min(w, t) * 0.16, 1.0, 1, 0.0, seed), (a + b) / 2, rot), np.asarray(tone) * (0.9 + 0.2 * k.uniform()), 0, angle=angle, glow=glow)


def gear(m, at, r, thick, teeth, tone, rot=None, hub=None, spokes=5, hole=0.55, glow=0.0, bone=0):
    """A cogwheel lying flat; `hole` is how much of it is open between the spokes."""
    hub = light(tone, 0.25) if hub is None else hub
    at = np.asarray(at, float)
    n = teeth * 4
    v, f = [], []
    inner = r * hole
    for y in (-thick / 2, thick / 2):
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            rr = r if i % 4 < 2 else r * 0.84
            v.append((math.sin(a) * rr, y, math.cos(a) * rr))
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            v.append((math.sin(a) * inner, y, math.cos(a) * inner))
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, 2 * n + j, 2 * n + i), (n + j, n + i, 3 * n + i, 3 * n + j), (2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (j, i, n + i, n + j)]
    m.solid(move((np.array(v), f), at, rot), tone, bone, angle=25, glow=glow)
    R = np.eye(3) if rot is None else rot
    for s in range(spokes):
        t = turn(0, 360.0 * s / spokes)
        m.solid(move(chunk((r * 0.13, thick * 0.7, inner * 1.05), 0.0), at + R @ t @ np.array((0, 0, inner * 0.5)), R @ t), dark(tone, 0.1), bone, angle=25)
    m.solid(move(lathe([(0, -thick * 0.75), (r * 0.2, -thick * 0.7), (r * 0.2, thick * 0.7), (r * 0.1, thick * 0.95), (0, thick)], 10), at, rot), hub, bone, angle=35, glow=glow)


def shroom(m, at, h, r, cap_tone, seed=0, glow=0.0, lean=0.0, spots=5, stem=STEMMY, seg=12):
    k = np.random.default_rng(seed)
    at = np.asarray(at, float)
    a = k.uniform() * math.tau
    top = at + (math.sin(a) * lean * h, h, math.cos(a) * lean * h)
    m.solid(tube([at + (0, -0.02, 0), at + (top - at) * (0.3, 0.45, 0.3), top], [r * 0.3, r * 0.2, r * 0.24], 8), lambda v: np.outer(0.8 + 0.25 * np.clip((v[:, 1] - at[1]) / h, 0, 1), stem), 0, angle=60)
    m.solid(move(lathe([(r * 0.25, 0.02 * r), (r * 0.95, -0.1 * r)], seg), top), mix(stem, cap_tone, 0.3), 0, angle=70, glow=glow * 0.8, flip=True)
    m.solid(move(lathe([(r * 0.95, -0.1 * r), (r, 0.0), (r * 0.9, r * 0.3), (r * 0.55, r * 0.58), (0, r * 0.7)], seg), top), lambda v: mix(np.tile(dark(cap_tone, 0.25), (len(v), 1)), np.tile(light(cap_tone, 0.15), (len(v), 1)), np.clip((v[:, 1:2] - top[1]) / (0.7 * r), 0, 1)), 0, angle=70, glow=glow * 0.35)
    for i in range(spots):
        b, q = i * 2.4 + seed, 0.25 + 0.5 * k.uniform()
        y = r * 0.7 * math.sqrt(max(0.0, 1 - q * q * 1.02))
        m.solid(move(lathe([(0, -0.03 * r), (r * 0.12, 0), (0, 0.04 * r)], 6), top + (math.sin(b) * r * q, y, math.cos(b) * r * q)), light(cap_tone, 0.72), 0, ao=False, glow=min(glow * 1.6, 1.0))


def crystal(m, at, h, r, low, high, rot=None, glow=0.35):
    at = np.asarray(at, float)
    m.solid(move(lathe([(0, 0), (r, h * 0.3), (r * 0.85, h * 0.72), (0, h)], 6), at, rot), lambda v: mix(np.tile(low, (len(v), 1)), np.tile(high, (len(v), 1)), np.clip((v[:, 1:2] - at[1]) / h, 0, 1)), 0, angle=10, glow=glow)


def gothic_arch(m, at, w, h, tone, thick=0.3, deep=0.5, rot=None, seed=0):
    """Two pillars and a pointed arch, the opening `w` wide and `h` high to its tip."""
    at = np.asarray(at, float)
    R = np.eye(3) if rot is None else rot
    spring = h * 0.55
    for s in (-1, 1):
        block(m, at + R @ np.array((s * (w / 2 + thick / 2), spring / 2, 0)), (thick, spring, deep), tone, seed + s + 1, R, 0.03, 0.0)
        pts = []
        for i in range(6):
            t = i / 5.0
            x = (w / 2 + thick / 2) * math.cos(t * math.pi / 2 * 0.98) ** 0.8
            pts.append(at + R @ np.array((s * x, spring + (h - spring + thick * 0.5) * math.sin(t * math.pi / 2), 0)))
        for a, b in zip(pts, pts[1:]):
            d = (b - a) / np.linalg.norm(b - a)
            z = R @ np.array((0, 0, 1.0))
            m.solid(move(chunk((thick, np.linalg.norm(b - a) * 1.12, deep), 0.02), (a + b) / 2, np.stack([np.cross(d, z), d, z], axis=1)), np.asarray(tone) * (0.95 + 0.1 * ((seed + len(pts)) % 2)), 0, angle=25)


def candle(m, at, h=0.22, r=0.035):
    at = np.asarray(at, float)
    m.solid(move(lathe([(r, 0), (r, h), (r * 0.5, h * 1.02), (0, h)], 7), at), WAX, 0, angle=40)
    m.solid(move(lathe([(0, 0), (r * 0.6, r * 0.9), (0, r * 3.4)], 6), at + (0, h + 0.01, 0)), col("ffb040"), 0, glow=1.0, angle=60)


def barrel(m, at, r=0.34, h=0.85, rot=None, tone=SHIP, hoop=IRON):
    m.solid(move(lathe([(r * 0.84, 0), (r, h * 0.35), (r, h * 0.65), (r * 0.84, h), (r * 0.74, h), (r * 0.74, h * 0.95), (0, h * 0.95)], 12), at, rot), lambda v: np.outer(0.88 + 0.16 * (np.sin(np.arctan2(v[:, 0] - at[0], v[:, 2] - at[2]) * 8) > 0), tone), 0, angle=35)
    R = np.eye(3) if rot is None else rot
    for y in (0.18, 0.82):
        m.solid(move(lathe([(r * 0.93, -0.035), (r * 0.99, 0.0), (r * 0.93, 0.035)], 12), np.asarray(at) + R @ np.array((0, h * y, 0)), rot), hoop, 0, angle=40)


def box(m, at, s, rot=None, tone=SHIP, seed=0):
    block(m, at, (s, s, s), tone, seed, rot, 0.03, 0.0)
    R = np.eye(3) if rot is None else rot
    for a, b in (((0, 0.5, 0), (1.06, 0.07, 1.06)), ((0, -0.5, 0), (1.06, 0.07, 1.06))):
        m.solid(move(chunk((b[0] * s, b[1] * s, b[2] * s), 0.01), np.asarray(at) + R @ (np.array(a) * s), rot), dark(tone, 0.3), 0, angle=25)


def rope(m, a, b, sag=0.3, r=0.035, tone=col("b39a6a")):
    m.solid(tube(arc3(np.asarray(a, float), np.asarray(b, float), (0, -sag, 0), 7), r, 5), tone, 0, angle=60)


def rock_isle(m, at, r, h, top=MEADOW, stone=col("a39a94"), seed=0, tris=520, voxel=0.16):
    """A piece of land hanging in the air: grass above, rock running out below."""
    k = np.random.default_rng(seed)
    at = np.asarray(at, float)
    prims = [ball(at + (0, -0.16 * h, 0), (r, h * 0.2, r * 0.9), None, stone)]
    for i in range(5):
        a = i * 2.4 + k.uniform()
        q = r * (0.2 + 0.35 * k.uniform())
        prims.append(cap(at + (math.sin(a) * q, -0.15 * h, math.cos(a) * q), at + (math.sin(a) * q * 0.5, -h * (0.55 + 0.4 * k.uniform()), math.cos(a) * q * 0.5), r * 0.4, r * 0.07, None, stone))
    m.blob(prims, stone, 0, k=r * 0.28, voxel=voxel, tris=tris)
    m.blob([ball(at + (0, 0, 0), (r * 1.02, h * 0.09, r * 0.92)), ball(at + (r * 0.3, h * 0.03, -r * 0.2), (r * 0.5, h * 0.09, r * 0.45))], top, 0, k=r * 0.2, voxel=voxel, tris=tris // 3)


# --- Gök Adaları -------------------------------------------------------------------------------------------------------

def isles():
    out = []
    low, high = col("3aa8d8"), col("d6fbff")
    m = Model("rock_isles_0")
    for i in range(6):
        a, r = i * 2.4, 0.6 * math.sqrt(i / 6)
        block(m, (math.sin(a) * r, 0.26 + 0.34 * (i < 3), math.cos(a) * r), (0.8, 0.5, 0.62), PALE, 10 + i, turn(10 * (i % 3) - 8, 47 * i, 6), 0.06, 0.03)
    block(m, (0, 1.15, 0), (0.62, 0.36, 0.5), PALE, 19, turn(0, 30, 8), 0.05, 0.02)
    for i in range(4):
        tuft(m, (0.85 * math.sin(i * 1.7), 0, 0.85 * math.cos(i * 1.7)), 8, 0.42, MEADOW, i)
    m.solid(move(lathe([(0.3, -0.03), (0.34, 0), (0.3, 0.03)], 14), (0.05, 0.9, 0.34), turn(70, 20)), GILT, 0, glow=0.1)
    out.append(m.finish(**AIRY))
    m = Model("rock_isles_1")
    for i in range(7):
        a, r = i * 2.4, 0.18 + 0.5 * math.sqrt(i / 7)
        crystal(m, (math.sin(a) * r, -0.05, math.cos(a) * r), 2.0 - 0.2 * i, 0.27 - 0.015 * i, low, high, turn(math.degrees(0.6 * r) * math.cos(a), 0, -math.degrees(0.6 * r) * math.sin(a)), 0.2)
    for i in range(6):
        boulder(m, (0.76 * math.sin(i * 1.05), 0.02, 0.76 * math.cos(i * 1.05)), (0.32, 0.26, 0.3), PALE, 30 + i, MEADOW, cap_at=0.35)
    out.append(m.finish(**AIRY))
    m = Model("rock_isles_2")
    for s in (-1, 1):
        block(m, (0.62 * s, 0.16, 0), (0.66, 0.32, 0.8), PALE, 40 + s, None, 0.05, 0.02)
        column(m, (0.62 * s, 0.3, 0), 0.24, 1.3 if s < 0 else 0.7, light(PALE, 0.2), 8, 0.0 if s < 0 else 0.3, 42 + s, None, MEADOW)
    block(m, (-0.36, 1.74, 0), (1.0, 0.24, 0.6), PALE, 45, turn(0, 0, -5), 0.04, 0.02)
    column(m, (0.15, 0.22, 0.62), 0.22, 0.9, PALE, 8, 0.1, 46, turn(0, 65, 90))
    ivy(m, [(-0.62 + 0.03 * i, 1.6 - 0.14 * i, 0.26) for i in range(10)], 4, 0.1, MEADOW)
    for i in range(4):
        tuft(m, (0.8 * math.sin(i * 1.6 + 0.4), 0, 0.8 * math.cos(i * 1.6 + 0.4)), 7, 0.38, MEADOW, 50 + i)
    out.append(m.finish(**AIRY))

    m = Model("wall_isles_0")                      # a white balustrade with small round arches
    block(m, (0, 0.12, 0), (L, 0.24, 0.62), PALE, 1, None, 0.04, 0.0)
    for i in range(10):
        x = (i - 4.5) * L / 10.2
        m.solid(move(lathe([(0.11, 0), (0.075, 0.1), (0.13, 0.28), (0.07, 0.48), (0.11, 0.56)], 8), (x, 0.24, 0)), light(PALE, 0.2), 0, angle=50)
    block(m, (0, 0.9, 0), (L, 0.18, 0.5), light(PALE, 0.15), 2, None, 0.05, 0.0)
    m.solid(move(chunk((L * 0.98, 0.05, 0.03), 0.0), (0, 0.9, 0.26)), GILT, 0, glow=0.1)
    out.append(m.finish(**AIRY))
    m = Model("wall_isles_1")                      # a rope with pennants
    for i in range(4):
        x = (i - 1.5) * L / 3.3
        m.solid(move(lathe([(0.09, 0), (0.07, 1.0), (0.12, 1.05), (0, 1.2)], 7), (x, 0, 0)), light(PALE, 0.1), 0, angle=40)
        if i < 3:
            rope(m, (x, 1.0, 0), (x + L / 3.3, 1.0, 0), 0.22)
            for q in range(3):
                t = (q + 0.5) / 3
                p = np.array((x + L / 3.3 * t, 0.97 - 0.85 * t * (1 - t), 0.02))
                m.solid(blade([p, p + (0, -0.16, 0.02), p + (0, -0.34, 0)], [0.1, 0.07, 0], None, 0.008, (0, 0, 1)), (col("4fb4d8"), GILT, col("e8eef8"))[(q + i) % 3], 0, angle=80, ao=False)
    out.append(m.finish(**AIRY))
    for no in range(2):
        m = Model("post_isles_%d" % no)
        block(m, (0, 0.14, 0), (0.95, 0.28, 0.95), PALE, 60 + no, None, 0.05, 0.0)
        if no == 0:
            column(m, (0, 0.26, 0), 0.25, 1.75, light(PALE, 0.25), 8, 0.0, 61)
            block(m, (0, 2.1, 0), (0.78, 0.18, 0.78), PALE, 62, None, 0.04, 0.0)
            for i in range(3):
                r = turn(0, 120 * i)
                m.solid(move(horn([(0, 0, 0), (0, 0.24, 0.06), (0, 0.42, -0.02)], 0.06, 5), np.array((0, 2.18, 0)) + r @ np.array((0, 0, 0.27)), r), GILT, 0)
            crystal(m, (0, 2.35, 0), 0.72, 0.18, low, high, None, 0.85)
        else:
            m.solid(move(lathe([(0.32, 0), (0.24, 0.5), (0.36, 0.62), (0.36, 0.72), (0, 0.76)], 12), (0, 0.26, 0)), light(PALE, 0.15), 0, angle=35)
            m.solid(move(lathe([(0, -0.2), (0.16, -0.12), (0.2, 0), (0.16, 0.12), (0, 0.2)], 10), (0, 1.2, 0)), GILT, 0, angle=60, glow=0.12)
        out.append(m.finish(**AIRY))

    m = Model("far_isles_0")
    rock_isle(m, (0, 0, 0), 2.1, 3.4, seed=3, tris=420, voxel=0.2)
    m.solid(tube([(0.5, 0, 0), (0.55, 0.6, 0), (0.5, 1.2, 0.05)], [0.14, 0.1, 0.07], 6), BARK, 0, angle=60)
    crown = [((0.5, 1.7, 0), (0.75, 0.55, 0.7)), ((0.05, 1.45, 0.2), 0.42), ((0.95, 1.5, -0.1), 0.4)]
    m.blob([ball(a, r) for a, r in crown], dark(MEADOW, 0.15), 0, k=0.15, voxel=0.12, tris=120)
    leaves(m, crown, 120, 0.25, light(MEADOW, 0.1), 5)
    block(m, (-0.8, 0.3, 0.3), (0.6, 0.5, 0.5), PALE, 7, turn(6, 20, 10), 0.05)
    out.append(m.finish(noise=0.1, reach=1.2, tint=(0.6, 0.66, 0.92)))
    m = Model("far_isles_1")                       # a small cloud
    k = np.random.default_rng(8)
    m.blob([ball((1.15 * (i - 2) + 0.3 * k.uniform(), 0.35 * k.uniform(), 0.5 * k.normal()), (1.15 - 0.16 * abs(i - 2), 0.72 - 0.12 * abs(i - 2), 0.85)) for i in range(5)] + [ball((0.3, 0.7, 0), (0.9, 0.6, 0.7))], col("f4f8ff"), 0, k=0.5, voxel=0.2, tris=300)
    out.append(m.finish(noise=0.02, reach=1.5, ground=0.86, top=1.05, floor=False, tint=(0.72, 0.8, 1.0)))
    m = Model("far_isles_2")
    for i in range(5):
        a = i * 2.4
        crystal(m, (math.sin(a) * 0.8 * (i > 0), 0.5 * (i % 2) - 0.4, math.cos(a) * 0.8 * (i > 0)), 2.6 - 0.35 * i, 0.42 - 0.05 * i, low, high, turn(14 * math.cos(a), 0, -14 * math.sin(a)), 0.35)
    for i in range(3):
        boulder(m, (1.5 * math.sin(i * 2.1), 0.3 * i, 1.5 * math.cos(i * 2.1)), (0.4, 0.32, 0.36), PALE, 70 + i, MEADOW)
    out.append(m.finish(floor=False, **AIRY))

    m = Model("big_isles_0")                       # an island of its own, with a tower and water running over its edge
    rock_isle(m, (0, 2.5, 0), 5.2, 9.0, seed=12, tris=900, voxel=0.34)
    for i in range(5):
        m.solid(move(lathe([(1.5 - 0.16 * i, 0), (1.4 - 0.16 * i, 1.35), (1.62 - 0.16 * i, 1.45), (1.62 - 0.16 * i, 1.6), (0, 1.6)], 14), (-1.2, 2.9 + 1.6 * i, -0.6)), light(PALE, 0.06 * i), 0, angle=30)
        for q in range(4):
            b = q * 1.571 + i * 0.5
            rr = 1.44 - 0.16 * i
            m.solid(move(chunk((0.34, 0.66, 0.08), 0.02), (-1.2 + math.sin(b) * rr, 3.6 + 1.6 * i, -0.6 + math.cos(b) * rr), turn(0, math.degrees(b))), col("2f6f9a") if (i + q) % 2 else col("ffe2a0"), 0, glow=0.0 if (i + q) % 2 else 0.6)
    m.solid(move(lathe([(1.25, 0), (0.7, 0.9), (0, 2.6)], 14), (-1.2, 10.9, -0.6)), col("3f86b8"), 0, angle=40)
    m.solid(move(lathe([(0, -0.22), (0.2, 0), (0, 0.3)], 8), (-1.2, 13.6, -0.6)), GILT, 0, glow=0.3)
    water = [[(2.4 + x * 0.5, 2.75 - 1.4 * t * t * 4 + (0.12 if t == 0 else 0), 3.0 + 2.2 * math.sin(min(t, 0.5) * math.pi) * 0.75) for x in (-1, -0.33, 0.33, 1)] for t in np.linspace(0, 1, 7)]
    m.solid(sheet(water, 0.05), lambda v: mix(np.tile(col("8fdcf4"), (len(v), 1)), np.tile(col("f4ffff"), (len(v), 1)), np.clip(0.5 + 0.5 * np.sin(v[:, 0:1] * 17), 0, 1)), 0, angle=70, glow=0.25, ao=False)
    crown = [((2.2, 4.2, -1.4), (1.5, 1.1, 1.4)), ((3.2, 3.8, -0.6), 0.9), ((1.3, 3.8, -2.2), 0.9)]
    m.blob([ball(a, r) for a, r in crown], dark(MEADOW, 0.15), 0, k=0.3, voxel=0.25, tris=200)
    leaves(m, crown, 300, 0.42, light(MEADOW, 0.1), 15)
    m.solid(tube([(2.2, 2.6, -1.4), (2.2, 3.8, -1.4)], [0.3, 0.2], 7), BARK, 0)
    out.append(m.finish(noise=0.06, reach=1.6, floor=False, tint=(0.6, 0.66, 0.92)))
    m = Model("big_isles_1")                       # a ring of stone that no longer stands on anything
    for i in range(18):
        if i in (4, 11):
            continue
        a = math.tau * i / 18
        block(m, (4.4 * math.sin(a), 6.0 + 4.4 * math.cos(a), 0.0), (1.56, 1.1, 1.4), PALE, 80 + i, turn(0, 0, -math.degrees(a)), 0.1, 0.05)
        if i % 3 == 0:
            m.solid(move(chunk((0.62, 0.62, 0.1), 0.03), (4.4 * math.sin(a), 6.0 + 4.4 * math.cos(a), 0.72), turn(0, 0, 45 - math.degrees(a))), SKYBLUE, 0, glow=0.9)
    rock_isle(m, (0, 1.6, 0), 3.4, 6.0, seed=21, tris=500, voxel=0.3)
    out.append(m.finish(noise=0.06, reach=1.4, floor=False, tint=(0.6, 0.66, 0.92)))

    def add(name, make, **kw):
        d = Model(name)
        make(d)
        kw.setdefault("noise", 0.05)
        out.append(d.finish(floor=False, **kw))

    def flowers(d, tones, seed, n=6):
        k = np.random.default_rng(seed)
        tuft(d, (0, 0, 0), 7, 0.2, MEADOW, seed, 0.02, 0.8)
        for i in range(n):
            a = i * 2.4
            r, h = 0.05 + 0.045 * i, 0.16 + 0.1 * k.uniform()
            p = np.array((math.sin(a) * r, h, math.cos(a) * r))
            d.solid(tube([p * (0.6, 0, 0.6), p], 0.007, 3), MEADOW, 0, ao=False)
            for q in range(5):
                d.solid(move(blade([(0, 0, 0), (0, 0.015, 0.03), (0, 0.004, 0.065)], [0.012, 0.026, 0.006], None, 0.004, (0, 1, 0)), p, turn(-12, 72 * q)), tones[i % len(tones)], 0, angle=80, ao=False)
            d.solid(move(lathe([(0, -0.012), (0.018, 0), (0, 0.016)], 5), p + (0, 0.008, 0)), col("fff0a0"), 0, ao=False)
    add("decor_isles_0", lambda d: [tuft(d, (0, 0, 0), 9, 0.32, MEADOW, 1, 0.024), tuft(d, (0.16, 0, 0.08), 6, 0.24, light(MEADOW, 0.15), 2, 0.02)], ground=0.95, top=1.05)
    add("decor_isles_1", lambda d: flowers(d, [col("ffffff"), col("bfe6ff")], 3), ground=0.95)
    add("decor_isles_2", lambda d: [boulder(d, (0.24 * i - 0.2, 0.02, 0.12 * (i % 2)), (0.16 - 0.03 * i, 0.12 - 0.02 * i, 0.14), PALE, 5 + i) for i in range(3)])
    add("decor_isles_3", lambda d: flowers(d, [col("ffd86a"), col("ff9fb8"), col("fff4d8")], 9, 8), ground=0.95)
    add("decor_isles_4", lambda d: [crystal(d, (0.1 * i - 0.1, -0.02, 0.09 * (i % 2)), 0.3 - 0.06 * i, 0.045, low, high, turn(16 * i - 16, 0, 14 - 14 * i), 0.5) for i in range(3)])

    def feather(d):
        d.solid(move(blade([(0, 0.02, -0.2), (0, 0.06, 0.0), (0, 0.05, 0.16), (0, 0.02, 0.27)], [0.015, 0.06, 0.05, 0.0], None, 0.008, (0, 1, 0)), (0, 0, 0), turn(0, 25)), lambda v: np.where((np.abs(v[:, 0]) < 0.012)[:, None], col("ffffff"), col("9fd4ec")), 0, angle=70, ao=False)
        tuft(d, (0.1, 0, -0.1), 5, 0.16, MEADOW, 4)
    add("decor_isles_5", feather)

    # The places of the map.
    m = Model("site_isles_0")                      # the temple of the wind: an open round of pillars with chimes
    for r0, y in ((6.6, 0.05), (4.4, 0.1)):
        m.solid(move(lathe([(r0, 0), (r0, y), (0, y)], 28), (0, 0, 0)), PALE, 0, angle=30, ao=False)
    for i, (x, z) in enumerate(((-5.4, -2.4), (5.4, -2.4), (-5.4, 3.2), (5.4, 3.2))):
        block(m, (x, 0.2, z), (1.45, 0.4, 1.45), PALE, 90 + i, None, 0.06, 0.01)
        h = 3.2 if z < 0 else 1.5
        column(m, (x, 0.36, z), 0.46, h, light(PALE, 0.2), 10, 0.0 if z < 0 else 0.4, 94 + i, None, MEADOW)
        if z < 0:
            block(m, (x, h + 0.5, z), (1.3, 0.26, 1.3), PALE, 98 + i, None, 0.05, 0.0)
        ivy(m, [(x + 0.5 * math.sin(q * 0.8 + i), 0.5 + 0.2 * q, z + 0.5 * math.cos(q * 0.8 + i)) for q in range(int(h * 3.5))], 100 + i, 0.11, MEADOW)
    for a, b in zip(np.linspace(-1, 1, 9), np.linspace(-1, 1, 9)[1:]):
        beam(m, (5.4 * a, 4.0 + 0.9 * (1 - a * a), -2.4), (5.4 * b, 4.0 + 0.9 * (1 - b * b), -2.4), 0.42, 0.34, light(PALE, 0.1), 3)
    for i in range(5):
        x = -2.4 + 1.2 * i
        long = 0.7 + 0.25 * (2 - abs(i - 2))
        m.solid(tube([(x, 4.5 + 0.35 * (1 - (x / 5.4) ** 2), -2.4), (x, 4.0, -2.4)], 0.02, 4), GILT, 0)
        m.solid(move(lathe([(0.1, 0), (0.1, long), (0, long)], 8), (x, 4.0 - long, -2.4)), GILT, 0, angle=40, glow=0.2)
    block(m, (0, 0.4, -4.6), (2.5, 0.8, 1.7), PALE, 106, None, 0.08, 0.02)          # a bird of stone, wings open
    m.blob([ball((0, 1.5, -4.6), (0.42, 0.62, 0.4)), cap((0, 1.9, -4.5), (0, 2.35, -4.3), 0.2, 0.17), cap((0, 2.36, -4.25), (0, 2.28, -3.95), 0.1, 0.03)], light(PALE, 0.1), 0, k=0.15, voxel=0.07, tris=260)
    for s in (-1, 1):
        for q in range(5):
            a = np.array((0.3 * s, 1.75, -4.6))
            tip = a + (s * (0.9 + 0.34 * q), 1.3 - 0.42 * q, -0.1)
            m.solid(blade([a, (a + tip) / 2 + (0, 0.25, 0), tip], [0.1, 0.2, 0.0], None, 0.05, (0, 0, 1)), light(PALE, 0.04 * q), 0, angle=40)
        m.solid(move(lathe([(0, -0.05), (0.06, 0), (0, 0.05)], 6), (0.1 * s, 2.42, -4.16)), SKYBLUE, 0, glow=1.0)
    out.append(m.finish(noise=0.06, reach=0.8, tint=(0.6, 0.66, 0.92)))

    m = Model("site_isles_1")                      # a ship that came down out of the sky
    hull_ = []
    for i, x in enumerate(np.linspace(-4.9, 4.6, 9)):
        t = (x + 0.2) / 4.9
        w = 1.25 * max(0.0, 1 - abs(t) ** 2.6) + 0.06
        y = 1.25 + 0.55 * t * t
        hull_.append([(x, y, w), (x, 0.55 + 0.35 * t * t, w * 0.92), (x, 0.04 + 0.45 * abs(t) ** 3, w * 0.45), (x, -0.05 + 0.5 * abs(t) ** 3, 0), (x, 0.04 + 0.45 * abs(t) ** 3, -w * 0.45), (x, 0.55 + 0.35 * t * t, -w * 0.92), (x, y, -w)])
    tilt = turn(-9, 0, 2)
    m.solid(move(sheet(hull_, 0.12), (0, 0.1, 0), tilt), lambda v: np.outer(0.8 + 0.3 * (np.sin(v[:, 1] * 16) > 0), col("8a6844")), 0, angle=35)
    deck = [[(x, 1.0 + 0.5 * (x / 4.9) ** 2, 1.1 * max(0.0, 1 - abs(x / 4.9) ** 2.6) * s) for s in (-1, 0, 1)] for x in np.linspace(-4.4, 4.2, 8)]
    m.solid(move(sheet(deck, 0.06), (0, 0.1, 0), tilt), lambda v: np.outer(0.85 + 0.25 * (np.sin(v[:, 2] * 22) > 0), col("b08a5c")), 0, angle=30)
    m.solid(tube([(0.3, 0.9, 0), (0.7, 2.6, 0.3), (1.3, 4.3, 0.7)], [0.17, 0.13, 0.08], 7), col("7a5c3c"), 0)
    beam(m, (-0.5, 3.1, 0.9), (2.4, 3.6, 0.0), 0.12, 0.12, col("7a5c3c"))
    sail = [[(-0.4 + 2.8 * u + 0.1 * t, 3.12 + 0.48 * u - 2.0 * t - 0.25 * math.sin(u * 9) * t, 0.9 - 0.9 * u + 0.5 * math.sin(t * 2.4) + 0.2) for u in np.linspace(0, 1, 7)] for t in np.linspace(0, 1, 6)]
    m.solid(sheet(sail, 0.03), lambda v: np.where((np.sin(v[:, 0] * 4.4) > 0.2)[:, None], col("57a8cc"), col("f0ead8")), 0, angle=60)
    for s, z in ((-1, -1.25), (1, 1.35)):                                            # the fins it flew with
        g = [[(-1.8 + 3.0 * u, 1.15 + 1.0 * t, z + s * (1.5 - 0.7 * abs(u - 0.4)) * t) for u in np.linspace(0, 1, 5)] for t in np.linspace(0, 1, 4)]
        m.solid(sheet(g, 0.03), col("57a8cc"), 0, angle=60)
    for i in range(3):
        box(m, (-2.6 + 2.5 * i, 0.28, 2.3 + 0.3 * (i % 2)), 0.55, turn(0, 30 * i), SHIP, 110 + i)
    m.solid(move(lathe([(0, -0.24), (0.2, -0.1), (0.2, 0.1), (0, 0.24)], 8), (-4.6, 2.2, 0.1)), LAMPLIT, 0, glow=1.0)
    out.append(m.finish(**AIRY))

    m = Model("site_isles_2")                      # the observatory: rings of brass around a star
    for r0, y in ((6.4, 0.05), (4.0, 0.1)):
        m.solid(move(lathe([(r0, 0), (r0, y), (0, y)], 28), (0, 0, 0)), PALE, 0, angle=30, ao=False)
    for i in range(12):
        a = math.tau * i / 12
        m.solid(move(chunk((0.18, 0.05, 1.0 if i % 3 == 0 else 0.5), 0.01), (5.2 * math.sin(a), 0.07, 5.2 * math.cos(a)), turn(0, math.degrees(a))), GILT, 0, ao=False)
    m.solid(lathe([(2.4, 0), (2.2, 0.5), (1.8, 0.6), (1.5, 1.2), (1.8, 1.35), (1.8, 1.5), (0, 1.5)], 18), light(PALE, 0.08), 0, angle=30)
    for i, (r0, rx, rz) in enumerate(((2.1, 24, 10), (1.75, 78, 30), (1.4, 60, -50))):
        pts = [np.array((0, 3.5, 0)) + turn(rx, 0, rz) @ np.array((r0 * math.sin(a), 0, r0 * math.cos(a))) for a in np.linspace(0, math.tau, 25)]
        m.solid(tube(pts, 0.085, 6, 0.6), GILT, 0, angle=60, glow=0.1)
    m.solid(move(lathe([(0, -0.55), (0.42, -0.3), (0.55, 0), (0.42, 0.3), (0, 0.55)], 12), (0, 3.5, 0)), col("cfe0ff"), 0, angle=70, glow=1.0)
    for i in range(3):
        a = i * 2.1
        m.solid(tube([(0.9 * math.sin(a), 1.45, 0.9 * math.cos(a)), (1.5 * math.sin(a), 2.3, 1.5 * math.cos(a)), (1.2 * math.sin(a), 2.5, 1.2 * math.cos(a))], [0.11, 0.08, 0.05], 6), GILT, 0)
    for s in (-1, 1):
        x = 5.2 * s
        m.solid(move(lathe([(0.5, 0), (0.36, 0.7), (0.5, 0.8), (0, 0.86)], 10), (x, 0, 1.0)), PALE, 0, angle=30)
        m.solid(move(tube([(0, -0.3, 0), (0, 0.35, 0), (0, 0.36, 0), (0, 0.9, 0)], [0.14, 0.14, 0.19, 0.19], 8), (x, 1.15, 1.0), turn(-52, 30 * s)), GILT, 0, angle=40)
    out.append(m.finish(noise=0.06, reach=0.8, tint=(0.6, 0.66, 0.92)))

    m = Model("wind_gate")                         # a small ring of stone: stand in it and fly
    m.solid(lathe([(2.0, 0), (1.9, 0.1), (1.5, 0.13), (0, 0.13)], 24), light(PALE, 0.05), 0, angle=30)
    for i in range(8):
        a = math.tau * i / 8
        m.solid(move(blade([(0, 0.15, -0.34), (0, 0.15, 0.05), (0, 0.15, 0.42)], [0.0, 0.16, 0.0], None, 0.012, (0, 1, 0)), (1.15 * math.sin(a), 0, 1.15 * math.cos(a)), turn(0, math.degrees(a) + 62)), SKYBLUE, 0, glow=0.9, ao=False)
    for i in range(3):
        a = math.tau * i / 3 + math.pi
        x, z = 1.9 * math.sin(a), 1.9 * math.cos(a)
        m.solid(move(horn([(0, 0, 0), (0, 0.7, 0.12), (0, 1.3, -0.1), (0, 1.75, -0.5)], 0.24, 7), (x, 0, z), turn(0, math.degrees(a))), light(PALE, 0.15), 0, angle=40)
        m.solid(move(lathe([(0, -0.14), (0.11, 0), (0, 0.16)], 6), (x * 0.74, 1.72, z * 0.74)), SKYBLUE, 0, glow=1.0)
    out.append(m.finish(**AIRY))
    return out


# --- Batık Liman -------------------------------------------------------------------------------------------------------

def harbour():
    out = []
    m = Model("rock_harbour_0")                    # cargo under a net
    box(m, (-0.35, 0.42, -0.2), 0.84, turn(0, 12), SHIP, 1)
    box(m, (0.5, 0.33, -0.35), 0.66, turn(0, -20), light(SHIP, 0.1), 2)
    box(m, (-0.2, 1.1, -0.25), 0.52, turn(0, 35), light(SHIP, 0.06), 3)
    barrel(m, (0.35, 0, 0.5), 0.33, 0.85)
    barrel(m, (-0.5, 0.33, 0.62), 0.3, 0.8, turn(0, 30, 90), dark(SHIP, 0.1))
    for i in range(6):
        rope(m, (-0.85 + 0.3 * i, 0.9 - 0.1 * i, -0.66 + 0.1 * i), (-0.6 + 0.3 * i, 0.06, 0.86), -0.25, 0.022, col("8a9a84"))
    out.append(m.finish(**DAMP))
    m = Model("rock_harbour_1")                    # a rock the sea left here, grown over with coral
    boulder(m, (0, 0.3, 0), (0.92, 0.8, 0.86), WET, 11, WEED, 34, 0.5)
    boulder(m, (0.6, 0.1, 0.5), (0.4, 0.36, 0.38), WET, 12, WEED)
    for i in range(7):
        a = i * 2.4
        p = np.array((0.62 * math.sin(a), 0.45 + 0.1 * (i % 3), 0.62 * math.cos(a)))
        tone = (CORAL, col("e8a04a"), col("c85a9a"))[i % 3]
        for q in range(3):
            d = np.array((math.sin(a + q - 1), 0.9, math.cos(a + q - 1)))
            m.solid(tube([p, p + d * 0.22, p + d * 0.34 + (0.08 * (q - 1), 0.1, 0)], [0.07, 0.055, 0.03], 6), tone, 0, angle=60)
    out.append(m.finish(**DAMP))
    m = Model("rock_harbour_2")                    # an anchor between stones
    for i in range(6):
        boulder(m, (0.6 * math.sin(i * 1.05), 0.08, 0.6 * math.cos(i * 1.05)), (0.42, 0.34, 0.38), QUAY, 20 + i, WEED if i % 2 else None)
    R = turn(-10, 20, 12)
    at = np.array((0, 0.25, 0))
    m.solid(move(tube([(0, 0, 0), (0, 1.55, 0)], [0.1, 0.085], 7), at, R), IRON, 0)
    m.solid(move(tube(arc3(np.array((-0.72, 0.42, 0)), np.array((0.72, 0.42, 0)), (0, -0.55, 0), 9), [0.03, 0.08, 0.1, 0.11, 0.11, 0.11, 0.1, 0.08, 0.03], 7), at, R), IRON, 0, angle=60)
    m.solid(move(tube([(-0.45, 1.3, 0), (0.45, 1.3, 0)], 0.06, 6), at, R), dark(IRON, 0.2), 0)
    m.solid(move(ring_mesh(0.16, 0.045), at + R @ np.array((0, 1.7, 0)), R @ turn(90)), IRON, 0, angle=60)
    out.append(m.finish(**DAMP))
    m = Model("rock_harbour_3")                    # a rowing boat, keel up
    g = [[(x, 0.72 * math.sin(a) * (1 - abs(x / 1.25) ** 2.4) ** 0.6 + 0.1, 0.62 * math.cos(a) * (1 - abs(x / 1.25) ** 2.4)) for a in np.linspace(0, math.pi, 9)] for x in np.linspace(-1.2, 1.2, 9)]
    m.solid(move(sheet(g, 0.05), (0, 0.06, 0), turn(0, 28, 0)), lambda v: np.outer(0.8 + 0.3 * (np.sin(v[:, 1] * 24) > 0), col("4f7f88")), 0, angle=35)
    barrel(m, (-0.5, 0, 0.8), 0.24, 0.6)
    beam(m, (0.3, 0.06, 0.95), (1.1, 0.5, 0.1), 0.07, 0.05, SHIP)
    boulder(m, (0.75, 0.05, -0.7), (0.34, 0.28, 0.3), WET, 29, WEED)
    out.append(m.finish(**DAMP))

    m = Model("wall_harbour_0")
    for row in range(2):
        for i in range(6):
            x = (i - 2.5) * L / 6 + 0.4 * (row % 2) - 0.2
            if abs(x) < L / 2 - 0.4:
                block(m, (x, 0.26 + 0.46 * row, 0), (L / 6, 0.48, 0.8), QUAY, 30 + row * 7 + i, None, 0.06, 0.02)
    k = np.random.default_rng(3)
    for i in range(12):
        x = (k.uniform() - 0.5) * (L - 0.6)
        m.solid(blade([(x, 0.95, 0.42), (x + 0.03, 0.6, 0.48), (x, 0.2 + 0.2 * k.uniform(), 0.46)], [0.07, 0.09, 0.0], None, 0.01, (0, 0, 1)), WEED * (0.8 + 0.4 * k.uniform()), 0, angle=80, ao=False)
    out.append(m.finish(**DAMP))
    m = Model("wall_harbour_1")
    for i in range(5):
        x = (i - 2) * L / 4.2
        m.solid(move(lathe([(0.12, 0), (0.1, 0.95), (0.13, 1.0), (0, 1.06)], 7), (x, 0, 0)), dark(SHIP, 0.15), 0, angle=35)
    for y in (0.45, 0.85):
        beam(m, (-L / 2, y, 0.02), (L / 2, y + 0.04, 0.02), 0.07, 0.13, SHIP, int(y * 10))
    barrel(m, (-1.0, 0, 0.5), 0.28, 0.7)
    box(m, (1.5, 0.26, 0.46), 0.5, turn(0, 18), SHIP, 41)
    for i in range(7):
        rope(m, (1.9 + 0.2 * i, 0.9, 0.06), (2.0 + 0.2 * i, 0.1, 0.16), -0.08, 0.018, col("9aa88c"))
    out.append(m.finish(**DAMP))
    m = Model("post_harbour_0")                    # a mooring pole with a lantern
    m.solid(lathe([(0.3, -0.6), (0.27, 0.9), (0.24, 2.3), (0.28, 2.34), (0, 2.5)], 9), dark(SHIP, 0.1), 0, angle=35)
    for y in (0.55, 0.68, 0.81):
        m.solid(move(ring_mesh(0.29, 0.06), (0, y, 0)), col("b39a6a"), 0, angle=60)
    beam(m, (0, 2.05, 0), (0, 2.15, 0.75), 0.09, 0.09, SHIP)
    m.solid(move(lathe([(0.05, 0.34), (0.17, 0.28), (0.15, 0.0), (0, -0.04)], 8), (0, 1.66, 0.68)), LAMPLIT, 0, glow=1.0)
    m.solid(move(lathe([(0.2, 0), (0, 0.16)], 8), (0, 1.96, 0.68)), IRON, 0)
    out.append(m.finish(**DAMP))
    m = Model("post_harbour_1")                    # a bollard
    m.solid(lathe([(0.48, 0), (0.44, 0.16), (0.3, 0.24), (0.27, 0.7), (0.42, 0.86), (0.4, 1.0), (0, 1.08)], 12), IRON, 0, angle=35)
    for y in (0.34, 0.45, 0.56):
        m.solid(move(ring_mesh(0.33, 0.06), (0, y, 0)), col("b39a6a"), 0, angle=60)
    out.append(m.finish(**DAMP))

    m = Model("far_harbour_0")
    k = np.random.default_rng(50)
    for i in range(4):
        a = i * 2.4
        boulder(m, (0.9 * math.sin(a) * (i > 0), 0.2, 0.9 * math.cos(a) * (i > 0)), (1.3 - 0.2 * i, 1.7 - 0.35 * i, 1.1 - 0.15 * i), WET, 51 + i, WEED, 24, 0.6)
    m.solid(move(lathe([(2.3, 0), (2.0, 0.09), (1.3, 0.14)], 18), (0, 0.02, 0)), col("4f8f90"), 0, ao=False)
    out.append(m.finish(**DAMP))
    m = Model("far_harbour_1")                     # the ribs of a wreck
    for i in range(5):
        x = (i - 2) * 0.95
        for s in (-1, 1):
            m.solid(tube([(x, -0.5, 0.15 * s), (x + 0.05, 0.5, 1.0 * s), (x, 1.5 - 0.18 * abs(i - 2), 1.15 * s), (x - 0.03, 2.2 - 0.3 * abs(i - 2), 0.95 * s)], [0.15, 0.14, 0.11, 0.06], 5), dark(SHIP, 0.2), 0, angle=50)
    beam(m, (-2.7, 0.0, 0), (2.6, 0.25, 0), 0.3, 0.3, dark(SHIP, 0.3))
    for y in (0.7, 1.2):
        beam(m, (-1.9, y, 1.1), (1.0, y + 0.05, 1.18), 0.06, 0.26, SHIP, int(y * 9))
    m.solid(tube([(0.9, 0, 0), (1.5, 2.2, -0.2), (1.9, 3.5, -0.3)], [0.16, 0.12, 0.05], 6), SHIP, 0)
    out.append(m.finish(**DAMP))
    m = Model("far_harbour_2")                     # poles and a buoy
    for i in range(4):
        x, z = 0.9 * math.sin(i * 1.7), 0.9 * math.cos(i * 1.7)
        m.solid(move(lathe([(0.17, -0.8), (0.15, 1.4 + 0.35 * i), (0, 1.5 + 0.35 * i)], 7), (x, 0, z), turn(4 * i - 6, 0, 5 - 3 * i)), dark(SHIP, 0.15), 0, angle=35)
    m.solid(move(lathe([(0, -0.5), (0.55, -0.2), (0.6, 0.1), (0.3, 0.3), (0.16, 1.1), (0, 1.2)], 12), (-1.5, 0.1, 0.4), turn(8, 0, 10)), lambda v: np.where((np.sin(v[:, 1] * 8) > 0)[:, None], col("d8483a"), col("f0e8d8")), 0, angle=35)
    m.solid(move(lathe([(0, -0.1), (0.1, 0), (0, 0.12)], 6), (-1.72, 1.45, 0.55)), LAMPLIT, 0, glow=1.0)
    out.append(m.finish(**DAMP))

    m = Model("big_harbour_0")                     # a ship of the dead at anchor
    rows = []
    for x in np.linspace(-7, 7.5, 11):
        t = x / 7.5
        w = 2.0 * max(0.0, 1 - abs(t) ** 2.8) + 0.08
        y = 2.3 + 1.5 * t * t + (0.9 if x < -4.5 else 0)
        rows.append([(x, y, w), (x, 1.2, w * 1.05), (x, -0.5, w * 0.6), (x, -0.7, 0), (x, -0.5, -w * 0.6), (x, 1.2, -w * 1.05), (x, y, -w)])
    m.solid(sheet(rows, 0.2), lambda v: np.outer(0.72 + 0.3 * (np.sin(v[:, 1] * 7) > 0), col("4a4038")), 0, angle=35)
    m.solid(sheet([[(x, 2.0 + 1.2 * (x / 7.5) ** 2, 1.85 * max(0.0, 1 - abs(x / 7.5) ** 2.8) * s) for s in (-1, 0, 1)] for x in np.linspace(-6.6, 6.8, 9)], 0.1), SHIP, 0, angle=30)
    for i, (x, h) in enumerate(((-3.2, 8.6), (0.6, 10.2), (4.2, 8.0))):
        m.solid(tube([(x, 1.5, 0), (x + 0.1, h * 0.6, 0), (x + 0.15, h, 0)], [0.26, 0.2, 0.1], 7), dark(SHIP, 0.25), 0)
        for lev, (y, w) in enumerate(((h * 0.82, 1.9), (h * 0.52, 2.6))):
            beam(m, (x, y, -w), (x, y, w), 0.16, 0.16, dark(SHIP, 0.25))
            kk = np.random.default_rng(i * 3 + lev)
            tears = kk.uniform(0.5, 1.0, 9)
            s = [[(x + 0.5 * math.sin(t * 2.6), y - (h * 0.27) * t * (tears[q] if t > 0.9 else 1.0), (u * 2 - 1) * w * 0.94) for q, u in enumerate(np.linspace(0, 1, 9))] for t in np.linspace(0, 1, 6)]
            m.solid(sheet(s, 0.05), lambda v: np.outer(0.8 + 0.2 * np.sin(v[:, 2] * 5), col("7f9a94")), 0, angle=60, glow=0.05)
    for i in range(6):
        for s in (-1, 1):
            m.solid(move(chunk((0.42, 0.36, 0.1), 0.03), (-3.6 + 1.5 * i, 1.55, 2.03 * s)), col("6affd8"), 0, glow=0.8)
    beam(m, (6.8, 3.6, 0), (10.0, 5.2, 0), 0.2, 0.2, dark(SHIP, 0.2))
    out.append(m.finish(noise=0.06, reach=1.4, tint=(0.5, 0.66, 0.76)))
    m = Model("big_harbour_1")                     # something below the harbour is awake
    skin, pale = col("4a6f86"), col("d8a8a0")
    for i, (x, z, h, bend, r0) in enumerate(((0, 0, 8.5, 2.6, 1.05), (-3.6, 0.8, 6.0, -2.4, 0.8), (3.5, 0.6, 6.6, 2.2, 0.82), (-1.5, 2.2, 3.8, -1.6, 0.55), (1.9, 2.4, 3.4, 1.5, 0.5))):
        pts = []
        for t in np.linspace(0, 1, 11):
            curl = max(0.0, t - 0.62) * 7.5
            pts.append((x + bend * math.sin(t * 2.2) * 0.8 - math.copysign(1, bend) * (1 - math.cos(curl)) * 0.75, -0.8 + h * min(t, 0.72 + 0.28 * math.sin((t - 0.72) * 4) if t > 0.72 else t), z + 0.3 * math.sin(t * 5)))
        rad = [r0 * (1 - 0.86 * t) for t in np.linspace(0, 1, 11)]
        m.solid(tube(pts, rad, 10), lambda v, zz=z: np.where((v[:, 2] > zz + 0.22)[:, None], pale, skin), 0, angle=60)
        for q in range(1, 9):
            p = np.array(pts[q])
            for s in (-1, 1):
                m.solid(move(lathe([(0.0, 0.09), (rad[q] * 0.2, 0.06), (rad[q] * 0.3, 0.0)], 7), p + (rad[q] * 0.42 * s, 0, rad[q] * 0.86), ALONG_Z), light(pale, 0.3), 0, ao=False)
    m.solid(move(lathe([(4.9, 0), (4.3, 0.16), (2.8, 0.24)], 24, (1.15, 0.85)), (0, 0.02, 0.9)), col("4f8f90"), 0, ao=False)
    out.append(m.finish(noise=0.06, reach=1.2, tint=(0.5, 0.56, 0.8)))

    def add(name, make, **kw):
        d = Model(name)
        make(d)
        kw.setdefault("noise", 0.05)
        out.append(d.finish(floor=False, **kw))

    def shells(d):
        for i in range(4):
            a, r = i * 2.4, 0.08 + 0.05 * i
            tone = (col("f0dcc8"), col("e8a890"), col("c8d8e0"))[i % 3]
            for q in range(5):
                d.solid(move(blade([(0, 0.01, 0), (0, 0.035, 0.05), (0, 0.012, 0.1)], [0.008, 0.018, 0.012], None, 0.008, (0, 1, 0)), (math.sin(a) * r, 0.0, math.cos(a) * r), turn(0, 90 * i + 22 * (q - 2))), tone, 0, angle=70, ao=False)

    def starfish(d):
        for i in range(5):
            d.solid(move(blade([(0, 0.03, 0), (0, 0.045, 0.1), (0, 0.01, 0.22)], [0.05, 0.05, 0.0], None, 0.025, (0, 1, 0)), (0, 0, 0), turn(0, 72 * i + 10)), col("f08a4a"), 0, angle=60)
        shells(d)

    def crab_pot(d):
        d.solid(move(lathe([(0.24, 0), (0.24, 0.2), (0.16, 0.28), (0.15, 0.28), (0.22, 0.2), (0.22, 0.0)], 10), (0, 0.01, 0)), col("8a7a58"), 0, angle=30)
        for i in range(5):
            rope(d, (0.24 * math.sin(i * 1.26), 0.05, 0.24 * math.cos(i * 1.26)), (-0.16 * math.sin(i * 1.26), 0.28, -0.16 * math.cos(i * 1.26)), -0.06, 0.012)

    def coil(d):
        for i in range(3):
            d.solid(move(ring_mesh(0.22 - 0.02 * i, 0.035), (0, 0.035 + 0.06 * i, 0)), col("b39a6a") * (1 - 0.06 * i), 0, angle=60)
        rope(d, (0.2, 0.03, 0.05), (0.5, 0.03, 0.3), 0.0, 0.03)
    add("decor_harbour_0", lambda d: [tuft(d, (0, 0, 0), 8, 0.3, WEED, 1, 0.026, 0.8, col("7fb07a")), tuft(d, (0.14, 0, 0.1), 6, 0.2, WEED, 2, 0.022, 0.9)], ground=0.95)
    add("decor_harbour_1", lambda d: [boulder(d, (0.22 * i - 0.2, 0.02, 0.14 * (i % 2)), (0.16 - 0.03 * i, 0.11 - 0.02 * i, 0.14), QUAY, 5 + i) for i in range(3)])
    add("decor_harbour_2", shells)
    add("decor_harbour_3", starfish)
    add("decor_harbour_4", crab_pot)
    add("decor_harbour_5", coil)

    m = Model("site_harbour_0")                    # the lighthouse
    for i in range(7):
        r0, r1 = 2.25 - 0.17 * i, 2.1 - 0.17 * i
        m.solid(move(lathe([(r0, 0), (r1, 1.05)], 18), (0, 1.05 * i, 0)), col("e8e2d4") if i % 2 == 0 else col("b8443a"), 0, angle=40)
    m.solid(lathe([(2.7, 0), (2.5, 0.35), (2.2, 0.4)], 18), QUAY, 0, angle=30)
    m.solid(move(lathe([(1.0, 0), (1.55, 0.25), (1.55, 0.4), (0, 0.4)], 18), (0, 7.3, 0)), QUAY, 0, angle=30)
    for i in range(12):
        a = math.tau * i / 12
        m.solid(tube([(1.42 * math.sin(a), 7.7, 1.42 * math.cos(a)), (1.42 * math.sin(a), 8.2, 1.42 * math.cos(a))], 0.035, 4), IRON, 0)
    m.solid(move(ring_mesh(1.42, 0.045, 24), (0, 8.2, 0)), IRON, 0, angle=60)
    m.solid(move(lathe([(0.8, 0), (0.85, 1.3), (0, 1.3)], 10), (0, 7.7, 0)), LAMPLIT, 0, angle=20, glow=1.0)
    m.solid(move(lathe([(1.15, 0), (0.6, 0.7), (0.12, 1.1), (0, 1.6)], 12), (0, 8.95, 0)), col("3f6a78"), 0, angle=35)
    m.solid(move(chunk((1.0, 1.7, 0.2), 0.05), (0, 0.95, 2.1), turn(-9)), dark(SHIP, 0.1), 0)
    for y, a in ((2.9, 0.4), (4.4, -0.5), (5.7, 0.3)):
        r0 = 2.25 - 0.16 * y
        m.solid(move(chunk((0.4, 0.62, 0.12), 0.03), (r0 * math.sin(a), y, r0 * math.cos(a)), turn(-9, math.degrees(a))), LAMPLIT, 0, glow=0.8)
    for i in range(5):
        boulder(m, (2.7 * math.sin(i * 1.3 + 2), 0.02, 2.7 * math.cos(i * 1.3 + 2)), (0.5, 0.32, 0.42), WET, 60 + i, WEED)
    out.append(m.finish(noise=0.05, reach=1.0, tint=(0.5, 0.66, 0.76)))

    m = Model("site_harbour_1")                    # a galleon sunk to its deck, lying north and south
    rows = []
    for z in np.linspace(-7.2, 6.6, 11):
        t = (z + 0.3) / 7.0
        w = 1.5 * max(0.0, 1 - abs(t) ** 2.6) + 0.06
        y = 0.9 + 0.9 * t * t + (0.7 if z < -4.6 else 0)
        rows.append([(-w, y, z), (-w * 1.05, 0.3, z), (-w, -0.1, z), (0, -0.1, z), (w, -0.1, z), (w * 1.05, 0.3, z), (w, y, z)])
    m.solid(move(sheet(rows, 0.14), (0, 0, 0), turn(0, 0, 5)), lambda v: np.outer(0.75 + 0.32 * (np.sin(v[:, 1] * 11) > 0), SHIP), 0, angle=35)
    for i, z in enumerate((-5.2, -3.4, -1.6, 0.2, 2.0, 3.8)):
        beam(m, (-1.3, 0.75 + 0.1 * (i % 2), z), (1.3, 0.85, z + 0.1), 0.5, 0.08, light(SHIP, 0.12), 70 + i)
    m.solid(tube([(0, 0.2, -2.0), (0.3, 2.2, -1.9), (1.0, 4.0, -1.5)], [0.24, 0.19, 0.12], 8), dark(SHIP, 0.1), 0)
    beam(m, (-1.3, 2.7, -2.1), (2.1, 3.1, -1.4), 0.13, 0.13, dark(SHIP, 0.1))
    sail = [[(-1.2 + 3.2 * u, 2.72 + 0.38 * u - 1.7 * t * (0.6 + 0.4 * math.sin(u * 11) ** 2 if t > 0.9 else 1.0), -2.05 + 0.65 * u + 0.35 * math.sin(t * 2.6)) for u in np.linspace(0, 1, 9)] for t in np.linspace(0, 1, 6)]
    m.solid(sheet(sail, 0.03), lambda v: np.outer(0.85 + 0.2 * np.sin(v[:, 0] * 5), SAIL), 0, angle=60)
    m.solid(tube([(0, 0.2, 2.6), (-0.3, 1.5, 2.8), (-0.5, 2.0, 2.9)], [0.2, 0.17, 0.1], 8), dark(SHIP, 0.1), 0)
    block(m, (0, 1.35, -5.9), (2.0, 1.1, 1.5), SHIP, 78, turn(0, 0, 5), 0.06, 0.0)
    for x in (-0.55, 0.55):
        m.solid(move(chunk((0.5, 0.45, 0.08), 0.03), (x, 1.45, -5.12), turn(0, 0, 5)), col("6affd8"), 0, glow=0.8)
    for s in (-1, 1):
        for i in range(4):
            x, z = 1.7 * s, -3.4 + 2.2 * i
            boulder(m, (x, 0.0, z), (0.42, 0.28, 0.5), WET, 80 + i, WEED)
            tuft(m, (x * 1.15, 0, z + 0.7), 6, 0.45, WEED, 90 + i, 0.03, 0.6)
    m.solid(move(chunk((0.72, 0.42, 0.46), 0.05), (0.2, 1.05, 1.0), turn(0, 24, 5)), dark(SHIP, 0.2), 0)
    m.solid(move(lathe([(0, 0.1), (0.2, 0.05), (0.27, 0)], 9), (0.2, 1.24, 1.0)), GOLD, 0, glow=0.5)
    out.append(m.finish(noise=0.06, reach=0.9, tint=(0.5, 0.66, 0.76)))

    m = Model("site_harbour_2")                    # the fish market
    k = np.random.default_rng(95)
    for no, (x, z, spin, tones) in enumerate(((-4.4, -3.0, 8, (col("3f8fa0"), col("f0e8d8"))), (4.2, -2.6, -10, (col("d8683a"), col("f0e8d8"))), (-3.6, 3.6, 14, (col("3a6a9a"), col("e8d8a8"))))):
        R = turn(0, spin)
        c = np.array((x, 0, z))
        w, d = (1.45, 0.95) if no < 2 else (1.15, 0.8)
        for sx in (-1, 1):
            for sz in (-1, 1):
                p = c + R @ np.array((sx * w, 0, sz * d))
                m.solid(move(lathe([(0.07, 0), (0.06, 2.0 + 0.35 * (sz < 0)), (0, 2.1 + 0.35 * (sz < 0))], 6), p), SHIP, 0, angle=35)
        g = [[c + R @ np.array(((u * 2 - 1) * w * 1.15, 2.45 - 0.45 * t - 0.1 * math.sin(u * math.pi), (t * 2 - 1) * d * 1.25)) for u in np.linspace(0, 1, 9)] for t in np.linspace(0, 1, 4)]
        ax = R @ np.array((1.0, 0, 0))
        m.solid(sheet(g, 0.03), lambda v, cc=c, a=ax, tt=tones: np.where((np.sin(((v - cc) @ a) * 6.5) > 0)[:, None], tt[0], tt[1]), 0, angle=60)
        m.solid(move(chunk((w * 1.9, 0.72, d * 1.1), 0.04), c + (0, 0.38, 0), R), SHIP, 0, angle=25)
        for i in range(7):
            p = c + R @ np.array(((i - 3) * w * 0.26, 0.8, 0.15 * (-1) ** i))
            tone = (col("a8c8d4"), col("e8907a"), col("c8d0b8"))[i % 3]
            m.solid(move(blade([(0, 0, -0.2), (0, 0.03, 0.0), (0, 0.0, 0.14), (0, 0, 0.24)], [0.02, 0.07, 0.03, 0.06], None, 0.04, (0, 1, 0)), p, turn(0, spin + 20 * k.normal())), tone, 0, angle=50)
    barrel(m, (4.4, 0, 3.6), 0.38, 0.95)
    barrel(m, (5.0, 0, 4.2), 0.32, 0.8)
    box(m, (4.3, 0.3, 4.4), 0.6, turn(0, 20), SHIP, 96)
    for x, z in ((-1.6, 0.8), (1.5, 1.6), (0.2, -1.6), (2.4, 4.8)):
        coil(m) if False else m.solid(move(chunk((0.5, 0.06, 0.34), 0.02), (x, 0.04, z), turn(0, 60 * x)), dark(SHIP, 0.1), 0)
    out.append(m.finish(noise=0.06, reach=0.8, tint=(0.5, 0.66, 0.76)))

    m = Model("site_harbour_3")                    # a great anchor on a base, for those who did not come back
    m.solid(lathe([(1.85, 0), (1.75, 0.3), (1.35, 0.36), (1.25, 0.7), (0, 0.7)], 16), QUAY, 0, angle=25)
    R = turn(0, 0, 9)
    at = np.array((0, 0.65, 0))
    m.solid(move(tube([(0, 0, 0), (0, 3.5, 0)], [0.24, 0.19], 8), at, R), IRON, 0)
    m.solid(move(tube(arc3(np.array((-1.55, 1.1, 0)), np.array((1.55, 1.1, 0)), (0, -1.15, 0), 11), [0.05, 0.14, 0.2, 0.24, 0.26, 0.27, 0.26, 0.24, 0.2, 0.14, 0.05], 8), at, R), IRON, 0, angle=60)
    for s in (-1, 1):
        m.solid(move(blade([(1.2 * s, 0.9, 0), (1.55 * s, 1.15, 0), (1.45 * s, 1.55, 0)], [0.28, 0.24, 0.0], None, 0.08, (0, 0, 1)), at, R), IRON, 0, angle=25)
    m.solid(move(tube([(-1.0, 2.95, 0), (1.0, 2.95, 0)], 0.14, 7), at, R), dark(IRON, 0.25), 0)
    m.solid(move(ring_mesh(0.36, 0.09), at + R @ np.array((0, 3.85, 0)), R @ turn(90)), IRON, 0, angle=60)
    rope(m, (0.3, 3.0, 0.2), (5.6, 1.0, 2.2), 0.9, 0.07)
    rope(m, (-0.5, 3.2, 0.2), (-5.6, 1.0, 2.2), 0.9, 0.07)
    for s in (-1, 1):
        m.solid(move(lathe([(0.66, 0), (0.6, 0.2), (0.4, 0.3), (0.35, 0.8), (0.52, 0.98), (0, 1.1)], 12), (5.6 * s, 0, 2.2)), IRON, 0, angle=35)
    for i in range(14):
        a = math.tau * i / 14
        if abs(math.sin(a)) < 0.96:
            candle(m, (1.5 * math.sin(a), 0.34, 1.5 * math.cos(a)), 0.14 + 0.05 * (i % 3), 0.05)
    out.append(m.finish(noise=0.06, reach=0.8, tint=(0.5, 0.66, 0.76)))
    return out


def ring_mesh(big, small, seg=14):
    """A torus around +Y as a plain mesh."""
    v, f, q = [], [], 6
    for i in range(seg):
        a = math.tau * i / seg
        for j in range(q):
            b = math.tau * j / q
            r = big + small * math.cos(b)
            v.append((math.sin(a) * r, small * math.sin(b), math.cos(a) * r))
    for i in range(seg):
        for j in range(q):
            f.append((i * q + j, ((i + 1) % seg) * q + j, ((i + 1) % seg) * q + (j + 1) % q, i * q + (j + 1) % q))
    return np.array(v, float), f


ALL = [isles, harbour]

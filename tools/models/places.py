"""What the four maps are built from. Rocks stand for a circle of radius 1 that nobody walks through (Terrain), so they
fill it; everything called decor_* is stepped over and stays low. Walls are 8.6 m long and run along X."""
from sculpt import *
from monsters import ease, horn, arc3, skull, BONE, IRON, WOOD, GOLD

MARBLE, SAND, FROST, BASALT = col("c9c2b2"), col("cf9f68"), col("8fa9c4"), col("4c4850")
MOSS, LEAF, SNOW, ICE = col("6a7544"), col("5b8038"), col("eef5fb"), col("86d2f2")
STEP = 8.6


def block(m, at, size, tone, seed=0, spin=None, bevel=0.05, jitter=0.03):
    k = np.random.default_rng(seed)
    m.solid(move(chunk(size, bevel, 1.0 - 0.06 * k.uniform(), 1, jitter, seed), at, spin), np.asarray(tone) * (0.88 + 0.2 * k.uniform()), 0, angle=25)


def boulder(m, at, size, tone, seed=0, cap=None, points=26, cap_at=0.45, glow=0.0):
    """A cut stone: the hull of points on a squashed ball. `cap` colours what looks up (moss, snow)."""
    k = np.random.default_rng(seed)
    p = k.normal(size=(points, 3))
    p /= np.linalg.norm(p, axis=1, keepdims=True)
    p *= (0.86 + 0.22 * k.uniform(size=(points, 1)))
    p[:, 1] = np.maximum(p[:, 1], -0.35)
    v, f = move(hull(p * np.asarray(size)), at, turn(0, 360 * k.uniform()))
    vv, n, src, tris = [x for x in __import__("sculpt")._corner_normals(v, f, 12)]
    c = np.tile(np.asarray(tone, float) * (0.9 + 0.18 * k.uniform()), (len(vv), 1))
    c *= (0.94 + 0.12 * k.uniform(size=(len(vv), 1)))
    if cap is not None:
        t = ease(cap_at, cap_at + 0.25, n[:, 1])[:, None]
        c = c * (1 - t) + np.asarray(cap) * t
    m._add(vv, n, c, (0, 0, 0, 0), (1, 0, 0, 0), tris, glow, True)


def column(m, at, r, h, tone, flutes=10, broken=0.0, seed=0, spin=None, moss=None):
    k = np.random.default_rng(seed)
    seg = flutes * 2
    v, f = [], []
    for row, (y, s) in enumerate(((0, 1.0), (h * 0.5, 0.96), (h, 0.92))):
        for i in range(seg):
            a = math.tau * i / seg
            rr = r * s * (1.0 if i % 2 == 0 else 0.86)
            v.append((math.sin(a) * rr, y + (broken * (0.5 * math.sin(a + 1) + 0.6 * k.uniform() - 0.6) if row == 2 else 0), math.cos(a) * rr))
    for row in range(2):
        for i in range(seg):
            j = (i + 1) % seg
            f.append((row * seg + i, row * seg + j, (row + 1) * seg + j, (row + 1) * seg + i))
    top = len(v)
    v.append((0, h - broken * 0.35, 0))
    for i in range(seg):
        f.append((2 * seg + i, 2 * seg + (i + 1) % seg, top))
    f.append(tuple(reversed(range(seg))))
    v = np.array(v)

    def tone_of(q):
        c = np.tile(np.asarray(tone, float), (len(q), 1))
        if moss is not None:
            low = ease(at[1] + h * 0.35, at[1], q[:, 1])[:, None] * 0.6
            c = c * (1 - low) + np.asarray(moss) * low
        return c
    m.solid(move((v, f), at, spin), tone_of, 0, angle=24)


def tuft(m, at, n, tall, tone, seed=0, wide=0.02, lean=0.5, tip=None, thick=0.004):
    """Blades of grass that fan out."""
    k = np.random.default_rng(seed)
    for i in range(n):
        a = math.tau * (i + 0.6 * k.uniform()) / n
        h = tall * (0.65 + 0.5 * k.uniform())
        out = np.array((math.sin(a), 0, math.cos(a)))
        far = lean * h * (0.4 + 0.8 * k.uniform())
        root = np.asarray(at) + out * 0.05 * k.uniform()
        pts = [root, root + out * far * 0.3 + (0, h * 0.55, 0), root + out * far + (0, h, 0)]
        c0, c1 = dark(tone, 0.35), np.asarray(light(tone, 0.12) if tip is None else tip)
        m.solid(blade(pts, [wide, wide * 0.9, 0], None, thick, out + (0, 0.35, 0)), lambda v, y0=root[1], hh=h: c0 + (c1 - c0) * np.clip((v[:, 1:2] - y0) / hh, 0, 1), 0, angle=80, ao=False)


def ivy(m, points, seed=0, size=0.09, tone=LEAF):
    """Leaves strewn along a path."""
    k = np.random.default_rng(seed)
    for p in points:
        for i in range(3):
            q = np.asarray(p) + k.normal(size=3) * 0.07
            s = size * (0.7 + 0.7 * k.uniform())
            m.solid(move(blade([(0, 0, 0), (0, 0.5 * s, s * 0.6), (0, 0.1 * s, s * 1.5)], [0.02, s * 0.6, 0], None, 0.008, (0, 1, 0)), q, turn(-20 + 60 * k.uniform(), 360 * k.uniform())), np.asarray(tone) * (0.75 + 0.5 * k.uniform()), 0, angle=80, ao=False)


# --- rocks ------------------------------------------------------------------------------------------------------------

def leaves(m, balls, count, size, tone, seed=0):
    """Leaves standing off a crown made of balls [(centre, radius), ...]: lighter on top, each its own shade."""
    k = np.random.default_rng(seed)
    v, n, c, tris = [], [], [], []
    at = np.array([b[0] for b in balls], float)
    far = np.array([np.broadcast_to(np.asarray(b[1], float), 3) for b in balls])
    share = (far.prod(axis=1) ** (2 / 3))
    for i in range(count * 3):
        if len(v) >= count * 4:
            break
        j = k.choice(len(balls), p=share / share.sum())
        d = k.normal(size=3)
        d[1] = abs(d[1]) * 0.95 - 0.12
        d /= np.linalg.norm(d)
        p = at[j] + d * far[j]
        if min(np.linalg.norm((p - at[q]) / far[q]) for q in range(len(balls)) if q != j) < 0.97:
            continue                                         # inside another part of the crown
        out = d + np.array((0, 0.25, 0)) + 0.35 * k.normal(size=3)
        out /= np.linalg.norm(out)
        side = np.cross(out, k.normal(size=3))
        side /= np.linalg.norm(side)
        along = np.cross(side, out) - 0.45 * d * np.array((1, 0, 1)) - np.array((0, 0.35, 0))
        along /= np.linalg.norm(along)
        s = size * (0.75 + 0.6 * k.uniform())
        o = len(v)
        lift = p + d * 0.03
        v += [lift - along * s * 0.5, lift + side * s * 0.34 + d * 0.05, lift + along * s * 0.62 + d * 0.02, lift - side * s * 0.34 + d * 0.05]
        shade = np.asarray(tone) * (0.74 + 0.3 * max(d[1], 0) + 0.3 * k.uniform())
        c += [shade * 0.8, shade, light(shade, 0.12), shade]
        soft = d * 0.75 + np.array((0, 0.45, 0)) + 0.2 * out
        n += [soft / np.linalg.norm(soft)] * 4
        for t in ((0, 1, 2), (0, 2, 3)):
            q = [np.asarray(v[o + x]) for x in t]
            tris.append(tuple(o + x for x in (t if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), d) > 0 else (t[0], t[2], t[1]))))
    m._add(np.array(v), np.array(n), np.array(c), (0, 0, 0, 0), (1, 0, 0, 0), tris, 0.0, False)


def rocks():
    out = []
    # Kadim Avlu
    m = Model("rock_court_0")                      # broken column on its base, the rest of it lying around
    block(m, (0, 0.16, 0), (1.75, 0.32, 1.75), MARBLE, 1, turn(0, 8), 0.07)
    block(m, (0, 0.4, 0), (1.4, 0.2, 1.4), MARBLE, 2, turn(0, 8), 0.05)
    column(m, (0, 0.48, 0), 0.52, 1.75, light(MARBLE, 0.15), 10, 0.5, 3, None, MOSS)
    block(m, (0.62, 0.45, 0.62), (0.5, 0.42, 0.44), MARBLE, 4, turn(20, 40, 14))
    column(m, (-0.95, 0.24, 0.55), 0.26, 0.7, MARBLE, 8, 0.2, 5, turn(0, 60, 90))
    ivy(m, [(0.46 * math.sin(a * 0.9), 0.55 + 0.17 * a, 0.5 * math.cos(a * 0.9)) for a in range(8)], 2)
    out.append(m.finish(noise=0.08))
    m = Model("rock_court_1")                      # a heap of cut stone, green on top
    k = np.random.default_rng(12)
    for i in range(9):
        a, r = i * 2.4, 0.62 * math.sqrt(i / 9)
        block(m, (math.sin(a) * r, 0.24 + 0.5 * (1 - r / 0.62) * (i % 3) * 0.6, math.cos(a) * r), (0.62 + 0.3 * k.uniform(), 0.46, 0.5 + 0.2 * k.uniform()), MARBLE, 20 + i, turn(16 * k.uniform() - 8, 360 * k.uniform(), 20 * k.uniform() - 10), 0.06, 0.04)
    boulder(m, (0.1, 0.62, 0), (0.62, 0.42, 0.56), MARBLE, 31, MOSS, cap_at=0.5)
    tuft(m, (0.7, 0.05, 0.5), 9, 0.42, LEAF, 1)
    tuft(m, (-0.72, 0.05, 0.35), 8, 0.36, LEAF, 2)
    out.append(m.finish(noise=0.08))
    m = Model("rock_court_2")                      # the corner of a fallen building
    for i in range(4):
        for side in range(2):
            for n in range(3 - (i + side) // 2 if i < 3 else 1):
                x = -0.72 + 0.48 * n + 0.2 * (i % 2)
                at = (x, 0.2 + 0.38 * i, -0.68) if side == 0 else (-0.72, 0.2 + 0.38 * i, -0.24 + 0.48 * n)
                block(m, at, (0.5, 0.38, 0.36) if side == 0 else (0.36, 0.38, 0.5), MARBLE, 40 + i * 7 + n + side * 3, None, 0.04, 0.02)
    boulder(m, (0.35, 0.2, 0.3), (0.62, 0.42, 0.55), dark(MARBLE, 0.08), 51, MOSS)
    block(m, (0.55, 0.18, -0.35), (0.6, 0.34, 0.44), MARBLE, 52, turn(0, 30, 6))
    ivy(m, [(-0.7 + 0.13 * i, 1.5 - 0.16 * i, -0.48) for i in range(9)] + [(-0.52, 1.3 - 0.15 * i, -0.4 + 0.1 * i) for i in range(8)], 4)
    tuft(m, (0.05, 0.0, 0.86), 8, 0.4, LEAF, 5)
    out.append(m.finish(noise=0.08))
    # Kızıl Çöl
    for no, (seed, parts) in enumerate(((60, 4), (70, 3))):
        m = Model("rock_desert_%d" % no)           # sandstone worn into layers by the wind
        k = np.random.default_rng(seed)
        for i in range(parts):
            a = i * 2.1 + k.uniform()
            r = 0.0 if i == 0 else 0.55
            h = (1.7, 0.95, 0.7, 0.5)[i]
            prims = []
            rad = (0.66, 0.42, 0.36, 0.3)[i]
            for q in range(5):
                y = h * q / 5
                prims.append(ball((math.sin(a) * r + 0.05 * k.normal(), y, math.cos(a) * r + 0.05 * k.normal()), (rad * (1.0 - 0.09 * q + 0.12 * (q % 2)), h * 0.16, rad * (0.95 - 0.09 * q + 0.12 * (q % 2))), None, mix(SAND, col("a9623c"), 0.75 * (q % 2))))
            m.blob(prims, SAND, 0, k=0.1, voxel=0.05, tris=420 if i == 0 else 160, blend=0.05)
        boulder(m, (0.7, 0.05, 0.55), (0.32, 0.26, 0.3), SAND, seed + 3)
        boulder(m, (-0.6, 0.02, 0.7), (0.24, 0.2, 0.26), SAND, seed + 4)
        out.append(m.finish(noise=0.06, tint=(0.78, 0.6, 0.62)))
    m = Model("rock_desert_2")                     # cacti between stones
    green = col("6a8f3c")
    for i, (x, z, r, h) in enumerate(((0.0, 0.0, 0.25, 1.9), (0.5, 0.35, 0.17, 1.0), (-0.45, 0.4, 0.15, 0.75))):
        prims = [cap((x, 0, z), (x, h, z), r, r * 0.88)]
        if i == 0:
            prims += [cap((x, 0.9, z), (x + 0.5, 1.0, z), 0.13), cap((x + 0.5, 1.0, z), (x + 0.54, 1.5, z), 0.14, 0.12), cap((x, 0.65, z), (x - 0.46, 0.72, z), 0.12), cap((x - 0.46, 0.72, z), (x - 0.5, 1.15, z), 0.13, 0.11)]
        m.blob(prims, green, 0, k=0.05, voxel=0.035, tris=420 if i == 0 else 120)
        m.solid(move(lathe([(0.0, -0.02), (0.08, 0.02), (0.1, 0.09), (0, 0.05)], 6), (x, h + r * 0.8, z)), col("e85a78"), 0, angle=20)
    for i in range(5):
        a = i * 1.26
        boulder(m, (math.sin(a) * 0.68, 0.05, math.cos(a) * 0.68), (0.36, 0.28, 0.34), SAND, 80 + i)
    out.append(m.finish(noise=0.06, tint=(0.78, 0.6, 0.62)))
    m = Model("rock_desert_3")                     # the skull of something that was very large
    skull(m, col("eadfc2"), 3.6, (0, 0.5 - m.at[HEAD][1], -0.1), eye=col("3a2a20"), jaw=False, tris=700, glow=0.0, socket=col("4a3428"))
    for side in (-1, 1):
        m.solid(horn([(0.5 * side, 0.85, -0.1), (0.85 * side, 1.05, 0.05), (1.02 * side, 1.0, 0.4), (0.92 * side, 0.85, 0.75)], 0.17, 8), col("cbb891"), 0, angle=60)
    m.blob([ball((0, -0.12, 0.1), (1.0, 0.26, 0.95)), ball((0.4, -0.05, -0.5), (0.5, 0.24, 0.42))], light(SAND, 0.18), 0, k=0.2, voxel=0.06, tris=220)
    out.append(m.finish(noise=0.06, tint=(0.78, 0.6, 0.62)))
    # Buz Mahzeni
    for no, seed in enumerate((90, 100)):
        m = Model("rock_vault_%d" % no)            # ice bursting out of the floor
        k = np.random.default_rng(seed)
        for i in range(9):
            a, r = i * 2.4, 0.2 + 0.5 * math.sqrt(i / 9)
            tall = (2.1 - 0.17 * i) * (0.85 + 0.3 * k.uniform())
            lean = turn(math.degrees(0.55 * r) * math.cos(a), 0, -math.degrees(0.55 * r) * math.sin(a))
            w = 0.27 - 0.012 * i
            m.solid(move(lathe([(w * 0.9, 0), (w, tall * 0.55), (w * 0.62, tall * 0.8), (0, tall)], 6), (math.sin(a) * r, -0.05, math.cos(a) * r), lean),
                    lambda v, t=tall: mix(np.tile(col("3f7fb8"), (len(v), 1)), np.tile(col("c8f4ff"), (len(v), 1)), np.clip(v[:, 1:2] / t, 0, 1) ** 1.3), 0, angle=10, glow=0.12)
        for i in range(6):
            a = i * 1.05 + 0.4
            boulder(m, (math.sin(a) * 0.74, 0.02, math.cos(a) * 0.74), (0.34, 0.24, 0.32), FROST, seed + 5 + i, SNOW, cap_at=0.2)
        out.append(m.finish(noise=0.05, tint=(0.55, 0.66, 0.95)))
    m = Model("rock_vault_2")                      # a broken pillar with a cap of snow
    block(m, (0, 0.2, 0), (1.7, 0.4, 1.7), FROST, 110, turn(0, 20), 0.07)
    column(m, (0, 0.38, 0), 0.55, 1.5, FROST, 8, 0.4, 111)
    m.blob([ball((0, 1.72, 0), (0.56, 0.17, 0.56)), ball((0.3, 1.66, 0.2), (0.28, 0.14, 0.26)), ball((0.62, 0.42, 0.55), (0.3, 0.12, 0.26)), ball((-0.62, 0.42, -0.4), (0.3, 0.13, 0.4))], SNOW, 0, k=0.12, voxel=0.045, tris=300)
    for i in range(9):
        a = i * 0.7
        m.solid(move(horn([(0, 0, 0), (0, -0.2, 0.01), (0, -0.34 - 0.12 * (i % 3), 0)], 0.055, 5), (math.sin(a) * 0.52, 1.66, math.cos(a) * 0.52)), ICE, 0, angle=15, glow=0.15)
    boulder(m, (0.75, 0.1, -0.5), (0.36, 0.3, 0.3), FROST, 112, SNOW, cap_at=0.2)
    out.append(m.finish(noise=0.05, tint=(0.55, 0.66, 0.95)))
    m = Model("rock_vault_3")                      # a snowed-in boulder
    boulder(m, (0, 0.35, 0), (0.95, 1.0, 0.9), FROST, 120, SNOW, 40, 0.35)
    boulder(m, (0.62, 0.1, 0.55), (0.42, 0.4, 0.4), FROST, 121, SNOW, cap_at=0.25)
    boulder(m, (-0.7, 0.05, 0.45), (0.34, 0.3, 0.36), FROST, 122, SNOW, cap_at=0.25)
    for i in range(3):
        m.solid(move(lathe([(0.12, 0), (0.13, 0.4), (0, 0.75 - 0.12 * i)], 6), (-0.45 + 0.42 * i, 0, -0.75), turn(-18, 0, 14 - 14 * i)), ICE, 0, angle=10, glow=0.2)
    out.append(m.finish(noise=0.05, tint=(0.55, 0.66, 0.95)))
    # Kül Kalesi
    ember = col("ff6a1e")
    for no, seed in enumerate((130, 140)):
        m = Model("rock_keep_%d" % no)             # basalt columns standing in embers
        k = np.random.default_rng(seed)
        spots = [(0, 0)] + [(math.sin(i * 1.047) * 0.52, math.cos(i * 1.047) * 0.52) for i in range(6)] + [(math.sin(i * 0.7 + 0.4) * 0.86, math.cos(i * 0.7 + 0.4) * 0.86) for i in range(9)]
        for i, (x, z) in enumerate(spots):
            h = (1.9 if i == 0 else 1.35 if i < 7 else 0.55) * (0.65 + 0.6 * k.uniform())
            r = 0.3 if i < 7 else 0.2
            m.solid(move(lathe([(r, 0), (r, h - 0.05), (r * 0.82, h)], 6, start=30), (x, 0, z), turn(4 * k.normal(), 0, 4 * k.normal())), BASALT * (0.8 + 0.4 * k.uniform()), 0, angle=20)
        m.solid(move(lathe([(0, 0.075), (0.7, 0.07), (1.06, 0.0)], 14), (0, 0, 0)), ember, 0, glow=0.9)
        out.append(m.finish(noise=0.05, tint=(0.8, 0.5, 0.5)))
    m = Model("rock_keep_2")                       # what is left of a tower, still burning
    for ring_ in range(4):
        for i in range(8 if ring_ < 2 else 6 - ring_):
            a = math.tau * (i + 0.5 * (ring_ % 2)) / 8
            block(m, (math.sin(a) * 0.74, 0.2 + 0.38 * ring_, math.cos(a) * 0.74), (0.56, 0.38, 0.36), BASALT, 150 + ring_ * 9 + i, turn(0, math.degrees(a)), 0.04, 0.02)
    m.solid(move(lathe([(0, 0.5), (0.5, 0.42), (0.6, 0.2)], 10), (0, 0.1, 0)), ember, 0, glow=1.0)
    for i in range(5):
        m.solid(move(horn([(0, 0, 0), (0.03, 0.35, 0), (-0.02, 0.8 - 0.1 * i, 0.03)], 0.14, 5), (0.26 * math.sin(i * 1.3), 0.5, 0.26 * math.cos(i * 1.3)), turn(0, 50 * i)), mix(ember, col("ffd24a"), 0.25 * (i % 3)), 0, angle=60, glow=1.0)
    out.append(m.finish(noise=0.05, tint=(0.8, 0.5, 0.5)))
    m = Model("rock_keep_3")                       # obsidian thorns
    for i in range(8):
        a, r = i * 2.4, 0.18 + 0.52 * math.sqrt(i / 8)
        tall = 2.0 - 0.18 * i
        lean = turn(30 * r * math.cos(a), 0, -30 * r * math.sin(a))
        m.solid(move(lathe([(0.3 - 0.015 * i, 0), (0.2, tall * 0.5), (0, tall)], 5), (math.sin(a) * r, 0, math.cos(a) * r), lean), lambda v: mix(np.tile(col("ff5a1e"), (len(v), 1)), np.tile(col("2c2630"), (len(v), 1)), ease(0.0, 0.5, v[:, 1])[:, None]), 0, angle=10)
    for i in range(5):
        a = i * 1.256
        boulder(m, (math.sin(a) * 0.72, 0.0, math.cos(a) * 0.72), (0.3, 0.22, 0.3), BASALT, 160 + i)
    out.append(m.finish(noise=0.05, tint=(0.8, 0.5, 0.5)))
    return out


# --- walls: a length between two posts, and the post -------------------------------------------------------------------

def walls():
    out = []
    L = STEP - 1.1
    m = Model("wall_court_0")                      # balustrade
    block(m, (0, 0.16, 0), (L, 0.32, 0.8), MARBLE, 1, None, 0.05, 0.01)
    for i in range(11):
        x = (i - 5) * L / 11.2
        m.solid(move(lathe([(0.13, 0), (0.1, 0.08), (0.16, 0.3), (0.08, 0.55), (0.13, 0.66)], 8), (x, 0.3, 0)), light(MARBLE, 0.12), 0, angle=50)
    block(m, (0, 1.07, 0), (L, 0.24, 0.62), light(MARBLE, 0.1), 2, None, 0.05, 0.01)
    ivy(m, [(-2.6 + 0.12 * i, 1.2 - 0.09 * i, 0.32) for i in range(10)] + [(1.4 + 0.22 * i, 1.2 - 0.02 * i * i, 0.3) for i in range(7)], 3, 0.13)
    out.append(m.finish(noise=0.06))
    m = Model("wall_court_1")                      # a wall that has mostly fallen
    k = np.random.default_rng(5)
    for row in range(4):
        for i in range(8):
            x = (i - 3.5) * 0.92 + 0.46 * (row % 2) - 0.2
            if row > 1.2 + 2.2 * abs(math.sin(i * 0.8 + 0.6)) or abs(x) > L / 2 - 0.3:
                continue
            block(m, (x, 0.24 + 0.46 * row, 0), (0.92, 0.46, 0.66), MARBLE, 200 + row * 9 + i, None, 0.045, 0.02)
    for i in range(6):
        block(m, (-3 + 1.2 * i, 0.14, -0.75 - 0.3 * k.uniform()), (0.5, 0.3, 0.4), MARBLE, 240 + i, turn(10, 360 * k.uniform(), 10))
    ivy(m, [(-1.8 + 0.1 * i, 1.6 - 0.13 * i, 0.36) for i in range(11)] + [(2.0 + 0.06 * i, 1.7 - 0.14 * i, 0.36) for i in range(10)], 6, 0.14)
    for x in (-3.0, 0.4, 2.7):
        tuft(m, (x, 0, -0.6), 8, 0.5, LEAF, int(x * 10) + 50)
    out.append(m.finish(noise=0.06))
    for no, (h, crack) in enumerate(((3.0, 0.0), (1.7, 0.7))):
        m = Model("post_court_%d" % no)
        block(m, (0, 0.2, 0), (1.35, 0.4, 1.35), MARBLE, 260 + no, None, 0.06, 0.01)
        block(m, (0, 0.47, 0), (1.12, 0.16, 1.12), light(MARBLE, 0.1), 262 + no, None, 0.04, 0.01)
        column(m, (0, 0.54, 0), 0.42, h - 0.75 if no == 0 else h, light(MARBLE, 0.15), 10, crack, 264 + no, None, MOSS)
        if no == 0:
            m.solid(move(lathe([(0.4, 0), (0.6, 0.18), (0.6, 0.24)], 16), (0, h - 0.24, 0)), light(MARBLE, 0.1), 0, angle=40)
            block(m, (0, h + 0.1, 0), (1.25, 0.24, 1.25), MARBLE, 266, None, 0.05, 0.01)
            m.solid(move(lathe([(0, 0), (0.3, 0.05), (0.38, 0.25), (0.2, 0.45), (0, 0.72)], 10), (0, h + 0.2, 0)), light(MARBLE, 0.2), 0, angle=50)
        ivy(m, [(0.5 * math.sin(i * 0.6), 0.5 + 0.16 * i, 0.5 * math.cos(i * 0.6)) for i in range(10)], 7 + no, 0.13)
        out.append(m.finish(noise=0.06))
    # Desert: clay walls with stepped teeth, half drowned in sand.
    for no in range(2):
        m = Model("wall_desert_%d" % no)
        k = np.random.default_rng(300 + no)
        clay = col("c98a55")
        n = 5
        for i in range(n):
            x = (i - (n - 1) / 2) * L / n
            h = (1.55, 1.35, 1.7, 1.2, 1.5)[(i + no * 2) % 5] * (1.0 if no == 0 else 0.85)
            block(m, (x, h / 2, 0), (L / n + 0.03, h, 0.8), clay, 310 + no * 10 + i, None, 0.07, 0.03)
            if (i + no) % 2 == 0:
                block(m, (x, h + 0.16, 0), (L / n * 0.55, 0.36, 0.72), light(clay, 0.08), 330 + no * 10 + i, None, 0.05, 0.02)
        for i in range(n * 2):
            m.solid(move(chunk((0.16, 0.16, 0.3), 0.02), ((i - n + 0.5) * L / n / 2, 0.98, 0.42)), dark(WOOD, 0.2), 0)
        out.append(m.finish(noise=0.06, tint=(0.78, 0.6, 0.62)))
    m = Model("post_desert_0")                     # obelisk with a gilded tip
    block(m, (0, 0.24, 0), (1.5, 0.48, 1.5), SAND, 350, None, 0.07, 0.02)
    m.solid(move(chunk((0.95, 2.5, 0.95), 0.05, 0.68), (0, 1.7, 0)), light(SAND, 0.12), 0, angle=25)
    m.solid(move(lathe([(0.46, 0), (0, 0.62)], 4, start=45), (0, 2.93, 0)), GOLD, 0, angle=10, glow=0.15)
    for i in range(4):
        for y in (1.0, 1.5, 2.0):
            r = turn(0, 90 * i)
            m.solid(move(chunk((0.34 - 0.06 * y, 0.09, 0.05), 0.012), r @ np.array((0, y, 0.475 - 0.063 * (y - 0.45))), r), col("8f4a30"), 0)
    out.append(m.finish(noise=0.05, tint=(0.78, 0.6, 0.62)))
    m = Model("post_desert_1")                     # a round tower with a cloth roof
    m.solid(lathe([(0.85, 0), (0.75, 0.5), (0.68, 2.1), (0.82, 2.25), (0.82, 2.5)], 14), col("c98a55"), 0, angle=35)
    m.solid(move(lathe([(1.02, 0), (0.55, 0.45), (0, 0.9)], 10), (0, 2.5, 0)), lambda v: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2]) * 5) > 0)[:, None], col("b8412e"), col("e6c27a")), 0, angle=20)
    for i in range(4):
        m.solid(move(chunk((0.26, 0.42, 0.1), 0.02), turn(0, 90 * i + 45) @ np.array((0, 1.5, 0.68)), turn(0, 90 * i + 45)), col("4a2c20"), 0)
    out.append(m.finish(noise=0.05, tint=(0.78, 0.6, 0.62)))
    # Vault: old masonry under ice.
    for no in range(2):
        m = Model("wall_vault_%d" % no)
        k = np.random.default_rng(400 + no)
        for row in range(3):
            for i in range(8):
                x = (i - 3.5) * 0.95 + 0.47 * (row % 2) - 0.23
                if abs(x) > L / 2 - 0.35 or (row == 2 and (i * 3 + no) % 4 == 0):
                    continue
                block(m, (x, 0.28 + 0.52 * row, 0), (0.95, 0.52, 0.76), FROST, 410 + no * 40 + row * 9 + i, None, 0.05, 0.02)
        snow = [ball(((i - 3) * 1.05, 1.66 - 0.45 * ((i * 3 + no) % 4 == 0), 0), (0.75, 0.16 + 0.06 * k.uniform(), 0.46)) for i in range(7)]
        m.blob(snow, SNOW, 0, k=0.2, voxel=0.09, tris=420)
        for i in range(12):
            m.solid(move(horn([(0, 0, 0), (0, -0.25, 0), (0, -0.4 - 0.3 * k.uniform(), 0)], 0.07, 5), ((i - 5.5) * L / 12.5, 1.56, 0.42)), ICE, 0, angle=15, glow=0.12)
        out.append(m.finish(noise=0.05, tint=(0.55, 0.66, 0.95)))
    for no in range(2):
        m = Model("post_vault_%d" % no)
        block(m, (0, 0.25, 0), (1.4, 0.5, 1.4), FROST, 450 + no, None, 0.07, 0.02)
        if no == 0:
            column(m, (0, 0.45, 0), 0.5, 2.2, FROST, 8, 0.0, 452)
            block(m, (0, 2.75, 0), (1.25, 0.28, 1.25), FROST, 453, None, 0.05, 0.02)
            m.blob([ball((0, 2.95, 0), (0.66, 0.2, 0.66)), ball((0.2, 3.02, 0.1), (0.4, 0.16, 0.4))], SNOW, 0, k=0.12, voxel=0.06, tris=160)
        else:
            for i in range(5):
                a, tall = i * 1.4, 2.9 - 0.45 * i
                r = 0.0 if i == 0 else 0.42
                m.solid(move(lathe([(0.3, 0), (0.33, tall * 0.6), (0, tall)], 6), (math.sin(a) * r, 0.3, math.cos(a) * r), turn(18 * r * math.cos(a), 0, -18 * r * math.sin(a))),
                        lambda v, t=tall: mix(np.tile(col("3f7fb8"), (len(v), 1)), np.tile(col("c8f4ff"), (len(v), 1)), np.clip(v[:, 1:2] / t, 0, 1)), 0, angle=10, glow=0.25)
        out.append(m.finish(noise=0.05, tint=(0.55, 0.66, 0.95)))
    # Keep: black battlements, iron thorns, fire on every tower.
    for no in range(2):
        m = Model("wall_keep_%d" % no)
        for row in range(3):
            for i in range(7):
                x = (i - 3) * 1.08 + 0.54 * (row % 2) - 0.27
                if abs(x) > L / 2 - 0.4:
                    continue
                block(m, (x, 0.28 + 0.54 * row, 0), (1.08, 0.54, 0.86), BASALT, 500 + no * 40 + row * 9 + i, None, 0.05, 0.02)
        for i in range(5):
            if (i + no) % 5 != 3:
                block(m, ((i - 2) * 1.5, 1.95, 0), (0.86, 0.62, 0.8), dark(BASALT, 0.1), 560 + no * 9 + i, None, 0.06, 0.02)
        if no == 1:
            m.solid(move(chunk((1.7, 1.2, 0.06), 0.02), (0, 0.95, 0.47)), col("8c1f1a"), 0)
            m.solid(move(blade([(0, -0.35, 0), (0, 0, 0), (0, 0.38, 0)], [0, 0.24, 0], None, 0.03, (0, 0, 1)), (0, 0.98, 0.52)), GOLD, 0)
        for i in range(6):
            m.solid(move(horn([(0, 0, 0), (0, 0.1, 0.25), (0, 0.38, 0.5)], 0.07, 5), ((i - 2.5) * 1.25, 1.35, 0.4)), IRON, 0)
        out.append(m.finish(noise=0.05, tint=(0.8, 0.5, 0.5)))
    for no in range(2):
        m = Model("post_keep_%d" % no)
        block(m, (0, 1.2, 0), (1.35, 2.4, 1.35), BASALT, 580 + no, None, 0.09, 0.02)
        block(m, (0, 2.5, 0), (1.65, 0.3, 1.65), dark(BASALT, 0.15), 582 + no, None, 0.06, 0.02)
        for i in range(4):
            r = turn(0, 90 * i + 45)
            m.solid(move(horn([(0, 0, 0), (0, 0.35, 0.16), (0, 0.85, 0.08)], 0.12, 5), r @ np.array((0, 2.6, 0.92)), r), IRON, 0, angle=60)
            m.solid(move(chunk((0.16, 0.7, 0.05), 0.01), turn(0, 90 * i) @ np.array((0, 1.35, 0.68)), turn(0, 90 * i)), col("ff7a24"), 0, glow=0.9)
        if no == 0:
            m.solid(move(lathe([(0.3, 0), (0.58, 0.3), (0.5, 0.32)], 10), (0, 2.6, 0)), IRON, 0, angle=30)
            for i in range(6):
                m.solid(move(horn([(0, 0, 0), (0.05, 0.35, 0), (-0.02, 0.95 - 0.1 * i, 0.02)], 0.19, 5), (0.2 * math.sin(i * 1.05), 2.8, 0.2 * math.cos(i * 1.05)), turn(0, 60 * i)), mix(col("ff6a1e"), col("ffd24a"), 0.3 * (i % 3)), 0, angle=60, glow=1.0)
        out.append(m.finish(noise=0.05, tint=(0.8, 0.5, 0.5)))
    return out


# --- beyond the wall --------------------------------------------------------------------------------------------------

def beyond():
    out = []
    for no in range(2):
        m = Model("far_court_%d" % no)             # broad old trees
        k = np.random.default_rng(600 + no)
        m.solid(tube([(0, -0.1, 0), (0.1, 0.9, 0.05), (0.0, 1.9, 0), (0.15, 2.8, 0.1)], [0.42, 0.28, 0.24, 0.16], 8), col("6e4c33"), 0, angle=60)
        for i in range(4):
            a = i * 1.6
            m.solid(horn([(0, 0.35, 0), (math.sin(a) * 0.45, 0.12, math.cos(a) * 0.45), (math.sin(a) * 0.9, -0.05, math.cos(a) * 0.9)], 0.18, 5), col("5f4230"), 0, angle=60)
        tone = (col("5f8a33"), col("8a9a35"))[no]
        crown = [((0.1, 3.5, 0), (1.35, 0.95, 1.3))] + [((math.sin(i * 1.05) * 1.15, 3.0 + 0.5 * k.uniform(), math.cos(i * 1.05) * 1.15), 0.72 + 0.25 * k.uniform()) for i in range(6)] + [((0.2, 4.2, 0.1), 0.75)]
        prims = [ball(a, r) for a, r in crown]
        m.blob(prims, dark(tone, 0.12), 0, k=0.15, voxel=0.13, tris=420, blend=0.2)
        leaves(m, crown, 460, 0.33, tone, 610 + no)
        out.append(m.finish(noise=0.14, reach=1.2, ground=0.6, top=1.15))
    m = Model("far_court_2")                       # bushes
    k = np.random.default_rng(620)
    crown = [((math.sin(i * 1.3) * 0.55, 0.42 + 0.15 * k.uniform(), math.cos(i * 1.3) * 0.5), 0.45 + 0.15 * k.uniform()) for i in range(5)]
    m.blob([ball(a, r) for a, r in crown], dark(LEAF, 0.12), 0, k=0.12, voxel=0.08, tris=200, blend=0.15)
    leaves(m, crown, 190, 0.21, LEAF, 621)
    for i in range(12):
        a, y = i * 2.4, 0.35 + 0.05 * i
        m.solid(move(lathe([(0, -0.05), (0.07, 0), (0, 0.05)], 5), (math.sin(a) * (1.02 - 0.05 * i), y, math.cos(a) * (0.98 - 0.05 * i))), (col("f2e6ff"), col("ffc4d8"))[i % 2], 0, ao=False)
    out.append(m.finish(noise=0.12, reach=0.6, ground=0.6))
    m = Model("far_desert_0")                      # dune
    m.blob([ball((0, -1.5, 0), (5.6, 2.9, 3.6)), ball((2.6, -1.4, 1.2), (4.0, 2.3, 2.8)), ball((-3.0, -1.4, -0.9), (3.8, 2.4, 2.7)), cap((-3.4, 0.35, -0.8), (3.2, 0.55, 0.9), 0.5, 0.35)], col("c4985f"), 0, k=1.6, voxel=0.25, tris=480)
    out.append(m.finish(noise=0.05, reach=1.0, ground=0.9, tint=(0.78, 0.6, 0.62)))
    m = Model("far_desert_1")                      # date palm
    pts = [(0, -0.1, 0), (0.12, 1.2, 0), (0.42, 2.5, 0.05), (0.9, 3.7, 0.1)]
    m.solid(tube(pts, [0.26, 0.19, 0.16, 0.14], 8), lambda v: np.outer(0.85 + 0.2 * (np.sin(v[:, 1] * 9) > 0), col("8a6440")), 0, angle=40)
    top = np.array(pts[-1])
    for i in range(9):
        a = i * 40 + 10 * (i % 2)
        r = turn(0, a)
        long = 1.75 - 0.25 * (i % 2)
        leaf = [(0, 0, 0), (0, 0.32, long * 0.35), (0, 0.22, long * 0.7), (0, -0.28, long)]
        m.solid(move(blade(leaf, [0.05, 0.25, 0.2, 0.0], None, 0.05, (0, 1, 0)), top, r), mix(col("5f8a35"), col("9aa040"), 0.5 * (i % 2)), 0, angle=30)
    for i in range(4):
        m.solid(move(lathe([(0, -0.1), (0.1, 0), (0, 0.1)], 6), top + (0.15 * math.sin(i * 1.6), -0.12, 0.15 * math.cos(i * 1.6))), col("b0602a"), 0)
    out.append(m.finish(noise=0.06, reach=0.8, ground=0.75, tint=(0.78, 0.6, 0.62)))
    m = Model("far_desert_2")                      # a gate of the buried city
    for x in (-1.35, 1.35):
        block(m, (x, 1.3, 0), (0.95, 2.6, 0.95), SAND, 640 + int(x), None, 0.07, 0.03)
    block(m, (0, 2.85, 0), (4.0, 0.55, 1.1), light(SAND, 0.1), 642, turn(0, 0, 3), 0.07, 0.03)
    block(m, (0.2, 3.3, 0), (2.4, 0.4, 0.9), SAND, 643, turn(0, 0, 3), 0.06, 0.03)
    m.blob([ball((-1.0, -0.2, 0.4), (2.0, 0.9, 1.5)), ball((1.8, -0.3, -0.2), (1.8, 0.8, 1.3))], light(SAND, 0.22), 0, k=0.5, voxel=0.15, tris=220)
    out.append(m.finish(noise=0.06, reach=0.9, tint=(0.78, 0.6, 0.62)))
    m = Model("far_vault_0")                       # snowy pine
    m.solid(tube([(0, -0.1, 0), (0, 1.0, 0)], [0.2, 0.17], 7), col("5a4336"), 0)
    for i in range(4):
        r, y = 1.35 - 0.29 * i, 0.6 + 0.78 * i
        seg = 12
        v, f = [], []
        for s in range(seg):
            a = math.tau * s / seg
            rr = r * (1.0 if s % 2 == 0 else 0.76)
            v.append((math.sin(a) * rr, y - (0.12 if s % 2 == 0 else -0.05), math.cos(a) * rr))
        v += [(0, y + 1.15, 0), (0, y + 0.1, 0)]
        for s in range(seg):
            f += [(s, (s + 1) % seg, seg), ((s + 1) % seg, s, seg + 1)]
        m.solid((np.array(v), f), lambda q, y0=y: mix(np.tile(col("35606a"), (len(q), 1)), np.tile(SNOW, (len(q), 1)), ease(y0 - 0.1, y0 + 0.75, q[:, 1])[:, None]), 0, angle=20)
    out.append(m.finish(noise=0.05, reach=0.8, ground=0.75, tint=(0.55, 0.66, 0.95)))
    m = Model("far_vault_1")                       # cliff of ice
    for i in range(6):
        k = np.random.default_rng(660 + i)
        h = 4.2 - 0.55 * abs(i - 2.5) * 1.3
        x = (i - 2.5) * 1.15
        pts = [(x + sx * (0.8 if y == 0 else 0.45) * (0.8 + 0.4 * k.uniform()), y * h * (0.85 + 0.2 * k.uniform()), sz * (0.9 if y == 0 else 0.4) * (0.8 + 0.4 * k.uniform())) for sx in (-1, 1) for sz in (-1, 1) for y in (0, 0.6, 1)]
        m.solid(hull(pts), lambda q, t=h: mix(np.tile(col("4d86b8"), (len(q), 1)), np.tile(col("dff6ff"), (len(q), 1)), np.clip(q[:, 1:2] / t, 0, 1)), 0, angle=12)
    m.blob([ball((0, -0.2, 0.9), (3.6, 0.7, 1.0)), ball((-1.5, -0.2, -0.6), (2.4, 0.7, 1.2))], SNOW, 0, k=0.4, voxel=0.15, tris=200)
    out.append(m.finish(noise=0.05, reach=1.0, ground=0.75, tint=(0.55, 0.66, 0.95)))
    m = Model("far_vault_2")                       # snow drift
    m.blob([ball((0, -1.4, 0), (4.4, 2.3, 3.0)), ball((2.2, -1.3, 0.9), (3.2, 1.9, 2.3)), ball((-2.3, -1.3, -0.7), (3.0, 2.0, 2.2)), cap((-2.4, 0.15, -0.5), (2.4, 0.3, 0.6), 0.4, 0.25)], col("c9d9ea"), 0, k=1.3, voxel=0.2, tris=360)
    boulder(m, (1.7, 0.3, 1.0), (0.9, 0.9, 0.8), FROST, 670, SNOW, cap_at=0.3)
    boulder(m, (-1.4, 0.3, -0.2), (0.6, 0.8, 0.6), FROST, 671, SNOW, cap_at=0.3)
    out.append(m.finish(noise=0.04, reach=1.0, ground=0.9, tint=(0.55, 0.66, 0.95)))
    for no in range(2):
        m = Model("far_keep_%d" % no)              # spires in the sea of lava
        k = np.random.default_rng(680 + no)
        for i in range(5 + no):
            a, r = i * 2.4, 0.95 * math.sqrt(i / 5)
            h = (4.6 - 0.65 * i) * (0.8 + 0.35 * k.uniform())
            pts = [(math.sin(a) * r + math.sin(b) * (0.62 * (1 - 0.8 * y)) * (0.8 + 0.4 * k.uniform()), y * h, math.cos(a) * r + math.cos(b) * (0.62 * (1 - 0.8 * y)) * (0.8 + 0.4 * k.uniform())) for y in (0, 0.45, 0.9) for b in (0, 1.25, 2.5, 3.77, 5.0)] + [(math.sin(a) * r, h, math.cos(a) * r)]
            m.solid(hull(pts), lambda q: mix(np.tile(col("c8431a"), (len(q), 1)), np.tile(BASALT, (len(q), 1)), ease(0.0, 0.9, q[:, 1])[:, None]), 0, angle=12)
        out.append(m.finish(noise=0.05, reach=1.0, ground=0.9, tint=(0.8, 0.5, 0.5)))
    m = Model("far_keep_2")                        # broken bridge pier with chains
    block(m, (0, 1.4, 0), (1.5, 2.8, 1.5), BASALT, 700, turn(3, 10, -4), 0.1, 0.05)
    block(m, (0, 2.95, 0), (2.0, 0.4, 1.9), dark(BASALT, 0.1), 701, turn(3, 10, -4), 0.07, 0.03)
    for i in range(3):
        m.solid(move(chunk((0.2, 0.75, 0.06), 0.01), (-0.4 + 0.4 * i, 1.7, 0.78), turn(3, 0, -4)), col("ff7a24"), 0, glow=0.8)
    out.append(m.finish(noise=0.05, reach=0.9, tint=(0.8, 0.5, 0.5)))
    return out


# --- low things on the ground ------------------------------------------------------------------------------------------

def decor():
    out = []

    def add(name, make, **kw):
        m = Model(name)
        make(m)
        kw.setdefault("noise", 0.05)
        out.append(m.finish(floor=False, **kw))
    add("decor_court_0", lambda m: [tuft(m, (0, 0, 0), 9, 0.34, LEAF, 1, 0.026), tuft(m, (0.16, 0, 0.08), 6, 0.25, light(LEAF, 0.1), 2, 0.022)], ground=0.95, top=1.05)

    def flowers(m, tones, seed):
        k = np.random.default_rng(seed)
        tuft(m, (0, 0, 0), 7, 0.2, LEAF, seed, 0.02, 0.8)
        for i in range(5):
            a = i * 2.4
            r, h = 0.05 + 0.05 * i, 0.2 + 0.1 * k.uniform()
            p = np.array((math.sin(a) * r, h, math.cos(a) * r))
            m.solid(tube([p * (0.6, 0, 0.6), p], 0.007, 3), LEAF, 0, ao=False)
            for q in range(5):
                m.solid(move(blade([(0, 0, 0), (0, 0.012, 0.03), (0, 0.004, 0.062)], [0.012, 0.024, 0.008], None, 0.004, (0, 1, 0)), p, turn(-12, 72 * q)), tones[i % len(tones)], 0, angle=80, ao=False)
            m.solid(move(lathe([(0, -0.012), (0.018, 0), (0, 0.016)], 5), p + (0, 0.008, 0)), col("ffd84a"), 0, ao=False)
    add("decor_court_1", lambda m: flowers(m, [col("f4f0ff"), col("ffd0e0")], 3), ground=0.95, top=1.05)
    add("decor_court_2", lambda m: [boulder(m, (0, 0.03, 0), (0.17, 0.12, 0.15), MARBLE, 5), boulder(m, (0.22, 0.02, 0.1), (0.1, 0.08, 0.09), MARBLE, 6), boulder(m, (-0.12, 0.01, 0.2), (0.07, 0.05, 0.07), MARBLE, 7)])
    add("decor_desert_0", lambda m: [tuft(m, (0, 0, 0), 10, 0.32, col("b39a52"), 11, 0.018, 0.9, col("d8c27c"))], ground=0.95, top=1.05)
    add("decor_desert_1", lambda m: [boulder(m, (0, 0.02, 0), (0.18, 0.12, 0.16), SAND, 15), boulder(m, (0.22, 0.01, -0.08), (0.11, 0.08, 0.1), col("a9623c"), 16), boulder(m, (-0.05, 0.0, 0.2), (0.07, 0.05, 0.07), SAND, 17)])

    def bones(m, tone=BONE):
        for i in range(3):
            pts = arc3((-0.16 + 0.15 * i, 0.0, -0.18), (-0.12 + 0.15 * i, 0.02, 0.2), (0, 0.17 - 0.03 * i, 0), 5)
            m.solid(tube(pts, [0.012, 0.022, 0.024, 0.018, 0.006], 5), tone, 0, angle=60)
        m.solid(tube([(-0.26, 0.03, -0.16), (0.26, 0.03, -0.2)], [0.035, 0.03], 5), dark(tone, 0.08), 0, angle=60)
    add("decor_desert_2", bones)
    add("decor_vault_0", lambda m: [tuft(m, (0, 0, 0), 8, 0.3, col("7f9fb4"), 41, 0.02, 0.7, SNOW), m.blob([ball((0, -0.1, 0), (0.2, 0.14, 0.17))], col("d3e2f0"), 0, k=0.1, voxel=0.03, tris=50)], ground=0.95)

    def shards(m, tone, tip, glow, seed):
        k = np.random.default_rng(seed)
        for i in range(5):
            a, r = i * 2.4, 0.05 + 0.13 * k.uniform()
            h = 0.32 - 0.04 * i
            m.solid(move(lathe([(0.05, 0), (0.045, h * 0.5), (0, h)], 5), (math.sin(a) * r, -0.01, math.cos(a) * r), turn(30 * k.normal() * 0.6, 0, 30 * k.normal() * 0.6)), lambda v: mix(np.tile(tone, (len(v), 1)), np.tile(tip, (len(v), 1)), np.clip(v[:, 1:2] / 0.3, 0, 1)), 0, angle=10, glow=glow)
    add("decor_vault_1", lambda m: shards(m, col("4d8cc4"), col("d6f7ff"), 0.2, 21))
    add("decor_vault_2", lambda m: [boulder(m, (0, 0.03, 0), (0.19, 0.13, 0.16), FROST, 25, SNOW, cap_at=0.3), boulder(m, (0.24, 0.01, 0.06), (0.11, 0.08, 0.1), FROST, 26, SNOW, cap_at=0.3)])
    add("decor_keep_0", lambda m: [boulder(m, (0, 0.03, 0), (0.19, 0.13, 0.17), BASALT, 31), boulder(m, (0.24, 0.02, 0.08), (0.12, 0.09, 0.1), BASALT, 32), boulder(m, (-0.12, 0.01, 0.2), (0.08, 0.06, 0.07), dark(BASALT, 0.2), 33)])
    add("decor_keep_1", lambda m: [boulder(m, (0, 0.02, 0), (0.14, 0.09, 0.12), col("ff6a1e"), 35, dark(BASALT, 0.2), cap_at=0.2, glow=0.55), boulder(m, (0.17, 0.01, 0.08), (0.08, 0.06, 0.08), col("ff8a2e"), 36, dark(BASALT, 0.2), cap_at=0.2, glow=0.55)])
    add("decor_keep_2", lambda m: bones(m, col("b7a898")))
    return out


ALL = [rocks, walls, beyond, decor]

"""The places that give every map its corners: a temple, a graveyard, the bones of a giant... Each is one model around its own
origin, front towards +Z where the camera is. What stands in the way must match the circles in game/data/maps.gd (SITES)."""
from sculpt import *
from monsters import ease, horn, arc3, skull, BONE, IRON, WOOD, LEATHER, GOLD
from places import block, boulder, column, ivy, leaves, tuft, MARBLE, SAND, FROST, BASALT, MOSS, LEAF, SNOW, ICE

WARM = dict(noise=0.06, tint=(0.78, 0.6, 0.62), reach=0.8)
COLD = dict(noise=0.05, tint=(0.55, 0.66, 0.95), reach=0.8)
HOT = dict(noise=0.05, tint=(0.8, 0.5, 0.5), reach=0.8)
GREEN = dict(noise=0.07, reach=0.8)


def mosaic(m, rings, y=0.03, seed=1, gap=0.012, lost=0.12, at=(0, 0, 0), jitter=0.1):
    """Flat tiles in rings: [(inner, outer, count, (tones)), ...]. Some are missing."""
    k = np.random.default_rng(seed)
    v, f, c = [], [], []
    for no, (a, b, n, tones) in enumerate(rings):
        for i in range(n):
            if k.uniform() < lost:
                continue
            g = gap / max(b, 0.1)
            a0, a1 = math.tau * i / n + g, math.tau * (i + 1) / n - g
            o = len(v)
            steps = max(1, int(24 / n))
            tone = np.asarray(tones[i % len(tones)]) * (1 - jitter + 2 * jitter * k.uniform())
            lift = y + 0.012 * k.uniform()
            for s in range(steps + 1):
                t = a0 + (a1 - a0) * s / steps
                v += [(math.sin(t) * (a + gap), lift, math.cos(t) * (a + gap)), (math.sin(t) * (b - gap), lift, math.cos(t) * (b - gap))]
                c += [tone, tone]
            for s in range(steps):
                f.append((o + s * 2, o + s * 2 + 1, o + s * 2 + 3, o + s * 2 + 2))
    v = np.array(v) + np.asarray(at)
    n = np.tile((0.0, 1.0, 0.0), (len(v), 1))
    tris = []
    for q in f:
        for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
            p = v[list(t)]
            tris.append(t if np.cross(p[1] - p[0], p[2] - p[0])[1] > 0 else (t[0], t[2], t[1]))
    m._add(v, n, np.array(c), (0, 0, 0, 0), (1, 0, 0, 0), tris, 0.0, False)


def paving(m, x0, x1, z0, z1, nx, nz, tone, seed=1, lost=0.15, y=0.03, hole=0.0):
    """A floor of square slabs, cracked and incomplete. Nothing within `hole` metres of the middle."""
    k = np.random.default_rng(seed)
    dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for j in range(nz):
            edge = i in (0, nx - 1) or j in (0, nz - 1)
            if k.uniform() < (lost * 2.2 if edge else lost) or math.hypot(x0 + dx * (i + 0.5), z0 + dz * (j + 0.5)) < hole:
                continue
            t = np.asarray(tone if (i + j) % 2 else light(tone, 0.12)) * (0.9 + 0.2 * k.uniform())
            m.solid(move(chunk((dx * 0.95, 0.07, dz * 0.95), 0.02), (x0 + dx * (i + 0.5), y, z0 + dz * (j + 0.5)), turn(2 * k.normal(), 3 * k.normal(), 2 * k.normal())), t, 0, angle=25)


def lamp(m, at, h=1.5, tone=IRON, fire=("ff7a1e", "ffd24a"), bowl=0.34):
    a = np.asarray(at, float)
    for i in range(3):
        r = turn(0, 120 * i)
        m.solid(tube([a + r @ np.array((0, 0, 0.42)), a + r @ np.array((0, h * 0.5, 0.1)), a + r @ np.array((0, h, 0.2))], [0.05, 0.04, 0.05], 5), tone, 0, angle=60)
    m.solid(move(lathe([(0.1, 0), (bowl, 0.2), (bowl * 1.12, 0.27), (bowl * 0.8, 0.24), (0, 0.2)], 10), a + (0, h - 0.05, 0)), tone, 0, angle=35)
    for i in range(6):
        m.solid(move(horn([(0, 0, 0), (0.05, 0.26, 0), (-0.03, 0.66 - 0.06 * i, 0.02)], bowl * 0.42, 5), a + (0.14 * math.sin(i * 1.05), h + 0.12, 0.14 * math.cos(i * 1.05)), turn(0, 60 * i)), mix(col(fire[0]), col(fire[1]), 0.32 * (i % 3)), 0, angle=60, glow=1.0)


# --- Kadim Avlu --------------------------------------------------------------------------------------------------------

def temple():
    m = Model("site_court_0")
    pale = light(MARBLE, 0.15)
    paving(m, -7.6, 7.6, -7.0, 7.0, 10, 9, MARBLE, 3, 0.2, hole=3.9)
    blue, gold, white = col("5a7f9c"), col("c49a4c"), col("d4ccba")
    mosaic(m, [(0, 0.5, 6, (gold,)), (0.5, 1.1, 12, (white, blue)), (1.1, 1.35, 24, (gold,)), (1.35, 2.3, 16, (blue, white)), (2.3, 2.6, 32, (gold, white)), (2.6, 3.3, 24, (blue, blue, white)), (3.4, 4.1, 22, (MARBLE, light(MARBLE, 0.1)))], 0.04, 5)
    k = np.random.default_rng(4)
    for i, (x, z) in enumerate(((-6.2, -5.0), (6.2, -5.0), (-6.2, 0.4), (6.2, 0.4), (-6.2, 5.6), (6.2, 5.6))):
        h = (3.0, 2.5, 2.9, 1.0, 1.5, 2.3)[i]
        block(m, (x, 0.18, z), (1.5, 0.36, 1.5), MARBLE, 30 + i, None, 0.06, 0.02)
        column(m, (x, 0.34, z), 0.48, h, pale, 10, 0.0 if h > 2.8 else 0.6, 40 + i, None, MOSS)
        if h > 2.8:
            m.solid(move(lathe([(0.46, 0), (0.7, 0.2), (0.7, 0.28)], 16), (x, 0.3 + h, z)), pale, 0, angle=40)
            block(m, (x, 0.7 + h, z), (1.35, 0.24, 1.35), MARBLE, 50 + i, None, 0.05, 0.01)
        ivy(m, [(x + 0.55 * math.sin(q * 0.7 + i), 0.5 + 0.2 * q, z + 0.55 * math.cos(q * 0.7 + i)) for q in range(int(h * 4))], 60 + i, 0.12)
    # At the back a goddess without a head, holding a bowl of light.
    block(m, (0, 0.35, -6.4), (2.6, 0.7, 2.0), MARBLE, 70, None, 0.08, 0.02)
    block(m, (0, 0.8, -6.4), (2.1, 0.3, 1.6), pale, 71, None, 0.06, 0.02)
    m.blob([cap((0, 0.95, -6.4), (0, 1.9, -6.4), 0.62, 0.34), ball((0, 2.25, -6.38), (0.36, 0.42, 0.28)), cap((-0.32, 2.45, -6.4), (-0.62, 2.0, -6.1), 0.13, 0.1), cap((-0.62, 2.0, -6.1), (-0.2, 1.95, -5.75), 0.1, 0.08),
            cap((0.32, 2.45, -6.4), (0.62, 2.0, -6.1), 0.13, 0.1), cap((0.62, 2.0, -6.1), (0.2, 1.95, -5.75), 0.1, 0.08), cap((0, 2.55, -6.4), (0.02, 2.75, -6.4), 0.13, 0.1)] + [cap((0.5 * math.sin(q), 0.95, -6.4 + 0.5 * math.cos(q)), (0.2 * math.sin(q), 2.0, -6.4 + 0.18 * math.cos(q)), 0.1, 0.05) for q in np.linspace(0, 6, 9)], pale, 0, k=0.12, voxel=0.06, tris=620)
    m.solid(move(lathe([(0, 0), (0.24, 0.08), (0.36, 0.24), (0.3, 0.22), (0, 0.16)], 12), (0, 1.88, -5.68)), gold, 0, angle=40)
    m.solid(move(lathe([(0, -0.16), (0.2, 0), (0, 0.24)], 8), (0, 2.14, -5.68)), col("9ff0ff"), 0, angle=50, glow=1.0)
    for i in range(9):
        a = k.uniform() * math.tau
        tuft(m, (6.8 * math.sin(a), 0.05, 6.2 * math.cos(a)), 7, 0.4, LEAF, 80 + i)
    return m.finish(**GREEN)


def graveyard():
    m = Model("site_court_1")
    grey, dark_ = col("9aa0a0"), col("6f7678")
    k = np.random.default_rng(9)
    # The crypt: a small house with a pointed roof and a green light behind its door.
    block(m, (0, 0.2, -3.4), (4.4, 0.4, 3.8), grey, 1, None, 0.07, 0.02)
    block(m, (0, 1.25, -3.5), (3.4, 1.8, 2.8), light(grey, 0.05), 2, None, 0.07, 0.03)
    for x in (-1.5, 1.5):
        column(m, (x, 0.4, -1.95), 0.24, 1.75, light(grey, 0.15), 8, 0.0, 4)
    v = np.array([(-2.1, 2.15, -5.1), (2.1, 2.15, -5.1), (2.1, 2.15, -1.7), (-2.1, 2.15, -1.7), (0, 3.25, -5.1), (0, 3.25, -1.7)])
    m.solid((v, [(0, 3, 5, 4), (1, 4, 5, 2), (0, 4, 1), (3, 2, 5), (0, 1, 2, 3)]), dark_, 0, angle=15)
    m.solid(move(chunk((0.95, 1.35, 0.12), 0.02), (0, 1.08, -2.08)), col("4affa0"), 0, glow=0.55)
    for x in (-0.3, 0, 0.3):
        m.solid(tube([(x, 0.42, -2.0), (x, 1.78, -2.0)], 0.035, 5), IRON, 0)
    m.solid(move(blade([(0, -0.35, 0), (0, 0, 0), (0, 0.4, 0)], [0.05, 0.08, 0.05], None, 0.04, (0, 0, 1)), (0, 2.62, -1.66)), light(grey, 0.3), 0)
    m.solid(move(chunk((0.42, 0.09, 0.07), 0.02), (0, 2.75, -1.66)), light(grey, 0.3), 0)
    # Graves: slabs with headstones, some leaning.
    for i, (x, z) in enumerate(((-5.2, -2.2), (5.2, -2.6), (-4.6, 2.6), (0.4, 3.6), (5.0, 2.4))):
        s = turn(4 * k.normal(), 12 * k.normal(), 5 * k.normal())
        block(m, (x, 0.1, z + 0.35), (0.95, 0.2, 1.5), dark_, 20 + i, turn(0, 8 * k.normal()), 0.05, 0.02)
        if i % 2 == 0:
            m.solid(move(hull([(sx * 0.42, y, sz * 0.11) for sx in (-1, 1) for sz in (-1, 1) for y in (0, 0.85)] + [(sx * 0.24, 1.12, sz * 0.11) for sx in (-1, 1) for sz in (-1, 1)]), (x, 0.08, z - 0.5), s), grey * (0.92 + 0.14 * k.uniform()), 0, angle=25)
        else:
            m.solid(move(chunk((0.2, 1.3, 0.16), 0.04), (x, 0.7, z - 0.5), s), light(grey, 0.1), 0, angle=25)
            m.solid(move(chunk((0.72, 0.2, 0.16), 0.04), (x, 0.95, z - 0.5), s), light(grey, 0.1), 0, angle=25)
        for q in range(3):
            boulder(m, (x + k.normal() * 0.5, 0.02, z + 0.4 + k.normal() * 0.6), (0.14, 0.1, 0.13), dark_, 40 + i * 4 + q, MOSS)
        tuft(m, (x + 0.55, 0, z), 7, 0.36, dark(LEAF, 0.15), 70 + i)
        if i in (0, 3):                                      # somebody still brings candles
            m.solid(move(lathe([(0.05, 0), (0.05, 0.16), (0.02, 0.17)], 6), (x + 0.25, 0.2, z + 0.7)), col("f0e8d0"), 0)
            m.solid(move(horn([(0, 0, 0), (0, 0.06, 0), (0, 0.12, 0)], 0.03, 5), (x + 0.25, 0.37, z + 0.7)), col("ffb040"), 0, glow=1.0)
    # A dead tree with bare hands.
    bark = col("5a4a3e")
    m.solid(tube([(-2.7, -0.1, 5.2), (-2.6, 0.7, 5.2), (-2.8, 1.5, 5.15), (-2.6, 2.2, 5.1)], [0.34, 0.24, 0.19, 0.1], 8), bark, 0, angle=60)
    for a, b, c_, r in (((-2.75, 1.35, 5.15), (-3.5, 1.9, 5.3), (-3.8, 2.6, 5.2), 0.12), ((-2.7, 1.6, 5.15), (-2.0, 2.2, 5.0), (-1.6, 2.9, 5.1), 0.11), ((-2.6, 2.1, 5.1), (-2.7, 2.7, 4.9), (-2.4, 3.2, 4.8), 0.09), ((-3.45, 1.85, 5.3), (-4.1, 2.0, 5.5), (-4.5, 2.4, 5.4), 0.06)):
        m.solid(horn([a, b, c_], r, 6), bark, 0, angle=60)
    return m.finish(**GREEN)


def garden():
    m = Model("site_court_2")
    stone, hedge = light(MARBLE, 0.05), col("4c7a30")
    k = np.random.default_rng(14)
    mosaic(m, [(1.3, 1.9, 14, (stone,)), (1.95, 2.6, 18, (light(stone, 0.12), stone))], 0.04, 15, 0.03, 0.12)
    # A sundial in the middle.
    m.solid(lathe([(0.85, 0), (0.85, 0.16), (0.55, 0.22), (0.4, 0.3), (0.32, 0.75), (0.5, 0.9), (0.78, 0.96), (0.78, 1.06)], 14), stone, 0, angle=35)
    m.solid(move(lathe([(0, 0.03), (0.66, 0.02), (0.7, 0.0)], 20), (0, 1.06, 0)), col("d8a84a"), 0, angle=30)
    m.solid(blade([(0, 1.08, -0.4), (0, 1.32, -0.12), (0, 1.62, 0.34)], [0.0, 0.12, 0.0], [0.0, 0.18, 0.0], 0.03, (1, 0, 0)), col("8a6a30"), 0, angle=20)
    # Six clipped bushes on a ring, roses in them; beds of flowers between.
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        x, z = 6.0 * math.sin(a), 6.0 * math.cos(a)
        m.solid(move(lathe([(0.95, 0), (1.0, 0.1), (0.9, 0.32), (0.75, 0.34)], 12), (x, 0, z)), stone, 0, angle=35)
        m.blob([ball((x, 0.95, z), 0.82), ball((x, 1.62, z), 0.55, None, light(hedge, 0.1))], dark(hedge, 0.1), 0, k=0.12, voxel=0.08, tris=180, blend=0.3)
        leaves(m, [((x, 0.95, z), 0.82), ((x, 1.62, z), 0.55)], 110, 0.18, hedge, 40 + i)
        for q in range(16):
            b, y = q * 2.4, 0.55 + 0.095 * q
            r = 0.86 * math.sqrt(max(0.05, 1 - ((y - 0.95) / 0.86) ** 2)) if y < 1.45 else 0.5
            m.solid(move(lathe([(0, -0.07), (0.1, 0), (0.06, 0.07), (0, 0.05)], 6), (x + r * math.sin(b), y, z + r * math.cos(b))), (col("e8405a"), col("ff8aa8"), col("fff0f4"))[q % 3], 0, ao=False)
        c0 = math.tau * i / 6
        for q in range(9):
            b = c0 + (q - 4) * 0.065
            r = 5.3 + 1.1 * k.uniform()
            p = np.array((r * math.sin(b), 0, r * math.cos(b)))
            h = 0.2 + 0.14 * k.uniform()
            m.solid(tube([p, p + (0, h, 0)], 0.012, 3), LEAF, 0, ao=False)
            tone = (col("ffd23a"), col("ff7ab0"), col("8a6aff"), col("ffffff"))[(i + q) % 4]
            for s in range(5):
                m.solid(move(blade([(0, 0, 0), (0, 0.02, 0.06), (0, 0.0, 0.12)], [0.02, 0.05, 0.015], None, 0.006, (0, 1, 0)), p + (0, h, 0), turn(-14, 72 * s)), tone, 0, angle=80, ao=False)
        m.solid(move(chunk((1.7, 0.14, 0.22), 0.04), (4.95 * math.sin(c0), 0.05, 4.95 * math.cos(c0)), turn(0, math.degrees(c0))), stone, 0)
    for i in range(12):
        a = k.uniform() * math.tau
        tuft(m, ((3 + 1.6 * k.uniform()) * math.sin(a), 0, (3 + 1.6 * k.uniform()) * math.cos(a)), 7, 0.3, LEAF, 90 + i)
    return m.finish(**GREEN)


def colossus(name, tone, moss, look):
    """A giant of stone that has fallen to pieces: head, hand, shoulder, and the sword still standing."""
    m = Model(name)
    t = np.asarray(tone)
    k = np.random.default_rng(21)
    # The head, half sunk, tilted.
    tilt = turn(-14, 24, 12)
    c = np.array((-1.6, 0.95, -2.2))

    def at(x, y, z):
        return c + tilt @ np.array((x, y, z))
    skin = [ball(at(0, 0.25, 0), (1.45, 1.55, 1.5), rot=tilt), ball(at(0, -0.75, 0.25), (1.1, 0.75, 1.15), rot=tilt), cap(at(0.75, 0.42, 1.12), at(-0.75, 0.42, 1.12), 0.24), cap(at(0, 0.3, 1.3), at(0, -0.3, 1.62), 0.16, 0.28), cap(at(0.4, -0.72, 1.18), at(-0.4, -0.72, 1.18), 0.15)]
    m.blob(skin, t, 0, k=0.3, voxel=0.12, tris=900, cuts=[ball(at(0.52, 0.12, 1.32), (0.33, 0.17, 0.26), rot=tilt), ball(at(-0.52, 0.12, 1.32), (0.33, 0.17, 0.26), rot=tilt)], cut_k=0.05, cut_color=dark(t, 0.45))
    if look == "knight":
        for n in range(5):
            m.solid(blade([at(0, 1.5 - 0.02 * n * n, 1.1 - 0.62 * n), at(0, 2.15 - 0.09 * n, 0.95 - 0.66 * n), at(0, 1.9 - 0.12 * n, 0.55 - 0.68 * n)], [0.1, 0.3, 0.0], None, 0.16, (1, 0, 0)), light(t, 0.08), 0, angle=30)
        m.solid(tube([at(math.sin(a) * 1.5, 0.78, math.cos(a) * 1.52) for a in np.linspace(0, math.tau, 17)], 0.15, 6), light(t, 0.1), 0, angle=50)
    else:                                                    # striped cloth of a king of the desert, a snake on the brow
        for side in (-1, 1):
            for n in range(6):
                m.solid(move(chunk((0.5, 0.27, 2.0 - 0.1 * n), 0.05), at(1.42 * side + 0.05 * side * n, 0.95 - 0.36 * n, -0.1), tilt), (col("3f6f9a") if n % 2 else col("d8a84a")) * 0.9, 0, angle=25)
        m.solid(tube([at(0, 1.0, 1.45), at(0, 1.45, 1.6), at(0, 1.75, 1.35), at(0, 1.95, 1.55)], [0.13, 0.16, 0.12, 0.05], 6), col("d8a84a"), 0, angle=60)
    # A hand reaching out of the ground.
    h = np.array((4.2, 0.0, 1.4))
    prims = [cap(h + (0, -0.4, 0), h + (0, 0.75, 0), 0.5, 0.55), ball(h + (0, 1.0, 0.05), (0.68, 0.6, 0.38))]
    for i, (x, tall, bend) in enumerate(((-0.48, 0.8, 0.1), (-0.16, 0.98, 0.2), (0.18, 0.92, 0.25), (0.48, 0.7, 0.35))):
        a, b = h + (x, 1.35, 0.0), h + (x * 1.15, 1.35 + tall * 0.6, 0.16)
        prims += [cap(a, b, 0.17, 0.15), cap(b, b + (0, tall * 0.35, bend + 0.15), 0.15, 0.11)]
    prims += [cap(h + (-0.55, 0.75, 0.05), h + (-1.0, 1.15, 0.3), 0.19, 0.16), cap(h + (-1.0, 1.15, 0.3), h + (-1.05, 1.5, 0.45), 0.15, 0.11)]
    m.blob(prims, t, 0, k=0.12, voxel=0.075, tris=620)
    # Shoulder and breastplate.
    s = np.array((-4.6, 0.0, 3.0))
    m.blob([ball(s + (0, 0.25, 0), (1.55, 1.1, 1.25)), ball(s + (0.9, 0.35, 0.3), (0.8, 0.75, 0.75)), ball(s + (-0.9, 0.0, -0.3), (0.9, 0.7, 0.9))], t, 0, k=0.25, voxel=0.12, tris=320)
    for n in range(3):
        m.solid(move(lathe([(1.25 - 0.14 * n, -0.08), (1.34 - 0.14 * n, 0.0), (1.25 - 0.14 * n, 0.08)], 18), s + (0.05, 0.65 + 0.26 * n, 0), turn(8, 0, -14)), light(t, 0.1), 0, angle=30)
    # The sword, point down.
    w = np.array((2.2, 0.0, -4.4))
    lean = turn(4, 0, -9)
    m.solid(move(blade([(0, -0.4, 0), (0, 1.2, 0), (0, 2.2, 0)], [0.4, 0.42, 0.44], None, 0.12, (0, 0, 1)), w, lean), light(t, 0.16), 0, angle=20)
    m.solid(move(chunk((2.1, 0.28, 0.42), 0.07), w + lean @ np.array((0, 2.3, 0)), lean), t, 0, angle=25)
    m.solid(move(lathe([(0.15, 0), (0.17, 0.4), (0.15, 0.8), (0.27, 0.9), (0.27, 1.05), (0, 1.15)], 9), w + lean @ np.array((0, 2.4, 0)), lean), light(t, 0.05), 0, angle=40)
    for i in range(16):
        a, r = k.uniform() * math.tau, 2.5 + 4.5 * k.uniform()
        boulder(m, (r * math.sin(a), 0.02, r * math.cos(a)), np.array((0.26, 0.2, 0.24)) * (0.6 + 0.9 * k.uniform()), t, 200 + i, moss)
    if look == "knight":
        ivy(m, [at(-1.35 + 0.12 * i, 0.9 - 0.13 * i, 0.9) for i in range(10)], 5, 0.2)
        ivy(m, [h + (0.45, 0.2 + 0.13 * i, 0.35) for i in range(8)], 6, 0.16)
        for i in range(10):
            a = k.uniform() * math.tau
            tuft(m, (4.4 * math.sin(a), 0, 3.6 * math.cos(a)), 7, 0.42, LEAF, 120 + i)
        return m.finish(**GREEN)
    m.blob([ball(c + (0, -1.0, 0.3), (2.6, 0.55, 2.4)), ball(s + (0, -0.35, 0.2), (2.2, 0.5, 1.9))], light(SAND, 0.2), 0, k=0.4, voxel=0.16, tris=240)
    return m.finish(**WARM)


def fallen_knight():
    return colossus("site_court_3", light(MARBLE, 0.02), MOSS, "knight")


# --- Kızıl Çöl ---------------------------------------------------------------------------------------------------------

def leviathan():
    """The bones of something that swam here when the desert was a sea. You walk between its ribs."""
    m = Model("site_desert_0")
    bone, old = col("efe2c0"), col("b89a70")

    def tone(v):
        return mix(np.tile(old, (len(v), 1)), np.tile(bone, (len(v), 1)), ease(0.0, 1.4, v[:, 1])[:, None])
    skull(m, bone, 7.0, (0, 1.05 - m.at[HEAD][1], 7.4), eye=col("3a2a20"), jaw=False, tris=1000, glow=0.0, socket=col("4a3428"))
    for side in (-1, 1):
        m.solid(horn([(0.9 * side, 1.9, 7.0), (1.7 * side, 2.5, 6.7), (2.5 * side, 2.3, 7.3), (2.9 * side, 1.6, 8.3)], 0.32, 9), old, 0, angle=60)
    for n in range(5):                                       # pairs of ribs, open at the top
        z, s = 3.4 - 3.3 * n, (1.0, 1.12, 1.1, 0.95, 0.75)[n]
        for side in (-1, 1):
            broken = (n, side) in ((1, 1), (3, -1))
            pts = [(3.7 * side * s, -0.3, z), (4.1 * side * s, 1.1 * s, z - 0.1), (3.6 * side * s, 2.3 * s, z - 0.25), (2.2 * side * s, 3.1 * s, z - 0.35), (0.9 * side * s, 3.3 * s, z - 0.4)]
            if broken:
                m.solid(tube(pts[:3], [0.36 * s, 0.3 * s, 0.2 * s], 8), tone, 0, angle=60)
            else:
                m.solid(tube(pts, [0.36 * s, 0.3 * s, 0.25 * s, 0.18 * s, 0.0], 8), tone, 0, angle=60)
            m.blob([ball((3.75 * side * s, -0.15, z), (0.95, 0.42, 0.9))], light(SAND, 0.2), 0, voxel=0.12, tris=60)
    for n in range(12):                                      # the spine lies in the sand
        z = 5.2 - 1.75 * n
        s = 1.0 - 0.055 * n
        m.solid(move(chunk((0.66 * s, 0.3 * s, 0.85 * s), 0.09), (0.25 * math.sin(n * 0.5), 0.05, z), turn(0, 8 * math.sin(n))), old, 0, angle=30)
        m.solid(blade([(0.25 * math.sin(n * 0.5), 0.12, z + 0.25), (0.25 * math.sin(n * 0.5), 0.3 * s + 0.05, z), (0.25 * math.sin(n * 0.5), 0.12, z - 0.3)], [0.05, 0.12, 0.04], None, 0.08, (1, 0, 0)), bone, 0, angle=30)
    return m.finish(**WARM)


def oasis():
    m = Model("site_desert_1")
    k = np.random.default_rng(31)
    # Water: a flat pool in three tones, reeds and stones around it.
    seg = 36
    v, f, c = [(0, 0.045, 0)], [], [col("277f92")]
    tones = [col("2a8497"), col("48a8a8"), col("a8cfae"), col("d8c088")]
    for ring_, r in enumerate((1.6, 3.0, 3.9, 4.35)):
        for i in range(seg):
            a = math.tau * i / seg
            w = r * (1 + 0.09 * math.sin(a * 3 + 1) + 0.05 * math.sin(a * 5))
            v.append((math.sin(a) * w * 1.15, 0.045 - 0.003 * ring_, math.cos(a) * w * 0.9))
            c.append(tones[ring_])
    for i in range(seg):
        f.append((0, 1 + i, 1 + (i + 1) % seg))
    for ring_ in range(3):
        for i in range(seg):
            a, b = 1 + ring_ * seg + i, 1 + ring_ * seg + (i + 1) % seg
            f += [(a, a + seg, b + seg), (a, b + seg, b)]
    v = np.array(v)
    tris = [t if np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]])[1] > 0 else (t[0], t[2], t[1]) for t in f]
    glow = [0.08] * (1 + seg * 2) + [0.04] * seg + [0.0] * seg
    m._add(v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(c), (0, 0, 0, 0), (1, 0, 0, 0), tris, np.array(glow), False)
    for i, (x, z, tall, lean) in enumerate(((-5.0, -2.6, 3.3, 0.7), (5.2, -1.6, 3.0, -0.8), (2.4, 4.6, 2.5, 0.5))):
        pts = [(x, -0.1, z), (x + 0.08 * lean, tall * 0.35, z), (x + 0.4 * lean, tall * 0.7, z), (x + lean, tall, z + 0.05)]
        m.solid(tube(pts, [0.27, 0.2, 0.17, 0.14], 8), lambda q: np.outer(0.85 + 0.2 * (np.sin(q[:, 1] * 11) > 0), col("8a6440")), 0, angle=40)
        top = np.array(pts[-1])
        for q in range(8):
            r = turn(0, q * 45 + 12 * (q % 2))
            long = 1.45 - 0.2 * (q % 2)
            m.solid(move(blade([(0, 0, 0), (0, 0.28, long * 0.35), (0, 0.16, long * 0.7), (0, -0.3, long)], [0.05, 0.21, 0.17, 0.0], None, 0.04, (0, 1, 0)), top, r), mix(col("4f8a35"), col("9ab040"), 0.5 * (q % 2)), 0, angle=30)
        for q in range(3):
            m.solid(move(lathe([(0, -0.09), (0.09, 0), (0, 0.09)], 6), top + (0.14 * math.sin(q * 2.1), -0.12, 0.14 * math.cos(q * 2.1))), col("b0602a"), 0)
    for i in range(26):
        a = k.uniform() * math.tau
        r = 4.5 + 0.7 * k.uniform()
        p = (math.sin(a) * r * 1.12, 0.0, math.cos(a) * r * 0.9)
        if i % 3 == 0:
            boulder(m, p, np.array((0.3, 0.22, 0.27)) * (0.7 + 0.7 * k.uniform()), SAND, 300 + i)
        else:
            tuft(m, p, 8, 0.55, col("6f9a3a"), 330 + i, 0.024, 0.5, col("b8c860"))
    for i in range(5):                                       # lily pads
        a, r = i * 1.35 + 0.4, 1.0 + 0.4 * i
        m.solid(move(lathe([(0, 0.012), (0.27, 0.01), (0.28, 0)], 9, arc=320), (math.sin(a) * r, 0.05, math.cos(a) * r * 0.8), turn(0, 70 * i)), col("4f9a3a"), 0, ao=False)
        if i % 2 == 0:
            for q in range(6):
                m.solid(move(blade([(0, 0, 0), (0, 0.08, 0.09), (0, 0.14, 0.13)], [0.02, 0.05, 0.0], None, 0.01, (0, 1, -0.4)), (math.sin(a) * r, 0.06, math.cos(a) * r * 0.8), turn(0, 60 * q)), col("ff9ac0"), 0, ao=False)
    return m.finish(**WARM)


def bazaar():
    m = Model("site_desert_2")
    k = np.random.default_rng(41)
    wood = col("8a6038")

    def tent(x, z, tones, w=1.75):
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.solid(tube([(x + sx * w * 0.82, 0, z + sz * w * 0.72), (x + sx * w * 0.82, 1.65, z + sz * w * 0.72)], 0.06, 6), wood, 0)
        seg = 24
        v, f = [], []
        for row, (r, y) in enumerate(((1.0, 1.55), (0.62, 1.98), (0.0, 2.6))):
            for i in range(seg):
                a = math.tau * i / seg
                sq = 1.0 / max(abs(math.sin(a)), abs(math.cos(a))) ** 0.75
                v.append((math.sin(a) * r * w * sq, y - (0.12 * (i % 2) if row == 0 else 0), math.cos(a) * r * w * 0.88 * sq))
        for row in range(2):
            for i in range(seg):
                q = (i + 1) % seg
                f.append((row * seg + i, row * seg + q, (row + 1) * seg + q, (row + 1) * seg + i))
        f.append(tuple(reversed(range(seg))))
        m.solid(move((np.array(v), f), (x, 0, z)), lambda q, cx=x, cz=z: np.where((np.floor(np.arctan2(q[:, 0] - cx, q[:, 2] - cz) / math.tau * 12 + 0.5) % 2 == 0)[:, None], tones[0], tones[1]), 0, angle=20)
        m.solid(move(lathe([(0, 0), (0.1, 0.08), (0, 0.24)], 7), (x, 2.55, z)), GOLD, 0)
        m.solid(move(chunk((w * 1.35, 0.1, 0.75), 0.02), (x, 0.82, z + 0.25)), wood, 0)
        for sx in (-1, 1):
            m.solid(move(chunk((0.1, 0.8, 0.6), 0.02), (x + sx * w * 0.55, 0.4, z + 0.25)), dark(wood, 0.2), 0)
        for i in range(6):                                   # fruit, spices, brass
            p = (x + (i - 2.5) * w * 0.22, 0.9, z + 0.25)
            m.solid(move(lathe([(0, 0), (0.17, 0.02), (0.15, 0.1), (0, 0.24)], 8), p), (col("e8902a"), col("c8302a"), col("f0d040"), col("7a9a3a"), col("d86a9a"), col("e8d8b0"))[i], 0, angle=50)
    tent(-4.6, -2.4, (col("c8402e"), col("f0dcae")))
    tent(4.4, -3.0, (col("2f7f9a"), col("f0dcae")))
    tent(0.2, 4.6, (col("d89a2a"), col("8a3a5a")), 1.6)
    for x, z, a, b, seed in ((-0.4, -0.6, 2.2, 1.4, 1), (2.6, 1.2, 1.7, 1.1, 2), (-3.4, 1.6, 1.8, 1.2, 3)):    # carpets
        n = 21
        red = (col("a83232"), col("2f5f8a"), col("b86a2a"))[seed - 1]
        g = np.array([[(x + (u - 0.5) * a * 2, 0.05 + 0.02 * math.sin(u * 9 + w * 5), z + (w - 0.5) * b * 2) for w in np.linspace(0, 1, n)] for u in np.linspace(0, 1, n + 4)])

        def tone(q, x=x, z=z, a=a, b=b, red=red):
            u, w = np.abs(q[:, 0] - x) / a, np.abs(q[:, 2] - z) / b
            e = np.maximum(u, w)
            c = np.tile(red, (len(q), 1))
            c[e > 0.72] = col("e8c878")
            c[e > 0.9] = dark(red, 0.3)
            c[(u + w) < 0.38] = col("e8c878")
            return c
        m.solid(sheet(g, 0.02), tone, 0, angle=70, ao=False)
    for i, (x, z, s) in enumerate(((-6.6, 1.6, 1.0), (-6.1, 2.4, 0.7), (6.4, 1.8, 0.95), (2.6, -5.0, 0.8), (6.9, 1.1, 0.6))):
        clay = (col("b8643a"), col("d8a06a"), col("8a4a34"))[i % 3]
        m.solid(move(lathe([(0, 0), (0.25, 0.02), (0.42, 0.35), (0.38, 0.62), (0.2, 0.82), (0.26, 0.92), (0.2, 0.9), (0, 0.7)], 11), (x, 0, z), None, s), lambda q, c=clay: np.where((np.sin(q[:, 1] * 16) > 0.8)[:, None], light(c, 0.4), c), 0, angle=50)
    for i, (x, z) in enumerate(((6.0, -0.2), (-1.9, -4.8))):
        m.solid(move(chunk((0.85, 0.7, 0.7), 0.04), (x, 0.35, z), turn(0, 20 + 30 * i)), wood, 0)
        m.solid(move(chunk((0.89, 0.1, 0.74), 0.02), (x, 0.5, z), turn(0, 20 + 30 * i)), IRON, 0)
    for i in range(9):                                       # lanterns on a line between two tents
        t = i / 8
        p = np.array((-4.6 + 9.0 * t, 2.3 - 1.0 * math.sin(math.pi * t) * 0.6, -2.4 - 0.6 * t))
        m.solid(move(lathe([(0, -0.16), (0.09, -0.1), (0.1, 0.04), (0, 0.12)], 7), p), (col("ffb03a"), col("ff6a4a"), col("ffe08a"))[i % 3], 0, glow=0.9, ao=False)
        if i:
            m.solid(tube([was + (0, 0.13, 0), p + (0, 0.13, 0)], 0.014, 3), dark(wood, 0.4), 0, ao=False)
        was = p
    return m.finish(**WARM)


def fallen_king():
    return colossus("site_desert_3", light(SAND, 0.1), None, "king")


# --- Buz Mahzeni -------------------------------------------------------------------------------------------------------

def snow_on(m, balls, tris=200, voxel=0.08):
    m.blob([ball(a, r) for a, r in balls], SNOW, 0, k=0.12, voxel=voxel, tris=tris)


def throne():
    m = Model("site_vault_0")
    deep, pale = col("3f7fb8"), col("c8f4ff")

    def ice(v, top=3.2):
        return mix(np.tile(deep, (len(v), 1)), np.tile(pale, (len(v), 1)), np.clip(v[:, 1:2] / top, 0, 1))
    paving(m, -3.0, 3.0, -4.6, 7.4, 4, 8, col("6f8fb0"), 51, 0.12)
    # Steps, the seat, a fan of ice behind it, and he who still sits there.
    for i in range(3):
        block(m, (0, 0.14 + 0.24 * i, -6.4 - 0.25 * i), (4.4 - 0.8 * i, 0.26, 3.0 - 0.5 * i), FROST, 60 + i, None, 0.05, 0.01)
    block(m, (0, 1.15, -6.9), (1.5, 0.75, 1.2), light(FROST, 0.05), 64, None, 0.06, 0.02)
    block(m, (0, 2.0, -7.45), (1.6, 2.1, 0.35), light(FROST, 0.1), 65, None, 0.06, 0.02)
    for side in (-1, 1):
        block(m, (0.78 * side, 1.6, -6.85), (0.26, 0.55, 1.1), light(FROST, 0.1), 66 + side, None, 0.05, 0.01)
    for i in range(9):
        a = math.radians((i - 4) * 19)
        tall = 2.0 - 0.17 * abs(i - 4)
        m.solid(move(lathe([(0.17, 0), (0.2, tall * 0.55), (0, tall)], 6), (math.sin(a) * 0.75, 1.6 + math.cos(a) * 0.5, -7.65), turn(-6, 0, -math.degrees(a))), ice, 0, angle=10, glow=0.22)
    j = (0, 2.1, -6.75)
    skull(m, col("d8e6ee"), 1.15, (0, 2.45 - m.at[HEAD][1], -6.75), eye=col("7fe8ff"), tris=240, glow=1.0, bone_id=HEAD)
    m.blob([ball((0, 1.85, -6.85), (0.36, 0.42, 0.26)), cap((-0.34, 2.05, -6.85), (-0.72, 1.75, -6.7), 0.1, 0.07), cap((0.34, 2.05, -6.85), (0.72, 1.75, -6.7), 0.1, 0.07), cap((-0.18, 1.55, -6.6), (-0.24, 1.5, -6.1), 0.13, 0.1), cap((0.18, 1.55, -6.6), (0.24, 1.5, -6.1), 0.13, 0.1), cap((-0.24, 1.5, -6.1), (-0.24, 0.85, -6.05), 0.1, 0.08), cap((0.24, 1.5, -6.1), (0.24, 0.85, -6.05), 0.1, 0.08)], col("5a7088"), 0, k=0.08, voxel=0.05, tris=360)
    for i in range(5):
        a = math.radians((i - 2) * 36)
        m.solid(move(horn([(0, 0, 0), (0, 0.16, 0.02), (0, 0.34, 0.0)], 0.06, 5), (math.sin(a) * 0.24, 2.6, -6.72 + math.cos(a) * 0.2)), GOLD, 0)
    # Two rows of his guard, frozen where they stood.
    for i, (x, z) in enumerate(((-4.6, -3.4), (4.6, -3.4), (-4.6, 1.2), (4.6, 1.2), (-4.6, 5.8), (4.6, 5.8))):
        s = 1 if x < 0 else -1
        block(m, (x, 0.2, z), (1.35, 0.4, 1.35), FROST, 80 + i, None, 0.06, 0.02)
        steel = col("7f9ab8")
        b = np.array((x, 0.4, z))
        m.blob([cap(b + (-0.16, 0, 0), b + (-0.14, 0.75, 0), 0.13, 0.16), cap(b + (0.16, 0, 0), b + (0.14, 0.75, 0), 0.13, 0.16), ball(b + (0, 1.1, 0), (0.36, 0.45, 0.26)), ball(b + (0, 1.78, 0.02), (0.2, 0.24, 0.22)), ball(b + (-0.42, 1.38, 0), 0.2), ball(b + (0.42, 1.38, 0), 0.2),
                cap(b + (-0.44, 1.35, 0), b + (-0.36, 1.0, 0.3), 0.1), cap(b + (0.44, 1.35, 0), b + (0.36, 1.0, 0.3), 0.1), cap(b + (-0.36, 1.0, 0.3), b + (0, 1.05, 0.42), 0.09), cap(b + (0.36, 1.0, 0.3), b + (0, 1.05, 0.42), 0.09)], steel, 0, k=0.07, voxel=0.05, tris=420)
        m.solid(blade([b + (0, 1.0, 0.44), b + (0, 0.5, 0.46), b + (0, 0.02, 0.48)], [0.1, 0.09, 0.0], None, 0.03, (0, 0, 1)), light(steel, 0.4), 0, angle=20)
        m.solid(move(chunk((0.46, 0.08, 0.08), 0.02), b + (0, 1.05, 0.45)), steel, 0)
        m.solid(move(chunk((0.26, 0.04, 0.05), 0.01), b + (0, 1.78, 0.22)), col("7fe8ff"), 0, glow=0.9)
        for q in range(3):
            a = q * 2.1 + i
            tall = 1.3 + 0.5 * ((q + i) % 3)
            m.solid(move(lathe([(0.2, 0), (0.22, tall * 0.55), (0, tall)], 6), b + (0.5 * math.sin(a), -0.35, 0.5 * math.cos(a)), turn(10 * math.cos(a), 0, -10 * math.sin(a))), ice, 0, angle=10, glow=0.16)
        snow_on(m, [(b + (0, 2.0, 0), (0.17, 0.07, 0.17)), (b + (-0.42, 1.57, 0), (0.19, 0.07, 0.18)), (b + (0.42, 1.57, 0), (0.19, 0.07, 0.18))], 70, 0.05)
    snow_on(m, [((-1.9, 0.1, -5.2), (0.9, 0.26, 0.6)), ((2.0, 0.1, -5.3), (0.8, 0.24, 0.6)), ((0, 3.1, -7.5), (0.6, 0.12, 0.25))], 160)
    return m.finish(**COLD)


def tombs():
    m = Model("site_vault_1")
    k = np.random.default_rng(71)
    stone = col("7f98b4")
    mosaic(m, [(0, 0.8, 8, (col("5f86b0"), col("9fc4e0"))), (0.85, 1.6, 16, (stone,)), (1.65, 1.95, 32, (col("9fc4e0"), stone)), (2.0, 3.0, 20, (stone, dark(stone, 0.12)))], 0.04, 72, 0.025, 0.1)
    m.solid(lathe([(0.8, 0), (0.7, 0.2), (0.36, 0.34), (0.3, 1.0), (0.5, 1.15), (0.55, 1.25)], 8), stone, 0, angle=25)
    m.solid(move(lathe([(0, 0), (0.3, 0.42), (0.27, 0.95), (0, 1.35)], 6), (0, 1.28, 0)), lambda v: mix(np.tile(col("3f9fe0"), (len(v), 1)), np.tile(col("e8ffff"), (len(v), 1)), np.clip((v[:, 1:2] - 1.2) / 1.4, 0, 1)), 0, angle=8, glow=0.7)
    for i in range(5):
        a = math.radians(-116 + 58 * i) + math.pi
        x, z = 5.8 * math.sin(a), 5.8 * math.cos(a)
        r = turn(0, math.degrees(a))

        def at(p, x=x, z=z, r=r):
            return np.array((x, 0, z)) + r @ np.array(p)
        block(m, at((0, 0.36, 0)), (1.25, 0.72, 2.2), stone, 90 + i, r, 0.06, 0.02)
        block(m, at((0.12 * (i % 2), 0.82, 0.1 * (i % 3))), (1.4, 0.2, 2.36), light(stone, 0.1), 96 + i, r @ turn(0, 5 * (i % 2)), 0.05, 0.02)
        # The dead lie carved on their lids.
        m.blob([ball(at((0, 1.05, 0.72)), 0.18), cap(at((0, 1.0, 0.42)), at((0, 1.0, -0.1)), 0.24, 0.2), cap(at((0.09, 0.98, -0.1)), at((0.09, 0.98, -0.85)), 0.12, 0.08), cap(at((-0.09, 0.98, -0.1)), at((-0.09, 0.98, -0.85)), 0.12, 0.08), cap(at((-0.24, 1.0, 0.4)), at((0, 1.14, 0.12)), 0.08), cap(at((0.24, 1.0, 0.4)), at((0, 1.14, 0.12)), 0.08)], light(stone, 0.2), 0, k=0.08, voxel=0.045, tris=230)
        m.solid(blade([at((0, 1.2, 0.3)), at((0, 1.18, -0.2)), at((0, 1.14, -0.8))], [0.06, 0.06, 0.0], None, 0.02, (0, 1, 0)), light(FROST, 0.4), 0)
        snow_on(m, [(at((0.5, 0.94, -0.6)), (0.3, 0.08, 0.5)), (at((-0.75, 0.05, 0.5)), (0.35, 0.22, 0.8)), (at((0.8, 0.04, -0.3)), (0.3, 0.2, 0.9))], 110)
        for q in range(3):
            p = at((0.95 * (-1) ** q, 0, 1.2 - 0.3 * q))
            h = 0.2 + 0.14 * q
            m.solid(move(lathe([(0.07, 0), (0.07, h), (0.03, h + 0.02)], 7), p), col("dfe8f0"), 0)
            m.solid(move(horn([(0, 0, 0), (0, 0.08, 0), (0, 0.17, 0)], 0.04, 5), p + (0, h, 0)), col("6fe0ff"), 0, glow=1.0)
    for i in range(7):
        a, r = k.uniform() * math.tau, 6.8 + 1.0 * k.uniform()
        boulder(m, (r * math.sin(a), 0.05, r * math.cos(a)), np.array((0.4, 0.34, 0.38)) * (0.6 + 0.6 * k.uniform()), FROST, 110 + i, SNOW, cap_at=0.25)
    return m.finish(**COLD)


def frozen_pond():
    """Smooth ice to walk on, dark below, with something large asleep in it."""
    m = Model("site_vault_2")
    seg = 40
    tones = [col("2f6a94"), col("4f94bc"), col("8fc8e0"), col("e4f2fa")]
    v, f, c = [(0, 0.03, 0)], [], [col("245a84")]
    for ring_, r in enumerate((2.2, 3.9, 5.0, 5.7)):
        for i in range(seg):
            a = math.tau * i / seg
            w = r * (1 + 0.07 * math.sin(a * 2 + 0.6) + 0.05 * math.sin(a * 5 + 2))
            v.append((math.sin(a) * w * 1.2, 0.03 + (0.03 if ring_ == 3 else 0), math.cos(a) * w * 0.86))
            c.append(tones[ring_])
    for i in range(seg):
        f.append((0, 1 + i, 1 + (i + 1) % seg))
    for ring_ in range(3):
        for i in range(seg):
            a, b = 1 + ring_ * seg + i, 1 + ring_ * seg + (i + 1) % seg
            f += [(a, a + seg, b + seg), (a, b + seg, b)]
    v = np.array(v)
    tris = [t if np.cross(v[t[1]] - v[t[0]], v[t[2]] - v[t[0]])[1] > 0 else (t[0], t[2], t[1]) for t in f]
    m._add(v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(c), (0, 0, 0, 0), (1, 0, 0, 0), tris, np.array([0.1] * len(v)), False)

    def flat(points, w, tone, y, glow=0.0):
        pts = [(x, y, z) for x, z in points]
        m.solid(blade(pts, w, None, 0.004, (0, 1, 0)), tone, 0, angle=80, ao=False, glow=glow)
    # The shadow of a serpent under the ice, and cracks above it.
    n = 22
    body = [(-4.2 + 8.0 * t, 1.5 * math.sin(t * 7.5) * (1 - 0.35 * t)) for t in np.linspace(0, 1, n)]
    flat(body, [0.02 + 0.5 * math.sin(math.pi * min(1, t * 1.15)) ** 0.7 for t in np.linspace(0, 0.87, n)], col("16405f"), 0.036)
    flat([(3.5, 0.75), (4.1, 0.55), (4.7, 0.5)], [0.5, 0.42, 0.05], col("16405f"), 0.038)
    flat([(4.15, 0.82), (4.25, 0.78), (4.36, 0.74)], [0.0, 0.07, 0.0], col("7ff0ff"), 0.046, 1.0)
    k = np.random.default_rng(5)
    for i in range(7):
        a = i * 0.9
        x, z = 1.0 * math.sin(a * 2), 0.6 * math.cos(a)
        pts = [(x, z)]
        for q in range(5):
            a += 0.5 * k.normal()
            x += math.sin(a) * 0.75
            z += math.cos(a) * 0.55
            pts.append((x, z))
        flat(pts, [0.035, 0.03, 0.026, 0.02, 0.012, 0.0], col("e8faff"), 0.05)
    for i in range(18):
        a = k.uniform() * math.tau
        p = np.array((math.sin(a) * 6.6, 0.0, math.cos(a) * 4.9))
        if i % 3 == 0:
            boulder(m, p, np.array((0.36, 0.3, 0.34)) * (0.6 + 0.7 * k.uniform()), FROST, 130 + i, SNOW, cap_at=0.25)
        elif i % 3 == 1:
            tuft(m, p, 8, 0.45, col("7f9fb4"), 150 + i, 0.02, 0.5, SNOW)
        else:
            snow_on(m, [(p, (0.8, 0.2, 0.6))], 40, 0.1)
    return m.finish(**COLD)


# --- Kül Kalesi --------------------------------------------------------------------------------------------------------

def altar():
    m = Model("site_keep_0")
    ember, hot = col("d8400f"), col("ff9a30")
    stone = light(BASALT, 0.06)
    # A burning circle in the floor.
    mosaic(m, [(0, 0.9, 8, (stone, dark(stone, 0.2))), (1.1, 2.0, 16, (stone,)), (2.2, 3.4, 20, (dark(stone, 0.12), stone)), (3.6, 4.4, 28, (stone,))], 0.05, 161, 0.03, 0.05)
    for r, w in ((1.0, 0.055), (2.1, 0.055), (3.5, 0.06)):
        pts = [(math.sin(a) * r, 0.045, math.cos(a) * r) for a in np.linspace(0, math.tau, 41)]
        m.solid(blade(pts, [w] * 41, None, 0.004, (0, 1, 0)), ember, 0, angle=80, ao=False, glow=0.35)
    for i in range(8):
        a = math.tau * i / 8
        m.solid(blade([(math.sin(a) * 1.05, 0.05, math.cos(a) * 1.05), (math.sin(a) * 1.6, 0.05, math.cos(a) * 1.6), (math.sin(a) * 3.45, 0.05, math.cos(a) * 3.45)], [0.02, 0.075, 0.0], None, 0.004, (0, 1, 0)), ember, 0, angle=80, ao=False, glow=0.35)
    # The dragon of black stone, wings half open, fire in its mouth.
    b = np.array((0, 0.0, -5.6))
    for i in range(2):
        block(m, b + (0, 0.25 + 0.4 * i, 0), (3.6 - 0.7 * i, 0.45, 2.8 - 0.6 * i), BASALT, 170 + i, None, 0.07, 0.02)
    black = col("3a3440")
    m.blob([ball(b + (0, 1.45, -0.1), (0.62, 0.72, 0.8)), cap(b + (0, 1.7, 0.3), b + (0, 2.5, 0.75), 0.4, 0.25), cap(b + (0, 2.5, 0.75), b + (0, 2.72, 1.1), 0.25, 0.22), ball(b + (0, 2.72, 1.25), (0.27, 0.23, 0.33)), cap(b + (0, 2.68, 1.4), b + (0, 2.56, 1.85), 0.2, 0.12),
            cap(b + (0.45, 1.3, 0.4), b + (0.6, 0.85, 0.85), 0.25, 0.16), cap(b + (-0.45, 1.3, 0.4), b + (-0.6, 0.85, 0.85), 0.25, 0.16), cap(b + (0, 1.2, -0.7), b + (0.9, 0.9, -1.1), 0.34, 0.2), cap(b + (0.9, 0.9, -1.1), b + (1.7, 0.95, -0.5), 0.2, 0.07)], black, 0, k=0.18, voxel=0.07, tris=900)
    for side in (-1, 1):
        m.solid(horn([b + (0.13 * side, 2.9, 1.15), b + (0.24 * side, 3.2, 0.85), b + (0.3 * side, 3.3, 0.45)], 0.085, 6), col("8a7a70"), 0, angle=60)
        m.solid(move(lathe([(0, -0.045), (0.06, 0), (0, 0.045)], 6), b + (0.2 * side, 2.8, 1.38)), hot, 0, glow=1.0)
        root, wrist = b + (0.4 * side, 1.9, -0.25), b + (1.55 * side, 2.95, -0.5)
        m.solid(tube([root, b + (1.0 * side, 2.55, -0.4), wrist], [0.15, 0.11, 0.09], 6), black, 0, angle=60)
        tips = [b + (2.7 * side, 2.5, -0.65), b + (2.45 * side, 1.7, -0.6), b + (1.85 * side, 1.15, -0.5), b + (0.9 * side, 1.2, -0.4)]
        for p in tips[:3]:
            m.solid(horn([wrist, mix(wrist, p, 0.55) + (0.0, 0.12, 0), p], 0.07, 5), black, 0, angle=60)
        pts = [wrist] + tips
        v = np.array([root] + pts + [mix(pts[i], pts[i + 1], 0.5) * (1, 1, 1) + (-0.12 * side, 0.12, 0) for i in range(1, 4)])
        f = [(0, 1, 2), (0, 2, 6), (0, 6, 3), (0, 3, 7), (0, 7, 4), (0, 4, 8), (0, 8, 5)]
        vv = np.concatenate([v, v - (0, 0, 0.05)])
        m.solid((vv, f + [tuple(x + 9 for x in reversed(t)) for t in f]), col("6a2a22"), 0, angle=20)
    for i in range(4):
        m.solid(move(horn([(0, 0, 0), (0, -0.05, 0.2), (0, -0.12 + 0.05 * i, 0.5)], 0.1 - 0.015 * i, 5), b + (0.03 * (-1) ** i, 2.52, 1.8), turn(0, 9 * (i - 1.5))), mix(ember, hot, 0.3 * i), 0, glow=1.0)
    for x in (-5.2, 5.2):
        for z in (-2.4, 3.6):
            block(m, (x, 0.2, z), (1.0, 0.4, 1.0), BASALT, 180 + int(x + z), None, 0.06, 0.02)
            lamp(m, (x, 0.35, z), 1.35)
    return m.finish(**HOT)


def forge():
    m = Model("site_keep_1")
    ember, hot = col("ff5a14"), col("ffc04a")
    # The furnace: a squat tower with a glowing mouth and a chimney.
    b = np.array((0, 0, -4.2))
    for ring_ in range(5):
        n = 10
        r = 1.75 - 0.13 * ring_
        for i in range(n):
            a = math.tau * (i + 0.5 * (ring_ % 2)) / n
            if ring_ in (1, 2) and abs(math.sin(a)) < 0.45 and math.cos(a) > 0:
                continue
            block(m, b + (math.sin(a) * r, 0.24 + 0.44 * ring_, math.cos(a) * r), (1.08 - 0.07 * ring_, 0.46, 0.5), BASALT, 200 + ring_ * 11 + i, turn(0, math.degrees(a)), 0.05, 0.02)
    m.solid(move(lathe([(1.15, 0), (0.7, 0.6), (0.55, 1.15), (0.66, 1.25), (0.5, 1.25), (0, 1.0)], 12), b + (0, 2.25, 0)), dark(BASALT, 0.1), 0, angle=30)
    m.solid(move(lathe([(0, 0.0), (0.5, 0.05), (0.52, -0.05)], 10), b + (0, 3.38, 0)), ember, 0, glow=1.0)
    m.solid(move(chunk((1.25, 1.0, 0.3), 0.1), b + (0, 0.92, 1.35)), ember, 0, glow=1.0)
    for i in range(6):
        m.solid(move(horn([(0, 0, 0), (0.03, 0.28, 0.04), (-0.02, 0.72 - 0.05 * i, 0.02)], 0.15, 5), b + ((i - 2.5) * 0.2, 0.55, 1.55), turn(0, 40 * i)), mix(ember, hot, 0.3 * (i % 3)), 0, angle=60, glow=1.0)
    pts = [b + (0.25, 0.25, 1.7), b + (0.5, 0.06, 2.5), b + (0.1, 0.05, 3.3), b + (0.35, 0.05, 4.2)]      # metal running out
    m.solid(blade(pts, [0.2, 0.17, 0.2, 0.08], None, 0.03, (0, 1, 0)), hot, 0, angle=80, ao=False, glow=1.0)
    # Anvil on its block, the sword still on it.
    a = np.array((-3.6, 0, 1.4))
    m.solid(move(lathe([(0.55, 0), (0.5, 0.5)], 10), a), WOOD, 0, angle=40)
    m.solid(move(chunk((0.5, 0.32, 0.4), 0.05, 0.8), a + (0, 0.66, 0)), IRON, 0)
    m.solid(move(chunk((1.05, 0.24, 0.46), 0.05), a + (0.05, 0.92, 0)), light(IRON, 0.12), 0)
    m.solid(horn([a + (-0.45, 0.94, 0), a + (-0.75, 0.97, 0), a + (-1.0, 1.0, 0)], 0.15, 7), light(IRON, 0.12), 0, angle=60)
    m.solid(blade([a + (-0.6, 1.07, 0.02), a + (0.2, 1.07, 0.05), a + (1.0, 1.07, 0.08)], [0.0, 0.075, 0.075], None, 0.025, (0, 1, 0)), hot, 0, angle=20, glow=0.9)
    # Racks with blades, a barrel of water, chains and ingots.
    for x, z, w in ((4.6, -0.4, 1), (3.8, 4.0, -1)):
        p = np.array((x, 0, z))
        for side in (-1, 1):
            m.solid(move(chunk((0.14, 1.6, 0.14), 0.03), p + (0.75 * side, 0.8, 0)), dark(WOOD, 0.2), 0)
        for y in (0.45, 1.35):
            m.solid(move(chunk((1.75, 0.12, 0.12), 0.02), p + (0, y, 0.02)), dark(WOOD, 0.1), 0)
        for i in range(4):
            q = p + (-0.54 + 0.36 * i, 0, 0.14)
            m.solid(blade([q + (0, 1.55, 0), q + (0, 0.9, 0), q + (0, 0.12, 0.05)], [0.05, 0.075, 0.0], None, 0.022, (0, 0, 1)), light(IRON, 0.35 + 0.1 * (i % 2)), 0, angle=20)
            m.solid(move(chunk((0.24, 0.05, 0.06), 0.01), q + (0, 1.52, 0)), GOLD, 0)
    m.solid(move(lathe([(0.42, 0), (0.52, 0.4), (0.42, 0.85), (0.36, 0.85), (0.36, 0.7), (0, 0.7)], 12), (-4.8, 0, -1.6)), WOOD, 0, angle=35)
    m.solid(move(lathe([(0, 0.01), (0.36, 0)], 12), (-4.8, 0.72, -1.6)), col("4a7f9a"), 0)
    for i in range(7):
        m.solid(move(chunk((0.34, 0.14, 0.16), 0.03, 0.8), (-1.9 + 0.19 * (i % 3) - 0.1 * (i // 3), 0.09 + 0.15 * (i // 3), 3.9 + 0.12 * (i // 3)), turn(0, 90)), (GOLD, light(IRON, 0.3))[i % 2], 0)
    return m.finish(**HOT)


def cages():
    m = Model("site_keep_2")
    rust = col("6a4a3c")
    k = np.random.default_rng(61)
    for i, (x, z, lean) in enumerate(((-4.8, -1.6, 5), (4.6, -2.4, -6), (0.2, 4.4, 4))):
        p = np.array((x, 0, z))
        block(m, p + (0, 0.16, 0), (1.1, 0.32, 1.1), BASALT, 250 + i, None, 0.05, 0.02)
        s = 1 if i % 2 == 0 else -1
        m.solid(tube([p + (0, 0.2, 0), p + (0.02 * lean, 2.5, 0), p + (0.45 * s, 3.0, 0), p + (1.1 * s, 2.95, 0)], [0.13, 0.11, 0.09, 0.07], 7), dark(WOOD, 0.35), 0, angle=50)
        c = p + (1.1 * s, 1.75, 0)
        m.solid(tube([c + (0, 1.15, 0), c + (0, 0.62, 0)], 0.028, 4), IRON, 0)
        for y, r in ((0.55, 0.12), (0.3, 0.42), (-0.6, 0.45)):
            m.solid(tube([c + (math.sin(a) * r, y, math.cos(a) * r) for a in np.linspace(0, math.tau, 13)], 0.03, 4), rust, 0, angle=60)
        for q in range(8):
            a = math.tau * q / 8
            m.solid(tube([c + (math.sin(a) * 0.12, 0.55, math.cos(a) * 0.12), c + (math.sin(a) * 0.42, 0.3, math.cos(a) * 0.42), c + (math.sin(a) * 0.45, -0.6, math.cos(a) * 0.45)], 0.022, 4), rust, 0, angle=60)
        m.solid(move(lathe([(0, -0.03), (0.44, -0.02), (0.44, 0.02), (0, 0.03)], 10), c + (0, -0.6, 0)), dark(rust, 0.2), 0)
        skull(m, BONE, 0.9, c + (0, -0.36, 0.06) - m.at[HEAD], eye=col("2a1a14"), tris=120, glow=0.0, bone_id=HEAD)
    # A pit of bones between them, spears around it.
    m.blob([ball((0, -0.28, 0), (2.3, 0.52, 1.9))], dark(BASALT, 0.25), 0, voxel=0.14, tris=110)
    for i in range(16):
        a, r = k.uniform() * math.tau, 1.7 * math.sqrt(k.uniform())
        p = np.array((math.sin(a) * r, 0.24 - 0.07 * r, math.cos(a) * r * 0.85))
        if i % 3 == 0:
            skull(m, BONE * (0.8 + 0.2 * k.uniform()), 0.95, p + (0, 0.08, 0) - m.at[HEAD], eye=col("2a1a14"), jaw=False, tris=90, glow=0.0, bone_id=HEAD)
        else:
            d = turn(20 * k.normal(), 360 * k.uniform()) @ np.array((0, 0, 0.36))
            m.solid(tube([p - d, p, p + d], [0.05, 0.03, 0.055], 5), BONE * (0.75 + 0.25 * k.uniform()), 0, angle=60)
    for i in range(6):
        a = math.tau * (i + 0.3) / 6
        p = np.array((math.sin(a) * 2.7, 0, math.cos(a) * 2.3))
        d = turn(10 * k.normal(), 0, 12 * k.normal())
        m.solid(move(tube([(0, -0.1, 0), (0, 1.5, 0)], 0.035, 5), p, d), WOOD, 0)
        m.solid(move(blade([(0, 1.45, 0), (0, 1.62, 0), (0, 1.95, 0)], [0.03, 0.08, 0.0], None, 0.025, (0, 0, 1)), p, d), light(IRON, 0.25), 0, angle=20)
    return m.finish(**HOT)


def broken_gate():
    m = Model("site_keep_3")
    k = np.random.default_rng(81)
    red = col("8c1f1a")
    for side in (-1, 1):
        tall = 5 if side < 0 else 3
        for row in range(tall):
            for i in range(4):
                a = math.tau * (i + 0.5 * (row % 2)) / 4 + 0.785
                block(m, (5.0 * side + math.sin(a) * 0.72, 0.3 + 0.56 * row, math.cos(a) * 0.72), (1.35, 0.58, 0.75), BASALT, 300 + 40 * (side > 0) + row * 5 + i, turn(0, math.degrees(a)), 0.06, 0.03)
        y = 0.3 + 0.56 * tall
        for i in range(4):
            r = turn(0, 90 * i + 45)
            m.solid(move(horn([(0, 0, 0), (0, 0.35, 0.16), (0, 0.8, 0.06)], 0.13, 5), r @ np.array((0, 0, 1.0)) + (5.0 * side, y - 0.3, 0), r), IRON, 0, angle=60)
        m.solid(move(chunk((0.75, 1.5, 0.05), 0.02), (5.0 * side, 1.15, 1.18)), red, 0)
        m.solid(move(blade([(0, -0.3, 0), (0, 0, 0), (0, 0.32, 0)], [0, 0.2, 0], None, 0.03, (0, 0, 1)), (5.0 * side, 1.25, 1.22)), GOLD, 0)
        lamp(m, (8.6 * side, 0, 2.2), 1.25)
    # One wing of the gate leans on its tower, the other lies on the ground.
    for i in range(5):
        m.solid(move(chunk((0.36, 2.2 - 0.16 * (i % 3), 0.14), 0.03), (-3.62 + 0.02 * i, 1.1, -0.75 + 0.38 * i), turn(0, 90, 9)), WOOD * (0.55 + 0.12 * (i % 2)), 0, angle=25)
        m.solid(move(chunk((0.38, 0.13, 2.4 - 0.2 * (i % 3)), 0.03), (1.1 + 0.4 * i, 0.09, 2.6 + 0.1 * i), turn(0, 24, 2)), WOOD * (0.55 + 0.12 * (i % 2)), 0, angle=25)
    for z in (1.9, 3.4):
        m.solid(move(chunk((2.2, 0.09, 0.2), 0.02), (1.95, 0.18, z), turn(0, 24)), IRON, 0)
    # A chain across, slack in the middle.
    pts = [(-4.2 + 8.4 * t, 1.9 - 1.75 * math.sin(math.pi * t) ** 0.7, -0.3) for t in np.linspace(0, 1, 27)]
    for i in range(26):
        a, b = np.array(pts[i]), np.array(pts[i + 1])
        d = (b - a) / np.linalg.norm(b - a)
        s = np.cross(d, (0, 0, 1)) if i % 2 else np.array((0, 0, 1.0))
        mid = (a + b) / 2
        m.solid(tube([mid + d * 0.24 * math.cos(q) + s * 0.1 * math.sin(q) for q in np.linspace(0, math.tau, 9)], 0.033, 4), light(IRON, 0.1), 0, angle=60)
    for i in range(12):
        a, r = k.uniform() * math.tau, 1.5 + 4.0 * k.uniform()
        boulder(m, (r * math.sin(a) * 1.2, 0.03, r * math.cos(a) * 0.8), np.array((0.34, 0.26, 0.32)) * (0.5 + 0.7 * k.uniform()), BASALT, 380 + i)
    return m.finish(**HOT)


ALL = [temple, graveyard, garden, fallen_knight, leviathan, oasis, bazaar, fallen_king, throne, tombs, frozen_pond, altar, forge, cages, broken_gate]

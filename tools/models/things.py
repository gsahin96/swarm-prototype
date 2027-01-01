"""Weapons in flight, loot, helpers and buildings. Sizes and origins are those the views place them by (see models.gd)."""
from sculpt import *
from monsters import ease, horn, arc3, skull, BONE, IRON, WOOD, LEATHER, GOLD
from places import block, boulder, column, ivy, tuft, MARBLE, SAND, FROST, ICE, SNOW, MOSS, LEAF

STEEL = col("c2cbd9")


def _done(m, **kw):
    kw.setdefault("noise", 0.05)
    kw.setdefault("floor", False)
    return m.finish(**kw)


def axe():
    m = Model("axe")
    m.solid(tube([(0, 0, -0.56), (0, 0, -0.2), (0.02, 0, 0.62)], [0.045, 0.042, 0.05], 7), WOOD, 0, angle=60)
    m.solid(tube([(0, 0, -0.42), (0, 0, -0.2)], 0.056, 7), col("8a2c22"), 0, angle=60)
    m.solid(blade([(0.02, 0, 0.38), (0.24, 0, 0.38), (0.46, 0, 0.38), (0.68, 0, 0.38)], [0.1, 0.13, 0.24, 0.35], [0.1, 0.13, 0.24, 0.35], 0.05, (0, 1, 0)), lambda v: np.where((v[:, 0] > 0.6)[:, None], col("ffffff"), STEEL), 0, angle=25)
    m.solid(blade([(-0.02, 0, 0.38), (-0.2, 0, 0.38), (-0.4, 0, 0.36)], [0.1, 0.07, 0], None, 0.045, (0, 1, 0)), dark(STEEL, 0.25), 0, angle=25)
    m.solid(move(lathe([(0.07, -0.13), (0.085, 0), (0.07, 0.13)], 8), (0.01, 0, 0.38), ALONG_Z), GOLD, 0)
    return _done(m, ground=0.95, top=1.0)


def hammer():
    m = Model("hammer")
    m.solid(tube([(0, 0, -0.72), (0, 0, 0.3)], 0.055, 8), WOOD, 0, angle=60)
    m.solid(tube([(0, 0, -0.62), (0, 0, -0.36)], 0.068, 8), col("f4ecd8"), 0, angle=60)
    m.solid(move(chunk((0.62, 0.42, 0.42), 0.05), (0, 0, 0.4)), col("f0dfae"), 0, angle=30)
    for side in (-1, 1):
        m.solid(move(chunk((0.2, 0.54, 0.54), 0.06), (0.38 * side, 0, 0.4)), GOLD, 0, angle=30)
        m.solid(move(lathe([(0, 0.03), (0.13, 0.02), (0.15, 0)], 10), (0, 0.21 * side, 0.4), turn(0 if side > 0 else 180)), col("fff0a8"), 0, glow=0.7)
    m.solid(move(lathe([(0, -0.07), (0.07, 0), (0, 0.07)], 7), (0, 0, -0.74)), GOLD, 0)
    return _done(m, ground=0.95, top=1.0)


def keg():
    m = Model("keg")
    blue = col("2a66b4")          # ours, so not red: red is what hurts us (view/sides.gd)
    m.solid(lathe([(0.27, 0.0), (0.34, 0.16), (0.365, 0.38), (0.34, 0.6), (0.27, 0.76)], 14), lambda v: np.outer(0.92 + 0.1 * np.sign(np.sin(np.arctan2(v[:, 0], v[:, 2]) * 7)), blue), 0, angle=30)
    for y, r in ((0.14, 0.34), (0.38, 0.372), (0.62, 0.34)):
        m.solid(move(lathe([(r, -0.035), (r + 0.02, 0), (r, 0.035)], 14), (0, y, 0)), IRON, 0)
    m.solid(tube(arc3((0, 0.74, 0), (0.06, 0.96, 0.02), (-0.04, 0.02, 0)), 0.024, 5), col("d8c8a0"), 0, angle=60)
    m.solid(move(lathe([(0, -0.06), (0.06, 0), (0, 0.12)], 6), (0.06, 0.98, 0.02)), col("ffc23a"), 0, glow=1.0)
    return _done(m, floor=True)


def flask_red():
    m = Model("potion")
    glass = col("22c860")         # green heals, red hurts
    m.solid(lathe([(0, 0.0), (0.2, 0.03), (0.28, 0.2), (0.25, 0.38), (0.11, 0.5), (0.09, 0.66), (0.12, 0.7)], 12), lambda v: mix(np.tile(glass, (len(v), 1)), np.tile(col("d4ffe2"), (len(v), 1)), ease(0.36, 0.62, v[:, 1])[:, None]), 0, angle=60, glow=0.25)
    m.solid(move(lathe([(0.08, 0), (0.095, 0.1), (0, 0.13)], 8), (0, 0.68, 0)), WOOD, 0)
    m.solid(move(lathe([(0.11, -0.025), (0.125, 0), (0.11, 0.025)], 10), (0, 0.52, 0)), GOLD, 0)
    m.solid(move(chunk((0.07, 0.2, 0.03), 0.01), (0, 0.22, 0.275)), col("ffffff"), 0, glow=0.4)
    m.solid(move(chunk((0.2, 0.07, 0.03), 0.01), (0, 0.22, 0.275)), col("ffffff"), 0, glow=0.4)
    return _done(m)


def coin():
    m = Model("coin")
    m.solid(move(lathe([(0, -0.03), (0.15, -0.03), (0.17, -0.045), (0.21, -0.035), (0.21, 0.035), (0.17, 0.045), (0.15, 0.03), (0, 0.03)], 16), (0, 0.3, 0), ALONG_Z), GOLD, 0, angle=40, glow=0.12)
    for side in (-1, 1):
        m.solid(move(blade([(0, -0.09, 0), (0, 0, 0), (0, 0.09, 0)], [0, 0.06, 0], None, 0.02, (0, 0, 1)), (0, 0.3, 0.035 * side)), light(GOLD, 0.4), 0, glow=0.2)
    return _done(m, ground=0.95, top=1.0)


def purse():
    m = Model("purse")
    sack_ = col("9a5a2a")
    m.blob([ball((0, 0.24, 0), (0.3, 0.25, 0.28)), cap((0, 0.42, 0), (0, 0.56, 0), 0.11, 0.09), ball((0, 0.64, 0), (0.17, 0.07, 0.16))], sack_, 0, k=0.09, voxel=0.025, tris=220)
    m.solid(move(lathe([(0.105, -0.03), (0.125, 0), (0.105, 0.03)], 10), (0, 0.52, 0)), GOLD, 0)
    k = np.random.default_rng(4)
    for i in range(7):
        a = i * 0.9 + 0.3
        m.solid(move(lathe([(0, -0.02), (0.12, -0.02), (0.12, 0.02), (0, 0.02)], 10), (math.sin(a) * 0.36, 0.03 + 0.03 * (i % 2), math.cos(a) * 0.34), turn(20 * k.normal(), 0, 20 * k.normal())), GOLD, 0, glow=0.15)
    return _done(m, floor=True)


def chest():
    m = Model("chest")
    wood, trim = col("8a4f26"), GOLD
    for i in range(4):
        m.solid(move(chunk((1.16, 0.14, 0.76), 0.02), (0, 0.08 + 0.135 * i, 0)), wood * (0.9 + 0.12 * (i % 2)), 0)
    m.solid(move(lathe([(0.0, -0.58), (0.4, -0.58), (0.4, 0.58), (0.0, 0.58)], 16), (0, 0.56, 0), turn(0, 0, 90)), lambda v: np.outer(0.94 + 0.1 * np.sign(np.sin(np.arctan2(v[:, 1] - 0.56, v[:, 2]) * 9)), light(wood, 0.06)), 0, angle=30)
    for x in (-0.44, 0.0, 0.44):
        m.solid(move(lathe([(0.41, -0.06), (0.435, -0.05), (0.435, 0.05), (0.41, 0.06)], 16), (x, 0.56, 0), turn(0, 0, 90)), trim, 0, angle=30)
        m.solid(move(chunk((0.12, 0.56, 0.06), 0.015), (x, 0.28, 0.385)), trim, 0)
        m.solid(move(chunk((0.12, 0.56, 0.06), 0.015), (x, 0.28, -0.385)), trim, 0)
    m.solid(move(chunk((1.22, 0.1, 0.84), 0.02), (0, 0.56, 0)), trim, 0)
    m.solid(move(chunk((0.24, 0.28, 0.09), 0.04), (0, 0.52, 0.44)), light(trim, 0.25), 0)
    m.solid(move(chunk((0.05, 0.1, 0.03), 0.01), (0, 0.5, 0.49)), col("3a1c10"), 0)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.05), (0.05, 0), (0, 0.05)], 6), (0.22 * side, 0.6, 0.46)), col("5ff0ff"), 0, glow=0.8)
    return _done(m, floor=True)


def crate():
    m = Model("crate")
    wood = col("a8743e")
    m.solid(move(chunk((0.84, 0.84, 0.84), 0.02), (0, 0.45, 0)), dark(wood, 0.35), 0)
    for f in range(4):
        r = turn(0, 90 * f)
        for i in range(3):
            m.solid(move(chunk((0.72, 0.24, 0.05), 0.015), r @ np.array((0, 0.2 + 0.25 * i, 0.43)), r), wood * (0.9 + 0.1 * ((i + f) % 3)), 0)
        m.solid(move(chunk((0.98, 0.1, 0.05), 0.012), r @ np.array((0, 0.45, 0.47)), r @ turn(0, 0, 42)), light(wood, 0.12), 0)
        m.solid(move(chunk((0.13, 0.94, 0.13), 0.02), r @ np.array((0.42, 0.46, 0.42)), r), dark(wood, 0.12), 0)
        for y in (0.07, 0.85):
            m.solid(move(chunk((0.86, 0.12, 0.1), 0.02), r @ np.array((0, y, 0.44)), r), dark(wood, 0.05), 0)
    for i in range(3):
        m.solid(move(chunk((0.24, 0.05, 0.8), 0.012), (-0.26 + 0.26 * i, 0.9, 0)), wood * (0.95 + 0.08 * (i % 2)), 0)
    return _done(m, floor=True)


def fountain():
    m = Model("fountain")
    stone = col("b9bcc6")
    v = lathe([(2.0, 0), (2.05, 0.12), (1.86, 0.2), (1.86, 0.44), (2.02, 0.5), (1.98, 0.6), (1.72, 0.6), (1.68, 0.4), (0, 0.38)], 24)
    m.solid(v, stone, 0, angle=35)
    for i in range(12):
        r = turn(0, i * 30)
        m.solid(move(chunk((0.24, 0.34, 0.1), 0.03), r @ np.array((0, 0.32, 1.88)), r), light(stone, 0.12), 0)
    m.solid(lathe([(0.5, 0.35), (0.42, 0.55), (0.24, 0.8), (0.22, 1.3), (0.34, 1.45), (0.92, 1.72), (0.96, 1.8), (0.86, 1.82), (0.3, 1.66), (0, 1.64)], 16), light(stone, 0.08), 0, angle=45)
    m.solid(lathe([(0, 1.66), (0.82, 1.76)], 16), col("4dffb0"), 0, glow=0.5, flip=False)
    m.solid(lathe([(0.16, 1.66), (0.12, 2.0), (0.2, 2.1), (0, 2.12)], 10), GOLD, 0, angle=45)
    m.solid(move(lathe([(0, -0.02), (0.13, 0.1), (0.1, 0.24), (0, 0.46)], 8), (0, 2.1, 0)), col("7dffc8"), 0, glow=0.9)
    for i in range(4):                                       # threads of water
        r = turn(0, 45 + 90 * i)
        m.solid(move(tube([(0, 1.78, 0.9), (0, 1.62, 1.06), (0, 1.1, 1.14), (0, 0.5, 1.16)], [0.05, 0.05, 0.06, 0.09], 5), (0, 0, 0), r), col("a8ffe0"), 0, glow=0.45, ao=False)
    ivy(m, [(1.5 + 0.06 * i, 0.62 - 0.09 * i, 1.35 + 0.05 * i) for i in range(6)], 3, 0.12)
    return _done(m, floor=True, reach=0.7)


def great_fountain():
    m = Model("great_fountain")
    stone = col("d8d2c4")
    m.solid(lathe([(1.98, 0), (2.02, 0.16), (1.8, 0.26), (1.8, 0.66), (1.98, 0.76), (1.94, 0.9), (1.58, 0.9), (1.54, 0.72), (0, 0.7)], 8, start=22.5), stone, 0, angle=25)
    for i in range(8):
        r = turn(0, i * 45)
        m.solid(move(chunk((0.7, 0.3, 0.08), 0.03), r @ np.array((0, 0.46, 1.68)), r), light(stone, 0.2), 0)
        m.solid(move(blade([(0, -0.12, 0), (0, 0, 0), (0, 0.12, 0)], [0, 0.09, 0], None, 0.03, (0, 0, 1)), r @ np.array((0, 0.46, 1.73)), r), GOLD, 0, glow=0.2)
    m.solid(lathe([(0.55, 0.7), (0.45, 0.95), (0.27, 1.2), (0.24, 1.75), (0.4, 1.95), (1.08, 2.25), (1.12, 2.35), (1.0, 2.38), (0.3, 2.2), (0, 2.18)], 18), light(stone, 0.1), 0, angle=45)
    m.solid(lathe([(0, 2.2), (0.96, 2.32)], 18), col("5fe8d0"), 0, glow=0.5)
    m.solid(lathe([(0.24, 2.2), (0.18, 2.6), (0.3, 2.8), (0.52, 2.95), (0.46, 3.0), (0, 2.96)], 12), light(stone, 0.15), 0, angle=45)
    # A golden figure lifting a drop of light.
    m.solid(lathe([(0.2, 2.95), (0.14, 3.2), (0.08, 3.42), (0, 3.44)], 10), GOLD, 0, angle=60)
    for side in (-1, 1):
        m.solid(blade([(0.06 * side, 3.3, -0.04), (0.3 * side, 3.55, -0.12), (0.58 * side, 3.5, -0.2), (0.75 * side, 3.25, -0.22)], [0.06, 0.16, 0.13, 0], None, 0.03, (0.2 * side, 0.2, 1)), GOLD, 0, angle=40)
    m.solid(move(lathe([(0, -0.2), (0.16, -0.02), (0.12, 0.12), (0, 0.42)], 8), (0, 3.68, 0)), col("8dffe8"), 0, glow=1.0)
    for i in range(6):
        r = turn(0, 60 * i)
        m.solid(move(tube([(0, 2.33, 1.04), (0, 2.14, 1.24), (0, 1.5, 1.34), (0, 0.8, 1.36)], [0.06, 0.06, 0.07, 0.11], 5), (0, 0, 0), r), col("b8fff0"), 0, glow=0.45, ao=False)
    ivy(m, [(-1.2 - 0.05 * i, 0.92 - 0.1 * i, 1.35 + 0.06 * i) for i in range(8)], 4, 0.13)
    ivy(m, [(1.72, 0.92 - 0.1 * i, -0.6 + 0.05 * i) for i in range(7)], 5, 0.13)
    return _done(m, floor=True, reach=0.8)


def towers():
    out = []
    for no, (stone, tint) in enumerate(((col("b4b8c6"), col("3f8cff")), (col("c4b89c"), col("ffb52e")), (col("6a5a66"), col("9a4cff")))):
        m = Model("tower_%d" % no)
        block(m, (0, 0.2, 0), (1.9, 0.4, 1.9), stone, 800, turn(0, 45), 0.08, 0.01)
        block(m, (0, 0.52, 0), (1.5, 0.3, 1.5), light(stone, 0.08), 801, turn(0, 45), 0.06, 0.01)
        for i in range(6):
            for q in range(6):
                a = math.tau * (q + 0.5 * (i % 2)) / 6
                block(m, (math.sin(a) * 0.36, 0.86 + 0.42 * i, math.cos(a) * 0.36), (0.44, 0.42, 0.3), stone, 810 + i * 7 + q, turn(0, math.degrees(a)), 0.035, 0.01)
        m.solid(move(lathe([(0.42, 0), (0.78, 0.3), (0.82, 0.55), (0.66, 0.56), (0.6, 0.42), (0, 0.4)], 12), (0, 3.35, 0)), light(stone, 0.05), 0, angle=35)
        for i in range(4):
            r = turn(0, 90 * i + 45)
            m.solid(move(horn([(0, 0, 0), (0, 0.4, 0.08), (0, 0.95, -0.12)], 0.11, 5), r @ np.array((0, 3.85, 0.7)), r), light(stone, 0.15), 0, angle=60)
        # The light on top, and the cloth that says what waits here.
        if no == 0:
            m.solid(move(lathe([(0, -0.5), (0.32, -0.1), (0.32, 0.15), (0, 0.6)], 6), (0, 4.6, 0)), tint, 0, angle=10, glow=0.9)
        elif no == 1:
            m.solid(move(lathe([(0, -0.34), (0.3, -0.12), (0.34, 0), (0.3, 0.12), (0, 0.34)], 10), (0, 4.6, 0)), tint, 0, angle=60, glow=0.9)
            for i in range(8):
                m.solid(move(blade([(0, 0, 0.38), (0, 0, 0.5), (0, 0, 0.72)], [0.07, 0.05, 0], None, 0.03, (0, 1, 0)), (0, 4.6, 0), turn(0, 45 * i)), GOLD, 0, glow=0.5)
        else:
            for i in range(6):
                m.solid(move(horn([(0, 0, 0), (0.06, 0.4, 0), (-0.03, 1.05 - 0.12 * i, 0.02)], 0.24, 5), (0.22 * math.sin(i), 3.85, 0.22 * math.cos(i)), turn(0, 60 * i)), mix(tint, col("6ae0ff"), 0.3 * (i % 3)), 0, angle=60, glow=1.0)
        g = np.array([[(x * 0.62 * (1 - 0.06 * t), 3.3 - 1.75 * t + (0.22 * abs(x) if t == 1 else 0), 0.62 + 0.05 * math.sin(x * 4 + t * 3) + 0.07 * t) for x in np.linspace(-1, 1, 7)] for t in np.linspace(0, 1, 6)])
        m.solid(sheet(g, 0.04), lambda v: np.where(((np.abs(v[:, 0]) > 0.5) | (v[:, 1] < 1.75))[:, None], GOLD, tint), 0, angle=60, glow=0.12)
        m.solid(move(blade([(0, -0.32, 0), (0, 0, 0), (0, 0.32, 0)], [0, 0.24, 0], None, 0.03, (0, 0, 1)), (0, 2.5, 0.73)), light(GOLD, 0.2), 0, glow=0.4)
        m.solid(tube([(-0.8, 3.34, 0.62), (0.8, 3.34, 0.62)], 0.055, 6), GOLD, 0)
        out.append(_done(m, floor=True, reach=0.7))
    return out


def trebuchet():
    m = Model("trebuchet_base")
    for x in (-1.0, 1.0):
        m.solid(move(chunk((0.3, 0.3, 3.2), 0.04), (x, 0.25, 0)), WOOD, 0)
        for side in (-1, 1):
            m.solid(tube([(x * 0.92, 0.3, 1.25 * side), (x * 0.9, 2.55, 0.06 * side)], [0.15, 0.12], 6), light(WOOD, 0.08), 0, angle=50)
        m.solid(move(lathe([(0, -0.1), (0.2, -0.08), (0.2, 0.08), (0, 0.1)], 10), (x * 0.95, 2.52, 0), turn(0, 0, 90)), IRON, 0, angle=40)
        m.solid(tube([(x * 0.95, 1.2, -0.72), (x * 0.95, 1.2, 0.72)], 0.08, 5), dark(WOOD, 0.1), 0)
    for z in (-1.35, -0.45, 0.45, 1.35):
        m.solid(move(chunk((2.5, 0.2, 0.3), 0.04), (0, 0.44, z)), dark(WOOD, 0.12), 0)
    m.solid(tube([(-1.05, 2.52, 0), (1.05, 2.52, 0)], 0.09, 8), IRON, 0, angle=60)
    for i in range(6):
        boulder(m, (1.95 + 0.42 * (i % 2), 0.28 + 0.46 * (i // 4), -0.85 + 0.48 * (i % 4)), (0.34, 0.32, 0.34), col("a89a88"), 830 + i)
    m.solid(move(lathe([(0.3, 0), (0.36, 0.3), (0.3, 0.62)], 10), (-1.8, 0, 0.8)), WOOD, 0, angle=40)
    base = _done(m, floor=True, reach=0.8)
    a = Model("trebuchet_arm")
    a.solid(tube([(0, 0, -1.9), (0, 0, 0), (0, 0, 3.6)], [0.19, 0.18, 0.09], 7), light(WOOD, 0.1), 0, angle=60)
    for z in (-0.5, 0.5, 1.4, 2.3):
        a.solid(move(lathe([(0.17 - 0.02 * z, -0.06), (0.2 - 0.02 * z, 0), (0.17 - 0.02 * z, 0.06)], 8), (0, 0, z), ALONG_Z), IRON, 0)
    a.solid(move(chunk((0.95, 0.95, 0.9), 0.08, 0.85), (0, -0.55, -1.8)), col("6a5f5c"), 0)
    a.solid(move(chunk((1.0, 0.14, 0.95), 0.03), (0, -0.2, -1.8)), IRON, 0)
    a.solid(move(lathe([(0.12, 0.0), (0.4, 0.14), (0.5, 0.36), (0.44, 0.36), (0.3, 0.18), (0, 0.12)], 12), (0, 0.02, 3.55)), IRON, 0, angle=40)
    boulder(a, (0, 0.4, 3.55), (0.3, 0.26, 0.3), col("a89a88"), 840)
    return [base, _done(a)]


def rune_stone():
    m = Model("rune_stone")
    m.solid(lathe([(1.45, 0), (1.4, 0.2), (1.1, 0.26), (1.05, 0.44), (0, 0.44)], 8, start=22.5), FROST, 0, angle=25)
    for i in range(4):
        r = turn(0, 90 * i)
        pts = [np.array((x * (0.3 - 0.12 * t), 0.3 + 2.7 * t, z * 0.2 + 1.02 - 0.55 * t * t)) for t in (0, 0.5, 1) for x in (-1, 1) for z in (-1, 1)]
        m.solid(move(hull(pts), (0, 0, 0), r), light(FROST, 0.12), 0, angle=18)
        for q in range(3):
            y = 0.85 + 0.55 * q
            z = 1.24 - 0.55 * ((y - 0.3) / 2.7) ** 2
            m.solid(move(chunk((0.2 - 0.03 * q, 0.07, 0.05), 0.012), r @ np.array((0, y, z)), r @ turn(0, 0, 45 * (q % 2))), col("7af0ff"), 0, glow=0.9)
        m.blob([ball(r @ np.array((0.1, 0.42, 1.2)), (0.34, 0.12, 0.26))], SNOW, 0, k=0.05, voxel=0.05, tris=50)
    return _done(m, floor=True, reach=0.7, tint=(0.55, 0.66, 0.95))


def banner():
    m = Model("banner")
    m.solid(tube([(0, 0, 0), (0, 5.0, 0)], [0.09, 0.07], 8), WOOD, 0, angle=60)
    m.solid(move(lathe([(0, -0.14), (0.15, 0), (0.06, 0.14), (0, 0.42)], 8), (0, 5.1, 0)), GOLD, 0, angle=40, glow=0.15)
    m.solid(tube([(0, 4.5, 0), (1.65, 4.5, 0)], 0.045, 6), GOLD, 0)
    for i in range(5):
        a = i * 1.256
        boulder(m, (0.3 * math.sin(a), 0.05, 0.3 * math.cos(a)), (0.24, 0.2, 0.22), MARBLE, 850 + i)
    return _done(m, floor=True)


def boulder_ball():
    m = Model("boulder")
    k = np.random.default_rng(9)
    p = k.normal(size=(46, 3))
    p /= np.linalg.norm(p, axis=1, keepdims=True)
    m.solid(hull(p * 1.02), col("a39a8c"), 0, angle=14)
    for i in range(3):
        m.solid(move(ringband(1.0 - 0.04 * i, 0.05), (0, 0, 0), turn(70 * i, 40 * i)), col("6f6a66"), 0)
    return _done(m)


def ringband(r, w):
    return lathe([(r, -w), (r + 0.04, 0), (r, w)], 18)


def sack():
    m = Model("sack")
    hemp = col("c8a266")
    m.blob([ball((0, 0.32, 0), (0.4, 0.34, 0.36)), cap((0, 0.55, 0), (0, 0.72, 0), 0.14, 0.1), ball((0, 0.84, 0), (0.2, 0.09, 0.18))], hemp, 0, k=0.1, voxel=0.03, tris=260)
    m.solid(move(lathe([(0.12, -0.03), (0.14, 0), (0.12, 0.03)], 9), (0, 0.7, 0)), col("b03a2a"), 0)
    m.solid(move(blade([(0, -0.1, 0), (0, 0, 0), (0, 0.1, 0)], [0, 0.07, 0], None, 0.02, (0, 0, 1)), (0, 0.34, 0.36)), col("b03a2a"), 0)
    return _done(m, floor=True)


def brazier():
    m = Model("brazier")
    m.solid(lathe([(0.42, 0), (0.4, 0.08), (0.12, 0.2), (0.09, 0.9), (0.16, 1.05), (0.56, 1.35), (0.62, 1.58), (0.52, 1.58), (0.4, 1.36), (0, 1.3)], 10), IRON, 0, angle=35)
    for i in range(5):
        r = turn(0, 72 * i)
        m.solid(move(horn([(0, 0, 0), (0, 0.16, 0.1), (0, 0.36, 0.06)], 0.05, 5), r @ np.array((0, 1.5, 0.56)), r), GOLD, 0)
    m.solid(move(lathe([(0, 0.06), (0.4, 0.03), (0.5, 0)], 10), (0, 1.48, 0)), col("ff8a2a"), 0, glow=0.9)
    return _done(m, floor=True)


def golem():
    m = Model("golem")
    stone = col("a8a59a")

    def lump(at, size, tone, seed, bone=0, rot=None):
        k = np.random.default_rng(seed)
        pts = [np.array((x * (0.75 + 0.25 * k.uniform()), y * (0.75 + 0.25 * k.uniform()), z * (0.75 + 0.25 * k.uniform()))) * np.asarray(size) * 0.55 for x in (-1, 1) for y in (-1, 1) for z in (-1, 1) for _ in range(3)]
        v, f = move(hull(pts), at, rot)
        m.solid((v, f), lambda q, t=np.asarray(tone) * (0.9 + 0.2 * k.uniform()), top=v[:, 1].max(): mix(np.tile(t, (len(q), 1)), np.tile(MOSS, (len(q), 1)), 0.55 * ease(top - 0.1, top, q[:, 1])[:, None]), 0, angle=18)
    lump((0, 1.32, 0), (1.15, 0.85, 0.8), stone, 1)
    lump((0, 0.9, 0), (0.8, 0.45, 0.6), dark(stone, 0.15), 2)
    lump((0, 1.92, 0.14), (0.52, 0.44, 0.5), light(stone, 0.12), 3)
    for side in (-1, 1):
        lump((0.72 * side, 1.55, 0.05), (0.52, 0.5, 0.56), stone, 4 + side)
        lump((0.8 * side, 1.05, 0.14), (0.4, 0.56, 0.44), dark(stone, 0.1), 8 + side)
        lump((0.82 * side, 0.55, 0.24), (0.54, 0.5, 0.56), stone, 12 + side)
        lump((0.3 * side, 0.4, 0), (0.42, 0.72, 0.46), dark(stone, 0.08), 16 + side)
        lump((0.32 * side, 0.1, 0.08), (0.48, 0.24, 0.6), stone, 20 + side)
        m.solid(move(chunk((0.12, 0.07, 0.05), 0.012), (0.11 * side, 1.95, 0.4), turn(0, 0, -10 * side)), col("ffd04a"), 0, glow=1.0)
    m.solid(move(blade([(0, -0.16, 0), (0, 0, 0), (0, 0.16, 0)], [0, 0.11, 0], None, 0.03, (0, 0, 1)), (0, 1.36, 0.43)), col("ffd04a"), 0, glow=0.9)
    tuft(m, (0.15, 1.72, -0.05), 7, 0.24, LEAF, 3)
    return _done(m, floor=True, reach=0.6)


def soldier():
    """The necromancer's own: green fire in the ribs, so nobody takes him for an enemy."""
    m = Model("soldier")
    bone, ghost, cloth = col("dfeadc"), col("4dffa8"), col("1f6a54")
    c = np.array((0, 1.12, 0))
    p = [ring(c + (0, 0.14 - 0.09 * n, 0), 0.19 * (0.9, 1, 0.9)[n], 0.03, None, rot=turn(8), squash=(1, 1, 1.3)) for n in range(3)]
    p += [cap((0, 0.78, 0), (0, 1.4, -0.03), 0.045), ball((0.07, 0.78, 0), (0.09, 0.08, 0.07)), ball((-0.07, 0.78, 0), (0.09, 0.08, 0.07))]
    m.blob(p, bone, 0, k=0.03, voxel=0.018, tris=300)
    for side in (-1, 1):
        for q in ([cap((0.1 * side, 0.76, 0), (0.12 * side, 0.42, 0.04), 0.04), ball((0.12 * side, 0.42, 0.04), 0.058), cap((0.12 * side, 0.42, 0.04), (0.12 * side, 0.06, 0), 0.038), cap((0.12 * side, 0.04, -0.02), (0.13 * side, 0.03, 0.15), 0.045)],
                  [cap((0.2 * side, 1.3, 0), (0.32 * side, 1.08, 0.04), 0.038), ball((0.32 * side, 1.08, 0.04), 0.052), cap((0.32 * side, 1.08, 0.04), (0.36 * side, 1.05, 0.28), 0.036), ball((0.36 * side, 1.05, 0.3), 0.06)]):
            m.blob(q, bone, 0, k=0.03, voxel=0.017, tris=90)
    m.solid(move(lathe([(0, -0.1), (0.08, 0), (0, 0.12)], 6), c + (0, 0.02, 0.04)), ghost, 0, glow=1.0)
    skull(m, light(bone, 0.3), 1.05, (0, 1.56 - m.at[HEAD][1], 0.02), eye=ghost, tris=230, bone_id=HEAD)
    m.solid(move(lathe([(0.2, -0.02), (0.205, 0.05), (0.15, 0.14), (0, 0.2)], 10), (0, 1.64, -0.01), turn(-10)), cloth, 0, angle=45)
    m.solid(blade([(0.36, 1.05, 0.36), (0.36, 1.07, 0.7), (0.36, 1.12, 1.0), (0.36, 1.2, 1.2)], [0.05, 0.065, 0.055, 0], None, 0.02, (1, 0, 0)), lambda v: np.where((v[:, 1] > 1.13)[:, None], ghost, col("c8d8d0")), 0, angle=25, glow=0.2)
    m.solid(move(chunk((0.05, 0.22, 0.05), 0.012), (0.36, 1.05, 0.36)), cloth, 0)
    m.solid(move(lathe([(0, 0.07), (0.16, 0.05), (0.27, 0.0), (0.27, -0.03), (0, -0.02)], 12), (-0.36, 1.05, 0.36), ALONG_Z), cloth, 0, angle=40)
    m.solid(move(lathe([(0, 0.06), (0.07, 0.03), (0.08, 0)], 8), (-0.36, 1.05, 0.42), ALONG_Z), ghost, 0, glow=0.8)
    g = np.array([[(x * 0.13, 0.82 - 0.36 * t + 0.05 * (t == 1) * (x * 3 % 2), z0 + 0.04 * t) for x in np.linspace(-1, 1, 4)] for t in (0, 0.5, 1) for z0 in (0.1,)])
    m.solid(sheet(g, 0.02), cloth, 0, angle=60)
    for part in range(len(m.b)):
        m.b[part][:] = 0
        m.w[part][:] = (1, 0, 0, 0)
    return _done(m, floor=True)


def totem():
    m = Model("totem")
    wood = col("9a6338")
    tones = [col("2f6ff0"), col("f07a2a"), col("2fb8a8")]
    for i in range(6):
        a = i * 1.047
        boulder(m, (0.4 * math.sin(a), 0.06, 0.4 * math.cos(a)), (0.26, 0.2, 0.24), col("a0a0a8"), 860 + i)
    for n in range(3):
        y = 0.52 + n * 0.62
        s = 1.0 - 0.06 * n
        m.solid(move(chunk((0.62 * s, 0.58, 0.56 * s), 0.07), (0, y, 0)), wood * (0.95 + 0.08 * n), 0, angle=30)
        m.solid(move(chunk((0.7 * s, 0.1, 0.64 * s), 0.025), (0, y + 0.26, 0)), tones[n], 0)
        m.solid(blade([(-0.24 * s, y + 0.17, 0.29 * s), (0, y + 0.1, 0.34 * s), (0.24 * s, y + 0.17, 0.29 * s)], [0.04, 0.05, 0.04], None, 0.04, (0, 0, 1)), tones[n], 0)
        m.solid(horn([(0, y + 0.1, 0.28 * s), (0, y + 0.02, 0.42 * s), (0, y - 0.1, 0.4 * s)], 0.085, 6), light(tones[n], 0.15), 0, angle=60)
        m.solid(move(chunk((0.34 * s, 0.1, 0.08), 0.02), (0, y - 0.17, 0.28 * s)), col("3a2218"), 0)
        for x in (-0.11, -0.04, 0.04, 0.11):
            m.solid(move(horn([(0, 0, 0), (0, -0.03, 0), (0, -0.07, 0)], 0.022, 4), (x, y - 0.12, 0.33 * s)), col("f4ead0"), 0)
        for side in (-1, 1):
            m.solid(move(chunk((0.12, 0.08, 0.05), 0.02), (0.15 * side, y + 0.08, 0.29 * s), turn(0, 0, 12 * side)), col("8ff4ff"), 0, glow=1.0)
    for side in (-1, 1):
        for q in range(4):
            m.solid(blade([(0.28 * side, 1.95 - 0.1 * q, -0.02), ((0.62 - 0.04 * q) * side, 2.08 - 0.13 * q, -0.05), ((1.05 - 0.13 * q) * side, 2.06 - 0.2 * q, -0.1)], [0.05, 0.09, 0], None, 0.025, (0, 0.2, 1)), tones[q % 3] if q else col("f4ead0"), 0, angle=40)
    for n in range(3):
        m.solid(blade([(0.12 * (n - 1), 2.05, 0), (0.17 * (n - 1), 2.28, -0.03), (0.24 * (n - 1), 2.52 - 0.06 * abs(n - 1), -0.06)], [0.05, 0.08, 0], None, 0.02, (0, 0, 1)), tones[n], 0, angle=40)
    return _done(m, floor=True, reach=0.5)


def bear():
    fur, deep, pale, moss, horny = col("7a4c2a"), col("54331d"), col("b98a5a"), col("6f9a38"), col("ead6a8")
    t = Model("bear_trunk")
    t.blob([ball((0, 0.05, -0.15), (0.5, 0.45, 0.8)), ball((0, 0.22, 0.45), (0.56, 0.46, 0.5), None, light(fur, 0.05)), ball((0, 0.02, -0.68), (0.46, 0.42, 0.38)), ball((0, 0.3, 0.8), (0.34, 0.32, 0.3)), ball((0, 0.22, -1.02), 0.13, None, deep)], fur, 0, k=0.18, voxel=0.05, tris=620, blend=0.08)
    k = np.random.default_rng(5)
    for i in range(26):
        u = i / 25
        a = 34 * k.normal() * 0.7
        z = 0.75 - 1.4 * u
        t.solid(move(blade([(0, -0.02, 0.05), (0, 0.05, -0.04), (0, 0.08, -0.24)], [0.05, 0.09, 0], None, 0.02, (0, 1, 0.2)), (0.5 * math.sin(math.radians(a)), 0.16 + (0.5 - 0.18 * u) * math.cos(math.radians(a)), z), turn(0, 25 * k.normal())), mix(moss, col("a4cc48"), k.uniform()), 0, angle=30)
    h = Model("bear_head")
    h.blob([ball((0, 0.08, 0.16), (0.33, 0.3, 0.31)), cap((0, -0.02, 0.36), (0, -0.05, 0.66), 0.17, 0.13, None, pale), ball((0.17, 0.0, 0.26), 0.17), ball((-0.17, 0.0, 0.26), 0.17), ball((0.26, 0.36, 0.06), (0.12, 0.12, 0.07), None, deep), ball((-0.26, 0.36, 0.06), (0.12, 0.12, 0.07), None, deep)], fur, 0, k=0.08, voxel=0.03, tris=480, blend=0.05,
           cuts=[slab((0, -0.12, 0.7), (0.12, 0.012, 0.16), 0.01)], cut_color=col("3a1c14"))
    h.solid(move(lathe([(0, -0.05), (0.08, 0), (0, 0.05)], 7, (1.2, 1)), (0, 0.04, 0.78)), col("201812"), 0)
    for side in (-1, 1):
        h.solid(move(lathe([(0, -0.03), (0.045, 0), (0, 0.03)], 6), (0.15 * side, 0.17, 0.42)), col("d8ff4a"), 0, glow=1.0)
        h.solid(move(horn([(0, 0, 0), (0, -0.05, 0.01), (0, -0.11, 0)], 0.028, 5), (0.08 * side, -0.12, 0.72)), col("fff6e0"), 0)
        a = np.array((0.14 * side, 0.36, 0.02))
        h.solid(tube([a, a + (0.12 * side, 0.2, -0.05), a + (0.3 * side, 0.34, -0.04), a + (0.36 * side, 0.56, 0.02)], [0.05, 0.04, 0.03, 0], 6), horny, 0, angle=60)
        h.solid(horn([a + (0.12 * side, 0.2, -0.05), a + (0.1 * side, 0.34, 0.02), a + (0.06 * side, 0.48, 0.05)], 0.032, 5), horny, 0, angle=60)
    l = Model("bear_leg")
    l.blob([cap((0, 0.02, 0), (0, -0.5, 0), 0.22, 0.17, None, fur), cap((0, -0.5, 0), (0, -0.78, 0.02), 0.17, 0.18, None, deep), ball((0, -0.82, 0.1), (0.2, 0.12, 0.25), None, deep)], fur, 0, k=0.06, voxel=0.035, tris=230, blend=0.08)
    for x in (-0.12, -0.04, 0.04, 0.12):
        l.solid(move(horn([(0, 0, 0), (0, 0.02, 0.09), (0, -0.05, 0.18)], 0.036, 5), (x, -0.84, 0.3)), col("fff2d8"), 0)
    return [_done(t), _done(h), _done(l, ground=0.85)]


def bird():
    m = Model("bird")
    black, sheen = col("2a2a3c"), col("4a4a72")
    m.blob([ball((0, 0, 0), (0.12, 0.12, 0.22)), ball((0, 0.05, 0.2), 0.1), cap((0, 0, -0.15), (0, 0.0, -0.4), 0.07, 0.03, squash=(1, 2, 1))], black, 0, k=0.06, voxel=0.02, tris=200)
    m.solid(horn([(0, 0.05, 0.27), (0, 0.04, 0.36), (0, 0.0, 0.43)], 0.04, 5), GOLD, 0)
    for side in (-1, 1):
        for q in range(4):
            m.solid(blade([(0.08 * side, 0.05, 0.08 - 0.05 * q), ((0.36 - 0.03 * q) * side, 0.17 - 0.02 * q, 0.06 - 0.09 * q), ((0.72 - 0.11 * q) * side, 0.1 - 0.02 * q, -0.1 - 0.12 * q)], [0.06, 0.075, 0], None, 0.015, (0, 1, 0)), sheen if q == 0 else black, 0, angle=40)
        m.solid(move(lathe([(0, -0.015), (0.018, 0), (0, 0.015)], 5), (0.06 * side, 0.08, 0.27)), col("ff5a3a"), 0, glow=1.0)
    for q in (-1, 0, 1):
        m.solid(blade([(0.02 * q, 0, -0.34), (0.06 * q, 0.01, -0.46), (0.1 * q, 0, -0.6)], [0.025, 0.05, 0], None, 0.012, (0, 1, 0)), black, 0)
    return _done(m, ground=0.9)


def rib():
    """One rib of the cage a king closes around the fight; its middle is the origin."""
    m = Model("rib")
    m.solid(tube([(0, -2.2, 0), (0, -1.0, -0.12), (0, 0.2, -0.1), (0, 1.3, 0.12), (0, 2.1, 0.55)], [0.52, 0.4, 0.33, 0.22, 0.0], 8, 0.7), lambda v: mix(np.tile(col("a08a6a"), (len(v), 1)), np.tile(col("f4ead0"), (len(v), 1)), ease(-1.8, 0.6, v[:, 1])[:, None]), 0, angle=60)
    m.solid(move(lathe([(0.42, -0.1), (0.5, 0), (0.42, 0.1)], 8, (1, 0.8)), (0, -1.15, -0.1)), col("d8c8a4"), 0, angle=60)
    return _done(m, ground=0.95, top=1.05)


def flying_shield():
    """The paladin's shield as it flies: lying flat, its point ahead. The shader spins it."""
    from heroes import kite
    m = Model("flying_shield")
    kite(m, np.zeros(3), 0, col("e4e9f4"), col("f4b83a"), col("2f5ad0"))
    lay = np.array([[0, 0, 1.0], [1.0, 0, 0], [0, 1.0, 0]])         # the face up, the point behind
    m.v = [(v * 0.8) @ lay.T for v in m.v]
    m.n = [n @ lay.T for n in m.n]
    return _done(m, ground=0.95, top=1.0)


def note():
    """Two quavers under one beam, seen from above and from the front alike."""
    m = Model("note")
    ink = col("ffffff")
    for x, y in ((-0.17, -0.2), (0.17, -0.12)):
        m.solid(move(lathe([(0, -0.07), (0.1, -0.045), (0.125, 0), (0.1, 0.045), (0, 0.07)], 9, (1.25, 0.9)), (x, 0.3 + y, 0), turn(0, 0, 22)), ink, 0, angle=60)
        m.solid(tube([(x + 0.12, 0.3 + y, 0), (x + 0.12, 0.72 + y * 0.6, 0)], 0.03, 5), ink, 0, angle=60)
    m.solid(move(chunk((0.42, 0.12, 0.09), 0.02), (0.12, 0.62, 0), turn(0, 0, 8)), ink, 0, angle=30)
    return _done(m, ground=1.0, top=1.0, shade=0.2)


def dragon_parts(m, jade, gold, at=(0, 0, 0), s=1.0):
    """A long-snouted head with a mane and antlers, looking along +Z."""
    a = np.asarray(at, float)

    def p(x, y, z):
        return a + np.array((x, y, z)) * s
    m.blob([ball(p(0, 0.03, -0.05), np.array((0.21, 0.19, 0.25)) * s), cap(p(0, 0.02, 0.1), p(0, -0.01, 0.46), 0.15 * s, 0.095 * s), ball(p(0.075, 0.06, 0.5), 0.05 * s), ball(p(-0.075, 0.06, 0.5), 0.05 * s),
            cap(p(0.12, 0.14, 0.12), p(0.06, 0.13, 0.24), 0.055 * s), cap(p(-0.12, 0.14, 0.12), p(-0.06, 0.13, 0.24), 0.055 * s)], jade, 0, k=0.06 * s, voxel=0.018 * s, tris=260)
    m.blob([cap(p(0, -0.14, 0.02), p(0, -0.2, 0.36), 0.095 * s, 0.05 * s)], light(jade, 0.35), 0, k=0.02, voxel=0.018 * s, tris=70)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.045), (0.05, 0), (0, 0.045)], 7), p(0.115 * side, 0.1, 0.2), None, s), col("fff6b0"), 0, glow=1.0)
        m.solid(tube([p(0.1 * side, 0.18, -0.05), p(0.17 * side, 0.34, -0.2), p(0.16 * side, 0.46, -0.42), p(0.24 * side, 0.6, -0.52)], [0.045 * s, 0.036 * s, 0.026 * s, 0], 6), gold, 0, angle=60, glow=0.3)
        m.solid(horn([p(0.17 * side, 0.36, -0.22), p(0.28 * side, 0.44, -0.18), p(0.34 * side, 0.54, -0.2)], 0.03 * s, 5), gold, 0, angle=60, glow=0.3)
        m.solid(tube([p(0.09 * side, 0.02, 0.46), p(0.26 * side, 0.0, 0.44), p(0.4 * side, 0.08, 0.22), p(0.5 * side, 0.03, -0.06)], [0.02 * s, 0.016 * s, 0.012 * s, 0], 4), gold, 0, angle=60, glow=0.5)
        for n in range(3):
            m.solid(horn([p(0.05 * side, -0.06, 0.18 + 0.1 * n), p(0.055 * side, -0.12, 0.19 + 0.1 * n), p(0.05 * side, -0.16, 0.19 + 0.1 * n)], 0.02 * s, 4), col("ffffff"), 0)
    for n in range(9):
        ang = (n - 4) * 34
        r = turn(0, 0, ang)
        m.solid(move(blade([(0, 0.1, 0.0), (0, 0.24, -0.16), (0, 0.27, -0.42)], [0.05, 0.075, 0.0], None, 0.02, (0, 1, 0.5)), p(0, 0.02, -0.08), r, s), gold if n % 2 else light(gold, 0.35), 0, angle=40, glow=0.35)


def spirit_dragon():
    """Head, one ring of the body and the tail; GearView threads them along the dragon's path."""
    jade, gold = col("35e0b0"), col("ffd45a")
    head = Model("wyrm_head")
    dragon_parts(head, jade, gold, (0, 0, 0), 1.5)
    body = Model("wyrm_body")
    body.solid(move(lathe([(0.2, -0.3), (0.27, -0.12), (0.27, 0.12), (0.2, 0.3)], 9, (1, 0.9)), (0, 0, 0), ALONG_Z), lambda v: np.where((v[:, 1] < -0.1)[:, None], light(jade, 0.5), jade), 0, angle=60, glow=0.15)
    body.solid(blade([(0, 0.2, 0.26), (0, 0.33, 0.05), (0, 0.44, -0.28)], [0.0, 0.09, 0.0], None, 0.05, (1, 0, 0)), gold, 0, angle=30, glow=0.4)
    for side in (-1, 1):
        body.solid(blade([(0.2 * side, -0.02, 0.1), (0.36 * side, 0.02, -0.08), (0.42 * side, 0.05, -0.34)], [0.04, 0.07, 0.0], None, 0.018, (0, 1, 0)), light(gold, 0.2), 0, angle=30, glow=0.3)
    tail = Model("wyrm_tail")
    tail.solid(tube([(0, 0, 0.35), (0, 0, 0.0), (0, 0.02, -0.4), (0, 0.05, -0.8)], [0.2, 0.17, 0.1, 0.0], 8), jade, 0, angle=60, glow=0.15)
    for n in range(5):
        r = turn(0, 0, n * 72)
        tail.solid(move(blade([(0, 0.02, -0.5), (0, 0.16, -0.85), (0, 0.13, -1.25)], [0.03, 0.09, 0.0], None, 0.016, (0, 1, 0.4)), (0, 0, 0), r), gold, 0, angle=30, glow=0.45)
    return [_done(x, ground=0.9, top=1.05) for x in (head, body, tail)]


def palm():
    """What the evolved fist sends ahead: a dragon's head of light with a tail the shader draws out."""
    m = Model("palm")
    dragon_parts(m, col("4affc8"), col("fff0a0"), (0, 0, 0.05), 0.9)
    m.solid(tube([(0, 0, -0.05), (0, 0, -0.3), (0, 0, -0.6)], [0.17, 0.11, 0.0], 8), col("35e0b0"), 0, angle=70)
    return _done(m, ground=1.0, top=1.0, shade=0.3)


def dagger():
    m = Model("dagger")
    spine = [(0, 0, -0.02), (0, 0, 0.18), (0, 0, 0.4), (0, 0, 0.62)]
    m.solid(blade(spine, [0.055, 0.085, 0.07, 0.0], None, 0.03, (0, 1, 0)), lambda v: np.where((np.abs(v[:, 0]) > 0.012)[:, None], col("ffffff"), STEEL), 0, angle=20)
    m.solid(tube([(-0.15, 0, 0.0), (-0.07, 0, -0.045), (0.07, 0, -0.045), (0.15, 0, 0.0)], [0.012, 0.034, 0.034, 0.012], 6), GOLD, 0, angle=60)
    m.solid(tube([(0, 0, -0.27), (0, 0, -0.05)], [0.03, 0.036], 7), col("6a2a22"), 0, angle=60)
    m.solid(move(lathe([(0, -0.045), (0.045, 0), (0, 0.045)], 7), (0, 0, -0.3), ALONG_Z), GOLD, 0)
    return _done(m, ground=1.0, top=1.0)


def warblade():
    """The boomerang: two curved wings of steel around a golden hub."""
    m = Model("warblade")
    for side in (-1, 1):
        spine = [(0.02 * side, 0, 0.42), (0.2 * side, 0, 0.36), (0.42 * side, 0, 0.12), (0.52 * side, 0, -0.2), (0.44 * side, 0, -0.48)]
        m.solid(blade(spine, [0.11, 0.13, 0.12, 0.09, 0.0], [0.07, 0.07, 0.06, 0.045, 0.0], 0.045, (0, 1, 0)), lambda v: np.where((np.hypot(v[:, 0], v[:, 2] + 0.05) > 0.49)[:, None], col("ffffff"), STEEL), 0, angle=22)
        m.solid(move(chunk((0.05, 0.1, 0.2), 0.02), (0.26 * side, 0, 0.27), turn(0, -50 * side)), col("8a2c22"), 0)
    m.solid(lathe([(0, -0.075), (0.1, -0.06), (0.13, 0), (0.1, 0.06), (0, 0.075)], 10), GOLD, 0, angle=40)
    m.v[-1] = m.v[-1] + np.array((0, 0, 0.4))
    m.solid(move(lathe([(0, 0.0), (0.05, -0.01), (0, 0.03)], 8), (0, 0.07, 0.4)), col("ff5a3a"), 0, glow=0.8)
    return _done(m, ground=1.0, top=1.0)


def half_moon():
    m = Model("half_moon")
    pts, w = [], []
    for t in np.linspace(-1, 1, 13):
        a = t * 1.35
        pts.append((math.sin(a) * 0.95, 0, math.cos(a) - 0.8))
        w.append(0.24 * math.cos(t * math.pi / 2) ** 0.8)
    m.solid(blade(pts, [x * 0.5 for x in w], w, 0.05, (0, 1, 0)), lambda v: np.where((np.hypot(v[:, 0], v[:, 2] + 0.8) > 1.0)[:, None], col("ffffff"), col("ffe9b0")), 0, angle=25)
    return _done(m, ground=1.0, top=1.0, shade=0.2)


def horseman():
    """A knight of the dead at full gallop, lance lowered. Looks towards +Z."""
    m = Model("horseman")
    coat, steel, cloth = col("a8c8e0"), col("dcecf8"), col("5a86b8")
    legs = []
    for x, z, a, b, bone in ((-0.17, 0.55, (0.0, 0.55, 1.05), (0.0, 0.62, 1.5), 0), (0.17, 0.5, (0.0, 0.62, 0.88), (0.0, 0.36, 1.14), 0), (-0.17, -0.55, (0.0, 0.62, -0.86), (0.0, 0.42, -1.3), 0), (0.17, -0.5, (0.0, 0.58, -0.78), (0.0, 0.2, -1.12), 0)):
        top = np.array((x, 1.05, z))
        k, h = np.array((x, a[1], a[2])), np.array((x, b[1], b[2]))
        legs += [cap(top, k, 0.13, 0.075), cap(k, h, 0.07, 0.05), cap(h, h + (0, -0.06, 0.05), 0.065, 0.075)]
    m.blob([ball((0, 1.18, 0.45), (0.27, 0.33, 0.36)), ball((0, 1.16, -0.42), (0.28, 0.32, 0.36)), cap((0, 1.14, -0.35), (0, 1.14, 0.35), 0.27),
            cap((0, 1.3, 0.6), (0, 1.75, 1.0), 0.2, 0.13), cap((0, 1.82, 1.02), (0, 1.6, 1.42), 0.14, 0.09), ball((0, 1.58, 1.42), (0.085, 0.08, 0.1))] + legs, coat, 0, k=0.1, voxel=0.03, tris=620)
    for side in (-1, 1):
        m.solid(horn([(0.07 * side, 1.92, 0.98), (0.09 * side, 2.04, 0.97), (0.09 * side, 2.12, 0.99)], 0.045, 5), coat, 0)
        m.solid(move(lathe([(0, -0.02), (0.03, 0), (0, 0.02)], 6), (0.115 * side, 1.8, 1.14)), col("ffffff"), 0, glow=1.0)
    for n in range(7):                                      # mane and tail stream back
        t = n / 6
        base = np.array((0, 1.95 - 0.55 * t, 0.98 - 0.4 * t))
        m.solid(blade([base, base + (0.02, 0.12, -0.2), base + (0.03, 0.06, -0.48)], [0.05, 0.075, 0.0], None, 0.02, (1, 0, 0)), steel, 0, angle=60)
    m.solid(tube([(0, 1.32, -0.74), (0, 1.42, -1.05), (0.02, 1.3, -1.45), (0.04, 1.05, -1.8)], [0.06, 0.12, 0.1, 0.0], 7, 0.6), steel, 0, angle=60)
    # Cloth over the horse's back, then the rider.
    g = np.array([[(x, 1.52 - 0.42 * abs(x / 0.42) ** 1.6 - 0.06 * math.sin(z * 9), z) for z in np.linspace(-0.75, 0.45, 6)] for x in np.linspace(-0.42, 0.42, 7)])
    m.solid(sheet(g, 0.025), cloth, 0, angle=70)
    m.blob([ball((0, 1.95, -0.05), (0.2, 0.26, 0.16)), cap((0, 1.6, -0.05), (0, 1.9, -0.05), 0.16), cap((-0.2, 2.1, -0.05), (-0.34, 1.86, 0.14), 0.085, 0.07), cap((-0.34, 1.86, 0.14), (-0.3, 1.82, 0.42), 0.07, 0.065),
            cap((0.2, 2.1, -0.05), (0.32, 1.86, 0.1), 0.085, 0.07), cap((0.32, 1.86, 0.1), (0.12, 1.78, 0.36), 0.07, 0.06), cap((0.15, 1.6, 0.0), (0.33, 1.25, 0.22), 0.11, 0.08), cap((-0.15, 1.6, 0.0), (-0.33, 1.25, 0.22), 0.11, 0.08),
            cap((0.33, 1.25, 0.22), (0.33, 0.9, 0.05), 0.075, 0.07), cap((-0.33, 1.25, 0.22), (-0.33, 0.9, 0.05), 0.075, 0.07)], steel, 0, k=0.05, voxel=0.024, tris=380)
    m.blob([ball((0, 2.34, 0.0), (0.145, 0.165, 0.16)), slab((0, 2.26, 0.08), (0.09, 0.08, 0.08), 0.03)], steel, 0, k=0.03, voxel=0.018, tris=110)
    m.solid(move(chunk((0.19, 0.035, 0.05), 0.01), (0, 2.34, 0.145)), col("ffffff"), 0, glow=1.0)
    m.solid(tube([(0, 2.5, 0.05), (0, 2.64, -0.08), (0, 2.6, -0.3), (0, 2.42, -0.52)], [0.03, 0.075, 0.07, 0.0], 6, 0.5, (1, 0, 0)), cloth, 0, angle=60)
    m.solid(tube([(-0.32, 1.78, -0.55), (-0.32, 1.84, 0.3), (-0.3, 1.98, 1.6), (-0.29, 2.04, 2.2)], [0.045, 0.06, 0.04, 0.0], 7), steel, 0, angle=60)
    m.solid(move(lathe([(0.05, -0.05), (0.14, -0.02), (0.05, 0.06)], 9), (-0.32, 1.84, 0.5), ALONG_Z), GOLD, 0)
    g = np.array([[(-0.3 + 0.03 * math.sin(z * 9), 1.97 - y * (0.3 - 0.12 * (1.75 - z)), z) for z in np.linspace(1.15, 1.75, 5)] for y in np.linspace(0, 1, 4)])
    m.solid(sheet(g, 0.02), cloth, 0, angle=60)
    return _done(m, ground=0.8)


def pixie():
    """The forest fairy: a leaf for a dress, four wings. Her middle is at the origin."""
    m = Model("pixie")
    skin, leaf, hair_ = col("c8ffd0"), col("58d85a"), col("ffe68a")
    m.blob([ball((0, 0.17, 0), (0.105, 0.11, 0.105)), cap((0, 0.02, 0), (0, 0.08, 0), 0.055, 0.04), cap((0, -0.05, 0), (0, 0.03, 0), 0.06, 0.066), cap((0.05, 0.02, 0), (0.15, -0.05, 0.08), 0.026, 0.02), cap((-0.05, 0.02, 0), (-0.15, -0.05, 0.08), 0.026, 0.02),
            cap((0.03, -0.12, 0), (0.05, -0.33, -0.06), 0.032, 0.02), cap((-0.03, -0.12, 0), (-0.04, -0.3, -0.12), 0.032, 0.02)], skin, 0, k=0.03, voxel=0.011, tris=300)
    for n in range(7):
        r = turn(0, n * 360 / 7)
        m.solid(move(blade([(0, 0.02, 0.05), (0, -0.09, 0.1), (0, -0.21, 0.13)], [0.03, 0.055, 0.0], None, 0.01, (0, 0.4, 1)), (0, 0, 0), r), leaf if n % 2 else light(leaf, 0.3), 0, angle=40)
    m.blob([ball((0, 0.21, -0.02), (0.118, 0.105, 0.115)), cap((0, 0.2, -0.09), (0, 0.02, -0.15), 0.075, 0.02)], hair_, 0, k=0.03, voxel=0.012, tris=120, cuts=[ball((0, 0.15, 0.1), (0.085, 0.085, 0.08))])
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.012), (0.017, 0), (0, 0.012)], 6), (0.038 * side, 0.165, 0.1)), col("204030"), 0, ao=False)
        for y, long, wide in ((0.1, 0.5, 0.13), (-0.02, 0.34, 0.09)):
            up = 0.34 if y > 0 else -0.24
            m.solid(blade([(0.02 * side, y * 0.6, -0.06), (0.24 * side * long / 0.5, y + up * 0.55, -0.12), (long * side, y + up, -0.16)], [0.02, wide, 0.02], None, 0.008, (0, 0, 1)), col("e8fff4"), 0, angle=70, glow=0.45)
    return _done(m, ground=0.95, top=1.05)


def bramble():
    """A thorn a metre and a half high that has twisted its way out of the ground."""
    m = Model("bramble")
    bark, tip = col("6a5228"), col("b4d23a")
    pts, rad = [], []
    for t in np.linspace(0, 1, 8):
        pts.append((0.13 * math.sin(t * 5.2) * (1 - t * 0.5), 1.5 * t, 0.11 * math.cos(t * 5.2) * (1 - t * 0.5) - 0.11 * (1 - t)))
        rad.append(0.225 * (1 - t) ** 0.75)
    rad[-1] = 0
    m.solid(tube(pts, rad, 8), lambda v: mix(np.tile(bark, (len(v), 1)), np.tile(tip, (len(v), 1)), ease(0.45, 1.25, v[:, 1])[:, None]), 0, angle=50)
    for n, (y, a, s) in enumerate(((0.32, 20, 0.34), (0.5, 160, 0.3), (0.68, 275, 0.27), (0.86, 75, 0.22), (1.02, 205, 0.18))):
        r = turn(0, a)
        c = np.array((np.interp(y / 1.5, np.linspace(0, 1, 8), [p[0] for p in pts]), y, np.interp(y / 1.5, np.linspace(0, 1, 8), [p[2] for p in pts])))
        m.solid(move(horn([(0, -0.05, 0.03), (0, 0.06, s * 0.55), (0, s * 0.62, s * 0.85)], 0.062, 6), c, r), mix(bark, tip, 0.35 + 0.12 * n), 0, angle=60)
    for n in range(5):                                      # broken earth around its foot
        r = turn(0, n * 72 + 20)
        m.solid(move(chunk((0.2, 0.13, 0.15), 0.03, 0.6, 1, 0.02, n), r @ np.array((0, 0.03, 0.25)), r @ turn(-25)), col("5a4530"), 0, angle=30)
    return _done(m, floor=True)


def blossom():
    """The druid's flower: two rings of petals around a heart that glows."""
    m = Model("blossom")
    green = col("4c9a36")
    m.solid(tube([(0, 0, 0), (0.03, 0.16, 0), (0, 0.36, 0.02)], [0.04, 0.03, 0.035], 6), green, 0, angle=60)
    for n in range(4):
        r = turn(0, n * 90 + 25)
        m.solid(move(blade([(0, 0.02, 0.03), (0, 0.11, 0.2), (0, 0.04, 0.44)], [0.03, 0.09, 0.0], None, 0.014, (0, 1, 0.2)), (0, 0, 0), r), mix(green, col("a8dc3c"), 0.3 * (n % 2)), 0, angle=40)
    for ring_, (count, long, tall, tone) in enumerate(((8, 0.36, 0.06, col("ff6aa8")), (6, 0.24, 0.16, col("ffb0d4")))):
        for n in range(count):
            r = turn(0, n * 360 / count + 20 * ring_)
            m.solid(move(blade([(0, 0.0, 0.04), (0, tall * 0.6, long * 0.55), (0, tall, long)], [0.04, 0.1 - 0.02 * ring_, 0.02], None, 0.016, (0, 1, -0.3)), (0, 0.4 + 0.02 * ring_, 0.02), r), lambda v, c=tone: mix(np.tile(col("fff0c0"), (len(v), 1)), np.tile(c, (len(v), 1)), ease(0.04, 0.2, np.hypot(v[:, 0], v[:, 2]))[:, None]), 0, angle=50, glow=0.12)
    m.solid(move(lathe([(0, -0.03), (0.075, 0.0), (0.06, 0.05), (0, 0.08)], 9), (0, 0.44, 0.02)), col("fff08a"), 0, angle=60, glow=0.9)
    return _done(m, ground=0.85, floor=True)


def soul_skull():
    """A hunting soul: a small skull, jaw open. What lies behind the middle is drawn out into a tail by the shader."""
    m = Model("soul_skull")
    skull(m, col("d8ffe4"), 0.92, (0, -m.at[HEAD][1] + 0.03, 0.03), eye=col("0a5a38"), tris=170, glow=0.0, bone_id=HEAD, socket=col("06301e"))
    m.v = [v - np.array((m.at[HEAD][0], 0, m.at[HEAD][2])) * 0 for v in m.v]
    for n in range(5):
        a = n * math.tau / 5
        m.solid(horn([(math.sin(a) * 0.1, 0.05 + math.cos(a) * 0.1, -0.06), (math.sin(a) * 0.13, 0.05 + math.cos(a) * 0.13, -0.2), (math.sin(a + 0.6) * 0.06, 0.05 + math.cos(a + 0.6) * 0.06, -0.42)], 0.07, 5), col("4df0a0"), 0, angle=70)
    return _done(m, ground=1.0, top=1.0, shade=0.45)


def bone_lance():
    m = Model("bone_lance")
    bone = col("efe8cc")
    pts = [(0.03 * math.sin(z * 4), 0.02 * math.cos(z * 5), z) for z in np.linspace(-0.9, 0.7, 7)]
    m.solid(tube(pts, [0.03, 0.07, 0.085, 0.075, 0.09, 0.1, 0.12], 8), lambda v: np.outer(0.9 + 0.12 * np.sin(v[:, 2] * 14), bone), 0, angle=50)
    m.solid(blade([(0, 0, 0.62), (0, 0, 0.9), (0, 0, 1.45)], [0.11, 0.2, 0.0], None, 0.09, (0, 1, 0)), light(bone, 0.35), 0, angle=20)
    for n in range(6):
        r = turn(0, 0, n * 60 + 30 * (n % 2))
        m.solid(move(horn([(0, 0.06, 0.0), (0, 0.2, -0.1), (0, 0.27, -0.34)], 0.05, 5), (0, 0, 0.5 - 0.34 * (n % 3)), r), dark(bone, 0.1), 0, angle=60)
    m.solid(move(lathe([(0, -0.1), (0.1, -0.04), (0.1, 0.04), (0, 0.1)], 8), (0, 0, -0.86), ALONG_Z), bone, 0, angle=60)
    return _done(m, ground=1.0, top=1.0)


def lodestone():
    m = Model("lodestone")
    red, white = col("d8261e"), col("f4f6fa")
    pts = [(math.sin(a) * 0.25, 0.42 - math.cos(a) * 0.25, 0) for a in np.linspace(-math.pi / 2, math.pi / 2, 9)]
    pts = [(-0.25, 0.68, 0)] + pts + [(0.25, 0.68, 0)]
    m.solid(tube(pts, 0.1, 8, 1.0, (0, 0, 1)), red, 0, angle=50)
    for side in (-1, 1):
        m.solid(move(lathe([(0.1, -0.09), (0.112, -0.07), (0.112, 0.07), (0.09, 0.1), (0, 0.105)], 10), (0.25 * side, 0.74, 0)), white, 0, angle=40, glow=0.15)
        m.solid(tube([(0.25 * side, 0.9, 0), (0.17 * side, 0.98, 0), (0.24 * side, 1.05, 0), (0.12 * side, 1.16, 0)], [0.022, 0.018, 0.014, 0.0], 4), col("8ae8ff"), 0, glow=1.0, ao=False)
    return _done(m)


def dragon_flame():
    """Dragon fire in the hand's reach: five tongues of flame around a white heart."""
    m = Model("dragon_flame")
    m.solid(move(lathe([(0, -0.24), (0.2, -0.12), (0.24, 0.04), (0.14, 0.24), (0, 0.4)], 10), (0, 0.38, 0)), col("fff2b0"), 0, angle=70, glow=0.9)
    for n in range(7):
        a = n * 360 / 7
        r = turn(0, a)
        tall = 0.62 + 0.28 * ((n * 3) % 7) / 7
        m.solid(move(blade([(0, 0.02, 0.12), (0, 0.24, 0.29), (0.05, 0.24 + tall * 0.5, 0.2), (0.0, 0.3 + tall, 0.06)], [0.06, 0.16, 0.1, 0.0], None, 0.05, (0, 0.2, 1)), (0, 0.04, 0), r), lambda v: mix(np.tile(col("ffa214"), (len(v), 1)), np.tile(col("ffe98a"), (len(v), 1)), ease(0.2, 1.0, v[:, 1])[:, None]), 0, angle=50, glow=0.6)
    return _done(m)


def poison_flask():
    m = Model("poison_flask")
    glass = col("6ad82a")
    m.solid(lathe([(0, 0.0), (0.2, 0.03), (0.285, 0.2), (0.25, 0.4), (0.1, 0.52), (0.085, 0.68), (0.12, 0.72)], 12), lambda v: mix(np.tile(glass, (len(v), 1)), np.tile(col("e4ffd0"), (len(v), 1)), ease(0.36, 0.62, v[:, 1])[:, None]), 0, angle=60, glow=0.3)
    m.solid(move(lathe([(0.08, 0), (0.095, 0.1), (0, 0.13)], 8), (0, 0.7, 0)), WOOD, 0)
    skull(m, col("f4f0dc"), 0.62, (0, 0.21 - m.at[HEAD][1], 0.24), eye=col("204010"), jaw=False, tris=90, glow=0.0, bone_id=HEAD)
    for n in range(5):
        a = n * 1.26
        m.solid(move(lathe([(0, -0.03), (0.03, 0), (0, 0.03)], 6), (math.sin(a) * 0.23, 0.14 + 0.07 * (n % 3), math.cos(a) * 0.23 - 0.03)), col("d8ff8a"), 0, glow=0.8)
    return _done(m)


def soul_stone():
    """The reward of a trial: a crystal hanging in a golden cage."""
    m = Model("soul_stone")
    m.solid(move(lathe([(0, -0.55), (0.27, -0.16), (0.32, 0.08), (0, 0.55)], 6), (0, 0.78, 0)), col("8a6aff"), 0, angle=8, glow=0.8)
    for n in range(3):
        r = turn(0, n * 120)
        m.solid(move(tube([(0, 0.16, 0.05), (0, 0.4, 0.4), (0, 0.8, 0.5), (0, 1.2, 0.36), (0, 1.42, 0.05)], [0.0, 0.03, 0.036, 0.03, 0.0], 5), (0, 0, 0), r), GOLD, 0, angle=60)
        m.solid(move(lathe([(0, -0.06), (0.05, 0), (0, 0.06)], 6), r @ np.array((0, 0.8, 0.5))), col("e8dcff"), 0, glow=1.0)
    return _done(m)


def crystals():
    """The three sizes of experience: a splinter, a cut stone, a star-shaped cluster."""
    out = []
    a = Model("gem_0")
    a.solid(lathe([(0, -0.24), (0.115, -0.05), (0.135, 0.06), (0, 0.27)], 5, (1, 0.8)), col("ffffff"), 0, angle=4)
    b = Model("gem_1")
    b.solid(lathe([(0, -0.26), (0.18, 0.02), (0.18, 0.09), (0.11, 0.19), (0, 0.2)], 7), col("ffffff"), 0, angle=4)
    c = Model("gem_2")
    c.solid(lathe([(0, -0.24), (0.12, 0.0), (0, 0.36)], 5), col("ffffff"), 0, angle=4)
    for n in range(4):
        r = turn(0, n * 90 + 45) @ turn(48)
        c.solid(move(lathe([(0, -0.1), (0.075, 0.06), (0, 0.29)], 5), (0, -0.02, 0), r), col("ffffff"), 0, angle=4)
    for x in (a, b, c):
        out.append(_done(x, ground=1.0, top=1.0, shade=0.1, noise=0.0))
    return out


ALL = [flying_shield, note, spirit_dragon, palm, dagger, warblade, half_moon, horseman, pixie, bramble, blossom, soul_skull, bone_lance, lodestone, dragon_flame, poison_flask, soul_stone, crystals, rib, axe, hammer, keg, flask_red, coin, purse, chest, crate, fountain, great_fountain, towers, trebuchet, rune_stone, banner, boulder_ball, sack, brazier, golem, soldier, totem, bear, bird]

"""The common monsters as they look on the five newer maps: marble guards and gulls with hands on the islands, the drowned in the
harbour, things of bark and mushroom in the forest, clockwork in the fortress, the restless dead in the cathedral. Same kinds,
same size, same weapons in the same hands. Names: <kind>_<map>."""
from sculpt import *
from monsters import *
from monsters import ease, skull, bones_body, feet, fists, flap, sword, staff, horn, arc3, humanoid, goblin_parts, brute, bomber, caster, elite, warlord, cuffs, robe, BONE, IRON, RUST, WOOD, LEATHER, GOLD, SIDES
from skins import GRUNT, RUNNER, band, eyes
from realms import gear, shroom, crystal, ring_mesh, MEADOW, WEED, CORAL, VIOLET, AZURE, BRASS, COPPER, STEEL, SOOT, ASHEN, GOTH, GILT


def wing(m, root, size, tone, tip_tone, bones=(CHEST, CHEST), n=5, glow=0.0):
    """Feathers fanning from a shoulder blade; mirrored to the other side."""
    root = np.asarray(root, float)
    for i in range(n):
        a = math.radians(66 - 27 * i)
        long = size * (1.0 - 0.1 * i)
        d = np.array((-math.cos(a), math.sin(a), -0.3))
        m.both(blade([root, root + d * long * 0.45 + (0, 0.05 * size, 0), root + d * long], [0.05 * size, 0.15 * size, 0.0], None, 0.02, (0, 0, 1)), lambda v, r=root, L_=long: mix(np.tile(tone, (len(v), 1)), np.tile(tip_tone, (len(v), 1)), np.clip(np.linalg.norm(v - r, axis=1) / L_, 0, 1)[:, None] ** 2), bones[0], bones[1], angle=60, glow=glow)


def bat_wing(m, root, size, arm_tone, skin, bones=(CHEST, CHEST)):
    root = np.asarray(root, float)
    wrist = root + np.array((-0.45, 0.5, -0.12)) * size
    tips = [root + np.array(t) * size for t in ((-1.15, 0.45, -0.3), (-0.95, -0.15, -0.35), (-0.5, -0.45, -0.3), (-0.08, -0.25, -0.1))]
    m.both(tube([root, root + np.array((-0.2, 0.3, -0.08)) * size, wrist], [0.05 * size, 0.04 * size, 0.035 * size], 5), arm_tone, *bones, angle=60)
    for a, b in zip(tips, tips[1:]):
        g = [[mix(mix(wrist, a, t), mix(wrist, b, t), u) + np.array((0, 0.2 * size * math.sin(math.pi * u) * t * t, 0)) for u in np.linspace(0, 1, 4)] for t in np.linspace(0, 1, 4)]
        m.both(sheet(np.array(g), 0.014), lambda v: mix(np.tile(skin, (len(v), 1)), np.tile(dark(skin, 0.5), (len(v), 1)), np.clip(np.abs(v[:, 0:1]) / (1.2 * size), 0, 1)), *bones, angle=60)
    for t in tips[:3]:
        m.both(tube([wrist, mix(wrist, t, 0.5) + np.array((0, 0.04 * size, 0)), t], [0.025 * size, 0.02 * size, 0.0], 4), arm_tone, *bones)


def winding_key(m, at, r, bone, tone=GOLD):
    at = np.asarray(at, float)
    m.solid(tube([at, at + (0, 0, -0.9 * r)], r * 0.16, 6), tone, bone)
    for s in (-1, 1):
        m.solid(move(ring_mesh(r * 0.52, r * 0.15, 9), at + (0.55 * r * s, 0, -1.1 * r), turn(90)), tone, bone, angle=60)


# --- Gök Adaları: marble and feathers ----------------------------------------------------------------------------------

def marble_guard():
    m = Model("grunt_isles", rig(**GRUNT))
    stone, gold, blue = col("f2e9dc"), GILT, col("c2402c")          # warm colours: the isles themselves are blue, at night all of it
    humanoid(m, stone, stone, stone, arm=(0.07, 0.058, 0.052), leg=(0.092, 0.072, 0.06), torso=(0.2, 0.2, 0.13), waist=(0.15, 0.12), tris=480)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    m.blob([ball(hd + (0, 0.15, 0), (0.17, 0.19, 0.18)), ball(hd + (0, 0.05, 0.06), (0.13, 0.1, 0.12))], stone, HEAD, k=0.05, voxel=0.018, tris=160)
    eyes(m, hd + (0, 0.15, 0.16), col("3fe0ff"), 0.065, 0.034)
    m.solid(move(lathe([(0.215, -0.06), (0.222, 0.02), (0.17, 0.15), (0, 0.21)], 11), hd + (0, 0.2, -0.02), turn(-8)), gold, HEAD, angle=45)
    m.solid(tube([hd + (0, 0.36, 0.14), hd + (0, 0.52, 0.0), hd + (0, 0.46, -0.2), hd + (0, 0.2, -0.3)], [0.03, 0.08, 0.08, 0.0], 6, 0.5, (1, 0, 0)), blue, HEAD, angle=60)
    wing(m, c + (-0.08, 0.14, -0.14), 0.5, col("f4f8ff"), col("7fc4ea"), n=4)
    band(m, c + (0, -0.02, 0), 0.215, gold, CHEST, 0, (1, 0.72), 0.03)
    flap(m, blue, 0, 0.12, 0.26, h[1] + 0.04, 0.42, 0.1, 2)
    flap(m, blue, 0, -0.1, 0.3, h[1] + 0.04, 0.38, 0.1, 5)
    for a in (R_SHIN, L_SHIN):
        band(m, m.at[a] + (0, -0.16, 0), 0.075, gold, a, 0, thick=0.05)
    feet(m, stone, 0.062, 0.2, 40)
    fists(m, stone, 0.06, 40, False)
    sword(m, R_HAND, 0.84, 0.07, col("d8e4f2"), col("ffffff"), LEATHER, gold, 0.022, glow=0.1)
    return m.finish()


def harpyling():
    m = Model("runner_isles", rig(**RUNNER))
    plume, beak, belly = col("b4532c"), col("ffc24a"), col("f8ecd8")
    humanoid(m, plume, plume, belly, arm=(0.072, 0.06, 0.05), leg=(0.1, 0.06, 0.04), torso=(0.19, 0.18, 0.15), waist=(0.15, 0.14), shin=beak, tris=460)
    hd, c = m.at[HEAD], m.at[CHEST]
    m.blob([ball(hd + (0, 0.14, 0), (0.19, 0.18, 0.19), HEAD, plume), ball(hd + (0, 0.1, 0.06), (0.15, 0.13, 0.15), HEAD, belly)], plume, HEAD, k=0.03, voxel=0.018, tris=160)
    m.blob([ball(c + (0, 0.02, 0.1), (0.13, 0.15, 0.08))], belly, CHEST, k=0.03, voxel=0.025, tris=50)
    m.solid(move(horn([(0, 0, 0), (0, -0.01, 0.13), (0, -0.09, 0.22)], 0.07, 6), hd + (0, 0.12, 0.13)), beak, HEAD, angle=50)
    eyes(m, hd + (0, 0.19, 0.155), col("ffe04a"), 0.085, 0.036)
    for i in range(4):
        m.solid(move(blade([(0, 0, 0), (0, 0.12, -0.05), (0, 0.24 - 0.03 * i, -0.16)], [0.03, 0.045, 0.0], None, 0.016, (1, 0, 0)), hd + (0, 0.28 - 0.04 * i, -0.02 - 0.06 * i)), (col("ffd08a"), plume)[i % 2], HEAD, angle=50)
    for a, f in ((R_ARM, R_FORE), (L_ARM, L_FORE)):        # feathers along the arms
        for i in range(4):
            p = m.at[f] + (0, 0.1 - 0.09 * i, -0.03)
            m.solid(blade([p, p + (0, -0.05, -0.16), p + (0, -0.16, -0.3)], [0.03, 0.055, 0.0], None, 0.014, (1, 0, 0)), (plume, col("ffd08a"))[i % 2], f, angle=60)
    for i in range(3):
        p = m.at[HIPS] + (0.06 * (i - 1), 0.0, -0.1)
        m.solid(blade([p, p + (0.04 * (i - 1), -0.05, -0.22), p + (0.09 * (i - 1), -0.16, -0.42)], [0.03, 0.07, 0.0], None, 0.016, (0, 1, 0)), (col("ffd08a"), plume, col("ffd08a"))[i], HIPS, angle=60)
    feet(m, beak, 0.05, 0.26, 40)
    fists(m, beak, 0.055, 40, False)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.42, 0.045, col("dfe8f4"), col("ffffff"), LEATHER, GILT, 0.018, curve=0.16, at=0.08, guard_w=0.05)
    return m.finish()


def cloud_brute():
    def horns(m, hd):
        m.both(horn([hd + (-0.12, 0.22, 0), hd + (-0.3, 0.26, 0.0), hd + (-0.42, 0.4, 0.06), hd + (-0.4, 0.56, 0.14)], 0.075, 7), GILT, HEAD, HEAD, angle=60)
        m.blob([ball(hd + (0, 0.3, -0.06), (0.17, 0.09, 0.16))], col("f6e2c4"), HEAD, k=0.03, voxel=0.02, tris=70)

    def column(m, j):
        m.solid(tube([j + (0, 0, -0.18), j + (0, 0, 0.5)], [0.05, 0.06], 7), GILT, R_HAND, angle=50)
        m.solid(move(lathe([(0, -0.36), (0.19, -0.36), (0.19, -0.28), (0.14, -0.24), (0.14, 0.22), (0.19, 0.28), (0.19, 0.36), (0, 0.36)], 10), j + (0, 0.02, 0.8), ALONG_Z), col("f4f6fa"), R_HAND, angle=35)
        for z in (0.5, 1.1):
            m.solid(move(lathe([(0.17, -0.03), (0.205, 0), (0.17, 0.03)], 10), j + (0, 0.02, z), ALONG_Z), GILT, R_HAND)

    def fluff(m):
        c = m.at[CHEST]
        m.blob([ball(c + (0.15 * i, 0.27 - 0.03 * abs(i), -0.06), (0.16, 0.12, 0.17)) for i in range(-2, 3)] + [ball(c + (0, 0.14, -0.28), (0.24, 0.16, 0.1))], col("ffffff"), CHEST, k=0.05, voxel=0.03, tris=180)
        for side, *_ , foot in SIDES:
            m.blob([ball(m.at[foot] + (0, 0.06, 0), (0.16, 0.1, 0.17))], col("ffffff"), foot, k=0.03, voxel=0.03, tris=50)
    return brute("brute_isles", col("cf9a62"), col("f4e0c4"), col("7c3a6c"), GILT, col("f4f0e0"), col("ffe23a"), horns, column, fluff)


def sky_bomber():
    def cap_(m, hd):
        m.solid(move(lathe([(0.25, -0.03), (0.25, 0.06), (0.19, 0.15), (0, 0.21)], 12, (1, 0.92)), hd + (0, 0.18, -0.02), turn(-8)), col("8a5a34"), HEAD, angle=60)
        for s in (-1, 1):
            m.solid(move(chunk((0.045, 0.22, 0.15), 0.025), hd + (0.24 * s, 0.08, -0.02), turn(0, 0, 8 * s)), col("8a5a34"), HEAD)
        m.solid(blade([hd + (0.05, 0.02, -0.18), hd + (0.1, 0.0, -0.4), hd + (0.02, 0.08, -0.62)], [0.07, 0.08, 0.03], None, 0.02, (0, 1, 0)), col("f4f0e0"), HEAD, angle=60)
    return bomber("bomber_isles", col("c8a888"), col("e0e6f0"), col("6a5a48"), cap_)


def storm_caster():
    def halo(m):
        hd = m.at[HEAD]
        m.solid(move(ring_mesh(0.3, 0.025, 18), hd + (0, 0.3, -0.14), turn(78)), GILT, HEAD, angle=60, glow=0.4)
        for i in range(7):
            a = math.radians((i - 3) * 30)
            p = hd + (0.3 * math.sin(a), 0.3 + 0.3 * math.cos(a), -0.14)
            m.solid(blade([p, p + (0.05 * math.sin(a), 0.06 * math.cos(a) + 0.02, 0), p + (0.16 * math.sin(a), 0.16 * math.cos(a), 0)], [0.015, 0.03, 0.0], None, 0.015, (0, 0, 1)), GILT, HEAD, glow=0.3)
    return caster("caster_isles", col("5a58c0"), col("f4e2a8"), col("14183c"), col("ff4af0"), col("c8b8a8"), halo)


def wind_elite():
    def wings(m):
        wing(m, m.at[CHEST] + (-0.14, 0.16, -0.2), 1.0, col("f6f8ff"), col("4fb4e8"), (R_WING, L_WING), n=6)
    return elite("elite_isles", col("b04a6a"), col("f0d48a"), col("e6ecf6"), col("2a8fc0"), col("4ff0ff"), col("fff04a"), wings)


def storm_knight():
    def bolts(m):
        for part in (R_ARM, L_ARM):
            s = -1 if part == R_ARM else 1
            p = m.at[part] + (0.1 * s, 0.1, 0)
            m.solid(blade([p, p + (0.12 * s, 0.14, 0), p + (0.04 * s, 0.2, 0), p + (0.2 * s, 0.46, 0)], [0.04, 0.06, 0.05, 0.0], None, 0.02, (0, 0, 1)), col("9ff4ff"), part, angle=20, glow=1.0)
        wing(m, m.at[CHEST] + (-0.14, 0.12, -0.2), 0.7, col("3a4468"), col("7fd8ff"), (R_WING, L_WING), n=4)
    return warlord("warlord_isles", col("2c3452"), col("c8b478"), col("2f6ab8"), col("f4ffff"), col("5fd8ff"), 0.35, bolts)


# --- Batık Liman: the drowned --------------------------------------------------------------------------------------------

def drowned():
    m = Model("grunt_harbour", rig(**GRUNT))
    skin, shirt = col("8fc0a8"), col("e8e0c8")
    humanoid(m, shirt, skin, col("4a4a6a"), arm=(0.07, 0.056, 0.05), leg=(0.095, 0.07, 0.058), torso=(0.2, 0.2, 0.14), waist=(0.15, 0.12), shin=skin, tris=480)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    m.blob([ball(hd + (0, 0.15, 0), (0.175, 0.19, 0.18)), ball(hd + (0, 0.03, 0.06), (0.13, 0.11, 0.12))], skin, HEAD, k=0.05, voxel=0.016, tris=200, cuts=[slab(hd + (0, 0.02, 0.18), (0.08, 0.02, 0.06), 0.015)], cut_color=col("1a2a2c"))
    eyes(m, hd + (0, 0.16, 0.15), col("f4ffb0"), 0.07, 0.038)
    m.solid(move(lathe([(0.21, -0.05), (0.215, 0.05), (0.15, 0.14), (0, 0.18)], 11), hd + (0, 0.2, -0.02), turn(-10)), col("c8622a"), HEAD, angle=50)
    m.solid(blade([hd + (0.06, 0.2, -0.19), hd + (0.12, 0.08, -0.32), hd + (0.1, -0.08, -0.38)], [0.05, 0.06, 0.0], None, 0.02, (1, 0, 0)), col("c8622a"), HEAD, angle=60)
    for i in range(5):                                       # weed hanging from his shoulders
        p = c + (-0.2 + 0.1 * i, 0.2, 0.06 * (-1) ** i)
        m.solid(blade([p, p + (0, -0.16, 0.12 * (-1) ** i), p + (0.02, -0.38, 0.1 * (-1) ** i)], [0.03, 0.045, 0.0], None, 0.014, (0, 0, 1)), WEED * (0.9 + 0.1 * i), CHEST, angle=70)
    for i in range(3):
        m.solid(move(lathe([(0.045, 0), (0.03, 0.035), (0.015, 0.03)], 6), c + (0.16, 0.1 - 0.1 * i, 0.08 + 0.02 * i), turn(50, 50)), col("d8d0c0"), CHEST)
    band(m, h + (0, 0.05, 0), 0.175, LEATHER, HIPS, 0, (1, 0.75), 0.03)
    flap(m, col("4a4a6a"), 0, 0.12, 0.24, h[1] + 0.03, 0.44, 0.14, 2)
    feet(m, skin, 0.062, 0.22, 40)
    fists(m, skin, 0.06, 40, False)
    sword(m, R_HAND, 0.78, 0.085, col("8a9a8c"), col("d8e0d0"), LEATHER, GOLD, 0.022, curve=0.26, notch=True)
    return m.finish()


def gill_runner():
    m = Model("runner_harbour", rig(**RUNNER))
    skin = col("2fa8a0")
    goblin_parts(m, skin, col("e89a3a"), col("3a4a58"), 0.3)
    hd, c = m.at[HEAD], m.at[CHEST]
    for i in range(5):                                       # a fin over the head and down the back
        m.solid(blade([hd + (0, 0.28 - 0.03 * i, 0.1 - 0.08 * i), hd + (0, 0.4 - 0.04 * i, 0.04 - 0.1 * i), hd + (0, 0.5 - 0.07 * i, -0.06 - 0.12 * i)], [0.05, 0.045, 0.0], None, 0.016, (0, 0, 1)), col("ffc24a"), HEAD, angle=60)
    for a in (R_FORE, L_FORE):
        p = m.at[a] + (0, 0, -0.04)
        m.solid(blade([p, p + (0, -0.1, -0.14), p + (0, -0.24, -0.06)], [0.04, 0.05, 0.0], None, 0.014, (0, 1, 0)), col("ffc24a"), a, angle=60)
    for hand in (R_HAND, L_HAND):
        j = m.at[hand]
        m.solid(tube([j + (0, 0, -0.1), j + (0, 0, 0.34)], 0.022, 5), LEATHER, hand)
        for s in (-1, 0, 1):
            m.solid(tube([j + (0.0, 0.07 * s, 0.34), j + (0, 0.08 * s, 0.44), j + (0, 0.07 * s, 0.58)], [0.02, 0.018, 0.0], 4), col("d8e0e8"), hand)
    return m.finish()


def crab_brute():
    shell = col("d86a30")

    def stalks(m, hd):
        for s in (-1, 1):
            m.solid(tube([hd + (0.07 * s, 0.24, 0.08), hd + (0.12 * s, 0.38, 0.12)], [0.028, 0.022], 5), shell, HEAD)
            m.solid(move(lathe([(0, -0.045), (0.045, 0), (0, 0.045)], 7), hd + (0.13 * s, 0.42, 0.13)), col("fff04a"), HEAD, glow=0.9)

    def anchor(m, j):
        m.solid(tube([j + (0, 0, -0.2), j + (0, 0, 1.05)], 0.05, 7), IRON, R_HAND)
        m.solid(tube(arc3(j + (0, -0.42, 0.78), j + (0, 0.42, 0.78), (0, 0, 0.34), 9), [0.0, 0.06, 0.075, 0.085, 0.085, 0.085, 0.075, 0.06, 0.0], 7), IRON, R_HAND, angle=60)
        m.solid(tube([j + (-0.2, 0, 0.22), j + (0.2, 0, 0.22)], 0.045, 6), dark(IRON, 0.2), R_HAND)

    def carapace(m):
        c = m.at[CHEST]
        m.blob([ball(c + (0, 0.14, -0.14), (0.46, 0.34, 0.34))], shell, CHEST, k=0.04, voxel=0.03, tris=260, cuts=[ball(c + (0, -0.12, 0.2), (0.44, 0.36, 0.34))])
        for i in range(7):
            a = math.radians(-78 + 26 * i)
            m.solid(move(horn([(0, 0, 0), (0, 0.08, -0.02), (0, 0.17, -0.02)], 0.06, 5), c + (0.44 * math.sin(a), 0.14 + 0.31 * math.cos(a), -0.14), turn(-14, 0, -math.degrees(a))), light(shell, 0.45), CHEST)
        for side, a, f, *_ in SIDES:
            m.solid(move(lathe([(0.21, -0.06), (0.2, 0.03), (0.12, 0.12), (0, 0.15)], 10), m.at[a] + (0.05 * side, 0.06, 0), turn(0, 0, -20 * side)), shell, a, angle=50)
        j = m.at[L_HAND]                                     # one hand is a claw
        m.blob([ball(j + (0, -0.05, 0.06), (0.16, 0.15, 0.22))], shell, L_HAND, k=0.03, voxel=0.03, tris=110)
        for s in (-1, 1):
            m.solid(horn([j + (0.07 * s, -0.05, 0.2), j + (0.15 * s, -0.05, 0.38), j + (0.03 * s, -0.05, 0.56)], 0.085, 6), shell, L_HAND)
    return brute("brute_harbour", col("b8503a"), col("f0c89a"), col("3a4a58"), IRON, col("f4e4c8"), col("fff04a"), stalks, anchor, carapace)


def diver_bomber():
    def helmet(m, hd):
        m.solid(move(lathe([(0.19, -0.16), (0.27, -0.06), (0.28, 0.08), (0.2, 0.22), (0, 0.28)], 12), hd + (0, 0.16, -0.01)), col("d8a044"), HEAD, angle=60)
        m.solid(move(ring_mesh(0.13, 0.03, 12), hd + (0, 0.14, 0.24), ALONG_Z), col("8a6030"), HEAD, angle=60)
        m.solid(move(lathe([(0, 0.03), (0.11, 0.02), (0.125, 0)], 10), hd + (0, 0.14, 0.24), ALONG_Z), col("9ff0e0"), HEAD, glow=0.5)
    return bomber("bomber_harbour", col("7fa890"), col("c8b48a"), col("5a5040"), helmet)


def tide_caster():
    def shell(m):
        hd = m.at[HEAD]
        for i in range(7):
            a = math.radians((i - 3) * 26)
            m.solid(blade([hd + (0, 0.1, -0.16), hd + (0.26 * math.sin(a), 0.14 + 0.3 * math.cos(a), -0.2), hd + (0.4 * math.sin(a), 0.14 + 0.46 * math.cos(a), -0.14)], [0.03, 0.075, 0.05], None, 0.03, (0, 0, 1)), (col("f4c8b8"), col("e89a9a"))[i % 2], HEAD, angle=50)
    return caster("caster_harbour", col("25607a"), col("8fe0c8"), col("08202a"), col("ff4af0"), col("8fc0a8"), shell)


def captain_elite():
    def coral(m):
        c, hd = m.at[CHEST], m.at[HEAD]
        for i in range(6):
            s = (-1) ** i
            p = c + (0.16 * s + 0.03 * i * s, 0.2, -0.16)
            q = p + (0.14 * s, 0.24 + 0.05 * (i % 3), -0.06)
            m.solid(tube([p, mix(p, q, 0.6) + (0.03, 0, 0), q], [0.06, 0.045, 0.02], 6), (CORAL, col("f0a04a"))[i % 2], CHEST, angle=60)
            m.solid(tube([mix(p, q, 0.5), mix(p, q, 0.5) + (0.12 * s, 0.14, 0)], [0.035, 0.015], 5), (CORAL, col("f0a04a"))[i % 2], CHEST, angle=60)
    return elite("elite_harbour", col("2f8f9a"), col("e8c060"), col("20404a"), col("e0603a"), col("7affd8"), col("fff04a"), coral)


def abyss_knight():
    def weed(m):
        for part in (R_ARM, L_ARM):
            s = -1 if part == R_ARM else 1
            for i in range(4):
                p = m.at[part] + (0.1 * s, 0.05, -0.1 + 0.07 * i)
                m.solid(blade([p, p + (0.08 * s, -0.16, 0), p + (0.05 * s, -0.42, 0.02)], [0.03, 0.05, 0.0], None, 0.014, (1, 0, 0)), WEED * (0.9 + 0.1 * i), part, angle=70)
        hd = m.at[HEAD]
        m.solid(tube([hd + (0, 0.34, 0.1), hd + (0, 0.58, 0.24), hd + (0, 0.52, 0.42)], [0.03, 0.02, 0.014], 5), col("3f5a60"), HEAD)
        m.solid(move(lathe([(0, -0.06), (0.055, 0), (0, 0.06)], 8), hd + (0, 0.48, 0.44)), col("8affe8"), HEAD, glow=1.0)
    return warlord("warlord_harbour", col("1c2c34"), col("4f7a7c"), col("c0702a"), col("e8fff4"), col("3fd8b8"), 0.25, weed)


# --- Mantar Ormanı: bark, moss, caps -------------------------------------------------------------------------------------

def bark_man():
    m = Model("grunt_wood", rig(**GRUNT))
    wood, pale, moss = col("a87848"), col("d8b078"), col("6fae4a")
    humanoid(m, wood, wood, wood, arm=(0.064, 0.052, 0.046), leg=(0.088, 0.066, 0.058), torso=(0.18, 0.2, 0.13), waist=(0.12, 0.1), tris=460)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    m.blob([ball(hd + (0, 0.13, 0), (0.15, 0.2, 0.15))], pale, HEAD, k=0.04, voxel=0.018, tris=140, cuts=[ball(hd + (0.065 * s, 0.15, 0.15), (0.04, 0.05, 0.06)) for s in (-1, 1)] + [slab(hd + (0, 0.02, 0.15), (0.07, 0.025, 0.06), 0.02)], cut_color=col("2a1a10"))
    eyes(m, hd + (0, 0.15, 0.115), col("9aff5a"), 0.065, 0.032)
    for s, tall in ((-1, 0.34), (1, 0.26), (-0.4, 0.2)):
        p = hd + (0.08 * s, 0.28, -0.02)
        m.solid(tube([p, p + (0.07 * s, tall * 0.5, -0.02), p + (0.05 * s, tall, 0.02)], [0.04, 0.03, 0.0], 5), wood, HEAD, angle=60)
        m.solid(tube([p + (0.06 * s, tall * 0.5, -0.02), p + (0.18 * s, tall * 0.75, 0)], [0.022, 0.0], 4), wood, HEAD)
    for i, part in enumerate((R_ARM, L_ARM)):
        s = -1 if part == R_ARM else 1
        m.blob([ball(m.at[part] + (0.02 * s, 0.05, 0), (0.12, 0.08, 0.12))], moss, part, k=0.03, voxel=0.025, tris=50)
    shroomlet(m, m.at[L_ARM] + (0.05, 0.1, 0.02), 0.13, 0.1, col("e8603a"), L_ARM)
    shroomlet(m, c + (-0.1, 0.16, -0.12), 0.12, 0.09, col("e8603a"), CHEST)
    for i in range(6):
        a = i * 1.05
        p = h + (0.14 * math.sin(a), 0.03, 0.11 * math.cos(a))
        m.solid(blade([p, p + (0.03 * math.sin(a), -0.14, 0.04 * math.cos(a)), p + (0.05 * math.sin(a), -0.34, 0.06 * math.cos(a))], [0.05, 0.08, 0.0], None, 0.02, (math.sin(a), 0, math.cos(a))), moss * (0.85 + 0.07 * i), HIPS, angle=60)
    feet(m, wood, 0.06, 0.24, 40)
    fists(m, wood, 0.055, 40, False)
    sword(m, R_HAND, 0.84, 0.07, col("6a4a2a"), col("c8ff8a"), LEATHER, moss, 0.03, curve=-0.12, notch=True)
    return m.finish()


def shroomlet(m, at, h, r, tone, bone, glow=0.0, rot=None):
    at = np.asarray(at, float)
    R = np.eye(3) if rot is None else rot
    m.solid(move(lathe([(r * 0.3, 0), (r * 0.24, h)], 6), at, R), col("f0e6d0"), bone, angle=60)
    m.solid(move(lathe([(r * 0.95, -0.12 * r), (r, 0), (r * 0.8, r * 0.4), (0, r * 0.68)], 9), at + R @ np.array((0, h, 0)), R), tone, bone, angle=70, glow=glow)
    for i in range(3):
        b = i * 2.1
        m.solid(move(lathe([(0, 0), (r * 0.16, 0.02 * r), (0, r * 0.1)], 5), at + R @ np.array((math.sin(b) * r * 0.55, h + r * 0.5, math.cos(b) * r * 0.55)), R), light(tone, 0.75), bone, ao=False)


def cap_runner():
    m = Model("runner_wood", rig(**RUNNER))
    stem, purple = col("f0e2c8"), col("9a4ae8")
    humanoid(m, stem, stem, stem, arm=(0.06, 0.05, 0.048), leg=(0.09, 0.07, 0.06), torso=(0.17, 0.18, 0.15), waist=(0.16, 0.15), tris=380)
    hd, c = m.at[HEAD], m.at[CHEST]
    m.blob([ball(hd + (0, 0.1, 0), (0.17, 0.16, 0.16))], stem, HEAD, k=0.03, voxel=0.02, tris=90)
    eyes(m, hd + (0, 0.11, 0.15), col("2a1430"), 0.07, 0.04, 0.0)
    m.solid(move(chunk((0.1, 0.022, 0.02), 0.005), hd + (0, 0.03, 0.16)), col("2a1430"), HEAD)
    m.solid(move(lathe([(0.12, 0.0), (0.36, -0.06)], 13), hd + (0, 0.2, -0.01), turn(-8)), light(purple, 0.5), HEAD, flip=True, angle=70, glow=0.3)
    m.solid(move(lathe([(0.36, -0.06), (0.38, 0.0), (0.31, 0.15), (0.16, 0.25), (0, 0.28)], 13), hd + (0, 0.2, -0.01), turn(-8)), purple, HEAD, angle=70, glow=0.1)
    for i in range(7):
        b, q = i * 2.4, 0.12 + 0.035 * i
        m.solid(move(lathe([(0, -0.02), (0.045, 0), (0, 0.025)], 6), hd + (math.sin(b) * q, 0.47 - 1.1 * q * q, math.cos(b) * q - 0.02)), col("fff4d8"), HEAD, ao=False)
    for i in range(5):
        a = i * 1.26
        p = m.at[HIPS] + (0.13 * math.sin(a), 0.04, 0.12 * math.cos(a))
        m.solid(blade([p, p + (0.05 * math.sin(a), -0.12, 0.05 * math.cos(a)), p + (0.07 * math.sin(a), -0.24, 0.07 * math.cos(a))], [0.05, 0.07, 0.0], None, 0.016, (math.sin(a), 0, math.cos(a))), col("5a9a3a"), HIPS, angle=60)
    feet(m, stem, 0.07, 0.2, 40)
    fists(m, stem, 0.06, 40, False)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.4, 0.045, col("c8ff6a"), col("f4ffd0"), LEATHER, col("5a9a3a"), 0.02, curve=0.1, at=0.08, guard_w=0.04, glow=0.15)
    return m.finish()


def moss_brute():
    def antlers(m, hd):
        tone = col("e0c89a")
        m.both(horn([hd + (-0.1, 0.24, 0), hd + (-0.24, 0.42, -0.04), hd + (-0.34, 0.66, 0.0)], 0.055, 6), tone, HEAD, HEAD, angle=60)
        m.both(horn([hd + (-0.22, 0.4, -0.04), hd + (-0.38, 0.44, 0.04), hd + (-0.48, 0.54, 0.1)], 0.036, 5), tone, HEAD, HEAD, angle=60)
        m.both(horn([hd + (-0.29, 0.54, -0.02), hd + (-0.2, 0.66, 0.06), hd + (-0.2, 0.76, 0.1)], 0.03, 5), tone, HEAD, HEAD, angle=60)

    def log(m, j):
        m.solid(tube([j + (0, 0, -0.18), j + (0, 0, 0.2), j + (0, 0.02, 0.6), j + (0, 0.03, 1.1)], [0.055, 0.07, 0.14, 0.17], 9), col("6a4a30"), R_HAND, angle=50)
        for i in range(4):
            a = 90 * i + 30
            shroomlet(m, j + (0, 0.03, 0.62 + 0.13 * i) + turn(0, 0, a) @ np.array((0, 0.13, 0)), 0.07, 0.11, (AZURE, VIOLET)[i % 2], R_HAND, 0.5, turn(0, 0, a))

    def moss(m):
        c = m.at[CHEST]
        k = np.random.default_rng(3)
        m.blob([ball(c + (0, 0.2, -0.16), (0.42, 0.17, 0.26))], col("4f8a3a"), CHEST, k=0.04, voxel=0.03, tris=140)
        for i in range(12):
            a = i * 0.55
            p = c + (0.4 * math.sin(a), 0.16, 0.24 * math.cos(a) - 0.1)
            m.solid(blade([p, p + (0.05 * math.sin(a), -0.14, 0.05 * math.cos(a)), p + (0.04 * math.sin(a), -0.32, 0.04 * math.cos(a))], [0.05, 0.065, 0.0], None, 0.02, (math.sin(a), 0, math.cos(a))), mix(col("4f8a3a"), col("a8c84a"), k.uniform()), CHEST, angle=60)
        shroomlet(m, c + (0.2, 0.3, -0.16), 0.14, 0.16, VIOLET, CHEST, 0.5)
        shroomlet(m, c + (0.02, 0.34, -0.24), 0.1, 0.12, AZURE, CHEST, 0.5)
        shroomlet(m, c + (-0.2, 0.3, -0.14), 0.1, 0.1, VIOLET, CHEST, 0.5)
    return brute("brute_wood", col("5f8f5a"), col("c8c88a"), col("5a4028"), col("8a6a3a"), col("f4ead0"), col("ffd83a"), antlers, log, moss)


def spore_bomber():
    def cap_(m, hd):
        red = col("d8482a")
        m.solid(move(lathe([(0.1, 0.0), (0.4, -0.05), (0.42, 0.01), (0.33, 0.14), (0.15, 0.22), (0, 0.24)], 13), hd + (0, 0.22, -0.03), turn(-10)), red, HEAD, angle=70)
        for i in range(7):
            b, q = i * 2.4, 0.1 + 0.04 * i
            m.solid(move(lathe([(0, -0.02), (0.05, 0), (0, 0.025)], 6), hd + (math.sin(b) * q, 0.45 - 0.9 * q * q, math.cos(b) * q - 0.05)), col("fff4e0"), HEAD, ao=False)
    return bomber("bomber_wood", col("d8c8a0"), col("7a5a3a"), col("4a5a30"), cap_)


def witch_caster():
    def hat(m):
        hd = m.at[HEAD]
        m.solid(move(lathe([(0.44, -0.02), (0.42, 0.01), (0.2, 0.05), (0.17, 0.2), (0.1, 0.42), (0.03, 0.6)], 14), hd + (0, 0.26, -0.06), turn(-12)), col("2c5a46"), HEAD, angle=50)
        m.solid(move(lathe([(0.205, 0.04), (0.215, 0.08), (0.195, 0.12)], 12), hd + (0, 0.26, -0.06), turn(-12)), col("ffb84a"), HEAD)
        shroomlet(m, hd + (0.22, 0.28, 0.08), 0.09, 0.08, col("e8603a"), HEAD)
    return caster("caster_wood", col("2c5a46"), col("d8b04a"), col("10201a"), col("ff4af0"), col("a8b878"), hat)


def stag_elite():
    def crown(m):
        c, hd = m.at[CHEST], m.at[HEAD]
        m.both(horn([hd + (-0.08, 0.34, -0.04), hd + (-0.24, 0.56, -0.1), hd + (-0.26, 0.84, -0.04)], 0.045, 6), col("f4e0b0"), HEAD, HEAD, angle=60)
        m.both(horn([hd + (-0.22, 0.54, -0.1), hd + (-0.4, 0.62, -0.02), hd + (-0.46, 0.76, 0.04)], 0.03, 5), col("f4e0b0"), HEAD, HEAD, angle=60)
        for i in range(9):
            a = math.radians(-88 + 22 * i)
            p = c + (0.26 * math.sin(a), 0.2, -0.16)
            m.solid(blade([p, p + (0.12 * math.sin(a), 0.16 * math.cos(a) + 0.06, -0.08), p + (0.22 * math.sin(a), 0.34 * math.cos(a) + 0.04, -0.14)], [0.04, 0.085, 0.0], None, 0.02, (0, 0, 1)), (col("5aa84a"), col("c8d85a"), col("e8a03a"))[i % 3], CHEST, angle=60)
    return elite("elite_wood", col("7a8f3a"), col("c89a4a"), col("3a2a1c"), col("3f7a3a"), col("b0ff6a"), col("ffe24a"), crown)


def thorn_knight():
    def thorns(m):
        for part in (R_ARM, L_ARM):
            s = -1 if part == R_ARM else 1
            p = m.at[part]
            for i in range(4):
                m.solid(move(horn([(0, 0, 0), (0.08 * s, 0.14, 0), (0.06 * s, 0.34 - 0.04 * i, 0.04)], 0.045, 5), p + (0.08 * s, 0.08, -0.14 + 0.09 * i)), col("7a5a3a"), part, angle=50)
            shroomlet(m, p + (0.06 * s, 0.16, 0.06), 0.1, 0.1, VIOLET, part, 0.6)
        c = m.at[CHEST]
        for i in range(3):
            m.solid(tube([c + (-0.28, 0.14 - 0.14 * i, 0.06), c + (0, 0.06 - 0.14 * i, 0.25), c + (0.28, 0.1 - 0.14 * i, 0.04)], [0.03, 0.035, 0.03], 5), col("5a7a3a"), CHEST, angle=60)
    return warlord("warlord_wood", col("2a2a22"), col("6a6a4a"), col("6a3aa8"), col("f0ffd8"), col("9aff5a"), 0.2, thorns)


# --- Çark Kalesi: brass, springs, keys -------------------------------------------------------------------------------------

def tin_soldier():
    m = Model("grunt_gears", rig(**GRUNT))
    coat, tin, white = col("2f4f9a"), col("d8dce4"), col("f0ece0")
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    m.solid(move(lathe([(0.15, -0.28), (0.21, -0.05), (0.215, 0.12), (0.12, 0.22), (0, 0.23)], 12, (1, 0.72)), c), coat, CHEST, angle=45)
    m.solid(move(lathe([(0.15, -0.1), (0.16, 0.08)], 10, (1, 0.8)), h + (0, 0.02, 0)), coat, HIPS, angle=45)
    for side, a, f, hand, l, sh, foot in SIDES:             # limbs are tin pipes with brass knees
        for x, y, r, tone in ((a, f, 0.058, coat), (f, hand, 0.05, coat), (l, sh, 0.07, white), (sh, foot, 0.06, SOOT)):
            m.solid(tube([m.at[x], m.at[y]], [r, r * 0.92], 8), tone, x, angle=50)
            m.solid(move(lathe([(0, -r * 1.25), (r * 1.25, 0), (0, r * 1.25)], 8), m.at[x]), BRASS, x, angle=60)
        m.solid(move(lathe([(0.13, -0.02), (0.1, 0.04), (0, 0.05)], 9), m.at[a] + (0.03 * side, 0.06, 0), turn(0, 0, -14 * side)), GOLD, a)
    m.solid(move(lathe([(0.1, -0.02), (0.15, 0.04), (0.16, 0.2), (0.14, 0.28)], 12), hd), col("f0c8a0"), HEAD, angle=50)
    eyes(m, hd + (0, 0.16, 0.15), col("ff9a2a"), 0.062, 0.03)
    m.solid(move(chunk((0.14, 0.03, 0.03), 0.008), hd + (0, 0.07, 0.155)), SOOT, HEAD)
    m.solid(move(lathe([(0.175, 0), (0.185, 0.04), (0.16, 0.06), (0.17, 0.32), (0, 0.33)], 12), hd + (0, 0.23, 0), turn(-4)), SOOT, HEAD, angle=40)
    m.solid(move(chunk((0.1, 0.12, 0.02), 0.01), hd + (0, 0.4, 0.16)), GOLD, HEAD)
    m.solid(tube([hd + (0, 0.5, 0.15), hd + (0, 0.68, 0.14)], [0.03, 0.045], 6), col("f4f0e0"), HEAD)
    for x in (-0.06, 0.06):
        for y in (0.1, 0.0, -0.1):
            m.solid(move(lathe([(0, -0.02), (0.022, 0), (0, 0.02)], 5), c + (x, y, 0.15)), GOLD, CHEST)
    for s_ in (-1, 1):
        m.solid(blade([c + (0.18 * s_, 0.18, 0.08), c + (0, -0.02, 0.17), c + (-0.15 * s_, -0.22, 0.1)], [0.025, 0.028, 0.025], None, 0.012, (0, 0, 1)), white, CHEST)
    winding_key(m, c + (0, 0.04, -0.14), 0.2, CHEST)
    feet(m, SOOT, 0.065, 0.2, 40)
    fists(m, white, 0.055, 40, False)
    sword(m, R_HAND, 0.84, 0.05, tin, col("ffffff"), SOOT, GOLD, 0.02)
    return m.finish()


def clock_rat():
    m = Model("runner_gears", rig(**RUNNER))
    fur, metal = col("c8783a"), col("e0a848")
    humanoid(m, fur, fur, fur, arm=(0.07, 0.056, 0.05), leg=(0.1, 0.07, 0.054), torso=(0.18, 0.18, 0.15), waist=(0.17, 0.16), tris=420)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    m.blob([ball(hd + (0, 0.13, 0), (0.17, 0.16, 0.17)), cap(hd + (0, 0.1, 0.1), hd + (0, 0.04, 0.34), 0.1, 0.035)], fur, HEAD, k=0.05, voxel=0.018, tris=180)
    m.solid(move(lathe([(0, -0.03), (0.035, 0), (0, 0.03)], 6), hd + (0, 0.045, 0.37)), col("3a2420"), HEAD)
    eyes(m, hd + (0, 0.17, 0.14), col("7affff"), 0.085, 0.036)
    for s in (-1, 1):
        m.solid(move(lathe([(0, 0.0), (0.12, 0.015), (0.13, 0), (0, -0.01)], 11), hd + (0.18 * s, 0.3, -0.02), turn(80, 24 * s)), metal, HEAD, angle=40)
    band(m, c + (0, 0.02, 0), 0.2, metal, CHEST, 0, (1, 0.9), 0.05)
    winding_key(m, c + (0, 0.1, -0.15), 0.17, CHEST, col("f0d070"))
    tail = [h + (0, 0.02, -0.14), h + (0.04, 0.1, -0.36), h + (-0.04, 0.2, -0.54), h + (0.04, 0.34, -0.66)]
    m.solid(tube(tail, [0.035, 0.03, 0.022, 0.0], 6), metal, HIPS, angle=60)
    feet(m, metal, 0.055, 0.24, 40)
    fists(m, metal, 0.055, 40, False)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.42, 0.05, col("c8d0d8"), col("ffffff"), SOOT, metal, 0.018, curve=0.05, at=0.08, guard_w=0.05)
    return m.finish()


def furnace_brute():
    def stacks(m, hd):
        m.solid(move(lathe([(0.19, -0.02), (0.2, 0.06), (0.14, 0.14), (0, 0.16)], 10), hd + (0, 0.2, 0.0)), STEEL, HEAD, angle=40)

    def hammer(m, j):
        m.solid(tube([j + (0, 0, -0.2), j + (0, 0, 0.8)], 0.05, 7), STEEL, R_HAND)
        m.solid(move(chunk((0.3, 0.52, 0.32), 0.04), j + (0, 0.0, 0.92)), COPPER, R_HAND, angle=25)
        for s in (-1, 1):
            m.solid(move(chunk((0.35, 0.08, 0.37), 0.02), j + (0, 0.2 * s, 0.92)), STEEL, R_HAND, angle=25)

    def furnace(m):
        c, s_ = m.at[CHEST], m.at[SPINE]
        m.solid(move(lathe([(0.3, -0.3), (0.42, -0.1), (0.42, 0.14), (0.28, 0.27), (0, 0.3)], 14, (1, 0.84)), c + (0, 0.02, -0.01)), COPPER, CHEST, angle=40)
        m.solid(move(lathe([(0.0, 0.05), (0.15, 0.04), (0.19, 0)], 12), c + (0, 0.0, 0.34), ALONG_Z), col("ff8a1e"), CHEST, glow=1.0)
        m.solid(move(ring_mesh(0.18, 0.035, 14), c + (0, 0.0, 0.35), ALONG_Z), STEEL, CHEST, angle=60)
        for x in (-0.09, 0, 0.09):
            m.solid(move(chunk((0.025, 0.32, 0.03), 0), c + (x, 0, 0.38)), SOOT, CHEST)
        for s in (-1, 1):
            m.solid(tube([c + (0.2 * s, 0.2, -0.22), c + (0.24 * s, 0.46, -0.3), c + (0.24 * s, 0.68, -0.3)], [0.085, 0.085, 0.1], 9), STEEL, CHEST, angle=40)
            m.solid(move(lathe([(0.085, 0), (0, 0.015)], 8), c + (0.24 * s, 0.67, -0.3)), col("ff8a1e"), CHEST, glow=1.0)
        for side, a, *_ in SIDES:
            m.solid(move(lathe([(0.21, -0.1), (0.21, 0.04), (0.13, 0.13), (0, 0.15)], 10), m.at[a] + (0.05 * side, 0.05, 0), turn(0, 0, -16 * side)), BRASS, a, angle=40)
    return brute("brute_gears", col("7a7f90"), col("a8a4a8"), col("3a3a44"), BRASS, col("d8d4cc"), col("ffb02a"), stacks, hammer, furnace)


def tinker_bomber():
    def hat(m, hd):
        m.solid(move(lathe([(0.34, -0.01), (0.33, 0.02), (0.2, 0.03), (0.2, 0.26), (0, 0.27)], 13), hd + (0.02, 0.28, -0.03), turn(-8, 0, -8)), SOOT, HEAD, angle=40)
        m.solid(move(lathe([(0.205, 0.05), (0.215, 0.08), (0.205, 0.11)], 12), hd + (0.02, 0.28, -0.03), turn(-8, 0, -8)), col("c86a2a"), HEAD)
        gear(m, hd + (0.1, 0.38, 0.16), 0.08, 0.025, 8, GOLD, turn(80, 20), spokes=3, bone=HEAD)
    return bomber("bomber_gears", col("e0b088"), col("6a4a8a"), col("4a3a30"), hat)


def spark_caster():
    def coil(m):
        hd, c = m.at[HEAD], m.at[CHEST]
        for s in (-1, 1):
            m.solid(tube([c + (0.2 * s, 0.16, -0.1), c + (0.3 * s, 0.5, -0.16)], [0.035, 0.03], 6), BRASS, CHEST)
            for i in range(3):
                m.solid(move(ring_mesh(0.07 - 0.012 * i, 0.016, 9), c + ((0.23 + 0.03 * i) * s, 0.26 + 0.1 * i, -0.12 - 0.02 * i)), COPPER, CHEST, angle=60)
            m.solid(move(lathe([(0, -0.07), (0.07, 0), (0, 0.07)], 8), c + (0.31 * s, 0.56, -0.17)), col("8ae8ff"), CHEST, glow=1.0)
        m.solid(move(ring_mesh(0.24, 0.03, 12), hd + (0, 0.2, 0.06), turn(64)), BRASS, HEAD, angle=60)
    return caster("caster_gears", col("7a4a9a"), col("e0a848"), col("180f20"), col("ff4af0"), col("c8c0b8"), coil)


def brass_elite():
    def cogs(m):
        c = m.at[CHEST]
        gear(m, c + (0, 0.3, -0.26), 0.52, 0.07, 14, col("e0a848"), turn(82), spokes=6, bone=CHEST)
        m.solid(move(lathe([(0, 0.05), (0.09, 0.04), (0.11, 0)], 9), c + (0, 0.05, 0.2), ALONG_Z), col("ffb02a"), CHEST, glow=1.0)
    return elite("elite_gears", col("6a7ca8"), col("e8b048"), col("2c2c3a"), col("a84a2a"), col("ffc84a"), col("7affff"), cogs)


def iron_knight():
    def steam(m):
        c = m.at[CHEST]
        for s in (-1, 1):
            m.solid(tube([c + (0.14 * s, 0.16, -0.22), c + (0.2 * s, 0.42, -0.28), c + (0.3 * s, 0.6, -0.3)], [0.05, 0.05, 0.06], 8), COPPER, CHEST, angle=50)
            m.solid(move(lathe([(0.05, 0), (0, 0.012)], 8), c + (0.3 * s, 0.6, -0.3), turn(0, 0, -28 * s)), col("ff8a1e"), CHEST, glow=1.0)
        m.solid(move(lathe([(0, 0.05), (0.07, 0.04), (0.09, 0)], 9), c + (0, 0.04, 0.24), ALONG_Z), col("ffb02a"), CHEST, glow=1.0)
    return warlord("warlord_gears", col("2a2c34"), col("b08a4a"), col("2f6a78"), col("fff0c8"), col("ff9a2a"), 0.35, steam)


# --- Kızıl Katedral: the restless -------------------------------------------------------------------------------------------

def ghoul():
    m = Model("grunt_cathedral", rig(**GRUNT))
    skin, coat = col("d8d0c8"), col("3f6a58")
    humanoid(m, coat, skin, col("3a3444"), arm=(0.068, 0.054, 0.048), leg=(0.09, 0.066, 0.056), torso=(0.19, 0.2, 0.13), waist=(0.13, 0.11), shin=skin, tris=480)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    m.blob([ball(hd + (0, 0.16, -0.01), (0.165, 0.18, 0.18)), ball(hd + (0, 0.04, 0.06), (0.11, 0.11, 0.11))], skin, HEAD, k=0.05, voxel=0.016, tris=200, cuts=[slab(hd + (0, 0.0, 0.16), (0.07, 0.04, 0.06), 0.02)], cut_color=col("3a1420"))
    eyes(m, hd + (0, 0.15, 0.15), col("ffd23a"), 0.06, 0.034)
    for i in range(7):                                       # long thin hair
        a = math.radians(100 + 27 * i)
        p = hd + (0.13 * math.sin(a), 0.28, 0.13 * math.cos(a))
        m.solid(blade([p, p + (0.06 * math.sin(a), -0.16, 0.07 * math.cos(a)), p + (0.05 * math.sin(a), -0.4, 0.08 * math.cos(a))], [0.04, 0.05, 0.0], None, 0.016, (math.sin(a), 0, math.cos(a))), col("f4f0ea"), HEAD, angle=70)
    m.solid(move(lathe([(0.2, -0.04), (0.23, 0.06), (0.2, 0.12)], 11, (1, 0.85)), c + (0, 0.18, -0.02)), dark(coat, 0.3), CHEST, angle=60)
    flap(m, coat, 0.07, 0.12, 0.17, h[1] + 0.06, 0.34, 0.16, 2)
    flap(m, coat, -0.07, 0.12, 0.17, h[1] + 0.06, 0.36, 0.16, 8)
    flap(m, coat, 0, -0.1, 0.34, h[1] + 0.06, 0.28, 0.2, 5)
    for hand in (L_HAND,):
        for i in range(3):
            m.solid(move(horn([(0, 0, 0), (0, -0.06, 0.05), (0, -0.13, 0.05)], 0.02, 4), m.at[hand] + (0.04 * (i - 1), -0.03, 0.04)), col("4a3a3a"), hand)
    feet(m, skin, 0.055, 0.22, 40)
    fists(m, skin, 0.056, 40, False)
    sword(m, R_HAND, 0.84, 0.055, col("a8a4b4"), col("f0f0f8"), LEATHER, GOLD, 0.02, notch=True)
    return m.finish()


def bat_imp():
    m = Model("runner_cathedral", rig(**RUNNER))
    skin = col("b85a9a")
    goblin_parts(m, skin, col("f0d8a0"), col("4a3a5a"), 0.5)
    bat_wing(m, m.at[CHEST] + (-0.08, 0.1, -0.13), 0.62, dark(skin, 0.35), col("e87ab8"))
    hd = m.at[HEAD]
    m.solid(move(lathe([(0.15, -0.03), (0.08, 0.1), (0, 0.13)], 8), hd + (0, 0.3, -0.03)), dark(skin, 0.5), HEAD, angle=60)
    for hand in (R_HAND, L_HAND):
        for i in range(3):
            j = m.at[hand] + (0, 0.05 * (i - 1), 0.05)
            m.solid(tube([j, j + (0, 0.01, 0.16), j + (0, -0.05, 0.34)], [0.022, 0.02, 0.0], 4), col("f4eede"), hand)
    return m.finish()


def gargoyle_brute():
    stone = col("c2ae8c")

    def horns(m, hd):
        m.both(horn([hd + (-0.1, 0.24, 0.02), hd + (-0.2, 0.42, -0.02), hd + (-0.14, 0.6, -0.14)], 0.07, 7), col("4a465a"), HEAD, HEAD, angle=40)
        m.both(blade([hd + (-0.16, 0.14, 0), hd + (-0.3, 0.22, -0.03), hd + (-0.42, 0.34, -0.06)], [0.05, 0.07, 0.0], None, 0.03, (0, 0.2, 1)), stone, HEAD, HEAD)

    def candelabra(m, j):
        m.solid(tube([j + (0, 0, -0.2), j + (0, 0, 0.9)], 0.045, 7), GOLD, R_HAND)
        m.solid(move(lathe([(0, -0.1), (0.14, -0.05), (0.16, 0.05), (0, 0.1)], 9), j + (0, 0, 0.84), ALONG_Z), GOLD, R_HAND)
        for i in range(5):
            a = math.tau * i / 5
            p = j + (0.16 * math.sin(a), 0.16 * math.cos(a), 0.92)
            q = p + (0.13 * math.sin(a), 0.13 * math.cos(a), 0.16)
            m.solid(tube([p, mix(p, q, 0.5) + (0.03 * math.sin(a), 0.03 * math.cos(a), -0.02), q], 0.03, 5), GOLD, R_HAND)
            m.solid(tube([q, q + (0, 0, 0.16)], 0.035, 6), col("f4ecd0"), R_HAND)
            m.solid(move(lathe([(0, 0), (0.035, 0.05), (0, 0.16)], 6), q + (0, 0, 0.16), ALONG_Z), col("ffb83a"), R_HAND, glow=1.0)

    def wings(m):
        bat_wing(m, m.at[CHEST] + (-0.18, 0.2, -0.26), 0.95, dark(stone, 0.3), col("6a6484"))
        c = m.at[CHEST]
        for i in range(4):
            m.solid(move(horn([(0, 0, 0), (0, 0.1, -0.06), (0, 0.14, -0.17)], 0.06, 5), c + (0, 0.34 - 0.14 * i, -0.33 + 0.03 * i)), col("4a465a"), CHEST)
    return brute("brute_cathedral", stone, col("b0acc0"), col("5a2a4a"), GOLD, col("e8e4d8"), col("ffd24a"), horns, candelabra, wings)


def monk_bomber():
    def hood(m, hd):
        cloth = col("7a5a34")
        m.blob([ball(hd + (0, 0.2, -0.07), (0.26, 0.23, 0.22)), cap(hd + (0, 0.38, -0.12), hd + (0, 0.44, -0.3), 0.09, 0.03)], cloth, HEAD, k=0.06, voxel=0.02, tris=180, cuts=[ball(hd + (0, 0.12, 0.17), (0.21, 0.2, 0.2))])
    return bomber("bomber_cathedral", col("c8b8a8"), col("7a5a34"), col("5a4028"), hood)


def choir_caster():
    def veil(m):
        hd = m.at[HEAD]
        m.solid(move(blade([(0, 0, 0), (0, 0.24, 0.02), (0, 0.5, -0.03)], [0.15, 0.13, 0.0], None, 0.1, (0, 0, 1)), hd + (0, 0.26, -0.02)), col("f4f0ea"), HEAD, angle=35)
        m.solid(blade([hd + (0, 0.32, 0.055), hd + (0, 0.48, 0.05), hd + (0, 0.62, 0.02)], [0.02, 0.02, 0.01], None, 0.02, (0, 0, 1)), GOLD, HEAD)
        m.solid(move(chunk((0.13, 0.035, 0.03), 0.005), hd + (0, 0.5, 0.055)), GOLD, HEAD)
    return caster("caster_cathedral", col("4a2f6a"), col("f0e6d0"), col("160a1c"), col("ff4af0"), col("d8d0c8"), veil)


def rose_elite():
    def petals(m):
        c = m.at[CHEST]
        for i in range(9):
            a = math.radians(-96 + 24 * i)
            p = c + (0.2 * math.sin(a), 0.16, -0.16)
            m.solid(blade([p, p + (0.2 * math.sin(a), 0.2 * math.cos(a) + 0.08, -0.06), p + (0.3 * math.sin(a), 0.42 * math.cos(a) + 0.06, 0.0)], [0.06, 0.13, 0.03], None, 0.025, (0, 0, 1)), (col("d83a6a"), col("a81f4a"))[i % 2], CHEST, angle=60)
    return elite("elite_cathedral", col("c8a8c0"), col("e8c870"), col("2c1c34"), col("a81f4a"), col("ff7ab0"), col("fff04a"), petals)


def blood_knight():
    def wings(m):
        bat_wing(m, m.at[CHEST] + (-0.14, 0.14, -0.22), 0.95, col("2a2028"), col("8a1f3a"), (R_WING, L_WING))
        rosy = m.at[CHEST] + (0, 0.06, 0.25)
        m.solid(move(lathe([(0, 0.05), (0.06, 0.045), (0.085, 0)], 8), rosy, ALONG_Z), col("ff4a6a"), CHEST, glow=1.0)
    return warlord("warlord_cathedral", col("2a2630"), col("8a8498"), col("8a1f3a"), col("f4f0f8"), col("d83a5a"), 0.15, wings)


ALL = [marble_guard, harpyling, cloud_brute, sky_bomber, storm_caster, wind_elite, storm_knight, drowned, gill_runner, crab_brute, diver_bomber, tide_caster, captain_elite, abyss_knight,
       bark_man, cap_runner, moss_brute, spore_bomber, witch_caster, stag_elite, thorn_knight, tin_soldier, clock_rat, furnace_brute, tinker_bomber, spark_caster, brass_elite, iron_knight,
       ghoul, bat_imp, gargoyle_brute, monk_bomber, choir_caster, rose_elite, blood_knight]

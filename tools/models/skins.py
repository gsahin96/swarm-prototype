"""The common monsters as they look on the other three maps: mummies and jackals in the desert, frozen dead and ice imps in the
vault, burnt bones and fire imps in the keep. Same kinds, same size, same weapons in the same hands: only the clothes differ,
so everybody still knows at a glance who hits hard and who explodes. Names: <kind>_<map>."""
from sculpt import *
from monsters import *
from monsters import ease, skull, bones_body, feet, fists, flap, sword, horn, humanoid, goblin_parts, brute, bomber, caster, elite, warlord, cuffs, BONE, IRON, RUST, WOOD, LEATHER, GOLD

GRUNT = dict(hip=0.87, spine=0.14, chest=0.25, head=0.26, shoulder=0.25, thigh=0.39, shin=0.36, lean=0.04)
RUNNER = dict(hip=0.68, spine=0.13, chest=0.2, head=0.2, shoulder=0.22, lift=0.1, upper=0.25, fore=0.25, leg=0.11, thigh=0.29, shin=0.27, lean=0.07)


def band(m, at, r, tone, bone, tilt=0, squash=(1, 1), thick=0.02):
    m.solid(move(lathe([(r, -thick), (r + thick * 0.55, 0), (r, thick)], 7, squash), at, turn(tilt, 0, tilt * 0.7)), tone, bone, angle=50)


def eyes(m, at, tone, wide=0.075, size=0.032, glow=1.0):
    for side in (-1, 1):
        m.solid(move(lathe([(0, -size), (size * 1.05, 0), (0, size)], 6), at + (wide * side, 0, 0)), tone, HEAD, glow=glow)


# --- Kızıl Çöl ---------------------------------------------------------------------------------------------------------

def mummy():
    m = Model("grunt_desert", rig(**GRUNT))
    linen, old = col("f4ecd8"), col("b39a72")
    humanoid(m, linen, linen, linen, arm=(0.068, 0.056, 0.05), leg=(0.088, 0.07, 0.06), torso=(0.2, 0.2, 0.13), waist=(0.15, 0.12), tris=520)
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    for n, (at, r, b) in enumerate(((c + (0, 0.0, 0), 0.2, CHEST), (s + (0, 0.05, 0), 0.165, SPINE), (h + (0, 0.02, 0), 0.165, HIPS))):
        band(m, at, r, (old, dark(old, 0.2))[n % 2], b, 12 - 20 * (n % 2), (1, 0.72))
    for side, a, f, hand, l, sh, foot in SIDES:
        for x, y, b, r in ((a, f, a, 0.066), (f, hand, f, 0.057), (l, sh, l, 0.084), (sh, foot, sh, 0.068)):
            for t in (0.3, 0.72):
                band(m, m.at[x] + (m.at[y] - m.at[x]) * t, r, old if t < 0.5 else light(linen, 0.2), b, 16 * side)
    m.blob([ball(hd + (0, 0.15, 0), (0.17, 0.19, 0.18)), ball(hd + (0, 0.05, 0.06), (0.13, 0.1, 0.12))], linen, HEAD, k=0.05, voxel=0.016, tris=200, cuts=[slab(hd + (0, 0.16, 0.19), (0.13, 0.035, 0.06), 0.02)], cut_color=col("3a2a1c"))
    eyes(m, hd + (0, 0.16, 0.15), col("ff9a2a"), 0.062, 0.03)
    band(m, hd + (0, 0.05, 0.02), 0.155, old, HEAD, 10)
    # Striped headcloth and a wide collar: he was somebody once.
    blue, gold = col("2a5fae"), col("f0bc48")
    m.solid(move(lathe([(0.2, -0.02), (0.205, 0.08), (0.16, 0.18), (0, 0.23)], 14, (1, 1.02)), hd + (0, 0.17, -0.03), turn(-10)), lambda v: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2] - hd[2]) * 7) > 0)[:, None], gold, blue), HEAD, angle=60)
    for side in (-1, 1):
        for n in range(3):
            m.solid(move(chunk((0.1, 0.085, 0.13), 0.02), hd + (0.19 * side + 0.01 * side * n, 0.1 - 0.085 * n, -0.01)), (gold, blue)[n % 2], HEAD)
    m.solid(move(lathe([(0.24, -0.05), (0.2, 0.02), (0.13, 0.06)], 14, (1, 0.8)), c + (0, 0.15, 0.0)), gold, CHEST, angle=60)
    flap(m, light(linen, 0.15), 0.02, 0.12, 0.2, h[1] + 0.02, 0.4, 0.14, 2)
    flap(m, old, -0.06, -0.1, 0.09, h[1] + 0.02, 0.24, 0.1, 5)
    feet(m, linen, 0.06, 0.2, 40)
    fists(m, linen, 0.06, 40, False)
    sword(m, R_HAND, 0.8, 0.08, col("d8a03c"), col("ffe6a0"), LEATHER, gold, 0.022, curve=0.26)
    return m.finish()


def jackal():
    m = Model("runner_desert", rig(**RUNNER))
    fur, gold, cloth = col("463630"), col("f0c050"), col("3f9aa8")
    humanoid(m, fur, fur, cloth, arm=(0.072, 0.06, 0.052), leg=(0.095, 0.072, 0.056), torso=(0.18, 0.17, 0.14), waist=(0.15, 0.13), shin=fur, tris=560)
    h = m.at[HEAD]
    m.blob([ball(h + (0, 0.14, 0), (0.16, 0.16, 0.17)), cap(h + (0, 0.1, 0.1), h + (0, 0.05, 0.36), 0.095, 0.05), ball(h + (0, 0.02, 0.05), (0.13, 0.1, 0.12))], fur, HEAD, k=0.05, voxel=0.015, tris=280, cuts=[slab(h + (0, 0.03, 0.32), (0.09, 0.01, 0.12), 0.008)], cut_color=col("2a1a18"))
    m.solid(move(lathe([(0, -0.02), (0.032, 0), (0, 0.02)], 6), h + (0, 0.075, 0.4)), col("1c1412"), HEAD)
    ear = blade([h + (-0.09, 0.22, -0.03), h + (-0.13, 0.36, -0.05), h + (-0.15, 0.52, -0.05), h + (-0.15, 0.68, -0.02)], [0.05, 0.085, 0.06, 0.0], None, 0.03, (0.4, 0, 1))
    m.both(ear, lambda v: np.where((v[:, 2] > h[2] - 0.035)[:, None], col("b0785a"), fur), HEAD, HEAD, angle=50)
    eyes(m, h + (0, 0.16, 0.145), col("ffcf3a"), 0.075, 0.03)
    c = m.at[CHEST]
    m.solid(move(lathe([(0.21, -0.06), (0.2, 0.01), (0.13, 0.07)], 12, (1, 0.9)), c + (0, 0.16, 0.02)), lambda v: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2] - c[2]) * 9) > 0.2)[:, None], col("2f7f94"), gold), CHEST, angle=60)
    band(m, m.at[HIPS] + (0, 0.07, 0), 0.165, gold, HIPS, 0, (1, 0.9), 0.035)
    flap(m, cloth, 0, 0.12, 0.24, m.at[HIPS][1] + 0.05, 0.34, 0.06, 3)
    for a in (R_FORE, L_FORE):
        band(m, m.at[a] + (0, -0.14, 0), 0.062, gold, a, 0, thick=0.04)
    feet(m, fur, 0.062, 0.24, 50)
    fists(m, fur, 0.066, 50, False)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.42, 0.052, col("e0b050"), col("fff0c0"), LEATHER, col("2f7f94"), 0.018, curve=0.12, at=0.09, guard_w=0.05)
    return m.finish()


def sand_brute():
    gold = col("d9a441")

    def ram(m, hd):
        pts = [hd + (-0.1, 0.25, -0.02), hd + (-0.24, 0.32, -0.05), hd + (-0.36, 0.22, -0.02), hd + (-0.36, 0.05, 0.06), hd + (-0.26, 0.0, 0.14), hd + (-0.22, 0.08, 0.18)]
        m.both(horn(pts, 0.085, 7), col("8a6a48"), HEAD, HEAD, angle=60)

    def pillar(m, j):                                        # a piece of somebody's temple
        stone = col("d6b07c")
        m.solid(tube([j + (0, 0, -0.18), j + (0, 0, 0.5)], [0.05, 0.06], 7), WOOD, R_HAND, angle=50)
        m.solid(move(lathe([(0, -0.34), (0.17, -0.34), (0.17, -0.27), (0.135, -0.24), (0.135, 0.22), (0.175, 0.26), (0.175, 0.34), (0, 0.34)], 10), j + (0, 0.02, 0.78), ALONG_Z), lambda v: np.outer(0.9 + 0.16 * (np.sin(np.arctan2(v[:, 0] - j[0], v[:, 1] - j[1]) * 8) > 0), stone), R_HAND, angle=35)
        for z in (0.5, 1.02):
            m.solid(move(lathe([(0.14, -0.03), (0.155, 0), (0.14, 0.03)], 10), j + (0, 0.02, z), ALONG_Z), gold, R_HAND)

    def dress(m):
        c = m.at[CHEST]
        m.solid(move(lathe([(0.42, -0.08), (0.36, 0.02), (0.22, 0.1)], 16, (1, 0.82)), c + (0, 0.2, 0.02)), lambda v: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2] - c[2]) * 11) > 0.1)[:, None], col("2f7f94"), gold), CHEST, angle=60)
    return brute("brute_desert", col("93452a"), col("c98a5a"), col("f0e4c8"), gold, col("f0e4c4"), col("ff8a1e"), ram, pillar, dress)


def turban(tone, stone):
    def put(m, hd):
        for n in range(3):
            m.solid(move(lathe([(0.2 - 0.03 * n, -0.045), (0.255 - 0.035 * n, 0.0), (0.2 - 0.03 * n, 0.05)], 12, (1, 0.92)), hd + (0, 0.25 + 0.075 * n, -0.02), turn(-8 + 5 * n, 0, 8 - 9 * n)), np.asarray(tone) * (1 - 0.08 * n), HEAD, angle=60)
        m.solid(move(lathe([(0, 0), (0.16, 0.0), (0.1, 0.07), (0, 0.1)], 10), hd + (0, 0.42, -0.03)), tone, HEAD, angle=60)
        m.solid(move(lathe([(0, -0.03), (0.035, 0), (0, 0.03)], 6), hd + (0, 0.3, 0.21)), stone, HEAD, glow=0.5)
    return put


def sand_bomber():
    return bomber("bomber_desert", col("b08a4a"), col("3f7f8a"), col("e0d0a8"), turban(col("efe2c4"), col("ff7a3a")))


def serpent_priest():
    gold = col("e2b04a")

    def cobra(m):                                            # the hood of a snake behind his head
        hd = m.at[HEAD]
        m.solid(move(blade([(0, -0.1, 0), (0, 0.12, -0.05), (0, 0.36, -0.03), (0, 0.55, 0.06)], [0.16, 0.36, 0.3, 0.02], None, 0.05, (0, 0, 1)), hd + (0, 0.08, -0.17)), lambda v: np.where((np.sin((v[:, 1] - hd[1]) * 34) > 0.2)[:, None], gold, col("1f6f7a")), HEAD, angle=40)
    return caster("caster_desert", col("1f5a78"), gold, col("0c2430"), col("ff4af0"), col("b08a5a"), cobra)


# --- Buz Mahzeni -------------------------------------------------------------------------------------------------------

def draugr():
    m = Model("grunt_vault", rig(**GRUNT))
    bone, steel, fur = col("e6edf0"), col("3f4c60"), col("8a5a3c")
    bones_body(m, bone, cavity=col("1c3550"))
    skull(m, light(bone, 0.2), 1.14, eye=col("5fe6ff"), socket=col("10283c"))
    feet(m, col("54483e"), 0.066, 0.2, 40)
    fists(m, bone, 0.058, 40, False)
    hd, c, h = m.at[HEAD], m.at[CHEST], m.at[HIPS]
    # A dented helmet with two horns, fur on his shoulders, frost on both.
    m.solid(move(lathe([(0.232, -0.03), (0.236, 0.02), (0.19, 0.13), (0, 0.21)], 11), hd + (0, 0.2, 0.0), turn(-6)), steel, HEAD, angle=45)
    m.solid(move(chunk((0.045, 0.2, 0.03), 0.01), hd + (0, 0.16, 0.232)), steel, HEAD)
    m.both(horn([hd + (-0.2, 0.25, 0), hd + (-0.32, 0.3, 0.01), hd + (-0.37, 0.42, 0.04)], 0.05, 6), col("d8d2c0"), HEAD, HEAD, angle=60)
    m.blob([ball(c + (0.02, 0.2, -0.02), (0.27, 0.09, 0.18)), ball(m.at[L_ARM] + (0.02, 0.05, 0), (0.12, 0.1, 0.12)), ball(m.at[R_ARM] + (-0.02, 0.05, 0), (0.12, 0.1, 0.12))], fur, CHEST, k=0.06, voxel=0.018, tris=170)
    m.blob([ball(c + (0.02, 0.27, -0.03), (0.2, 0.035, 0.12)), ball(hd + (0, 0.4, -0.01), (0.12, 0.03, 0.12))], col("e6f2fa"), CHEST, k=0.03, voxel=0.018, tris=60)
    flap(m, col("8c3438"), 0, 0.12, 0.26, h[1] + 0.04, 0.4, 0.12, 2)
    flap(m, fur, 0, -0.1, 0.3, h[1] + 0.04, 0.36, 0.14, 5)
    band(m, h + (0, 0.05, 0), 0.18, LEATHER, HIPS, 0, (1, 0.72), 0.035)
    sword(m, R_HAND, 0.84, 0.09, col("8fd0ee"), col("f0ffff"), LEATHER, steel, 0.026, notch=True, glow=0.18)
    return m.finish()


def ice_imp():
    m = Model("runner_vault", rig(**RUNNER))
    skin = col("2f9fc4")
    goblin_parts(m, skin, col("a8283c"), col("4a3a3e"), 0.42)
    c, hd = m.at[CHEST], m.at[HEAD]
    fur = col("eef4f8")
    # A hood of white fur, a coat with a red sash so nobody loses him on the snow.
    m.blob([ball(hd + (0, 0.2, -0.07), (0.25, 0.22, 0.2)), cap(hd + (0, 0.36, -0.1), hd + (0, 0.44, -0.3), 0.1, 0.04)], col("a8283c"), HEAD, k=0.07, voxel=0.018, tris=220, cuts=[ball(hd + (0, 0.12, 0.16), (0.2, 0.2, 0.2))])
    for i in range(9):
        a = math.radians(-120 + 30 * i)
        m.solid(move(lathe([(0, -0.05), (0.052, 0), (0, 0.05)], 6), hd + (0.215 * math.sin(a), 0.16 + 0.2 * math.cos(a), 0.075)), fur, HEAD, angle=70)
    m.solid(move(lathe([(0.17, -0.05), (0.215, 0.0), (0.15, 0.06)], 10, (1, 0.9)), c + (0, 0.17, 0.02)), fur, CHEST, angle=60)
    band(m, m.at[HIPS] + (0, 0.06, 0), 0.17, col("b83a4a"), HIPS, 0, (1, 0.9), 0.04)
    for hand in (R_HAND, L_HAND):
        j = m.at[hand]
        m.solid(tube([j + (0, 0, 0.06), j + (0, 0.01, 0.3), j + (0, 0.03, 0.52)], [0.05, 0.036, 0.0], 5), lambda v, z=j[2]: mix(np.tile(col("4fa8e0"), (len(v), 1)), np.tile(col("f0ffff"), (len(v), 1)), np.clip((v[:, 2:3] - z) / 0.5, 0, 1)), hand, angle=15, glow=0.25)
        m.solid(tube([j + (0, 0, -0.08), j + (0, 0, 0.08)], 0.028, 5), LEATHER, hand)
    return m.finish()


def yeti():
    fur, face = col("f0ece2"), col("35507a")

    def ice_horns(m, hd):
        m.both(horn([hd + (-0.1, 0.25, 0.02), hd + (-0.22, 0.36, 0.0), hd + (-0.3, 0.52, -0.06)], 0.07, 6), col("cfeaf6"), HEAD, HEAD, angle=20, glow=0.12)

    def log(m, j):
        m.solid(tube([j + (0, 0, -0.18), j + (0, 0, 0.2), j + (0, 0.02, 0.62), j + (0, 0.03, 1.0)], [0.055, 0.065, 0.12, 0.15], 8), col("5a4a48"), R_HAND, angle=50)
        for n in range(7):
            a = n * 2.4
            r = turn(0, 0, math.degrees(a))
            m.solid(move(tube([(0, 0.08, 0), (0, 0.24, 0.05), (0, 0.4 - 0.02 * n, 0.12)], [0.08, 0.06, 0.0], 5), j + (0, 0.03, 0.62 + 0.055 * n), r), lambda v: np.tile(col("9fdcf6"), (len(v), 1)), R_HAND, angle=15, glow=0.22)

    def shag(m):                                             # tufts of long fur on shoulders, arms and back
        c = m.at[CHEST]
        k = np.random.default_rng(5)
        for side, a, f, hand, *_ in SIDES:
            for n in range(9):
                t = n * 0.7
                p = m.at[a] + np.array((0.15 * math.sin(t) + 0.03 * side, 0.1 - 0.02 * n, 0.15 * math.cos(t)))
                m.solid(blade([p, p + (0.05 * math.sin(t), -0.08, 0.05 * math.cos(t)), p + (0.04 * math.sin(t), -0.22, 0.04 * math.cos(t))], [0.05, 0.06, 0.0], None, 0.02, (math.cos(t), 0, -math.sin(t))), mix(fur, col("a9bccf"), 0.7 * k.uniform()), a, angle=60)
            for n in range(6):
                t = n * 1.05
                p = m.at[f] + np.array((0.11 * math.sin(t), -0.12, 0.11 * math.cos(t)))
                m.solid(blade([p, p + (0.05 * math.sin(t), -0.1, 0.05 * math.cos(t)), p + (0.03 * math.sin(t), -0.24, 0.03 * math.cos(t))], [0.05, 0.065, 0.0], None, 0.02, (math.cos(t), 0, -math.sin(t))), mix(fur, col("a9bccf"), 0.7 * k.uniform()), f, angle=60)
        for n in range(10):
            x = -0.3 + 0.066 * n
            p = c + np.array((x, 0.26 - 0.25 * abs(x), -0.28 + 0.2 * x * x))
            m.solid(blade([p, p + (0, 0.04, -0.1), p + (0, -0.1, -0.2)], [0.05, 0.075, 0.0], None, 0.025, (1, 0, 0)), mix(fur, col("a9bccf"), 0.7 * k.uniform()), CHEST, angle=60)
    return brute("brute_vault", fur, face, col("35405a"), col("c08a3c"), col("e8f4fa"), col("7ff0ff"), ice_horns, log, shag)


def frost_bomber():
    def cap_(m, hd):                                         # fur cap with ear flaps
        m.solid(move(lathe([(0.245, -0.02), (0.24, 0.06), (0.18, 0.16), (0, 0.21)], 12, (1, 0.92)), hd + (0, 0.2, -0.02), turn(-8)), col("7a4a34"), HEAD, angle=60)
        m.solid(move(lathe([(0.23, -0.05), (0.285, 0.0), (0.23, 0.05)], 12, (1, 0.92)), hd + (0, 0.22, -0.01), turn(-8)), col("eef4f8"), HEAD, angle=70)
        for side in (-1, 1):
            m.solid(move(chunk((0.05, 0.2, 0.16), 0.03), hd + (0.235 * side, 0.1, -0.02), turn(0, 0, 8 * side)), col("eef4f8"), HEAD)
    return bomber("bomber_vault", col("6f9ac4"), col("a83a3a"), col("4a4650"), cap_)


def frost_caster():
    def crown(m):
        hd = m.at[HEAD]
        for i in range(5):
            a = math.radians((i - 2) * 34)
            m.solid(move(tube([(0, 0, 0), (0, 0.13, -0.01), (0, 0.28 - 0.05 * abs(i - 2), 0)], [0.036, 0.03, 0.0], 5), hd + (0.2 * math.sin(a), 0.3, 0.17 * math.cos(a) - 0.03), turn(14, 0, -math.degrees(a) * 0.5)), col("bff0ff"), HEAD, angle=15, glow=0.4)
    return caster("caster_vault", col("3a3aa8"), col("c8dcea"), col("0c1a34"), col("ff4af0"), col("a8c0d0"), crown)


# --- Kül Kalesi --------------------------------------------------------------------------------------------------------

def burnt():
    m = Model("grunt_keep", rig(**GRUNT))
    ash, iron, ember = col("efe4d6"), col("9a5a36"), col("ff6a1a")
    bones_body(m, ash, cavity=ember)                          # something still glows between his ribs
    skull(m, light(ash, 0.18), 1.16, eye=col("ffb02a"), socket=col("3a0c04"))
    c, h, hd = m.at[CHEST], m.at[HIPS], m.at[HEAD]
    m.solid(move(lathe([(0, -0.15), (0.09, -0.1), (0.118, 0.02), (0.1, 0.11), (0, 0.15)], 8, (1, 0.8)), c + (0, 0.03, 0.02)), ember, CHEST, angle=80, glow=0.8, ao=False)
    feet(m, ash, 0.055, 0.2, 40)
    fists(m, ash, 0.058, 40, False)
    # An open helmet with a crest of spikes, scorched rags.
    m.solid(move(lathe([(0.235, -0.05), (0.238, 0.02), (0.19, 0.13), (0, 0.2)], 11), hd + (0, 0.21, -0.02), turn(-8)), iron, HEAD, angle=45)
    for i in range(4):
        m.solid(move(horn([(0, 0, 0), (0, 0.1, -0.02), (0, 0.19 - 0.02 * i, -0.07)], 0.032, 4), hd + (0, 0.4 - 0.035 * i, 0.08 - 0.09 * i)), RUST, HEAD)
    j = m.at[L_ARM]
    m.solid(move(lathe([(0.17, -0.06), (0.165, 0.0), (0.12, 0.08), (0, 0.12)], 9), j + (0.03, 0.03, 0), turn(0, 0, -22)), iron, L_ARM, angle=50)
    for i in (-1, 1):
        m.solid(move(horn([(0, 0, 0), (0, 0.09, 0), (0, 0.17, 0)], 0.032, 5), j + (0.07, 0.12, 0.06 * i), turn(12 * i, 0, -25)), RUST, L_ARM)
    flap(m, col("b03a22"), 0, 0.12, 0.26, h[1] + 0.04, 0.42, 0.14, 2)
    flap(m, col("8a2a1c"), 0, -0.1, 0.3, h[1] + 0.04, 0.34, 0.16, 5)
    band(m, h + (0, 0.05, 0), 0.18, iron, HIPS, 0, (1, 0.72), 0.035)
    sword(m, R_HAND, 0.84, 0.08, col("d8401a"), col("ffd060"), LEATHER, iron, 0.022, curve=0.1, notch=True, glow=0.45)
    return m.finish()


def fire_imp():
    m = Model("runner_keep", rig(**RUNNER))
    skin = col("e0702a")
    goblin_parts(m, skin, col("3a2a2c"), col("2c2224"), 0.34)
    hd, c = m.at[HEAD], m.at[CHEST]
    m.both(horn([hd + (-0.1, 0.28, 0.06), hd + (-0.16, 0.4, 0.05), hd + (-0.13, 0.52, 0.1)], 0.045, 6), col("2a2024"), HEAD, HEAD, angle=60)
    for i in range(5):                                       # hair of fire
        m.solid(move(horn([(0, 0, 0), (0.02 * (-1) ** i, 0.12, -0.03), (0, 0.24 - 0.03 * abs(i - 2), -0.1)], 0.055, 5), hd + (0.05 * (i - 2), 0.3 - 0.012 * (i - 2) ** 2, -0.03 - 0.03 * (i % 2))), mix(col("ff5a14"), col("ffc84a"), 0.25 * (i % 3)), HEAD, angle=60, glow=0.95)
    m.solid(tube([m.at[HIPS] + (0, 0.02, -0.12), m.at[HIPS] + (0, -0.05, -0.3), m.at[HIPS] + (0.02, 0.05, -0.46), m.at[HIPS] + (0, 0.17, -0.52)], [0.045, 0.034, 0.026, 0.02], 5), skin, HIPS, angle=60)
    m.solid(move(blade([(0, -0.02, 0), (0, 0.05, 0), (0, 0.15, 0)], [0.02, 0.07, 0.0], None, 0.02, (0, 0, 1)), m.at[HIPS] + (0, 0.17, -0.52)), col("2a2024"), HIPS)
    band(m, m.at[HIPS] + (0, 0.06, 0), 0.17, col("6a5a50"), HIPS, 0, (1, 0.9), 0.035)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.4, 0.05, col("ff7a1e"), col("ffe08a"), LEATHER, col("2a2024"), 0.02, curve=0.08, at=0.09, guard_w=0.06, glow=0.5)
    return m.finish()


def demon():
    skin, ember = col("964048"), col("ff8a1a")

    def great(m, hd):
        m.both(horn([hd + (-0.11, 0.24, 0.0), hd + (-0.28, 0.3, -0.04), hd + (-0.42, 0.44, 0.0), hd + (-0.4, 0.64, 0.12)], 0.08, 7), lambda v: mix(np.tile(col("2a2026"), (len(v), 1)), np.tile(ember, (len(v), 1)), np.clip((v[:, 1:2] - hd[1] - 0.42) / 0.25, 0, 1)), HEAD, HEAD, angle=60)

    def mace(m, j):
        m.solid(tube([j + (0, 0, -0.2), j + (0, 0, 0.72)], [0.045, 0.055], 7), col("3a3038"), R_HAND, angle=50)
        m.solid(move(lathe([(0, -0.2), (0.15, -0.15), (0.2, 0.0), (0.15, 0.15), (0, 0.2)], 8), j + (0, 0.02, 0.86), ALONG_Z), col("4a3e46"), R_HAND, angle=25)
        for n in range(3):
            m.solid(move(lathe([(0.175 - 0.02 * (n % 2), -0.015), (0.212 - 0.03 * (n % 2), 0), (0.175 - 0.02 * (n % 2), 0.015)], 8), j + (0, 0.02, 0.76 + 0.1 * n), ALONG_Z), col("d8581a"), R_HAND, glow=0.25)
        for n in range(8):
            r = turn(0, 0, 45 * n)
            m.solid(move(horn([(0, 0.17, 0), (0, 0.27, 0), (0, 0.36, 0)], 0.045, 4), j + (0, 0.02, 0.84 + 0.05 * (n % 2)), r), col("2a2026"), R_HAND)

    def cracks(m):                                           # fire under the skin of chest and back
        c, s = m.at[CHEST], m.at[SPINE]
        for pts in ([(-0.2, 0.16, 0.2), (-0.1, 0.08, 0.265), (-0.13, -0.03, 0.27), (-0.04, -0.12, 0.29)], [(0.22, 0.12, 0.19), (0.12, 0.05, 0.262), (0.05, -0.04, 0.28)], [(-0.04, -0.12, 0.3), (0.05, -0.2, 0.31), (0.03, -0.32, 0.28)]):
            q = [c + p for p in pts]
            m.solid(blade(q, [0.006] + [0.022] * (len(q) - 2) + [0.0], None, 0.02, (0, 0, 1)), ember, CHEST, angle=70, glow=0.95, ao=False)
        for i in range(4):
            m.solid(move(horn([(0, 0, 0), (0, 0.08, -0.08), (0, 0.1, -0.2)], 0.055, 5), c + (0, 0.3 - 0.13 * i, -0.28 - 0.03 * (i % 2) + 0.04 * i)), col("2a2026"), CHEST)
    return brute("brute_keep", skin, col("d06a5a"), col("2c2226"), col("4a4048"), col("e8d8b8"), col("ffc02a"), great, mace, cracks)


def ash_bomber():
    def hood(m, hd):
        m.solid(move(lathe([(0.25, -0.05), (0.248, 0.06), (0.19, 0.16), (0, 0.22)], 9, (1, 0.9)), hd + (0, 0.18, -0.02), turn(-8)), col("4a4048"), HEAD, angle=35)
        for i in range(3):
            m.solid(move(horn([(0, 0, 0), (0, 0.09, 0), (0, 0.17, -0.02)], 0.035, 4), hd + (0.11 * (i - 1), 0.36 - 0.03 * abs(i - 1), -0.02), turn(0, 0, -18 * (i - 1))), RUST, HEAD)
    return bomber("bomber_keep", col("b8a498"), col("5a2a22"), col("2c2224"), hood)


def ash_caster():
    def mask(m):                                             # a skull under the hood, horns through it
        hd = m.at[HEAD]
        m.both(horn([hd + (-0.14, 0.3, 0.02), hd + (-0.26, 0.42, 0.0), hd + (-0.24, 0.6, 0.06)], 0.05, 6), col("d8c8b0"), HEAD, HEAD, angle=60)
    return caster("caster_keep", col("5a1f7a"), col("c8562a"), col("180a0c"), col("ff4af0"), col("8a7a74"), mask)


# --- the giants: chosen ones and the black knight ------------------------------------------------------------------------

def sun_elite():
    gold = col("f0bc48")

    def disk(m):                                             # the sun he serves, between the horns
        hd = m.at[HEAD]
        m.solid(move(lathe([(0, -0.025), (0.2, -0.02), (0.215, 0), (0.2, 0.02), (0, 0.025)], 16), hd + (0, 0.5, -0.12), ALONG_Z), col("ffb43a"), HEAD, angle=40, glow=0.75)
        for n in range(9):
            a = (n - 4) * 24
            m.solid(move(blade([(0, 0.23, 0), (0, 0.3, 0), (0, 0.4 - 0.05 * (n % 2), 0)], [0.022, 0.035, 0.0], None, 0.015, (0, 0, 1)), hd + (0, 0.5, -0.12), turn(0, 0, a)), gold, HEAD, angle=20)
        c = m.at[CHEST]
        m.solid(move(lathe([(0.31, -0.07), (0.27, 0.02), (0.17, 0.09)], 16, (1, 0.8)), c + (0, 0.16, 0.0)), lambda v: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2] - c[2]) * 11) > 0.1)[:, None], col("1f8fa8"), gold), CHEST, angle=60)
    return elite("elite_desert", col("4a3038"), gold, col("e8dcc0"), col("1f8fa8"), col("2fe0e8"), col("ffc83a"), disk)


def frost_elite():
    def shards(m):
        c = m.at[CHEST]
        for i in range(7):
            a = math.radians(-66 + 22 * i)
            tall = 0.62 - 0.07 * abs(i - 3)
            m.solid(move(tube([(0, 0, 0), (0, tall * 0.55, -0.04), (0, tall, -0.02)], [0.075, 0.062, 0.0], 5), c + (0.2 * math.sin(a), 0.1 + 0.08 * math.cos(a), -0.2), turn(-24, 0, -math.degrees(a) * 0.85)), lambda v, y=c[1]: mix(np.tile(col("4fa8e0"), (len(v), 1)), np.tile(col("f0ffff"), (len(v), 1)), np.clip((v[:, 1:2] - y) / 0.6, 0, 1)), CHEST, angle=15, glow=0.25)
        m.blob([ball(m.at[side] + (0, 0.17, 0), (0.17, 0.05, 0.15), side) for side in (R_ARM, L_ARM)], col("f4faff"), CHEST, k=0.02, voxel=0.02, tris=70)
    return elite("elite_vault", col("3f8fc8"), col("dfe9f2"), col("24365c"), col("2f3f9a"), col("7ff4ff"), col("e8ffff"), shards)


def ember_elite():
    ember = col("ff7a1a")

    def blaze(m):
        c = m.at[CHEST]
        for side in (R_ARM, L_ARM):
            for i in range(4):
                m.solid(move(horn([(0, 0, 0), (0.02 * (-1) ** i, 0.16, -0.03), (0, 0.34 - 0.04 * i, -0.1)], 0.075 - 0.008 * i, 5), m.at[side] + (0.05 * (i - 1.5), 0.13, -0.02 + 0.04 * (i % 2))), mix(col("ff5a14"), col("ffc84a"), 0.3 * (i % 3)), side, angle=60, glow=0.95)
        for pts in ([(-0.16, 0.14, 0.17), (-0.08, 0.06, 0.2), (-0.11, -0.04, 0.2), (-0.03, -0.12, 0.2)], [(0.17, 0.1, 0.16), (0.1, 0.03, 0.195), (0.04, -0.06, 0.2)]):
            q = [c + p for p in pts]
            m.solid(blade(q, [0.006] + [0.02] * (len(q) - 2) + [0.0], None, 0.02, (0, 0, 1)), ember, CHEST, angle=70, glow=0.95, ao=False)
    return elite("elite_keep", col("4a3a44"), col("c8622a"), col("241a20"), col("7a1a1a"), col("ffa02a"), col("ffd23a"), blaze)


def bronze_knight():
    def sash(m):                                             # a scarf over helm and shoulders against the sand
        hd, c = m.at[HEAD], m.at[CHEST]
        for n in range(3):
            m.solid(move(lathe([(0.19, -0.035), (0.235 - 0.01 * n, 0), (0.19, 0.035)], 12, (1, 0.95)), hd + (0, 0.23 + 0.05 * n, 0), turn(-6 + 5 * n, 0, 6 - 6 * n)), (col("e8d8b0"), col("d8b878"))[n % 2], HEAD, angle=60)
        m.solid(move(lathe([(0.3, -0.06), (0.27, 0.03), (0.17, 0.1)], 14, (1, 0.8)), c + (0, 0.17, 0)), col("e8d8b0"), CHEST, angle=60)
    return warlord("warlord_desert", col("3a2c28"), col("b07a3a"), col("a83a22"), col("fff0c8"), col("d8902a"), 0.0, sash)


def ice_knight():
    def rime(m):
        for part in (R_ARM, L_ARM):
            side = -1 if part == R_ARM else 1
            for i in range(3):
                m.solid(move(tube([(0, 0, 0), (0.04 * side, 0.18, 0), (0.05 * side, 0.4 - 0.08 * i, 0)], [0.06, 0.045, 0.0], 5), m.at[part] + (0.06 * side, 0.12, 0.11 * (i - 1)), turn(10 * (i - 1), 0, -14 * side)), col("bfeaff"), part, angle=15, glow=0.25)
        j = m.at[R_HAND]
        for i in range(4):
            s = (-1) ** i
            m.solid(tube([j + (0, 0.05 * s, 0.6 + 0.24 * i), j + (0, 0.15 * s, 0.72 + 0.24 * i), j + (0, 0.22 * s, 0.9 + 0.24 * i)], [0.05, 0.035, 0.0], 5), col("bfeaff"), R_HAND, angle=15, glow=0.25)
    return warlord("warlord_vault", col("26324a"), col("86a4c0"), col("2c48b8"), col("f0ffff"), col("5fd0ff"), 0.2, rime)


def ash_knight():
    ember = col("ff6a1a")

    def burning(m):
        c, hd = m.at[CHEST], m.at[HEAD]
        for i in range(5):                                   # the crest burns
            m.solid(move(horn([(0, 0, 0), (0.02 * (-1) ** i, 0.15, -0.04), (0, 0.33 - 0.03 * abs(i - 1), -0.13)], 0.07, 5), hd + (0, 0.38 - 0.02 * i, 0.1 - 0.1 * i)), mix(col("ff5a14"), col("ffc84a"), 0.3 * (i % 3)), HEAD, angle=60, glow=0.95)
        for part in (R_ARM, L_ARM):
            side = -1 if part == R_ARM else 1
            band(m, m.at[part] + (0.035 * side, 0.0, 0), 0.2, ember, part, -14 * side, thick=0.014)
        for y in (-0.12, 0.02):
            band(m, c + (0, y, 0), 0.285, ember, CHEST, 0, (1, 0.76), 0.012)
    return warlord("warlord_keep", col("2a2228"), col("4a3c44"), col("b83a10"), col("ffe08a"), col("ff6a1a"), 0.55, burning)


ALL = [mummy, jackal, sand_brute, sand_bomber, serpent_priest, draugr, ice_imp, yeti, frost_bomber, frost_caster, burnt, fire_imp, demon, ash_bomber, ash_caster, sun_elite, frost_elite, ember_elite, bronze_knight, ice_knight, ash_knight]

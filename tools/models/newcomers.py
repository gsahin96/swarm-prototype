"""The six heroes of 0.19.0. Same rig and same rules as heroes.py: weapons sit in the fists and point along +Z."""
from heroes import *

VIOLET = col("b45cff")
SOUL = col("52f5dc")


def ribbon(m, bone, points, r, tone, glow=0.9, seg=5):
    n = len(points)
    m.solid(tube(points, [r * math.sin(math.pi * min(0.97, 0.12 + 0.88 * i / (n - 1))) + 0.002 for i in range(n)], seg), tone, bone, angle=70, glow=glow, ao=False)


def spiral(at, r0, r1, lift, turns, n=16, start=0.0, squash=1.0):
    out = []
    for i in range(n):
        t = i / (n - 1)
        a = start + math.tau * turns * t
        q = r0 + (r1 - r0) * t
        out.append(np.asarray(at, float) + (math.sin(a) * q, lift * t, math.cos(a) * q * squash))
    return out


def bloodlord():
    """Kan Lordu: a burgundy coat with tails, half a mask of bone, violet blood that obeys his hands."""
    m = Model("bloodlord")
    coat, deep, black, silver, pale = col("8a1f4c"), col("4a1030"), col("241826"), col("d6d0e4"), col("f0e2e4")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    humanoid(m, coat, coat, black, arm=(0.086, 0.074, 0.06), leg=(0.095, 0.075, 0.06), torso=(0.215, 0.195, 0.145), waist=(0.15, 0.125), tris=560)
    m.solid(move(lathe([(0.155, -0.22), (0.215, -0.04), (0.232, 0.08), (0.16, 0.17)], 14, (1, 0.74)), c + (0, 0.02, 0)), coat, CHEST, angle=50)
    m.solid(blade([c + (0, 0.17, 0.155), c + (0, 0.02, 0.185), c + (0, -0.22, 0.135)], [0.06, 0.07, 0.035], None, 0.02, (0, 0, 1)), black, CHEST, angle=20)
    m.solid(blade([c + (0, 0.19, 0.165), c + (0, 0.12, 0.2), c + (0, 0.02, 0.2)], [0.035, 0.05, 0], None, 0.03, (0, 0, 1)), pale, CHEST, angle=20)
    for side in (-1, 1):                                   # silver down the front, and buttons
        m.solid(tube([c + (0.06 * side, 0.17, 0.16), c + (0.08 * side, 0.02, 0.19), c + (0.045 * side, -0.2, 0.15)], 0.013, 5), silver, CHEST)
        for n in range(3):
            m.solid(move(lathe([(0, -0.01), (0.02, 0), (0, 0.014)], 7), c + (0.115 * side, 0.08 - 0.09 * n, 0.172 - 0.012 * n), turn(80, 14 * side)), silver, CHEST)
    # The coat falls open in front and ends in two long tails.
    robe(m, coat, hp[1] + 0.08, 0.5, 0.168, 0.3, folds=6, depth=0.1, seg=26, rows=4, hem=silver, hold=0.35)
    for side in (-1, 1):
        g = cloak(0.17, 0.3, hp[1] + 0.06, 0.16, -0.14, -0.4, rows=7, cols=5, folds=1, depth=0.06, curl=0.1, ragged=0.07, seed=30 + side)
        g[:, :, 0] += 0.1 * side + 0.12 * side * np.linspace(0, 1, 7)[:, None]
        m.solid(sheet(g, 0.024), lambda q: np.where((q[:, 1] < 0.27)[:, None], silver, coat), HIPS, angle=60, weights=cape_weights(m))
    cape(m, deep, 0.5, 0.94, 0.3, 0.42, 0.14, 5, edge=VIOLET, seed=33)
    belt(m, black, silver, 0.168)
    boots(m, black, coat, 0.074, 0.45)
    pauldron(m, coat, silver, 0.135, 1)
    for a in (R_FORE, L_FORE):                             # wide cuffs, lace underneath
        m.solid(move(lathe([(0.068, 0.04), (0.085, -0.06), (0.122, -0.15), (0.0, -0.12)], 11), m.at[a] + (0, -0.06, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.175)[:, None], silver, coat), a, angle=40)
    fists(m, pale, 0.062, 50)
    for hand, side in ((R_HAND, -1), (L_HAND, 1)):         # long nails
        j = m.at[hand]
        for n in range(3):
            m.solid(move(horn([(0, 0, 0), (0, 0.004, 0.05), (0, -0.008, 0.11)], 0.014, 4), j + (0, 0.03 - 0.035 * n, 0.045)), VIOLET, hand, glow=0.5)
    # A collar that stands up behind his head.
    seg = 14
    v, f = [], []
    for row, (r, y) in enumerate(((0.13, 0.0), (0.2, 0.16), (0.27, 0.34))):
        for i in range(seg):
            a = math.radians(55 + 250 * i / (seg - 1))
            tall = y * (0.72 + 0.28 * math.sin(math.pi * i / (seg - 1)))
            v.append((math.sin(a) * r, tall, math.cos(a) * r * 0.86))
    for row in range(2):
        for i in range(seg - 1):
            f.append((row * seg + i, row * seg + i + 1, (row + 1) * seg + i + 1, (row + 1) * seg + i))
    grid = np.array(v).reshape(3, seg, 3) + c + (0, 0.14, -0.01)
    m.solid(sheet(grid, 0.024), lambda q: np.where((q[:, 1] > c[1] + 0.43)[:, None], silver, coat), CHEST, angle=60)
    # Pale face, half of it behind bone; black hair with one white lock.
    face(m, pale, eye=col("c83aff"))
    bone = col("efe6cc")
    m.blob([ball(h + (-0.075, 0.17, 0.075), (0.105, 0.14, 0.12)), cap(h + (-0.05, 0.08, 0.15), h + (-0.02, 0.04, 0.17), 0.05)], bone, HEAD, k=0.03, voxel=0.013, tris=170, cuts=[ball(h + (-0.068, 0.15, 0.2), (0.036, 0.03, 0.06))], cut_color=col("20101e"))
    m.solid(move(lathe([(0, -0.01), (0.02, 0), (0, 0.01)], 6), h + (-0.068, 0.15, 0.172), turn(90, -14)), VIOLET, HEAD, glow=1.0, ao=False)
    m.solid(horn([h + (-0.13, 0.24, 0.07), h + (-0.18, 0.36, 0.04), h + (-0.17, 0.47, -0.02)], 0.034, 6), bone, HEAD, angle=60)
    hair(m, [ball(h + (0.015, 0.21, -0.045), (0.187, 0.165, 0.18)), ball(h + (0.12, 0.25, 0.08), (0.09, 0.07, 0.09)), cap(h + (0.15, 0.17, 0.05), h + (0.165, 0.02, 0.07), 0.05, 0.015), cap(h + (0, 0.1, -0.16), h + (0, -0.05, -0.2), 0.12, 0.03)], black, 230)
    m.solid(tube([h + (0.02, 0.37, 0.02), h + (0.07, 0.345, 0.14), h + (0.135, 0.24, 0.165), h + (0.15, 0.12, 0.14)], [0.02, 0.035, 0.03, 0.0], 6, 0.6), col("f6f2fa"), HEAD, angle=60)
    # Blood in the air around both hands.
    for hand, side in ((R_HAND, -1), (L_HAND, 1)):
        j = m.at[hand]
        ribbon(m, hand, spiral(j + (0, -0.02, -0.05), 0.11, 0.2, 0.05, 1.3, 14, side), 0.026, VIOLET)
        ribbon(m, hand, [j + (0, 0.02, 0.1), j + (0.06 * side, 0.1, 0.24), j + (-0.04 * side, 0.12, 0.4), j + (0.05 * side, 0.02, 0.56), j + (0, 0.04, 0.7)], 0.034, VIOLET)
        m.solid(move(lathe([(0, -0.055), (0.05, 0), (0, 0.055)], 7), j + (0, 0.07, 0.5)), light(VIOLET, 0.35), hand, glow=1.0, ao=False)
    return m.finish()


def exile():
    """Sürgün: one shoulder in steel, a torn cloak, and a greatsword that only runes hold together."""
    m = Model("exile")
    leather, brown, cloth, steel, skin, rune = col("7a5236"), col("4c3426"), col("7d927a"), col("b6bfcc"), col("dda27a"), col("4dffa0")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    extra = [ball(c + (0.07, 0.03, 0.09), (0.085, 0.085, 0.07), CHEST, leather), ball(c + (-0.07, 0.03, 0.09), (0.085, 0.085, 0.07), CHEST, leather)]
    humanoid(m, leather, skin, brown, arm=(0.085, 0.074, 0.06), leg=(0.115, 0.088, 0.068), torso=(0.205, 0.19, 0.14), waist=(0.15, 0.125), tris=660, extra=extra)
    for n in range(3):                                     # straps across the corset
        m.solid(move(lathe([(0.152 + 0.014 * n, -0.018), (0.168 + 0.014 * n, 0), (0.152 + 0.014 * n, 0.018)], 14, (1, 0.84)), m.at[SPINE] + (0, 0.0 + 0.07 * n, 0), turn(0, 0, 5 * (-1) ** n)), dark(leather, 0.3), SPINE)
        m.solid(move(chunk((0.05, 0.04, 0.02), 0.006), m.at[SPINE] + (0.03 - 0.03 * n, 0.07 * n, 0.14 + 0.01 * n)), steel, SPINE)
    for n in range(7):                                     # a skirt of leather strips with steel tips
        a = -150 + n * 50
        r = turn(0, a)
        m.solid(move(chunk((0.13, 0.34, 0.03), 0.01, 0.86), hp + (0, -0.16, 0) + r @ np.array((0, 0, 0.235)) * (1, 1, 0.86), r @ turn(-14)), (leather, brown)[n % 2], HIPS, weights=skirt_weights(m, 0.4))
        m.solid(move(chunk((0.1, 0.04, 0.035), 0.008), hp + (0, -0.315, 0) + r @ np.array((0, 0, 0.275)) * (1, 1, 0.86), r @ turn(-14)), steel, HIPS, weights=skirt_weights(m, 0.4))
    belt(m, brown, steel, 0.172)
    boots(m, brown, leather, 0.078, 0.38)
    for a in (R_FORE, L_FORE):                             # bandages
        for n in range(4):
            m.solid(move(lathe([(0.068 - 0.004 * n, -0.024), (0.08 - 0.004 * n, 0), (0.068 - 0.004 * n, 0.024)], 9), m.at[a] + (0, -0.07 - 0.047 * n, 0), turn(0, 0, 8 * (-1) ** n)), col("d8ccb0"), a)
    fists(m, skin, 0.068, 60)
    # The one piece of armour that is left.
    j = m.at[L_ARM]
    for n in range(3):
        q = 0.205 - 0.022 * n
        m.solid(move(lathe([(q, -0.05), (q * 0.98, 0.02), (q * 0.66, 0.11), (0, 0.145)], 11), j + (0.02, 0.055 - 0.085 * n, 0), turn(0, 0, -16)), light(steel, 0.1) if n == 0 else dark(steel, 0.08 * n), L_ARM, angle=40)
        m.solid(move(lathe([(q * 0.99, -0.064), (q * 1.07, -0.046), (q * 0.99, -0.026)], 11), j + (0.02, 0.055 - 0.085 * n, 0), turn(0, 0, -16)), dark(steel, 0.3), L_ARM)
    m.solid(tube([c + (0.2, 0.15, 0.1), c + (0.05, 0.03, 0.19), c + (-0.14, -0.14, 0.15)], 0.022, 5, 0.5), brown, CHEST)
    # Scarf and cloak, torn by the road.
    m.solid(move(lathe([(0.25, -0.07), (0.25, 0.01), (0.15, 0.1), (0.1, 0.1)], 15, (1, 0.8)), c + (0, 0.15, 0.0), turn(4, 0, 4)), cloth, CHEST, angle=60)
    cape(m, cloth, 0.46, 0.84, 0.32, 0.4, 0.2, 4, edge=dark(cloth, 0.25), seed=41)
    face(m, skin, eye=col("2f8a5a"))
    for side in (-1, 1):
        m.solid(blade([h + (0.025 * side, 0.215, 0.18), h + (0.075 * side, 0.235, 0.178), h + (0.13 * side, 0.215, 0.145)], [0.009, 0.015, 0.0], None, 0.016, (0, 0, 1)), brown, HEAD, ao=False)
    brun = col("5c3822")
    hair(m, [ball(h + (0, 0.2, -0.045), (0.188, 0.172, 0.185)), ball(h + (0.1, 0.27, 0.09), (0.09, 0.05, 0.075)), ball(h + (-0.09, 0.265, 0.1), (0.085, 0.05, 0.07)), cap(h + (-0.15, 0.17, 0.06), h + (-0.16, 0.05, 0.07), 0.035, 0.012)], brun, 220)
    braid = [h + (0.06, 0.06, -0.19), h + (0.12, -0.06, -0.2), h + (0.17, -0.18, -0.12), h + (0.175, -0.3, 0.02), h + (0.16, -0.42, 0.1)]
    for n in range(8):
        t = n / 7 * (len(braid) - 1)
        i = min(int(t), len(braid) - 2)
        q = braid[i] + (braid[i + 1] - braid[i]) * (t - i)
        m.solid(move(lathe([(0, -0.05), (0.048 - 0.003 * n, -0.01), (0.03 - 0.002 * n, 0.03), (0, 0.045)], 7), q, turn(0, 30 * n, 20 * (-1) ** n)), light(brun, 0.1 * (n % 2)), HEAD if n < 3 else CHEST, angle=70)
    m.solid(move(lathe([(0.02, -0.02), (0.036, 0), (0.02, 0.02)], 7), braid[-1] + (0, -0.03, 0)), rune, CHEST, glow=0.7)
    # The sword: what is left of the steel, then the pieces that fly along, each at its own slant.
    j = m.at[R_HAND]
    m.solid(tube([j + (0, 0, -0.3), j + (0, 0, 0.15)], 0.027, 6), brown, R_HAND)
    m.solid(move(lathe([(0, -0.05), (0.05, 0), (0, 0.05)], 6), j + (0, 0, -0.33)), steel, R_HAND)
    m.solid(tube([j + (0, -0.24, 0.24), j + (0, -0.13, 0.18), j + (0, 0.13, 0.18), j + (0, 0.24, 0.24)], [0.02, 0.042, 0.042, 0.02], 6), dark(steel, 0.2), R_HAND)

    def paint(v, w=0.02):
        return np.where((np.abs(v[:, 1] - j[1]) < w)[:, None], rune, steel)
    m.solid(blade([j + (0, 0, 0.2), j + (0, 0, 0.42), j + (0, 0.02, 0.7)], [0.125, 0.13, 0.06], [0.125, 0.13, 0.12], 0.034), paint, R_HAND, angle=20, glow=0.05)
    for n, (z, y, long, wide, tilt) in enumerate(((0.82, 0.045, 0.24, 0.115, 7), (1.02, -0.05, 0.26, 0.12, -6), (1.27, 0.03, 0.27, 0.105, 5), (1.52, -0.015, 0.3, 0.085, -4))):
        r = turn(tilt)
        end = 0.0 if n == 3 else wide * 0.72
        m.solid(move(blade([(0, 0, -long * 0.5), (0, 0.01, 0), (0, 0, long * 0.5)], [wide * 0.55, wide, end], [wide * 0.9, wide, end * 0.5], 0.032), j + (0, y, z), r), lambda v, q=j[1] + y: np.where((np.abs(v[:, 1] - q) < 0.045)[:, None], light(rune, 0.5), rune), R_HAND, angle=20, glow=0.85)
    ribbon(m, R_HAND, [j + (0, 0.02, 0.55), j + (0.02, 0.06, 0.8), j + (-0.02, -0.04, 1.05), j + (0.02, 0.05, 1.3), j + (0, 0, 1.55)], 0.022, light(rune, 0.5), 1.0)
    return m.finish()


def toad(m, bone, at, rot, size, skin, belly, mouth=None, eyes=col("ffd23a")):
    """A fat toad that looks along +Z, its mouth open."""
    at = np.asarray(at, float)
    q = lambda *v: at + rot @ (np.array(v, float) * size)
    cuts = [ball(q(0, 0.02, 0.5), (0.24 * size, 0.1 * size, 0.24 * size))] if mouth is not None else ()
    m.blob([ball(q(0, 0, 0), (0.27 * size, 0.24 * size, 0.34 * size)), ball(q(0, 0.02, 0.28), (0.26 * size, 0.19 * size, 0.22 * size)), ball(q(0.15, 0.19, 0.24), 0.1 * size), ball(q(-0.15, 0.19, 0.24), 0.1 * size),
            ball(q(0, -0.12, 0.12), (0.22 * size, 0.14 * size, 0.28 * size), None, belly)], skin, bone, k=0.05 * size, voxel=max(0.014, 0.026 * size), tris=300 if size > 0.6 else 190, cuts=cuts, cut_color=mouth)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.03), (0.066, 0), (0, 0.04)], 8), q(0.17 * side, 0.215, 0.31), rot @ turn(60, 30 * side), size), eyes, bone, glow=0.6, ao=False)
        m.solid(move(lathe([(0, -0.012), (0.03, 0), (0, 0.02)], 6), q(0.185 * side, 0.235, 0.35), rot @ turn(60, 30 * side), size), col("201418"), bone, ao=False)
        for n, z in enumerate((-0.2, 0.18)):                # legs folded at the side
            m.solid(tube([q(0.2 * side, -0.06, z), q(0.34 * side, -0.02, z - 0.05), q(0.33 * side, -0.2, z + 0.06), q(0.37 * side, -0.24, z + 0.18)], [0.08 * size, 0.07 * size, 0.045 * size, 0.055 * size], 6), dark(skin, 0.12), bone, angle=70)
        for n in range(3):
            m.solid(move(lathe([(0, -0.02), (0.036, 0), (0, 0.03)], 6), q((0.1 + 0.05 * n) * side, 0.2 - 0.05 * n, -0.05 - 0.09 * n), rot, size), light(skin, 0.3), bone)


def rocketeer():
    """Fişekçi: wild orange hair, goggles, a pistol with too many barrels and a toad that spits rockets."""
    m = Model("rocketeer")
    yellow, teal, brown, brass, skin, fire, green = col("f0a92a"), col("1c8f8a"), col("6a4428"), col("f2c14e"), col("f4c09a"), col("ff6a1e"), col("5fa83c")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    humanoid(m, yellow, skin, teal, arm=(0.084, 0.072, 0.056), leg=(0.1, 0.07, 0.058), torso=(0.2, 0.185, 0.14), waist=(0.15, 0.125), fore=yellow, shin=skin, tris=600)
    m.solid(move(lathe([(0.158, -0.2), (0.21, -0.03), (0.222, 0.08), (0.15, 0.17)], 13, (1, 0.76)), c + (0, 0.01, 0)), lambda v: np.where((np.sin(v[:, 0] * 31 + v[:, 1] * 23) > 0.8)[:, None], dark(yellow, 0.25), yellow), CHEST, angle=50)
    m.solid(blade([c + (0, 0.17, 0.15), c + (0, 0.0, 0.178), c + (0, -0.2, 0.135)], [0.055, 0.06, 0.05], None, 0.02, (0, 0, 1)), col("f4e6cc"), CHEST, angle=20)
    for side in (-1, 1):                                    # collar and lapels in teal
        m.solid(blade([c + (0.05 * side, 0.2, 0.12), c + (0.12 * side, 0.1, 0.185), c + (0.075 * side, -0.04, 0.185)], [0.03, 0.055, 0.0], None, 0.022, (0.25 * side, 0, 1)), teal, CHEST, angle=20)
    robe(m, yellow, hp[1] + 0.08, 0.56, 0.16, 0.29, folds=5, depth=0.1, seg=22, rows=4, hem=teal, hold=0.35)
    m.solid(move(chunk((0.1, 0.1, 0.02), 0.006), hp + (-0.17, -0.1, 0.19), turn(-18, -38, 8)), col("c8452e"), HIPS, weights=skirt_weights(m, 0.4))
    m.solid(move(chunk((0.09, 0.09, 0.02), 0.006), hp + (0.2, -0.16, 0.14), turn(-18, 55, -6)), teal, HIPS, weights=skirt_weights(m, 0.4))
    belt(m, brown, brass, 0.166)
    boots(m, brown, yellow, 0.082, 0.66)
    for sh in (R_SHIN, L_SHIN):                             # striped stockings
        for n in range(3):
            m.solid(move(lathe([(0.072, -0.02), (0.08, 0), (0.072, 0.02)], 9), m.at[sh] + (0, 0.0 - 0.07 * n, 0)), (col("f4e6cc"), fire)[n % 2], sh)
    bracers(m, brown, brass, 0.062)
    fists(m, brown, 0.064, 50)
    # Rockets across the chest.
    for n in range(6):
        t = n / 5
        q = c + (0.17 - 0.34 * t, 0.13 - 0.3 * t, 0.17 + 0.035 * math.sin(math.pi * t))
        r = turn(0, 0, 40)
        m.solid(move(lathe([(0.0, -0.06), (0.019, -0.055), (0.02, 0.03), (0, 0.07)], 6), q, r), (fire, col("e03a5a"))[n % 2], CHEST, angle=50)
        m.solid(move(lathe([(0.021, -0.02), (0.024, -0.005), (0.021, 0.01)], 6), q, r), brass, CHEST)
    m.solid(tube([c + (0.2, 0.17, 0.08), c + (0.0, -0.03, 0.18), c + (-0.17, -0.19, 0.13)], 0.02, 5, 0.5), brown, CHEST)
    # Grin, freckles, goggles on the brow, hair like an explosion.
    face(m, skin, eye=col("2a7a4a"))
    m.solid(tube([h + (-0.055, 0.075, 0.158), h + (0, 0.055, 0.172), h + (0.055, 0.075, 0.158)], [0.008, 0.017, 0.008], 5, 0.6), col("ffffff"), HEAD, ao=False)
    for side in (-1, 1):
        m.solid(move(lathe([(0.03, -0.02), (0.062, -0.01), (0.062, 0.02), (0.042, 0.03)], 10), h + (0.078 * side, 0.265, 0.15), turn(72, 14 * side)), brass, HEAD, angle=40)
        m.solid(move(lathe([(0, 0.0), (0.042, 0.016), (0, 0.03)], 9), h + (0.078 * side, 0.265, 0.15), turn(72, 14 * side)), col("7ff0e0"), HEAD, glow=0.45, ao=False)
    m.solid(move(lathe([(0.186, -0.02), (0.198, 0), (0.186, 0.02)], 16, (1, 1.0)), h + (0, 0.24, -0.03), turn(-12)), brown, HEAD)
    hair(m, [ball(h + (0, 0.24, -0.05), (0.185, 0.15, 0.18)), ball(h + (0, 0.1, -0.13), (0.15, 0.13, 0.08))], fire, 130)
    k = np.random.default_rng(8)
    for n in range(19):
        a = math.tau * n * 0.381966
        up = 0.15 + 0.85 * (1 - (n / 19) ** 1.1)
        d = np.array((math.sin(a) * math.sqrt(1 - up * up * 0.9), up, math.cos(a) * math.sqrt(1 - up * up * 0.9) - 0.22))
        if d[2] > 0.5 and d[1] < 0.5:
            continue
        b = h + (0, 0.21, -0.04) + d * 0.12
        long = 0.17 + 0.07 * k.uniform()
        m.solid(horn([b, b + d * long * 0.6 + (0, 0.02, 0), b + d * long + (0.03 * k.uniform(-1, 1), 0.06, 0)], 0.052, 5), (fire, col("ff8f2a"))[n % 2], HEAD, angle=60)
    # The pistol: six barrels around a drum.
    j = m.at[R_HAND]
    m.solid(tube([j + (0, -0.03, -0.05), j + (0, 0.06, 0.05)], 0.034, 6), brown, R_HAND)
    m.solid(move(lathe([(0.0, -0.1), (0.07, -0.085), (0.078, 0.0), (0.07, 0.085), (0, 0.1)], 10), j + (0, 0.09, 0.14), ALONG_Z), brass, R_HAND, angle=35)
    for n in range(6):
        r = turn(0, 0, n * 60)
        m.solid(tube([j + (0, 0.09, 0.2) + r @ np.array((0, 0.045, 0)), j + (0, 0.09, 0.62) + r @ np.array((0, 0.045, 0))], 0.02, 6), dark(brass, 0.3), R_HAND)
    for z in (0.34, 0.56):
        m.solid(move(lathe([(0.06, -0.014), (0.077, 0), (0.06, 0.014)], 10), j + (0, 0.09, z), ALONG_Z), brass, R_HAND)
    m.solid(move(lathe([(0, 0.0), (0.035, 0.0), (0, 0.05)], 6), j + (0, 0.09, 0.63), ALONG_Z), fire, R_HAND, glow=0.8, ao=False)
    # The toad on the left shoulder, strapped to a tube with a rocket in its mouth.
    at = c + (0.285, 0.255, 0.0)
    tilt = turn(-8, 4)
    m.solid(move(tube([(0, -0.02, -0.5), (0, -0.02, -0.1)], [0.125, 0.1], 10), at, tilt), brown, CHEST, angle=50)
    m.solid(move(lathe([(0.108, -0.02), (0.14, 0), (0.108, 0.02)], 12), at + tilt @ np.array((0, -0.02, -0.48)), tilt @ ALONG_Z), brass, CHEST)
    toad(m, CHEST, at, tilt, 0.68, green, col("e8d88a"), col("b8344a"))
    m.solid(move(lathe([(0.0, -0.14), (0.055, -0.12), (0.058, 0.05), (0.083, 0.055), (0, 0.19)], 9), at + tilt @ np.array((0, 0.02, 0.35)), tilt @ ALONG_Z), lambda v: np.where((np.sin(v[:, 2] * 52) > 0)[:, None], fire, col("f6ead0")), CHEST, angle=40)
    m.solid(tube([c + (0.2, 0.02, 0.17), at + (0.0, -0.12, 0.18), at + (0.12, 0.17, 0.02), at + (0.05, -0.1, -0.2), c + (0.12, 0.03, -0.17)], 0.018, 5, 0.5), brown, CHEST)
    return m.finish()


def warden():
    """Fener Bekçisi: a drowned keeper in an oilskin, a sickle on a chain, a lantern full of souls."""
    m = Model("warden")
    coat, deep, brass, iron, grey, bone = col("33507e"), col("1d2f50"), col("d8a848"), col("98a4b4"), col("aebab4"), col("b8c4b4")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    humanoid(m, coat, coat, deep, arm=(0.098, 0.086, 0.07), torso=(0.235, 0.205, 0.155), waist=(0.18, 0.145), tris=560)
    robe(m, coat, hp[1] + 0.1, 0.12, 0.19, 0.42, folds=7, depth=0.1, seg=28, rows=6, hem=deep, ragged=0.07, hold=0.4)
    flap(m, deep, 0, 0.21, 0.19, hp[1] + 0.05, 0.18, 0.06, 2, 0.12, SOUL)
    belt(m, col("5a3c28"), brass, 0.2)
    # A double shoulder cape, its hem eaten by salt.
    for n, (r, y) in enumerate(((0.4, -0.13), (0.33, -0.01))):
        m.solid(move(lathe([(r, -0.1), (r * 0.94, 0.0), (r * 0.62, 0.12), (0.1, 0.17)], 18, (1, 0.8)), c + (0, 0.13 + 0.06 * n, -0.01), turn(3)), lambda v, q=c[1] + y + 0.1 + 0.06 * n: np.where((v[:, 1] < q)[:, None], light(coat, 0.22), coat), CHEST, angle=55)
    for side in (-1, 1):
        for n in range(2):
            m.solid(move(chunk((0.07, 0.028, 0.02), 0.006), c + (0.07 * side, 0.02 - 0.1 * n, 0.205 - 0.012 * n), turn(0, 10 * side, 12 * side)), brass, CHEST)
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.082, 0.05), (0.1, -0.06), (0.135, -0.16), (0.0, -0.12)], 11), m.at[a] + (0, -0.07, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.195)[:, None], light(coat, 0.22), coat), a, angle=40)
    fists(m, bone, 0.072, 60)
    boots(m, col("2a2a34"), coat, 0.085, 0.4)
    # Hollow face: two lights under the brim and a beard like seaweed.
    face(m, bone, eye=SOUL)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.016), (0.036, 0), (0, 0.016)], 7), h + (0.066 * side, 0.15, 0.17), turn(90, 14 * side)), SOUL, HEAD, glow=1.0, ao=False)
    beard(m, grey, 0.34, 0.12, 200)
    for n in range(4):
        x = (-0.09, -0.035, 0.035, 0.09)[n]
        m.solid(horn([h + (x, 0.0, 0.14), h + (x * 1.2, -0.17, 0.19), h + (x * 1.5, -0.3 - 0.04 * (n % 2), 0.17)], 0.032, 5), light(grey, 0.1 * (n % 2)), HEAD, angle=60)
    # The storm hat: wide, longer behind.
    hat = h + (0, 0.245, -0.01)
    seg = 20
    v, f = [], []
    for ring_, (r, y) in enumerate(((0.17, 0.0), (0.27, -0.03), (0.36, -0.09), (0.36, -0.115), (0.26, -0.06), (0.17, -0.03))):
        for i in range(seg):
            a = math.tau * i / seg
            back = 1.0 + 0.32 * max(0.0, -math.cos(a)) * (r - 0.17) / 0.19
            v.append((math.sin(a) * r, y - 0.07 * max(0.0, -math.cos(a)) * (r - 0.17) / 0.19, math.cos(a) * r * back))
    for q in range(5):
        for i in range(seg):
            n = (i + 1) % seg
            f.append((q * seg + i, q * seg + n, (q + 1) * seg + n, (q + 1) * seg + i))
    m.solid(move((np.array(v), f), hat, turn(6)), lambda q: np.where((np.hypot(q[:, 0], q[:, 2] - hat[2]) > 0.33)[:, None], light(coat, 0.28), coat), HEAD, angle=55)
    m.solid(move(lathe([(0.19, -0.03), (0.2, 0.04), (0.175, 0.15), (0.09, 0.205), (0, 0.215)], 14), hat, turn(4)), coat, HEAD, angle=55)
    m.solid(move(lathe([(0.19, -0.02), (0.208, 0.01), (0.19, 0.04)], 14), hat, turn(4)), brass, HEAD)
    # Sickle: a great hook with a lit edge, and the chain that runs from it up his arm.
    j = m.at[R_HAND]
    staff(m, R_HAND, -0.2, 0.42, 0.03, col("5a3c28"))
    hook = [j + (0, 0.0, 0.4), j + (0, 0.14, 0.62), j + (0, 0.36, 0.72), j + (0, 0.6, 0.66), j + (0, 0.74, 0.47), j + (0, 0.74, 0.28)]
    m.solid(blade(hook, [0.05, 0.085, 0.1, 0.085, 0.05, 0], [0.04, 0.04, 0.03, 0.025, 0.015, 0], 0.034), iron, R_HAND, angle=25)
    m.solid(tube([p + (0.0, 0.015, 0.0) for p in hook[1:]], [0.012, 0.017, 0.017, 0.013, 0.0], 5), SOUL, R_HAND, glow=0.95, ao=False)
    m.solid(move(lathe([(0.03, -0.03), (0.055, 0), (0.03, 0.03)], 8), j + (0, 0, 0.4), ALONG_Z), brass, R_HAND)

    def chain(points, bone, size=0.045):
        for n, q in enumerate(points):
            m.solid(move(lathe([(size * 0.45, -0.014), (size, 0), (size * 0.45, 0.014)], 7, (1, 1.4)), q, turn(90, 0, 90 * (n % 2))), iron if n % 2 else light(iron, 0.2), bone)
    chain([j + (0, -0.02, -0.22 - 0.07 * n) for n in range(4)], R_HAND)
    chain([m.at[R_FORE] + (0.1 * math.sin(a), -0.02 - 0.03 * n, 0.1 * math.cos(a)) for n, a in enumerate(np.linspace(0, math.tau * 1.3, 8))], R_FORE, 0.04)
    chain([c + (0.2 - 0.07 * n, 0.12 - 0.055 * n, 0.2 + 0.02 * math.sin(n * 0.6)) for n in range(6)], CHEST, 0.042)
    # The lantern hangs from his left fist.
    k = m.at[L_HAND] + (0, 0, 0.03)
    m.solid(tube([k + (-0.085, -0.13, 0), k + (-0.07, -0.02, 0), k + (0, 0.02, 0), k + (0.07, -0.02, 0), k + (0.085, -0.13, 0)], 0.012, 5), brass, L_HAND)
    m.solid(move(lathe([(0.03, 0.0), (0.085, -0.05), (0.115, -0.08), (0.06, -0.085)], 10), k + (0, -0.07, 0)), brass, L_HAND, angle=40)
    m.solid(move(lathe([(0.0, -0.13), (0.07, -0.11), (0.1, 0.0), (0.07, 0.1), (0, 0.12)], 10), k + (0, -0.27, 0)), SOUL, L_HAND, angle=60, glow=1.0, ao=False)
    for n in range(5):
        r = turn(0, 72 * n)
        m.solid(tube([k + (0, -0.15, 0) + r @ np.array((0, 0, 0.1)), k + (0, -0.27, 0) + r @ np.array((0, 0, 0.122)), k + (0, -0.39, 0) + r @ np.array((0, 0, 0.1))], 0.011, 4), brass, L_HAND)
    m.solid(move(lathe([(0.0, -0.055), (0.125, -0.05), (0.13, -0.01), (0.085, 0.02), (0.0, 0.02)], 10), k + (0, -0.4, 0)), brass, L_HAND, angle=40)
    return m.finish()


def clock(m, bone, at, r, rot, brass, white=col("fff4d8"), glow=0.25):
    """A pocket watch whose face looks along the local +Y of `rot`."""
    at = np.asarray(at, float)
    m.solid(move(lathe([(0, -0.5 * r), (0.8 * r, -0.42 * r), (r, 0), (0.86 * r, 0.3 * r)], 12), at, rot), brass, bone, angle=45)
    m.solid(move(lathe([(0.88 * r, 0.24 * r), (0.8 * r, 0.3 * r), (0, 0.34 * r)], 12), at, rot), white, bone, angle=45, glow=glow, ao=False)
    for a, long in ((20, 0.66), (140, 0.48)):
        q = rot @ turn(0, a)
        m.solid(move(chunk((0.12 * r, 0.05 * r, long * r), 0.01 * r), at + q @ np.array((0, 0.37 * r, long * r * 0.45)), q), col("3a2420"), bone, ao=False)


def chronist():
    """Zaman Ustası: the hourglass on his back, watches on every chain, and a bomb that is nearly done."""
    m = Model("chronist")
    teal, deep, gold, skin, white, leather = col("1f8f92"), col("12555f"), col("f4c24e"), col("9a5f3c"), col("f4f2ec"), col("74482c")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    humanoid(m, teal, teal, deep, arm=(0.09, 0.085, 0.1), torso=(0.225, 0.195, 0.15), waist=(0.18, 0.145), tris=520)
    robe(m, teal, hp[1] + 0.08, 0.1, 0.19, 0.43, folds=7, depth=0.09, seg=30, rows=6, hem=gold)
    flap(m, leather, 0, 0.205, 0.22, hp[1] + 0.05, 0.16, 0.0, 1, 0.13, gold)
    belt(m, leather, gold, 0.2)
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.078, 0.06), (0.11, -0.06), (0.165, -0.18), (0.0, -0.13)], 12), m.at[a] + (0, -0.08, 0)), lambda v, y=m.at[a][1]: np.where((v[:, 1] < y - 0.215)[:, None], gold, teal), a, angle=40)
    fists(m, skin, 0.066, 50)
    feet(m, leather, 0.075, 0.19, 50)
    m.solid(move(lathe([(0.36, -0.11), (0.335, -0.02), (0.23, 0.1), (0.12, 0.2)], 18, (1, 0.76)), c + (0, 0.14, -0.01)), lambda v: np.where((v[:, 1] < c[1] + 0.07)[:, None], gold, deep), CHEST, angle=60)
    for side in (-1, 1):                                   # straps of the hourglass
        m.solid(tube([c + (0.13 * side, 0.21, -0.1), c + (0.15 * side, 0.2, 0.13), c + (0.13 * side, 0.0, 0.205), c + (0.1 * side, -0.18, 0.16)], 0.024, 5, 0.5), leather, CHEST)
    for n, (x, y, r) in enumerate(((-0.1, 0.02, 0.05), (0.07, -0.06, 0.058), (-0.03, -0.17, 0.05))):
        clock(m, CHEST, c + (x, y, 0.225 - 0.02 * (n == 2)), r, turn(82, 0), gold)
    for n, a in enumerate((-50, 48, 88, -92)):             # and more of them at the belt
        r = turn(0, a)
        q = hp + (0, -0.08 - 0.03 * (n % 2), 0) + r @ np.array((0, 0, 0.245)) * (1, 1, 0.86)
        clock(m, HIPS, q, 0.055 + 0.012 * (n % 2), r @ turn(80), gold)
    # A kind dark face, spectacles, curls like a cloud.
    face(m, skin, eye=col("3a2418"))
    for side in (-1, 1):
        m.solid(move(lathe([(0.042, -0.006), (0.056, 0), (0.042, 0.006)], 12), h + (0.066 * side, 0.15, 0.182), turn(90, 10 * side)), gold, HEAD, glow=0.3, ao=False)
    beard(m, white, 0.14, 0.12, 150)
    k = np.random.default_rng(4)
    curls = [ball(h + (0, 0.25, -0.05), (0.18, 0.14, 0.17))]
    for n in range(17):
        a = math.tau * n * 0.381966
        y = 0.16 + 0.24 * (n / 17)
        r = 0.185 * math.sqrt(max(0.05, 1 - ((y - 0.2) / 0.22) ** 2))
        z = math.cos(a) * r - 0.04
        if z > 0.07 and y < 0.28:
            continue
        curls.append(ball(h + (math.sin(a) * r, y, z), 0.058 + 0.014 * k.uniform()))
    hair(m, curls, white, 330, k=0.02)
    # The hourglass, as tall as his back.
    g = c + (0, 0.1, -0.33)
    lean = turn(-9, 0, 10)
    glass = [(0.0, -0.27), (0.115, -0.26), (0.125, -0.15), (0.03, -0.015), (0.03, 0.015), (0.125, 0.15), (0.115, 0.26), (0.0, 0.27)]
    m.solid(move(lathe(glass, 12), g, lean), lambda v: np.where(((v[:, 1] < g[1] - 0.12) | ((v[:, 1] > g[1]) & (v[:, 1] < g[1] + 0.17)))[:, None], col("ffc94a"), col("cff6ff")), CHEST, angle=50, glow=0.45)
    for s_ in (-1, 1):
        m.solid(move(lathe([(0, -0.03), (0.165, -0.03), (0.18, 0), (0.165, 0.03), (0, 0.035)], 12), g + lean @ np.array((0, 0.29 * s_, 0)), lean), gold, CHEST, angle=35)
    for n in range(4):
        r = turn(0, 45 + 90 * n)
        m.solid(move(tube([(0, -0.28, 0.145), (0, -0.1, 0.155), (0, 0.1, 0.155), (0, 0.28, 0.145)], [0.022, 0.014, 0.014, 0.022], 6), g, lean @ r), leather, CHEST)
    # Right hand: the next bomb, ticking. Left hand: a wheel of light.
    j = m.at[R_HAND] + (0, 0.05, 0.16)
    clock(m, R_HAND, j, 0.125, turn(64), gold, glow=0.5)
    m.solid(move(lathe([(0.03, 0), (0.035, 0.05), (0.0, 0.055)], 7), j + (0, 0.12, 0.0)), leather, R_HAND)
    m.solid(tube([j + (0, 0.16, 0), j + (0.02, 0.22, 0.01), j + (0.05, 0.25, 0.02)], 0.009, 4), col("d8c8a0"), R_HAND)
    m.solid(move(lathe([(0, -0.05), (0.035, 0), (0, 0.05)], 6), j + (0.055, 0.265, 0.02)), col("ffe08a"), R_HAND, glow=1.0, ao=False)
    w = m.at[L_HAND] + (0, 0.06, 0.15)
    tooth = turn(70, 0)
    m.solid(move(lathe([(0.05, -0.012), (0.1, -0.012), (0.1, 0.012), (0.05, 0.012)], 14), w, tooth), col("7ffcf0"), L_HAND, angle=30, glow=0.95, ao=False)
    for n in range(8):
        r = tooth @ turn(0, 45 * n)
        m.solid(move(chunk((0.03, 0.022, 0.04), 0.004), w + r @ np.array((0, 0, 0.112)), r), col("7ffcf0"), L_HAND, glow=0.95, ao=False)
    return m.finish()


def seer():
    """Deniz Kâhini: bronze and pearl, coral in her hair, a golden idol, and the arms that follow her everywhere."""
    m = Model("seer")
    bronze, pearl, sea, deep, skin, coral, gold, arm = col("4f9a84"), col("e6f4ee"), col("1e7fa0"), col("10465e"), col("a86a46"), col("ffe6d8"), col("e8b84a"), col("3df0d0")
    c, h, hp = m.at[CHEST], m.at[HEAD], m.at[HIPS]
    extra = [ball(c + (0.075, 0.03, 0.095), (0.09, 0.09, 0.075), CHEST, bronze), ball(c + (-0.075, 0.03, 0.095), (0.09, 0.09, 0.075), CHEST, bronze)]
    humanoid(m, bronze, skin, deep, arm=(0.092, 0.08, 0.066), leg=(0.115, 0.09, 0.07), torso=(0.225, 0.2, 0.15), waist=(0.165, 0.135), tris=680, extra=extra)
    for n in range(4):                                     # scales of pearl over the belly
        for i in range(5):
            a = (i - 2 + 0.5 * (n % 2)) * 26
            r = turn(0, a)
            m.solid(move(lathe([(0, -0.03), (0.034, 0.0), (0.0, 0.022)], 6, (1, 0.5)), m.at[SPINE] + (0, 0.13 - 0.06 * n, 0) + r @ np.array((0, 0, 0.172)) * (1, 1, 0.84), r), light(pearl, 0.1) if (n + i) % 2 else col("a8e0d8"), SPINE, glow=0.12)
    m.solid(move(lathe([(0.2, -0.02), (0.225, 0.0), (0.2, 0.025)], 14, (1, 0.76)), c + (0, -0.1, 0)), gold, CHEST)
    robe(m, sea, hp[1] + 0.06, 0.16, 0.18, 0.4, folds=8, depth=0.12, seg=28, rows=6, hem=arm, hold=0.38)
    for side in (-1, 1):                                   # plates at the hips
        m.solid(move(chunk((0.15, 0.24, 0.035), 0.02, 0.7), hp + (0.19 * side, -0.07, 0.03), turn(0, 74 * side, 0) @ turn(-14)), bronze, HIPS, weights=skirt_weights(m, 0.5))
    belt(m, bronze, gold, 0.19)
    pauldron(m, bronze, gold, 0.18, 2)
    for side, part in ((-1, R_ARM), (1, L_ARM)):           # a fin on each shoulder
        j = m.at[part]
        for n in range(3):
            m.solid(blade([j + (0.06 * side, 0.1, 0.06 - 0.07 * n), j + (0.15 * side, 0.2, 0.03 - 0.09 * n), j + (0.25 * side, 0.27 - 0.03 * n, -0.03 - 0.1 * n)], [0.03, 0.035, 0], None, 0.016, (0.3, 0.2, 1)), arm, part, angle=30, glow=0.35)
    bracers(m, bronze, gold, 0.072)
    greaves(m, bronze, gold)
    fists(m, skin, 0.07, 60)
    cape(m, deep, 0.5, 0.88, 0.28, 0.4, 0.1, 5, edge=arm, seed=52)
    # Hair like a wave, a crown of white coral.
    face(m, skin, eye=col("2affd8"))
    blue = col("1b6f8c")
    hair(m, [ball(h + (0, 0.2, -0.05), (0.192, 0.175, 0.185)), cap(h + (0.13, 0.15, 0.0), h + (0.2, -0.17, 0.06), 0.08, 0.035), cap(h + (-0.13, 0.15, 0.0), h + (-0.2, -0.17, 0.06), 0.08, 0.035), cap(h + (0, 0.1, -0.14), h + (0, -0.25, -0.24), 0.16, 0.07)], blue, 300)
    for n in range(5):
        x = (-0.19, -0.1, 0.0, 0.1, 0.19)[n]
        m.solid(horn([h + (x * 0.8, 0.04, -0.17), h + (x * 1.1, -0.14, -0.27), h + (x * 1.35, -0.32, -0.25), h + (x * 1.5, -0.42, -0.33)], 0.05, 6), (blue, col("2a9aa8"))[n % 2], HEAD, angle=70)
    m.solid(move(lathe([(0.182, -0.018), (0.2, 0), (0.182, 0.018)], 16, (1, 1.02)), h + (0, 0.265, -0.02), turn(-8)), gold, HEAD)
    for n, (a, s_) in enumerate(((-64, 0.85), (-30, 1.0), (30, 1.0), (64, 0.85), (-100, 0.7), (100, 0.7))):
        r = turn(0, a)
        b = h + (0, 0.27, -0.02) + r @ np.array((0, 0, 0.18))
        q = lambda x, y, z: b + r @ (np.array((x, y, z)) * s_)
        m.solid(tube([q(0, 0, 0), q(0.02, 0.13, 0.03), q(-0.01, 0.27, 0.05)], [0.026, 0.02, 0.006], 5), coral, HEAD, angle=70, glow=0.2)
        for side in (-1, 1):
            m.solid(tube([q(0.01, 0.1 + 0.05 * (side > 0), 0.025), q(0.07 * side, 0.17 + 0.05 * (side > 0), 0.04), q(0.085 * side, 0.25 + 0.04 * (side > 0), 0.05)], [0.016, 0.013, 0.004], 5), coral, HEAD, angle=70, glow=0.2)
    m.solid(move(lathe([(0, -0.03), (0.03, 0), (0, 0.03)], 7), h + (0, 0.275, 0.175)), arm, HEAD, glow=1.0, ao=False)
    # The idol: a squid of gold with one burning eye.
    j = m.at[R_HAND]
    m.solid(tube([j + (0, 0, -0.14), j + (0, 0, 0.16)], [0.034, 0.045], 7), dark(gold, 0.2), R_HAND)
    m.blob([ball(j + (0, 0.02, 0.36), (0.115, 0.125, 0.16)), ball(j + (0, 0.02, 0.5), (0.085, 0.09, 0.12)), ball(j + (0, 0.0, 0.22), (0.085, 0.085, 0.07))], gold, R_HAND, k=0.05, voxel=0.017, tris=170)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.02), (0.034, 0), (0, 0.02)], 7), j + (0.098 * side, 0.05, 0.36), turn(0, 0, 90)), arm, R_HAND, glow=1.0, ao=False)
    for n in range(6):
        r = turn(0, 0, 60 * n + 30)
        pts = [j + r @ np.array(p) for p in ((0, 0.06, 0.24), (0, 0.16, 0.17), (0, 0.2, 0.05), (0.03, 0.15, -0.03), (0.05, 0.1, 0.03))]
        m.solid(tube(pts, [0.034, 0.03, 0.022, 0.014, 0.0], 5), dark(gold, 0.1 * (n % 2)), R_HAND, angle=70)
    # Four arms of water behind her back; they sway with the cloak.
    for n, (x, up, out) in enumerate(((-0.13, 0.95, 0.5), (0.13, 0.95, 0.5), (-0.2, 0.5, 0.72), (0.2, 0.5, 0.72))):
        s_ = 1 if x > 0 else -1
        b = c + (x, 0.05 - 0.14 * (n > 1), -0.19)
        pts = [b, b + (0.12 * s_, 0.06, -0.2), b + (out * 0.62 * s_, up * 0.42, -0.33), b + (out * s_, up * 0.78, -0.24), b + (out * 0.86 * s_, up, -0.05), b + (out * 0.62 * s_, up * 0.93, 0.03), b + (out * 0.6 * s_, up * 0.78, -0.01)]
        m.solid(tube(pts, [0.075, 0.08, 0.072, 0.056, 0.04, 0.024, 0.0], 7), lambda v, y=b[1]: np.outer(0.85 + 0.3 * np.clip((v[:, 1] - y), 0, 1), arm), CHEST, angle=75, glow=0.5)
        for i in range(1, 5):
            p = pts[i] + (-0.05 * s_, 0.02, 0.05)
            m.solid(move(lathe([(0, -0.02), (0.027 - 0.003 * i, 0), (0, 0.02)], 6), p, turn(60, 0, 40 * s_)), pearl, CHEST, glow=0.5, ao=False)
    return m.finish()


# ------------------------------------------------------------------ what they throw, plant and call up

def _thing(m, **kw):
    kw.setdefault("noise", 0.05)
    kw.setdefault("floor", False)
    return m.finish(**kw)


def toad_trap():
    """A fat toad waiting with its mouth open, teeth of brass, a fuse on its back. Green and gold: it is ours."""
    m = Model("toad_trap")
    green, gold = col("58b83e"), col("ffd04a")
    toad(m, 0, (0, 0.33, -0.05), np.eye(3), 1.25, green, col("f2e49a"), col("20463a"))
    for n in range(7):                                      # teeth, above and below
        a = math.radians(-54 + 18 * n)
        for up in (1, -1):
            b = np.array((math.sin(a) * 0.27, 0.36 + 0.075 * up, 0.34 + math.cos(a) * 0.22))
            m.solid(horn([b, b + (0, -0.045 * up, 0.02), b + (0, -0.1 * up, 0.0)], 0.032, 5), gold, 0, angle=60, glow=0.35)
    m.solid(move(lathe([(0.3, -0.05), (0.335, 0), (0.3, 0.05)], 16, (1, 1.1)), (0, 0.06, -0.02)), dark(gold, 0.15), 0)
    m.solid(tube(arc3((0, 0.6, -0.22), (0.05, 0.82, -0.34), (0.05, 0.03, 0)), 0.02, 5), col("e8d8b0"), 0, angle=60)
    m.solid(move(lathe([(0, -0.05), (0.055, 0), (0, 0.11)], 6), (0.05, 0.85, -0.34)), col("fff0a0"), 0, glow=1.0, ao=False)
    return _thing(m, floor=True)


def toad_rocket():
    """A rocket with a toad's face, flying along +Z: small ones from the shoulder, one as big as a house."""
    m = Model("toad_rocket")
    green, gold, teal = col("58b83e"), col("ffc83c"), col("1fa39a")
    m.solid(move(lathe([(0.13, -0.5), (0.2, -0.36), (0.235, -0.05), (0.22, 0.14)], 12), (0, 0, 0), ALONG_Z), lambda v: np.where((np.sin(v[:, 2] * 21) > 0.25)[:, None], gold, col("f6ecd0")), 0, angle=40)
    toad(m, 0, (0, 0.0, 0.16), np.eye(3), 0.84, green, col("f2e49a"), col("20463a"))
    for n in range(4):
        r = turn(0, 0, 45 + 90 * n)
        m.solid(move(blade([(0, 0.16, -0.18), (0, 0.33, -0.42), (0, 0.4, -0.66)], [0.05, 0.15, 0.05], None, 0.03, (1, 0, 0)), (0, 0, 0), r), teal, 0, angle=30)
    m.solid(move(lathe([(0.15, -0.58), (0.17, -0.5), (0.12, -0.46)], 10), (0, 0, 0), ALONG_Z), IRON, 0)
    m.solid(tube([(0, 0, -0.52), (0, 0, -0.8), (0, 0, -1.25)], [0.13, 0.11, 0.0], 8), col("ffb020"), 0, angle=70, glow=1.0, ao=False)
    m.solid(tube([(0, 0, -0.5), (0, 0, -0.7), (0, 0, -0.95)], [0.085, 0.075, 0.0], 7), col("fff4b0"), 0, angle=70, glow=1.0, ao=False)
    return _thing(m, ground=1.0, top=1.0)


def clock_bomb():
    """A round alarm clock with two bells and legs, its face up, where the camera is."""
    m = Model("clock_bomb")
    teal, gold, white = col("1f8f92"), col("f4c24e"), col("fff6dc")
    lean = turn(32)
    m.solid(move(lathe([(0, -0.2), (0.2, -0.18), (0.3, -0.06), (0.31, 0.06), (0.27, 0.13)], 18), (0, 0.34, 0), lean), teal, 0, angle=40)
    m.solid(move(lathe([(0.27, 0.11), (0.32, 0.14), (0.285, 0.18), (0.25, 0.15)], 18), (0, 0.34, 0), lean), gold, 0, angle=40)
    m.solid(move(lathe([(0.26, 0.14), (0, 0.155)], 18), (0, 0.34, 0), lean), white, 0, glow=0.35, ao=False)
    for n in range(12):
        q = lean @ turn(0, 30 * n)
        m.solid(move(chunk((0.02, 0.012, 0.05 if n % 3 == 0 else 0.03), 0.002), np.array((0, 0.34, 0)) + q @ np.array((0, 0.16, 0.215)), q), col("3a2a30"), 0, ao=False)
    for a, long, w in ((150, 0.17, 0.03), (262, 0.12, 0.036)):
        q = lean @ turn(0, a)
        m.solid(move(chunk((w, 0.014, long), 0.003), np.array((0, 0.34, 0)) + q @ np.array((0, 0.17, long * 0.45)), q), col("2a2030"), 0, ao=False)
    for side in (-1, 1):
        b = np.array((0, 0.34, 0)) + lean @ np.array((0.2 * side, 0.02, -0.28))
        m.solid(move(lathe([(0.11, -0.02), (0.1, 0.05), (0.045, 0.1), (0, 0.11)], 10), b, lean @ turn(-90) @ turn(0, 0, 32 * -side)), gold, 0, angle=50, glow=0.15)
        m.solid(tube([(0.15 * side, 0.16, 0.08), (0.24 * side, 0.0, 0.15)], [0.035, 0.045], 6), gold, 0)
    b = np.array((0, 0.34, 0)) + lean @ np.array((0, 0.02, -0.42))
    m.solid(move(lathe([(0, -0.05), (0.06, 0), (0, 0.1)], 7), b), col("bff8ff"), 0, glow=1.0, ao=False)
    return _thing(m, floor=True)


def bat():
    """A bat of violet light, looking along +Z. GearView beats its wings by squeezing it."""
    m = Model("bat")
    fur, skin = col("9a4cf0"), col("d79aff")
    m.blob([ball((0, 0, 0), (0.1, 0.1, 0.15)), ball((0, 0.045, 0.15), (0.085, 0.08, 0.08))], fur, 0, k=0.04, voxel=0.018, tris=130)
    for side in (-1, 1):
        m.solid(horn([(0.05 * side, 0.1, 0.14), (0.075 * side, 0.17, 0.12), (0.085 * side, 0.235, 0.1)], 0.036, 5), fur, 0, angle=60)
        m.solid(move(lathe([(0, -0.015), (0.022, 0), (0, 0.015)], 6), (0.04 * side, 0.065, 0.222)), col("fff4b0"), 0, glow=1.0, ao=False)
        for a, b in (((0.2, 0.16, 0.1), (0.62, 0.3, 0.04)), ((0.17, 0.11, -0.02), (0.52, 0.22, -0.2)), ((0.11, 0.05, -0.08), (0.3, 0.12, -0.32))):
            m.solid(blade([(0.03 * side, 0.02, a[2] * 0.4), (a[0] * side * 1.3, a[1], a[2]), (b[0] * side, b[1], b[2])], [0.05, 0.12, 0.0], None, 0.014, (0, 1, 0)), skin, 0, angle=40, glow=0.3)
        m.solid(tube([(0.05 * side, 0.03, 0.05), (0.27 * side, 0.2, 0.13), (0.62 * side, 0.3, 0.04)], [0.028, 0.022, 0.006], 5), fur, 0, angle=60)
    return _thing(m, ground=1.0, top=1.0)


def tentacle():
    """One arm of the deep, straight up, 4.8 m. tentacle.gdshader bends it: suckers on the +Z side, where it falls."""
    m = Model("tentacle")
    deep, sea, pearl = col("0f6f86"), col("2fd0c8"), col("fff0c8")
    rows, high = 22, 4.8
    pts = [(0, high * i / (rows - 1), 0) for i in range(rows)]
    rad = [0.42 * (1 - i / (rows - 1)) ** 0.72 + (0.03 if i < rows - 1 else 0) for i in range(rows)]
    m.solid(tube(pts, rad, 10), lambda v: mix(np.tile(deep, (len(v), 1)), np.tile(sea, (len(v), 1)), np.clip(0.28 + 0.5 * v[:, 1] / high + 0.25 * np.sin(v[:, 1] * 9), 0, 1)[:, None]), 0, angle=70, glow=0.12)
    for i in range(1, rows - 2):
        r = rad[i]
        for side in (-1, 1):
            m.solid(move(lathe([(0.3 * r, -0.02), (0.34 * r, 0.03), (0.2 * r, 0.06), (0, 0.03)], 8), (0.34 * r * side, pts[i][1] + 0.05 * side, 0.9 * r), turn(90)), pearl, 0, glow=0.3, ao=False)
    for n in range(6):                                      # a crest along its back
        y = 0.5 + 0.62 * n
        r = float(np.interp(y / high, np.linspace(0, 1, rows), rad))
        m.solid(blade([(0, y, -0.85 * r), (0, y + 0.16, -r - 0.12), (0, y + 0.42, -r - 0.18)], [0.09, 0.07, 0.0], None, 0.03, (1, 0, 0)), col("7ff6e4"), 0, angle=40, glow=0.6)
    return _thing(m, ground=0.75, top=1.05, shade=0.5)


ALL = [bloodlord, exile, rocketeer, warden, chronist, seer, toad_trap, toad_rocket, clock_bomb, bat, tentacle]

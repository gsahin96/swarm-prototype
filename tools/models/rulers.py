"""The five newer kings: the phoenix of the storm, the mother of the deep, the queen of roots, the lord of gears and the countess."""
from sculpt import *
from monsters import *
from monsters import ease, skull, feet, fists, flap, sword, staff, horn, arc3, humanoid, robe, cuffs, plate_boot, cape_weights, skirt_weights, IRON, GOLD, SIDES
from realms import gear, ring_mesh, GILT, WEED, CORAL, VIOLET, AZURE, BRASS, COPPER, STEEL, SOOT, ASHEN
from kin import wing, bat_wing, shroomlet


def face(m, skin, size=1.0, eye=col("ffe24a"), lids=None, tris=300, lips=None):
    """A calm human face, for those who still have one."""
    hd = m.at[HEAD]
    s = size
    p = [ball(hd + (0, 0.17 * s, -0.01), (0.155 * s, 0.18 * s, 0.17 * s)), ball(hd + (0, 0.06 * s, 0.05 * s), (0.105 * s, 0.11 * s, 0.11 * s)), ball(hd + (0, 0.12 * s, 0.165 * s), (0.022 * s, 0.035 * s, 0.025 * s)), cap(hd + (0, -0.08, 0), hd + (0, 0.05, 0), 0.07, 0.075)]
    m.blob(p, skin, HEAD, k=0.04, voxel=0.014, tris=tris)
    for side in (-1, 1):
        m.solid(move(blade([(-0.04 * s, 0, 0), (0, 0.004, 0.006), (0.045 * s, 0.014, -0.004)], [0.006, 0.02 * s, 0.004], None, 0.02, (0, 0, 1)), hd + (0.062 * s * side, 0.165 * s, 0.155 * s), None, (side, 1, 1)), eye, HEAD, glow=1.0)
        if lids is not None:
            m.solid(move(blade([(-0.045 * s, 0, 0), (0.01, 0.012, 0.006), (0.055 * s, 0.024, -0.006)], [0.004, 0.011 * s, 0.002], None, 0.02, (0, 0, 1)), hd + (0.062 * s * side, 0.195 * s, 0.158 * s), None, (side, 1, 1)), lids, HEAD)
    if lips is not None:
        m.solid(move(chunk((0.06 * s, 0.018 * s, 0.02), 0.006), hd + (0, 0.05 * s, 0.158 * s)), lips, HEAD)


def king_storm():
    """Fırtına Ankası: a bird that walks like a knight, its wings full of weather."""
    m = Model("king_storm", rig(hip=0.95, spine=0.17, chest=0.29, head=0.3, shoulder=0.33, upper=0.31, fore=0.3, leg=0.14, thigh=0.43, shin=0.4, lean=0.1))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    plume, deep, pale, bolt, beak = col("3f6ae0"), col("23357e"), col("f2f6ff"), col("fff27a"), col("ffb02e")
    extra = [ball(c + (0, 0.0, 0.1), (0.2, 0.22, 0.12), CHEST, pale), cap(c + (0, 0.16, 0), hd + (0, 0.08, 0), 0.15, 0.12, CHEST, pale)]
    humanoid(m, plume, plume, deep, arm=(0.115, 0.09, 0.07), leg=(0.16, 0.1, 0.06), torso=(0.29, 0.25, 0.2), waist=(0.2, 0.17), fore=deep, shin=beak, tris=820, extra=extra)
    m.blob([ball(hd + (0, 0.17, 0), (0.155, 0.16, 0.18), HEAD, plume), ball(hd + (0, 0.13, 0.08), (0.12, 0.11, 0.11), HEAD, pale)], plume, HEAD, k=0.04, voxel=0.016, tris=260)
    m.solid(move(horn([(0, 0, 0), (0, 0.01, 0.17), (0, -0.05, 0.3), (0, -0.14, 0.34)], 0.085, 7), hd + (0, 0.13, 0.13)), beak, HEAD, angle=50)
    m.solid(move(horn([(0, 0, 0), (0, -0.02, 0.1), (0, -0.05, 0.18)], 0.05, 6), hd + (0, 0.06, 0.13)), dark(beak, 0.2), HEAD, angle=50)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.03), (0.04, 0), (0, 0.03)], 6), hd + (0.1 * side, 0.21, 0.12)), bolt, HEAD, glow=1.0)
        m.solid(blade([hd + (0.05 * side, 0.27, 0.17), hd + (0.13 * side, 0.27, 0.1), hd + (0.22 * side, 0.34, -0.04)], [0.02, 0.035, 0.0], None, 0.03, (0, 1, 0.4)), deep, HEAD, angle=40)
    for i in range(7):                                       # a crest like a crown of lightning
        a = (i - 3) * 20
        tall = 0.52 - 0.05 * abs(i - 3)
        m.solid(move(blade([(0, 0, 0), (0.03, tall * 0.4, -0.04), (-0.02, tall * 0.55, -0.06), (0.03, tall, -0.16)], [0.03, 0.055, 0.045, 0.0], None, 0.02, (0, 0, 1)), hd + (0.03 * (i - 3), 0.3 - 0.008 * (i - 3) ** 2, -0.03), turn(-16, 0, -a)), bolt if i % 2 == 0 else plume, HEAD, angle=30, glow=0.7 if i % 2 == 0 else 0.0)
    root = c + (-0.12, 0.17, -0.17)
    for row, (n, size, tone, tip) in enumerate(((7, 1.55, deep, bolt), (6, 1.0, plume, pale), (4, 0.6, pale, plume))):
        for i in range(n):
            a = math.radians(74 - (128.0 / (n - 1)) * i)
            d = np.array((-math.cos(a) - 0.15, math.sin(a), -0.22 + 0.06 * row))
            d /= np.linalg.norm(d)
            long = size * (1.0 - 0.055 * i)
            p = root + np.array((-0.1 * row, 0, 0.03 * row))
            m.both(blade([p, p + d * long * 0.5 + (0, 0.07, 0), p + d * long], [0.06, 0.17 * size / 1.2, 0.0], None, 0.022, (0, 0, 1)), lambda v, q=p, L_=long, A=tone, B=tip: mix(np.tile(A, (len(v), 1)), np.tile(B, (len(v), 1)), ease(0.6, 1.0, np.linalg.norm(v - q, axis=1) / L_)[:, None]), R_WING, L_WING, angle=60, glow=0.1 if row == 0 else 0.0)
    for i in range(5):                                       # a long tail
        x = (i - 2) * 0.1
        p = h + (x, 0.0, -0.12)
        m.solid(blade([p, p + (x * 1.5, -0.2, -0.4), p + (x * 3, -0.5, -0.8), p + (x * 4.5, -0.62, -1.2 + 0.1 * abs(i - 2))], [0.04, 0.08, 0.1, 0.0], None, 0.02, (0, 1, 0.5)), (plume, bolt, deep, bolt, plume)[i], TAIL, angle=60, glow=0.4 if i in (1, 3) else 0.0)
    for part in (R_ARM, L_ARM):
        side = -1 if part == R_ARM else 1
        for n in range(4):
            p = m.at[part] + (0.04 * side, 0.1 - 0.05 * n, 0)
            m.solid(blade([p, p + (0.16 * side, 0.02, 0.02), p + (0.26 * side, -0.16, 0.02)], [0.09, 0.12, 0.0], None, 0.05, (0, 0, 1)), (pale, plume)[n % 2], part, angle=45)
        fo = R_FORE if side < 0 else L_FORE
        m.solid(move(lathe([(0.085, -0.12), (0.125, 0.08)], 8), m.at[fo] + (0, -0.15, 0)), GILT, fo, angle=30)
    m.solid(move(lathe([(0.22, -0.05), (0.25, 0), (0.22, 0.05)], 12, (1, 0.84)), h + (0, 0.08, 0)), GILT, HIPS)
    m.solid(move(lathe([(0, 0.06), (0.07, 0.04), (0.1, 0)], 7), c + (0, 0.1, 0.2), ALONG_Z), bolt, CHEST, glow=1.0)
    flap(m, deep, 0, 0.19, 0.3, h[1] + 0.03, 0.34, 0.1, 2, 0.05, GILT)
    for side, *_, foot in SIDES:                             # talons
        for x in (-0.07, 0, 0.07):
            m.solid(move(horn([(0, 0, 0), (x * 0.6, 0.02, 0.14), (x, -0.05, 0.28)], 0.045, 5), m.at[foot] + (x * 0.4, 0, 0.02)), beak, foot, angle=50)
        m.solid(move(horn([(0, 0, 0), (0, 0.02, -0.1), (0, -0.05, -0.18)], 0.04, 5), m.at[foot]), beak, foot)
    fists(m, beak, 0.08, 60)
    j = m.at[R_HAND]                                         # a spear of lightning
    m.solid(tube([j + (0, 0, -0.7), j + (0, 0, 0.9)], 0.032, 6), GILT, R_HAND)
    spine = [j + (0, y, z) for y, z in ((0, 0.86), (0.09, 1.08), (-0.05, 1.18), (0.06, 1.4), (-0.03, 1.5), (0.0, 1.9))]
    m.solid(blade(spine, [0.05, 0.1, 0.08, 0.09, 0.06, 0.0], None, 0.035), bolt, R_HAND, angle=20, glow=1.0)
    for w in (-1, 1):
        m.solid(blade([j + (0, 0.02 * w, 0.86), j + (0, 0.2 * w, 0.96), j + (0, 0.26 * w, 1.16)], [0.04, 0.055, 0.0], None, 0.03), GILT, R_HAND, angle=25)
    return m.finish()


def king_deep():
    """Derinlik Anası: she wears the sea floor; her skirt is arms."""
    m = Model("king_deep", rig(hip=1.0, spine=0.18, chest=0.27, head=0.29, shoulder=0.28, upper=0.31, fore=0.3, leg=0.13, thigh=0.46, shin=0.42, lean=0.05))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    skin, deep, glow_, pearl = col("5fb8b0"), col("1f4a6a"), col("7affe4"), col("f4eee4")
    p = [ball(c + (0, 0.05, 0), (0.22, 0.19, 0.14), CHEST, skin), ball(s + (0, 0.03, 0), (0.14, 0.18, 0.11), SPINE, skin), ball(h + (0, 0, 0), (0.21, 0.16, 0.17), HIPS, deep), ball(c + (0.085, 0.03, 0.1), (0.09, 0.085, 0.07), CHEST, deep), ball(c + (-0.085, 0.03, 0.1), (0.09, 0.085, 0.07), CHEST, deep)]
    for side, a, f, hand, *_ in SIDES:
        p += [cap(m.at[a], m.at[f], 0.075, 0.062, a, skin), cap(m.at[f], m.at[hand], 0.062, 0.05, f, skin), cap(c + (0.06 * side, 0.14, 0), m.at[a], 0.07, 0.078, CHEST, skin)]
    m.blob(p, skin, CHEST, k=0.05, voxel=0.018, tris=720)
    face(m, skin, 1.05, glow_, deep, 300, deep)
    # Eight arms under her, the front ones curl up.
    for i in range(9):
        a = math.tau * (i + 0.5) / 9
        sway = 0.25 * math.sin(i * 2.3)
        d, e = np.array((math.sin(a), 0, math.cos(a))), np.array((math.cos(a), 0, -math.sin(a)))
        pts = [h + d * 0.1 + (0, -0.05, 0), h + d * 0.26 + (0, -0.35, 0), np.array((0, 0.28, 0)) + d * 0.46 + e * sway * 0.5, np.array((0, 0.08, 0)) + d * 0.8 + e * sway, np.array((0, 0.14, 0)) + d * 1.08 + e * sway * 1.9, np.array((0, 0.34, 0)) + d * 1.16 + e * sway * 2.6]
        bone = L_LEG if d[0] > 0.1 else R_LEG if d[0] < -0.1 else HIPS
        m.solid(tube(pts, [0.15, 0.14, 0.12, 0.09, 0.055, 0.0], 8), lambda v, D=d: np.where(((v @ D) * 0 + np.sin(v[:, 1] * 9)) > 0.86, 1, 0)[:, None] * 0.0 + mix(np.tile(deep, (len(v), 1)), np.tile(skin, (len(v), 1)), np.clip(np.hypot(v[:, 0], v[:, 2]) / 1.1, 0, 1)[:, None]), bone, angle=70)
        for q in range(2, 5):
            o = np.array(pts[q])
            m.solid(move(lathe([(0, 0.02), (0.035, 0.015), (0.045, 0)], 6), o + d * 0.02 + (0, (0.12, 0.09, 0.055)[q - 2] * 0.95, 0)), col("e8b0a8"), bone, ao=False)
    robe(m, deep, h[1] + 0.1, 0.42, 0.19, 0.44, folds=7, depth=0.1, seg=28, rows=5, hem=glow_, ragged=0.14, hold=0.6, seed=9)
    # Hair of weed, a crown of coral, an angler's light.
    for i in range(13):
        a = math.radians(70 + 220 * i / 12)
        p0 = hd + (0.13 * math.sin(a), 0.3, 0.13 * math.cos(a))
        m.solid(tube([p0, p0 + (0.13 * math.sin(a), -0.1, 0.13 * math.cos(a) - 0.04), p0 + (0.2 * math.sin(a), -0.42, 0.18 * math.cos(a) - 0.08), p0 + (0.14 * math.sin(a), -0.76 - 0.06 * (i % 3), 0.2 * math.cos(a) - 0.1)], [0.06, 0.06, 0.045, 0.0], 6), mix(deep, WEED, 0.5 * (i % 3)), HEAD if i % 2 else CHEST, angle=70)
    for i in range(7):
        a = math.radians((i - 3) * 30)
        r = turn(0, 0, -math.degrees(a) * 0.7)
        tall = 0.44 - 0.05 * abs(i - 3)
        b = hd + (0.17 * math.sin(a), 0.33 + 0.02 * math.cos(a), 0.02)
        for w in (-1, 1):
            m.solid(move(tube([(0, 0, 0), (0.02 * w, tall * 0.5, 0), (0.08 * w, tall * 0.8, 0), (0.06 * w, tall, 0.02)], [0.034, 0.03, 0.022, 0.008], 5), b, r), (CORAL, col("f4a06a"))[i % 2], HEAD, angle=60)
    m.solid(tube([hd + (0, 0.34, 0.1), hd + (0, 0.78, 0.2), hd + (0, 0.84, 0.42)], [0.025, 0.016, 0.012], 5), deep, HEAD)
    m.solid(move(lathe([(0, -0.08), (0.075, 0), (0, 0.08)], 9), hd + (0, 0.79, 0.46)), col("fff4a0"), HEAD, glow=1.0)
    for part in (R_ARM, L_ARM):                              # shells on her shoulders
        side = -1 if part == R_ARM else 1
        for q in range(5):
            m.solid(move(blade([(0, 0.02, -0.02), (0, 0.13, 0.1), (0, 0.06, 0.24)], [0.03, 0.07, 0.05], None, 0.04, (0, 1, 0)), m.at[part] + (0.03 * side, 0.03, -0.02), turn(0, 90 * side + 30 * (q - 2))), (pearl, col("e8a8a0"))[q % 2], part, angle=45)
    for i in range(9):
        a = math.radians(-64 + 16 * i)
        m.solid(move(lathe([(0, -0.03), (0.032, 0), (0, 0.03)], 7), c + (0.17 * math.sin(a), 0.15 - 0.06 * math.cos(a), 0.14 * math.cos(a) - 0.0)), pearl, CHEST, glow=0.15)
    m.solid(sheet(cloak(0.5, 1.2, c[1] + 0.16, 0.12, -0.17, -0.7, rows=8, cols=11, folds=4, depth=0.07, ragged=0.24, seed=6), 0.03), lambda v: mix(np.tile(dark(deep, 0.2), (len(v), 1)), np.tile(glow_, (len(v), 1)), np.clip((0.55 - v[:, 1]) / 0.8, 0, 0.6)[:, None]), CHEST, angle=60, weights=cape_weights(m))
    fists(m, skin, 0.066, 50)
    staff(m, R_HAND, -0.75, 1.0, 0.036, col("c8a04a"))       # a trident
    j = m.at[R_HAND] + (0, 0, 1.0)
    m.solid(tube(arc3(j + (0, -0.24, 0.16), j + (0, 0.24, 0.16), (0, 0, -0.16), 7), [0.03, 0.04, 0.045, 0.05, 0.045, 0.04, 0.03], 6), GOLD, R_HAND, angle=60)
    for y, z in ((-0.24, 0.5), (0, 0.66), (0.24, 0.5)):
        m.solid(blade([j + (0, y, 0.1 if y else 0.0), j + (0, y, z * 0.7), j + (0, y, z)], [0.028, 0.05, 0.0], None, 0.03), lambda v: np.where((v[:, 2] > j[2] + 0.3)[:, None], glow_, GOLD), R_HAND, angle=25, glow=0.35)
    return m.finish()


def king_root():
    """Köklerin Kraliçesi: bark, antlers, a gown of roots and moss."""
    m = Model("king_root", rig(hip=1.0, spine=0.18, chest=0.28, head=0.3, shoulder=0.29, upper=0.33, fore=0.33, leg=0.13, thigh=0.46, shin=0.42, lean=0.04))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    wood, pale, moss, light_ = col("7a5838"), col("d8b88a"), col("5a9a3e"), col("c89aff")
    p = [ball(c + (0, 0.04, 0), (0.21, 0.2, 0.14), CHEST, wood), ball(s, (0.12, 0.2, 0.1), SPINE, wood), ball(h, (0.18, 0.15, 0.15), HIPS, wood)]
    for side, a, f, hand, *_ in SIDES:
        p += [cap(m.at[a], m.at[f], 0.075, 0.055, a, wood), cap(m.at[f], m.at[hand], 0.06, 0.05, f, wood), cap(c + (0.06 * side, 0.14, 0), m.at[a], 0.07, 0.08, CHEST, wood)]
    m.blob(p, wood, CHEST, k=0.05, voxel=0.018, tris=620)
    face(m, pale, 1.1, col("9aff6a"), wood, 300, col("7a3a4a"))
    for i in range(14):                                      # the gown: roots from waist to floor
        a = math.tau * i / 14
        d, e = np.array((math.sin(a), 0, math.cos(a))), np.array((math.cos(a), 0, -math.sin(a)))
        w = 0.1 * math.sin(i * 2.1)
        r1 = 0.62 + 0.1 * (i % 3)
        pts = [h + d * 0.13 + (0, 0.1, 0), h + d * 0.3 + (0, -0.28, 0) + e * w, np.array((0, 0.34, 0)) + d * 0.46 - e * w, np.array((0, 0.08, 0)) + d * r1 + e * w, np.array((0, 0.0, 0)) + d * (r1 + 0.26) + e * w * 3]
        m.solid(tube(pts, [0.07, 0.085, 0.085, 0.07, 0.0], 6), wood * (0.8 + 0.12 * (i % 4)), HIPS, angle=60, weights=skirt_weights(m, 0.6))
    robe(m, moss, h[1] + 0.12, 0.5, 0.17, 0.42, folds=8, depth=0.14, seg=30, rows=5, hem=light(moss, 0.3), ragged=0.24, hold=0.6, seed=12)
    rng = np.random.default_rng(7)
    for i in range(26):                                      # a collar and mantle of leaves
        a = math.radians(-120 + 240 * i / 25)
        q = c + (0.24 * math.sin(a), 0.17, -0.02 - 0.17 * math.cos(a))
        out_ = np.array((math.sin(a), 0, -math.cos(a)))
        m.solid(blade([q, q + out_ * 0.1 + (0, 0.16, 0), q + out_ * 0.24 + (0, 0.3 + 0.12 * (i % 2), 0)], [0.04, 0.085, 0.0], None, 0.018, np.cross(out_, (0, 1, 0))), mix(moss, col("d8d85a"), 0.6 * rng.uniform()), CHEST, angle=60)
    for s_, pts in ((1, ((-0.09, 0.3, 0), (-0.24, 0.52, -0.06), (-0.42, 0.68, 0.0), (-0.46, 0.98, 0.06))), (1, ((-0.22, 0.5, -0.06), (-0.2, 0.74, -0.04), (-0.28, 0.98, 0.02))), (1, ((-0.4, 0.66, 0), (-0.62, 0.72, 0.1), (-0.72, 0.88, 0.14)))):
        m.both(horn([hd + q for q in pts], 0.06 if len(pts) == 4 else 0.04, 6), pale, HEAD, HEAD, angle=60)
    for i in range(5):                                       # flowers of light in the antlers
        q = hd + np.array(((-0.46, 0.98, 0.06), (0.46, 0.98, 0.06), (-0.28, 0.98, 0.02), (0.28, 0.98, 0.02), (0.0, 0.42, 0.06))[i])
        for w in range(5):
            m.solid(move(blade([(0, 0, 0.01), (0, 0.04, 0.06), (0, 0.05, 0.12)], [0.015, 0.045, 0.0], None, 0.012, (0, 1, 0)), q, turn(0, 72 * w)), light_, HEAD, glow=0.6, angle=60, ao=False)
        m.solid(move(lathe([(0, -0.03), (0.035, 0.02), (0, 0.06)], 6), q), col("fff0a0"), HEAD, glow=1.0)
    for i in range(11):                                      # long hair of hanging moss
        a = math.radians(75 + 210 * i / 10)
        q = hd + (0.13 * math.sin(a), 0.28, 0.13 * math.cos(a))
        m.solid(blade([q, q + (0.07 * math.sin(a), -0.2, 0.1 * math.cos(a)), q + (0.08 * math.sin(a), -0.52, 0.14 * math.cos(a) - 0.04), q + (0.05 * math.sin(a), -0.9 + 0.1 * (i % 3), 0.18 * math.cos(a) - 0.06)], [0.05, 0.065, 0.05, 0.0], None, 0.02, (math.sin(a), 0, math.cos(a))), mix(moss, col("2f5a3a"), 0.4 * (i % 3)), HEAD if i % 2 else CHEST, angle=70)
    for part, tone in ((R_ARM, VIOLET), (L_ARM, AZURE)):
        side = -1 if part == R_ARM else 1
        m.blob([ball(m.at[part] + (0.03 * side, 0.06, 0), (0.15, 0.09, 0.14))], moss, part, k=0.03, voxel=0.025, tris=60)
        shroomlet(m, m.at[part] + (0.06 * side, 0.12, 0.02), 0.14, 0.14, tone, part, 0.6)
        shroomlet(m, m.at[part] + (0.0, 0.12, -0.08), 0.1, 0.09, tone, part, 0.6)
        ha = R_HAND if side < 0 else L_HAND
        for i in range(4):
            m.solid(move(horn([(0, 0, 0), (0, -0.07, 0.06), (0, -0.2, 0.08)], 0.024, 5), m.at[ha] + (0.035 * (i - 1.5), -0.02, 0.02)), wood, ha)
    m.solid(move(lathe([(0, 0.07), (0.07, 0.05), (0.1, 0)], 8), c + (0, 0.04, 0.13), ALONG_Z), col("9aff6a"), CHEST, glow=1.0)
    fists(m, wood, 0.065, 50)
    j = m.at[R_HAND]                                         # a living staff, its crook closed around a seed
    m.solid(tube([j + (0, 0.02, -0.8), j + (0, -0.02, -0.3), j + (0, 0.02, 0.3), j + (0, -0.01, 0.9)], [0.03, 0.042, 0.042, 0.05], 7), wood, R_HAND, angle=60)
    for w in range(4):
        r = turn(0, 0, 90 * w + 20)
        m.solid(move(horn([(0, 0.0, 0), (0, 0.17, 0.14), (0, 0.2, 0.34), (0, 0.04, 0.52)], 0.045, 6), j + (0, -0.01, 0.88), r), wood, R_HAND, angle=60)
    m.solid(move(lathe([(0, -0.16), (0.12, 0), (0, 0.2)], 8), j + (0, 0, 1.16), ALONG_Z), light_, R_HAND, glow=1.0, angle=50)
    return m.finish()


def king_gear():
    """Çarkların Efendisi: a walking clock tower with hammers for hands."""
    m = Model("king_gear", rig(hip=0.82, spine=0.2, chest=0.32, head=0.27, shoulder=0.48, lift=0.12, upper=0.36, fore=0.36, leg=0.2, thigh=0.37, shin=0.33, lean=0.1))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    brass, copper, steel, fire = col("d8a04a"), COPPER, col("5a6070"), col("ff9a2a")
    m.solid(move(lathe([(0.3, -0.34), (0.44, -0.18), (0.48, 0.08), (0.36, 0.28), (0.16, 0.34), (0, 0.34)], 16, (1, 0.8)), c + (0, 0.04, -0.02)), brass, CHEST, angle=35)
    for y, r in ((-0.2, 0.445), (0.2, 0.42)):
        m.solid(move(lathe([(r, -0.03), (r + 0.03, 0), (r, 0.03)], 16, (1, 0.8)), c + (0, 0.04 + y, -0.02)), steel, CHEST, angle=40)
    at = c + (0, 0.04, 0.37)                                  # a clock where the heart should be
    R = ALONG_Z
    m.solid(move(lathe([(0.3, -0.06), (0.31, 0.02), (0.26, 0.05), (0.25, 0.02), (0, 0.02)], 20), at, R), lambda v: np.where((np.hypot(v[:, 0] - at[0], v[:, 1] - at[1]) > 0.255)[:, None], steel, col("fff0cc")), CHEST, angle=30, glow=0.3)
    for i in range(12):
        t = turn(0, 30 * i)
        m.solid(move(chunk((0.02, 0.01, 0.05), 0), at + R @ t @ np.array((0, 0.03, 0.21)), R @ t), SOOT, CHEST, ao=False)
    for a, long, w in ((215, 0.13, 0.022), (-22, 0.2, 0.015)):
        m.solid(move(blade([(0, 0, -0.03), (0, 0, long * 0.7), (0, 0, long)], [w * 0.6, w, 0.0], None, 0.012, (0, 1, 0)), at + (0, 0, 0.04), R @ turn(0, a)), SOOT, CHEST, ao=False)
    for s_ in (-1, 1):                                       # chimneys and two great wheels on his back
        m.solid(tube([c + (0.26 * s_, 0.2, -0.24), c + (0.3 * s_, 0.5, -0.34), c + (0.3 * s_, 0.82, -0.34)], [0.1, 0.095, 0.11], 10), steel, CHEST, angle=40)
        m.solid(move(lathe([(0.11, -0.05), (0.14, 0), (0.11, 0.05)], 10), c + (0.3 * s_, 0.8, -0.34)), copper, CHEST)
        m.solid(move(lathe([(0.1, 0), (0, 0.02)], 9), c + (0.3 * s_, 0.82, -0.34)), fire, CHEST, glow=1.0)
    gear(m, c + (0, 0.14, -0.46), 0.6, 0.1, 16, copper, turn(84), spokes=6, bone=CHEST)
    gear(m, c + (0.3, -0.16, -0.42), 0.32, 0.09, 10, brass, turn(84), spokes=4, bone=CHEST)
    m.solid(move(lathe([(0.2, -0.16), (0.24, 0), (0.2, 0.14)], 10, (1, 0.86)), s), steel, SPINE, angle=40)
    m.solid(move(lathe([(0.24, -0.14), (0.33, -0.04), (0.3, 0.1)], 14, (1, 0.84)), h), brass, HIPS, angle=40)
    m.solid(move(lathe([(0, 0.06), (0.1, 0.05), (0.13, 0)], 10), h + (0, 0, 0.27), ALONG_Z), copper, HIPS, angle=40)
    # A helm like a furnace door under a crown of spanners.
    m.solid(move(lathe([(0.15, -0.08), (0.2, 0.02), (0.2, 0.2), (0.13, 0.3), (0, 0.33)], 12), hd + (0, 0.0, 0.02)), steel, HEAD, angle=35)
    m.solid(move(chunk((0.28, 0.17, 0.05), 0.02), hd + (0, 0.1, 0.19)), SOOT, HEAD)
    for x in (-0.09, -0.03, 0.03, 0.09):
        m.solid(move(chunk((0.032, 0.13, 0.03), 0.004), hd + (x, 0.09, 0.212)), fire, HEAD, glow=1.0)
    for s_ in (-1, 1):
        m.solid(move(chunk((0.085, 0.032, 0.03), 0.004), hd + (0.06 * s_, 0.205, 0.2), turn(0, 0, 14 * s_)), col("ffe06a"), HEAD, glow=1.0)
    m.solid(move(lathe([(0.19, -0.03), (0.215, 0.03)], 12), hd + (0, 0.28, 0.02)), GOLD, HEAD)
    for i in range(8):
        r = turn(0, 45 * i)
        m.solid(move(chunk((0.07, 0.2 if i % 2 == 0 else 0.12, 0.035), 0.008), hd + (0, 0.36, 0.02) + r @ np.array((0, 0, 0.2)), r), GOLD, HEAD, angle=25)
    for i, (side, a, f, hand, l, sh, foot) in enumerate(SIDES):
        m.solid(move(lathe([(0, -0.17), (0.15, -0.08), (0.17, 0.03), (0, 0.16)], 11), m.at[a]), steel, a, angle=50)
        m.solid(move(lathe([(0.29, -0.1), (0.28, 0.04), (0.18, 0.16), (0, 0.2)], 12), m.at[a] + (0.07 * side, 0.07, 0), turn(0, 0, -18 * side)), brass, a, angle=40)
        gear(m, m.at[a] + (0.24 * side, 0.06, 0), 0.2, 0.05, 10, copper, turn(0, 0, 76 * side), spokes=4, bone=a)
        m.solid(tube([m.at[a], m.at[f]], [0.1, 0.09], 9), steel, a, angle=50)
        for w in (-1, 1):
            m.solid(tube([m.at[a] + (0, -0.06, 0.1 * w), m.at[f] + (0, 0.02, 0.1 * w)], 0.03, 6), copper, a)
        m.solid(move(lathe([(0, -0.12), (0.12, 0), (0, 0.12)], 9), m.at[f]), copper, f, angle=50)
        m.solid(move(lathe([(0.1, 0.04), (0.17, -0.08), (0.19, -0.28), (0.14, -0.34)], 12), m.at[f]), brass, f, angle=40)
        j = m.at[hand]
        if side < 0:                                         # the right hand is a hammer
            m.solid(move(chunk((0.34, 0.34, 0.62), 0.05), j + (0, -0.08, 0.1)), steel, hand, angle=25)
            for z in (-0.19, 0.39):
                m.solid(move(chunk((0.4, 0.4, 0.09), 0.03), j + (0, -0.08, z)), copper, hand, angle=25)
        else:                                                # the left a claw
            m.solid(move(lathe([(0, -0.14), (0.15, -0.05), (0.16, 0.06), (0, 0.12)], 10), j + (0, -0.02, 0)), copper, hand, angle=40)
            for q in range(3):
                t = turn(0, 120 * q)
                m.solid(tube([j + t @ np.array((0, -0.08, 0.1)), j + t @ np.array((0, -0.2, 0.2)), j + t @ np.array((0, -0.4, 0.1))], [0.055, 0.05, 0.015], 6), steel, hand, angle=40)
        m.solid(tube([m.at[l], m.at[sh]], [0.13, 0.11], 9), steel, l, angle=50)
        m.solid(move(lathe([(0, -0.14), (0.14, 0), (0, 0.14)], 9), m.at[sh]), copper, sh, angle=50)
        m.solid(move(lathe([(0.1, 0.0), (0.18, -0.1), (0.2, -0.3), (0.16, -0.34)], 11), m.at[sh]), brass, sh, angle=40)
        m.solid(move(chunk((0.36, 0.16, 0.48), 0.04, 0.9), m.at[foot] + (0, 0.0, 0.07)), steel, foot, angle=25)
        m.solid(move(chunk((0.38, 0.07, 0.14), 0.02), m.at[foot] + (0, 0.0, 0.28)), copper, foot, angle=25)
    return m.finish(shade=0.75, tint=(0.76, 0.62, 0.6))


def king_blood():
    """Kan Kontesi: she never went home from the ball."""
    m = Model("king_blood", rig(hip=1.0, spine=0.17, chest=0.26, head=0.29, shoulder=0.25, upper=0.29, fore=0.28, leg=0.12, thigh=0.46, shin=0.43, lean=0.04))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    skin, wine, black, silver = col("f0dcd8"), col("a01a34"), col("2a1a26"), col("d8d4e4")
    p = [ball(c + (0, 0.03, 0), (0.19, 0.17, 0.13), CHEST, wine), ball(s + (0, 0.02, 0), (0.115, 0.17, 0.1), SPINE, wine), ball(h, (0.18, 0.15, 0.15), HIPS, wine), ball(c + (0.075, 0.03, 0.09), (0.085, 0.08, 0.07), CHEST, wine), ball(c + (-0.075, 0.03, 0.09), (0.085, 0.08, 0.07), CHEST, wine), ball(c + (0, 0.17, 0.0), (0.14, 0.07, 0.09), CHEST, skin)]
    for side, a, f, hand, *_ in SIDES:
        p += [cap(m.at[a], m.at[f], 0.062, 0.05, a, skin), cap(m.at[f], m.at[hand], 0.056, 0.045, f, black), cap(c + (0.06 * side, 0.15, 0), m.at[a], 0.06, 0.065, CHEST, skin)]
    for side, *_, l, sh, foot in SIDES:
        p += [cap(m.at[l], m.at[sh], 0.1, 0.075, l, black), cap(m.at[sh], m.at[foot], 0.072, 0.05, sh, black)]
    m.blob(p, wine, CHEST, k=0.045, voxel=0.018, tris=880)
    face(m, skin, 1.05, col("ff3a4a"), black, 320, col("a01a34"))
    for s_ in (-1, 1):
        m.solid(move(horn([(0, 0, 0), (0, -0.02, 0.004), (0, -0.045, 0)], 0.01, 4), hd + (0.022 * s_, 0.045, 0.168)), col("ffffff"), HEAD)
    # A gown with two layers, open in front; the train drags behind her.
    robe(m, wine, h[1] + 0.1, 0.03, 0.15, 0.7, folds=10, depth=0.12, seg=40, rows=7, hem=silver, ragged=0.03, hold=0.55, flare=1.5)
    robe(m, black, h[1] + 0.12, 0.46, 0.165, 0.5, folds=8, depth=0.13, seg=32, rows=5, hem=wine, ragged=0.12, hold=0.55, seed=4)
    m.solid(move(lathe([(0.13, -0.05), (0.155, 0), (0.13, 0.05)], 12, (1, 0.85)), s + (0, -0.06, 0)), silver, SPINE)
    # Hair piled high, a thin crown, a collar like the petals of a rose.
    hair = col("f4f0f6")
    m.blob([ball(hd + (0, 0.25, -0.06), (0.17, 0.15, 0.17)), ball(hd + (0, 0.42, -0.1), (0.13, 0.13, 0.13)), ball(hd + (0, 0.56, -0.08), (0.08, 0.08, 0.08)), ball(hd + (0.13, 0.16, -0.06), (0.06, 0.14, 0.1)), ball(hd + (-0.13, 0.16, -0.06), (0.06, 0.14, 0.1))], hair, HEAD, k=0.05, voxel=0.018, tris=300)
    for s_ in (-1, 1):
        q = hd + (0.13 * s_, 0.1, 0.02)
        m.solid(tube([q, q + (0.06 * s_, -0.14, 0.04), q + (0.0, -0.28, 0.05), q + (0.05 * s_, -0.42, 0.04)], [0.045, 0.04, 0.03, 0.0], 6), hair, HEAD, angle=70)
    m.solid(move(lathe([(0.165, -0.015), (0.175, 0.03)], 14, (1, 1.02)), hd + (0, 0.31, 0.0), turn(-12)), silver, HEAD)
    for i in range(7):
        r = turn(0, (i - 3) * 26)
        m.solid(move(blade([(0, 0, 0), (0, 0.06, 0), (0, 0.2 - 0.03 * abs(i - 3), 0)], [0.024, 0.02, 0.0], None, 0.014, (0, 0, 1)), hd + (0, 0.33, 0.02) + r @ np.array((0, 0, 0.165)), r), silver, HEAD, angle=20)
        m.solid(move(lathe([(0, -0.022), (0.02, 0), (0, 0.022)], 5), hd + (0, 0.335, 0.02) + r @ np.array((0, 0, 0.18))), col("ff2a4a"), HEAD, glow=0.9)
    for i in range(11):
        a = math.radians(-125 + 25 * i)
        q = c + (0.15 * math.sin(a), 0.17, -0.02 - 0.12 * math.cos(a))
        o = np.array((math.sin(a), 0, -math.cos(a)))
        m.solid(blade([q, q + o * 0.14 + (0, 0.14, 0), q + o * 0.3 + (0, 0.38 - 0.02 * abs(i - 5), 0)], [0.06, 0.12, 0.03], None, 0.018, np.cross(o, (0, 1, 0))), (wine, col("d83a54"))[i % 2], CHEST, angle=60)
    bat_wing(m, c + (-0.12, 0.17, -0.17), 1.2, black, col("8a1a30"), (R_WING, L_WING))
    m.solid(sheet(cloak(0.4, 1.3, c[1] + 0.12, 0.04, -0.15, -0.95, rows=9, cols=13, folds=5, depth=0.07, ragged=0.1, seed=3), 0.025), lambda v: np.outer(0.75 + 0.3 * np.sin(v[:, 0] * 15), black), CHEST, angle=60, weights=cape_weights(m))
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.055, -0.04), (0.075, 0.0), (0.055, 0.04)], 9), m.at[a] + (0, -0.02, 0)), silver, a)
    fists(m, black, 0.055, 50)
    feet(m, black, 0.055, 0.2, 50)
    j = m.at[R_HAND]                                         # a long thin sword in a basket of thorns, and blood that follows it
    m.solid(blade([j + (0, 0, 0.2 + 0.28 * i) for i in range(6)], [0.035, 0.038, 0.034, 0.03, 0.024, 0.0], None, 0.026), silver, R_HAND, angle=20, glow=0.1)
    m.solid(tube([j + (0.05 * math.sin(t), 0.05 * math.cos(t), 0.3 + 0.11 * t) for t in np.linspace(0, 11, 24)], [0.018] * 23 + [0.0], 5), col("ff2a4a"), R_HAND, glow=0.7, angle=60)
    for i in range(5):
        r = turn(0, 0, 72 * i)
        m.solid(move(tube([(0, 0.02, -0.06), (0, 0.11, 0.03), (0, 0.04, 0.19)], 0.014, 5), j, r), silver, R_HAND, angle=60)
    m.solid(move(lathe([(0, -0.04), (0.04, 0), (0, 0.04)], 6), j + (0, 0, -0.13)), col("ff2a4a"), R_HAND, glow=0.9)
    return m.finish()


ALL = [king_storm, king_deep, king_root, king_gear, king_blood]


# --- what stands on their floors ------------------------------------------------------------------

def rite_pillar():
    """Something to hide behind: a broad standing stone with a lit rune."""
    m = Model("rite_pillar")
    stone, lit = col("b9b6c4"), col("6af0dc")
    m.solid(move(chunk((3.1, 0.34, 3.1), 0.1, 0.94), (0, 0.17, 0)), dark(stone, 0.25), 0, angle=25)
    m.solid(move(chunk((2.5, 0.3, 2.5), 0.08, 0.95), (0, 0.48, 0)), dark(stone, 0.1), 0, angle=25)
    m.solid(move(lathe([(1.0, -1.55), (1.06, -1.2), (0.94, 1.0), (1.0, 1.35)], 8), (0, 2.1, 0)), stone, 0, angle=25)
    for y, r in ((0.95, 1.16), (3.1, 1.12)):
        m.solid(move(lathe([(r - 0.1, -0.12), (r, 0), (r - 0.1, 0.12)], 8), (0, y, 0)), GILT, 0, angle=30)
    m.solid(move(chunk((2.2, 0.3, 2.2), 0.09, 0.85), (0, 3.62, 0)), dark(stone, 0.12), 0, angle=25)
    m.solid(move(lathe([(0, -0.45), (0.42, 0), (0, 0.6)], 5), (0, 4.35, 0)), lit, 0, glow=1.0, angle=20)
    for i in range(4):
        r = turn(0, 90 * i + 45)
        m.solid(move(chunk((0.16, 1.1, 0.06), 0.02), r @ np.array((0, 2.0, 0.97)), r), lit, 0, glow=0.9)
        m.solid(move(chunk((0.5, 0.14, 0.06), 0.02), r @ np.array((0, 2.25, 0.98)), r), lit, 0, glow=0.9)
    return m.finish(reach=1.0)


def rite_stone():
    """One of the numbered stones: step on it and it sinks."""
    m = Model("rite_stone")
    stone = col("a8a4b4")
    m.solid(move(lathe([(1.8, -0.1), (1.8, 0.05), (1.62, 0.16), (1.2, 0.16), (1.12, 0.1), (0, 0.1)], 24), (0, 0.02, 0)), stone, 0, angle=25)
    m.solid(move(ring_mesh(1.4, 0.05, 24), (0, 0.19, 0)), GILT, 0, angle=30)
    return m.finish(reach=0.5)


def sawblade():
    """Rolls over the floor of the clock fortress, flat, and does not stop for anybody."""
    m = Model("sawblade")
    steel = col("b4bccb")
    n = 18
    v, f = [], []
    for y in (-0.07, 0.07):
        for i in range(n):
            a = math.tau * i / n
            v.append((math.sin(a) * 1.3, y, math.cos(a) * 1.3))
            v.append((math.sin(a + 0.27) * 1.72, y * 0.3, math.cos(a + 0.27) * 1.72))
        v.append((0, y, 0))
    q = 2 * n + 1
    for i in range(2 * n):
        j = (i + 1) % (2 * n)
        f += [(j, i, 2 * n), (q + i, q + j, q + 2 * n), (i, j, q + j, q + i)]
    m.solid(move((np.array(v, float), f), (0, 0.55, 0)), steel, 0, angle=20)
    gear(m, (0, 0.66, 0), 0.78, 0.14, 10, COPPER, spokes=5)
    m.solid(move(lathe([(0.3, 0), (0.24, 0.2), (0, 0.26)], 10), (0, 0.66, 0)), GILT, 0, angle=35)
    return m.finish(reach=0.5)


ALL += [rite_pillar, rite_stone, sawblade]


# --- what comes out of the edge at the two who never leave their seat -------------------------------

def _limb(name, tone, belly, dots, thorny):
    """24 m long, lying along +Z, its root at the origin. BossView raises it and lets it fall."""
    m = Model(name)
    n = 15
    pts = [(0.55 * math.sin(i * 0.75) * i / n, 0.75 - 0.5 * i / n + 0.25 * math.sin(i * 1.1), 24.0 * i / (n - 1)) for i in range(n)]
    rad = [1.15 * (1 - (i / (n - 1)) ** 1.35) + 0.07 for i in range(n)]
    rad[-1] = 0.0
    m.solid(tube(pts, rad, 9), lambda v: np.where((np.sin(v[:, 2] * 1.7 + v[:, 0]) > 0.72)[:, None], dark(tone, 0.25), tone), 0, angle=70)
    rng = np.random.default_rng(5)
    for i in range(1, n - 1):
        for w in (-1, 1):
            r = rad[i]
            p = np.array(pts[i])
            if thorny:
                m.solid(move(horn([(0, 0, 0), (0.1 * w, 0.25, 0.1), (0.14 * w, 0.62 * r + 0.25, 0.34)], 0.17 * r + 0.05, 5), p + (r * 0.55 * w, r * 0.66, rng.uniform(-0.5, 0.5))), belly, 0, angle=50)
            else:
                m.solid(move(lathe([(0.2 * r + 0.05, -0.05), (0.27 * r + 0.07, 0.04), (0.12 * r, 0.06), (0, 0.0)], 8), p + (r * 0.72 * w, r * 0.62, 0), turn(0, 0, -44 * w)), belly, 0, angle=50)
    for i in range(2, n - 2, 2):
        m.solid(move(lathe([(0, -0.1), (0.13, 0), (0, 0.12)], 6), np.array(pts[i]) + (0, rad[i] * 0.98, 0.3)), dots, 0, glow=0.9)
    return m.finish(reach=1.2)


def arm_harbour():
    return _limb("arm_harbour", col("2a6a7a"), col("e8a8a0"), col("7affe4"), False)


def arm_wood():
    return _limb("arm_wood", col("6a4a2e"), col("d8b88a"), col("c89aff"), True)


ALL += [arm_harbour, arm_wood]

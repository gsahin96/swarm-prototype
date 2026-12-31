"""The horde: every kind has its own proportions, so it can be told apart by its outline alone."""
from sculpt import *

BONE = col("e6dcc0")
IRON = col("6a6f7c")
RUST = col("8a5a3c")
WOOD = col("7a5232")
LEATHER = col("6b452a")
GOLD = col("e8b040")
SIDES = ((-1, R_ARM, R_FORE, R_HAND, R_LEG, R_SHIN, R_FOOT), (1, L_ARM, L_FORE, L_HAND, L_LEG, L_SHIN, L_FOOT))


def ease(a, b, x):
    """Smooth step from 0 at a to 1 at b; a may be the larger one."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def skirt_weights(m, hold=0.45, soft=0.1):
    """Cloth hanging from the hips swings with the thighs."""
    top, knee = m.at[HIPS][1], m.at[R_SHIN][1]

    def f(v):
        s = np.clip((top - v[:, 1]) / (top - knee), 0, 1) * (1 - hold)
        left = ease(-soft, soft, v[:, 0])
        return {HIPS: 1 - s, R_LEG: s * (1 - left), L_LEG: s * left}
    return f


def cape_weights(m):
    """Capes hang from two bones of their own."""
    top, mid = m.at[CAPE][1], m.at[HEM][1]

    def f(v):
        neck = ease(top - 0.12, top + 0.02, v[:, 1])
        low = ease(mid + 0.2, mid - 0.2, v[:, 1])
        return {CHEST: neck, CAPE: (1 - neck) * (1 - low), HEM: (1 - neck) * low}
    return f


def robe(m, color, y0, y1, r0, r1, folds=7, depth=0.07, seg=28, rows=6, flare=1.3, hem=None, squash=0.82, ragged=0.0, seed=3, inner=None, hold=0.45):
    """A skirt from y0 (waist) down to y1, with folds that deepen towards the hem."""
    rng = np.random.default_rng(seed)
    cut = rng.uniform(0, 1, seg)
    v, f = [], []
    for r in range(rows):
        t = r / (rows - 1)
        rad = r0 + (r1 - r0) * t ** flare
        for s in range(seg):
            a = math.tau * s / seg
            k = rad * (1 + depth * math.sin(a * folds) * t)
            y = y0 + (y1 - y0) * t + (ragged * cut[s] if r == rows - 1 else 0)
            v.append((math.sin(a) * k, y, math.cos(a) * k * squash))
    for r in range(rows - 1):
        for s in range(seg):
            n = (s + 1) % seg
            f.append((r * seg + s, (r + 1) * seg + s, (r + 1) * seg + n, r * seg + n))
    f.append(tuple(range(seg)))
    f.append(tuple((rows - 1) * seg + s for s in reversed(range(seg))))
    v = np.array(v)

    def tone(q):
        t = np.clip((y0 - q[:, 1]) / (y0 - y1), 0, 1)
        a = np.arctan2(q[:, 0], q[:, 2] / squash)
        c = np.outer(1 + 0.16 * np.sin(a * folds) * t, color)
        if hem is not None:
            c[t > 0.93] = hem
        return c
    m.solid((v, f), tone, HIPS, angle=75, weights=skirt_weights(m, hold))
    return m


def flap(m, color, x, z, width, y0, y1, ragged=0.08, seed=1, bulge=0.05, edge=None):
    """A hanging strip of cloth in front (z > 0) or behind (z < 0)."""
    rng = np.random.default_rng(seed)
    rows, cols = 5, 4
    g = np.zeros((rows, cols, 3))
    tear = rng.uniform(0, 1, cols)
    for r in range(rows):
        t = r / (rows - 1)
        for c in range(cols):
            u = c / (cols - 1) * 2 - 1
            g[r, c] = (x + u * width * 0.5 * (1 - 0.15 * t), y0 + (y1 - y0) * t + (ragged * tear[c] if r == rows - 1 else 0), z + math.copysign(bulge, z) * t - math.copysign(0.03, z) * u * u)
    m.solid(sheet(g, 0.025), color if edge is None else (lambda v: np.where((v[:, 1] < y1 + 0.09)[:, None], edge, color)), HIPS, angle=60, weights=skirt_weights(m, 0.3))


def feet(m, color, r=0.075, long=0.2, tris=70):
    for side, *_, foot in SIDES:
        j = m.at[foot]
        m.blob([cap(j + (0, -0.01, -0.02), j + (0, -0.02, long * 0.72), r, r * 0.85, foot), ball(j + (0, -0.02, 0.0), r * 1.02, foot)], color, foot, k=0.05, voxel=0.016, tris=tris,
               cuts=[slab((j[0], -0.5, j[2]), (1, 0.5, 1), 0.0)])


def fists(m, color, r=0.075, tris=60, thumb=True):
    for side, _, _, hand, *_ in SIDES:
        j = m.at[hand]
        p = [ball(j, (r * 0.9, r * 1.1, r * 1.05), hand)]
        if thumb:
            p.append(cap(j + (-side * r * 0.5, r * 0.3, r * 0.6), j + (-side * r * 0.9, -r * 0.4, r * 0.9), r * 0.36, None, hand))
        m.blob(p, color, hand, k=0.03, voxel=0.014, tris=tris)


def cuffs(m, color, trim, r0=0.09, r1=0.2, long=0.22):
    """Sleeves that open like bells."""
    for a in (R_FORE, L_FORE):
        y = m.at[a][1]
        m.solid(move(lathe([(r0, 0.08), (r0 * 1.2, -0.04), (r1, -long), (r1 * 0.92, -long - 0.01), (0.0, -long * 0.55)], 14), m.at[a] + (0, -0.06, 0)),
                lambda v, low=y - 0.06 - long + 0.045: np.where((v[:, 1] < low)[:, None], trim, color), a, angle=45)


def horn(points, r, seg=7, tip=0.0):
    n = len(points)
    return tube(points, [r * (1 - i / (n - 1)) + tip * i / (n - 1) for i in range(n)], seg)


def arc3(a, b, bend, n=5):
    """Points from a to b, bowed by the vector `bend`."""
    a, b, bend = (np.asarray(x, float) for x in (a, b, bend))
    return [a + (b - a) * t + bend * math.sin(math.pi * t) for t in np.linspace(0, 1, n)]


def sword(m, hand, length, width, steel, edge, grip, guard, thick=0.022, curve=0.0, at=0.14, notch=False, guard_w=0.13, glow=0.0, pommel=None):
    j = m.at[hand]
    n = 7
    ts = np.linspace(0, 1, n)
    spine = [j + (0, curve * t * t, at + length * t) for t in ts]
    w = [width * (1.0 if t < 0.8 else max(0.0, (1 - t) / 0.2)) for t in ts]
    if notch:
        w = [x * k for x, k in zip(w, (1, 1.05, 0.8, 1.15, 0.92, 1.1, 0))]

    def tone(v, base=blade(spine, w, w, thick)):
        out = np.tile(np.asarray(steel, float), (len(v), 1))
        d = np.abs(v[:, 0] - j[0]) < thick * 0.3
        out[d] = edge
        return out
    m.solid(blade(spine, w, w, thick, (1, 0, 0)), tone, hand, angle=25, glow=glow)
    m.solid(move(chunk((0.05, guard_w * 2, 0.05), 0.015), j + (0, 0, at - 0.01)), guard, hand)
    m.solid(tube([j + (0, 0, -0.1), j + (0, 0, at)], 0.026, 6), grip, hand)
    m.solid(move(lathe([(0, -0.03), (0.035, 0), (0, 0.03)], 6), j + (0, 0, -0.11)), guard if pommel is None else pommel, hand)


def staff(m, hand, back, ahead, r, color, bends=0.0, seg=7):
    j = m.at[hand]
    pts = [j + (0, bends * math.sin(3.0 * t * math.pi), back + (ahead - back) * t) for t in np.linspace(0, 1, 6 if bends else 2)]
    m.solid(tube(pts, r, seg), color, hand, angle=60)


def humanoid(m, chest, skin, legs, arm=(0.085, 0.07, 0.06), leg=(0.105, 0.085, 0.065), torso=(0.25, 0.2, 0.15), waist=(0.18, 0.14), fore=None, shin=None, tris=700, k=0.05, extra=(), belly=None):
    """Torso, arms and legs in one skin. Radii: arm = shoulder, elbow, wrist; leg = hip, knee, ankle."""
    c, s, h = m.at[CHEST], m.at[SPINE], m.at[HIPS]
    p = [ball(c + (0, 0.05, 0), torso, CHEST, chest), ball(s + (0, 0.05, 0), (waist[0], 0.17, waist[1]), SPINE, chest if belly is None else belly),
         ball(h + (0, -0.02, 0), (waist[0] * 1.05, 0.13, waist[1] * 1.05), HIPS, legs)]
    fore = skin if fore is None else fore
    shin = legs if shin is None else shin
    for side, a, f, hand, l, sh, foot in SIDES:
        p.append(cap(m.at[a], m.at[f], arm[0], arm[1], a, chest))
        p.append(cap(m.at[f], m.at[hand], arm[1], arm[2], f, fore))
        p.append(cap(c + (0.06 * side, 0.12, 0), m.at[a], arm[0] * 0.95, arm[0], CHEST, chest))
        p.append(cap(m.at[l], m.at[sh], leg[0], leg[1], l, legs))
        p.append(cap(m.at[sh], m.at[foot], leg[1], leg[2], sh, shin))
    p += list(extra)
    m.blob(p, chest, CHEST, k=k, voxel=0.018, tris=tris)


# --- common enemies ----------------------------------------------------------------------------------------------------

def bones_body(m, bone, rib=(0.17, 0.028), thin=0.036, knob=0.055, tris=(330, 260), cavity=col("4a3028"), ribs=4, wide=1.0):
    """Skeleton without its head: ribs around a dark hollow, a spine, limbs with knobbly ends."""
    c, s, h = m.at[CHEST], m.at[SPINE], m.at[HIPS]
    p = []
    for n in range(ribs):
        y = 0.14 - 0.085 * n
        big = rib[0] * wide * (0.86, 1.0, 0.96, 0.8, 0.6)[n]
        p.append(ring(c + (0, y, 0.0), big, rib[1], CHEST, rot=turn(8), squash=(1, 1, 1.3)))
    p.append(cap(c + (0, 0.17, 0.125), c + (0, -0.07, 0.13), 0.035, 0.026, CHEST))
    for side, a, *_ in SIDES:
        p.append(cap(c + (0.02 * side, 0.18, 0.06), m.at[a] + (0, 0.02, 0), 0.034, 0.04, CHEST))
    p.append(cap(h, c + (0, 0.2, -0.09), 0.05, 0.045, SPINE))
    p.append(cap(c + (0, 0.2, -0.04), m.at[HEAD], 0.045, None, CHEST))
    p += [ball(h + (0.08, 0.0, 0), (0.09, 0.08, 0.07), HIPS), ball(h + (-0.08, 0.0, 0), (0.09, 0.08, 0.07), HIPS)]
    m.blob(p, bone, CHEST, k=0.025, voxel=0.014, tris=tris[0])
    m.solid(move(lathe([(0, -0.17), (0.1, -0.13), (0.135, 0.02), (0.12, 0.13), (0, 0.18)], 8, (1, 0.72)), c + (0, 0.03, 0)), cavity, CHEST, angle=80)
    q = []
    for side, a, f, hand, l, sh, foot in SIDES:
        for x, y, b in ((a, f, a), (f, hand, f), (l, sh, l), (sh, foot, sh)):
            q.append(cap(m.at[x], m.at[y], thin, None, b))
            q.append(ball(m.at[x], knob, b))
    # Each limb is its own skin, so thin bones do not melt into the pelvis.
    for i in range(0, len(q), 4):
        m.blob(q[i:i + 4], bone, 0, k=0.03, voxel=0.013, tris=tris[1] // 4)


def skull(m, bone, size=1.0, at=(0, 0.15, 0.01), eye=col("ff5a28"), jaw=True, tris=260, glow=1.0, bone_id=HEAD, socket=col("2a1614")):
    j = m.at[bone_id] + at
    s = size
    p = [ball(j + (0, 0.035 * s, -0.02 * s), (0.185 * s, 0.18 * s, 0.2 * s)), ball(j + (0, -0.05 * s, 0.08 * s), (0.13 * s, 0.1 * s, 0.12 * s)),
         ball(j + (0.09 * s, -0.045 * s, 0.09 * s), 0.055 * s), ball(j + (-0.09 * s, -0.045 * s, 0.09 * s), 0.055 * s)]
    if jaw:
        p.append(slab(j + (0, -0.15 * s, 0.085 * s), (0.085 * s, 0.05 * s, 0.09 * s), 0.03 * s))
    cuts = [ball(j + (0.075 * s, 0.005 * s, 0.175 * s), (0.058 * s, 0.062 * s, 0.075 * s)), ball(j + (-0.075 * s, 0.005 * s, 0.175 * s), (0.058 * s, 0.062 * s, 0.075 * s)),
            ball(j + (0, -0.065 * s, 0.215 * s), (0.022 * s, 0.035 * s, 0.05 * s))]
    m.blob(p, bone, bone_id, k=0.05 * s, voxel=0.014 * s, tris=tris, cuts=cuts, cut_color=socket)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.03 * s), (0.032 * s, 0), (0, 0.03 * s)], 6), j + (0.075 * s * side, 0.005 * s, 0.135 * s)), eye, bone_id, glow=glow)


def grunt():
    m = Model("grunt", rig(hip=0.87, spine=0.14, chest=0.25, head=0.26, shoulder=0.25, thigh=0.39, shin=0.36, lean=0.04))
    bones_body(m, BONE)
    skull(m, light(BONE, 0.25), 1.18)
    feet(m, BONE, 0.055, 0.2, 40)
    fists(m, BONE, 0.058, 40, False)
    cloth = col("7d2f2a")
    flap(m, cloth, 0, 0.12, 0.26, m.at[HIPS][1] + 0.04, 0.42, 0.12, 2)
    flap(m, cloth, 0, -0.1, 0.3, m.at[HIPS][1] + 0.04, 0.36, 0.14, 5)
    m.solid(move(lathe([(0.17, -0.035), (0.185, 0), (0.17, 0.035)], 12, (1, 0.72)), m.at[HIPS] + (0, 0.05, 0)), LEATHER, HIPS)
    # One dented shoulder plate, always on the shield side.
    j = m.at[L_ARM]
    m.solid(move(lathe([(0.17, -0.06), (0.165, 0.0), (0.12, 0.08), (0, 0.12)], 9), j + (0.03, 0.03, 0), turn(0, 0, -22)), RUST, L_ARM, angle=50)
    m.solid(move(horn([(0, 0, 0), (0, 0.09, 0), (0, 0.17, 0)], 0.035, 5), j + (0.07, 0.12, 0), turn(0, 0, -25)), IRON, L_ARM)
    sword(m, R_HAND, 0.82, 0.075, col("9a8577"), col("d9d4cc"), LEATHER, RUST, 0.02, curve=0.14, notch=True)
    return m.finish()


def goblin_parts(m, skin, vest, pants, ears=0.46, tris=620):
    humanoid(m, vest, skin, pants, arm=(0.075, 0.062, 0.055), leg=(0.095, 0.075, 0.06), torso=(0.19, 0.17, 0.14), waist=(0.16, 0.14), shin=skin, tris=tris)
    h = m.at[HEAD]
    face = [ball(h + (0, 0.14, 0), (0.235, 0.2, 0.2)), ball(h + (0, 0.06, 0.08), (0.17, 0.12, 0.14)), cap(h + (0, 0.13, 0.17), h + (0, 0.05, 0.36), 0.055, 0.03),
            cap(h + (0.13, 0.21, 0.13), h + (0.02, 0.17, 0.18), 0.035), cap(h + (-0.13, 0.21, 0.13), h + (-0.02, 0.17, 0.18), 0.035)]
    m.blob(face, skin, HEAD, k=0.05, voxel=0.015, tris=300, cuts=[slab(h + (0, 0.005, 0.2), (0.1, 0.012, 0.08), 0.01)], cut_color=dark(skin, 0.65))
    pts = [h + (-0.18, 0.15, -0.01), h + (-0.32, 0.2, -0.04), h + (-0.18 - ears * 0.65, 0.26, -0.08), h + (-0.18 - ears, 0.35, -0.13)]
    ear = blade(pts, [0.04, 0.1, 0.075, 0.0], [0.04, 0.085, 0.05, 0.0], 0.022, (0, 0.25, 1))
    pink = mix(skin, col("d07a5a"), 0.45)

    def tone(v):
        out = np.tile(skin, (len(v), 1))
        mid = (np.arange(len(v)) % 4 == 1)
        out[mid[:len(v)]] = pink
        return out
    m.both(ear, tone, HEAD, HEAD, angle=60)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.03), (0.036, 0), (0, 0.03)], 6), h + (0.085 * side, 0.155, 0.175)), col("ffe04a"), HEAD, glow=0.85)
        m.solid(move(horn([(0, 0, 0), (0, 0.05, 0.005), (0, 0.08, 0.0)], 0.017, 4), h + (0.06 * side, 0.0, 0.2)), col("f2ead0"), HEAD)
    feet(m, skin, 0.066, 0.25, 50)
    fists(m, skin, 0.07, 50, False)


def runner():
    m = Model("runner", rig(hip=0.68, spine=0.13, chest=0.2, head=0.2, shoulder=0.22, lift=0.1, upper=0.25, fore=0.25, leg=0.11, thigh=0.29, shin=0.27, lean=0.07))
    skin = col("7d9e35")
    goblin_parts(m, skin, col("70492c"), col("5a3a26"), 0.5)
    c = m.at[CHEST]
    red = col("b0392a")
    # A red scarf, so a goblin never looks like a crystal.
    m.solid(move(lathe([(0.17, -0.05), (0.2, 0.0), (0.15, 0.06)], 10, (1, 0.9)), c + (0, 0.17, 0.02)), red, CHEST, angle=60)
    flap_grid = cloak(0.14, 0.2, c[1] + 0.17, c[1] - 0.16, -0.14, -0.26, rows=4, cols=4, folds=1, depth=0.02, curl=0.1, ragged=0.08)
    m.solid(sheet(flap_grid, 0.02), red, CHEST, angle=60)
    m.solid(move(lathe([(0.165, -0.035), (0.18, 0), (0.165, 0.035)], 10, (1, 0.9)), m.at[HIPS] + (0, 0.06, 0)), dark(LEATHER, 0.3), HIPS)
    for hand in (R_HAND, L_HAND):
        sword(m, hand, 0.4, 0.05, col("b9bec6"), col("f0f2f5"), LEATHER, IRON, 0.018, curve=0.05, at=0.09, guard_w=0.06)
    return m.finish()


def brute(name="brute", skin=col("98503f"), pale=col("c08e68"), pants=col("4a3226"), metal=IRON, ivory=col("f0e4c4"), eyes=col("ffd23a"), horns=None, club=None, more=None):
    """The big ones. `horns` and `club` may draw their own: horns(m, head), club(m, hand)."""
    m = Model(name, rig(hip=0.78, spine=0.2, chest=0.3, head=0.18, shoulder=0.4, lift=0.12, upper=0.36, fore=0.35, leg=0.17, thigh=0.35, shin=0.31, lean=0.17))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    extra = [ball(c + (0, 0.1, -0.13), (0.36, 0.24, 0.24), CHEST, dark(skin, 0.18)), ball(s + (0, 0.03, 0.1), (0.29, 0.25, 0.23), SPINE, pale),
             ball(c + (0.15, 0.04, 0.14), (0.17, 0.13, 0.11), CHEST, skin), ball(c + (-0.15, 0.04, 0.14), (0.17, 0.13, 0.11), CHEST, skin)]
    for side, a, f, hand, *_ in SIDES:
        extra.append(ball(m.at[a] + (0.02 * side, 0.02, 0), (0.17, 0.17, 0.17), a, skin))
        extra.append(ball(m.at[f] + (0, -0.16, 0.02), (0.13, 0.19, 0.13), f, dark(skin, 0.1)))
    humanoid(m, skin, skin, pants, arm=(0.14, 0.1, 0.095), leg=(0.16, 0.13, 0.11), torso=(0.34, 0.25, 0.24), waist=(0.28, 0.23), shin=skin, tris=860, k=0.06, extra=extra)
    # Small head low between the shoulders, tusks and horns.
    face = [ball(hd + (0, 0.13, 0.03), (0.17, 0.16, 0.17)), ball(hd + (0, 0.05, 0.13), (0.15, 0.09, 0.11)), cap(hd + (0.12, 0.17, 0.15), hd + (-0.12, 0.17, 0.15), 0.045), ball(hd + (0, 0.1, 0.21), 0.045)]
    m.blob(face, skin, HEAD, k=0.05, voxel=0.016, tris=230, cuts=[slab(hd + (0, 0.04, 0.25), (0.11, 0.014, 0.08), 0.01)], cut_color=dark(skin, 0.7))
    if horns is None:
        m.both(horn([hd + (-0.12, 0.23, 0.02), hd + (-0.24, 0.28, 0.02), hd + (-0.3, 0.4, 0.05), hd + (-0.27, 0.52, 0.1)], 0.062, 7), ivory, HEAD, HEAD, angle=60)
    else:
        horns(m, hd)
    m.both(horn([hd + (-0.075, 0.02, 0.22), hd + (-0.09, 0.09, 0.27), hd + (-0.085, 0.16, 0.28)], 0.03, 5), ivory, HEAD, HEAD, angle=60)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.02), (0.027, 0), (0, 0.02)], 6), hd + (0.065 * side, 0.125, 0.195)), eyes, HEAD, glow=0.9)
    feet(m, skin, 0.115, 0.26, 60)
    fists(m, skin, 0.125, 70)
    flap(m, pants, 0, 0.27, 0.42, h[1] + 0.06, 0.38, 0.1, 4, 0.03)
    flap(m, pants, 0, -0.24, 0.5, h[1] + 0.06, 0.34, 0.12, 6, 0.03)
    m.solid(move(lathe([(0.3, -0.05), (0.325, 0), (0.3, 0.05)], 14, (1, 0.86)), h + (0, 0.07, 0.02)), dark(LEATHER, 0.2), HIPS)
    m.solid(move(lathe([(0, -0.04), (0.09, -0.03), (0.09, 0.03), (0, 0.04)], 8), h + (0, 0.07, 0.31), ALONG_Z), metal, HIPS)
    for a, side in ((R_FORE, -1), (L_FORE, 1)):
        m.solid(move(lathe([(0.135, -0.09), (0.15, -0.05), (0.15, 0.05), (0.135, 0.09)], 10), m.at[a] + (0, -0.23, 0.02)), metal, a, angle=30)
    j = m.at[R_HAND]
    if club is not None:
        club(m, j)
        if more:
            more(m)
        return m.finish(size=0.88)
    # A tree of a club, with iron nails.
    m.solid(tube([j + (0, 0, -0.18), j + (0, 0, 0.2), j + (0, 0.02, 0.62), j + (0, 0.03, 0.95), j + (0, 0.03, 1.1)], [0.055, 0.065, 0.13, 0.19, 0.13], 9), lambda v: np.outer(0.85 + 0.25 * np.sin(np.arctan2(v[:, 0] - j[0], v[:, 1] - j[1]) * 4), WOOD), R_HAND, angle=50)
    m.solid(move(lathe([(0.165, -0.04), (0.18, 0), (0.17, 0.04)], 10), j + (0, 0.02, 0.62), ALONG_Z), IRON, R_HAND)
    for n in range(7):
        a = n * 2.4
        r = turn(0, 0, math.degrees(a))
        m.solid(move(horn([(0, 0.15, 0), (0, 0.23, 0), (0, 0.29, 0)], 0.032, 4), j + (0, 0.03, 0.72 + 0.045 * n), r), light(IRON, 0.35), R_HAND)
    if more:
        more(m)
    return m.finish(size=0.88)


def bomber(name="bomber", skin=col("93a83a"), vest=col("c26a1e"), pants=col("5a3a26"), head=None, more=None):
    m = Model(name, rig(hip=0.64, spine=0.14, chest=0.21, head=0.21, shoulder=0.25, lift=0.1, upper=0.25, fore=0.24, leg=0.13, thigh=0.27, shin=0.25, lean=0.09))
    goblin_parts(m, skin, vest, pants, 0.36, 620)
    c, hd = m.at[CHEST], m.at[HEAD]
    # Leather cap and goggles.
    if head is None:
        m.solid(move(lathe([(0.25, -0.02), (0.245, 0.06), (0.19, 0.15), (0, 0.21)], 12, (1, 0.9)), hd + (0, 0.17, -0.02), turn(-8)), LEATHER, HEAD, angle=60)
    else:
        head(m, hd)
    for side in (-1, 1):
        m.solid(move(lathe([(0.0, 0.03), (0.055, 0.03), (0.075, 0.0), (0.07, -0.04)], 9), hd + (0.085 * side, 0.2, 0.2), turn(80, 14 * side)), lambda v: np.tile(GOLD, (len(v), 1)), HEAD)
        m.solid(move(lathe([(0, 0.0), (0.05, 0.0), (0.05, -0.02)], 8), hd + (0.09 * side, 0.207, 0.24), turn(80, 14 * side)), col("ffb030"), HEAD, glow=0.8)
    # The keg on his back is bigger than he is.
    red, k0 = col("d1301c"), c + (0, 0.12, -0.36)
    tilt = turn(-14)
    m.solid(move(lathe([(0.24, -0.4), (0.3, -0.25), (0.33, 0.0), (0.3, 0.25), (0.24, 0.4)], 14), k0, tilt), lambda v: np.outer(0.9 + 0.12 * np.sign(np.sin(np.arctan2(v[:, 0], v[:, 2] - k0[2]) * 7)), red), CHEST, angle=30)
    for y, r in ((-0.24, 0.31), (0.24, 0.31), (0.0, 0.34)):
        m.solid(move(lathe([(r, -0.03), (r + 0.018, 0), (r, 0.03)], 14), k0 + tilt @ np.array((0, y, 0)), tilt), col("4a4d58"), CHEST)
    top = k0 + tilt @ np.array((0, 0.4, 0))
    m.solid(tube(arc3(top, top + (0.1, 0.2, 0.02), (-0.05, 0.03, 0)), 0.022, 5), col("d8c8a0"), CHEST, angle=60)
    m.solid(move(lathe([(0, -0.07), (0.065, 0), (0, 0.11)], 6), top + (0.1, 0.22, 0.02)), col("ffc23a"), CHEST, glow=1.0)
    for x in (-0.13, 0.13):
        m.solid(tube([c + (x, 0.18, -0.12), c + (x, 0.21, 0.04), c + (x, 0.05, 0.16), c + (x * 0.9, -0.12, 0.13)], 0.028, 4), LEATHER, CHEST, angle=60)
    j = m.at[R_HAND]
    m.solid(tube([j + (0, 0, -0.1), j + (0, 0, 0.3)], 0.024, 5), WOOD, R_HAND)
    m.solid(move(lathe([(0, -0.08), (0.06, 0), (0, 0.14)], 6), j + (0, 0, 0.36), ALONG_Z), col("ff8a20"), R_HAND, glow=1.0)
    if more:
        more(m)
    return m.finish()


def caster(name="caster", cloth=col("6a2a9c"), trim=col("e0a83c"), inner=col("2c1240"), eyes=col("ff4af0"), hands=col("cfc7b0"), more=None):
    m = Model(name, rig(hip=0.95, spine=0.16, chest=0.26, head=0.24, shoulder=0.25, upper=0.27, fore=0.25, thigh=0.44, shin=0.39, lean=0.06))
    c, h, hd = m.at[CHEST], m.at[HIPS], m.at[HEAD]
    p = [ball(c + (0, 0.04, 0), (0.23, 0.22, 0.15), CHEST), ball(m.at[SPINE] + (0, 0.02, 0), (0.17, 0.2, 0.13), SPINE), ball(h, (0.19, 0.14, 0.15), HIPS)]
    for side, a, f, hand, *_ in SIDES:
        p += [cap(m.at[a], m.at[f], 0.085, 0.09, a), cap(m.at[f], m.at[hand] + (0, 0.08, 0), 0.09, 0.08, f), cap(c + (0.05 * side, 0.12, 0), m.at[a], 0.09, 0.09, CHEST)]
    m.blob(p, cloth, CHEST, k=0.05, voxel=0.018, tris=380)
    cuffs(m, cloth, trim, 0.092, 0.19, 0.2)
    robe(m, cloth, h[1] + 0.06, 0.05, 0.19, 0.47, folds=8, depth=0.1, seg=32, rows=6, hem=trim, ragged=0.03, hold=0.6)
    m.solid(move(lathe([(0.195, -0.04), (0.21, 0), (0.195, 0.04)], 14, (1, 0.8)), h + (0, 0.08, 0)), trim, HIPS)
    # A hood with a point that falls back, nothing but eyes in it.
    hood = [ball(hd + (0, 0.16, -0.03), (0.23, 0.24, 0.23)), cap(hd + (0, 0.3, -0.1), hd + (0, 0.42, -0.36), 0.14, 0.03), ball(hd + (0, -0.02, -0.02), (0.22, 0.12, 0.18))]
    m.blob(hood, light(cloth, 0.08), HEAD, k=0.08, voxel=0.017, tris=330, cuts=[ball(hd + (0, 0.13, 0.18), (0.145, 0.175, 0.16))], cut_k=0.02, cut_color=trim)
    m.solid(move(lathe([(0, -0.14), (0.14, -0.05), (0.14, 0.05), (0, 0.14)], 8, (1, 0.7)), hd + (0, 0.13, 0.06)), inner, HEAD, ao=False)
    for side in (-1, 1):
        m.solid(move(blade([(-0.045, 0, 0), (0, 0.004, 0), (0.045, 0.012, 0)], [0.01, 0.024, 0.008], None, 0.02, (0, 0, 1)), hd + (0.06 * side, 0.15, 0.155), None, (side, 1, 1)), eyes, HEAD, glow=1.0)
    m.solid(sheet(cloak(0.5, 0.62, c[1] + 0.17, 0.34, -0.15, -0.38, rows=6, cols=7, folds=3, ragged=0.16), 0.025), dark(cloth, 0.3), CHEST, angle=60, weights=cape_weights(m))
    m.solid(move(lathe([(0.3, -0.07), (0.27, 0.03), (0.17, 0.09)], 14, (1, 0.8)), c + (0, 0.16, -0.01)), trim, CHEST, angle=60)
    fists(m, hands, 0.06, 40, False)
    # Crooked staff with a caged star.
    staff(m, R_HAND, -0.62, 0.86, 0.032, col("4a3440"), 0.012)
    j = m.at[R_HAND] + (0, 0, 1.02)
    m.solid(move(lathe([(0, -0.17), (0.115, 0), (0, 0.2)], 6), j, ALONG_Z), col("d84aff"), R_HAND, angle=10, glow=1.0)
    for n in range(4):
        r = turn(0, 0, n * 90 + 45)
        m.solid(move(horn([(0, 0.03, -0.18), (0, 0.15, -0.08), (0, 0.17, 0.06), (0, 0.07, 0.2)], 0.028, 5), j, r), trim, R_HAND, angle=60)
    if more:
        more(m)
    return m.finish()


# --- giants -----------------------------------------------------------------------------------------------------------

def plate_boot(m, color, trim):
    for side, _, _, _, l, sh, foot in SIDES:
        a, b = m.at[sh], m.at[foot]
        m.solid(move(lathe([(0.095, 0.02), (0.125, -0.1), (0.115, -0.24), (0.1, -0.34)], 9), a), color, sh, angle=45)
        m.solid(move(chunk((0.14, 0.15, 0.1), 0.03, 0.7), a + (0, 0.0, 0.08)), trim, sh)
        m.solid(move(chunk((0.17, 0.12, 0.33), 0.04, 0.8), b + (0, -0.01, 0.06)), color, foot)


def elite(name="elite", skin=col("8a4cc8"), plate=GOLD, dim=col("3a2456"), red=col("a01f4a"), gem=col("ff5ac8"), eyes=col("ffe25a"), more=None):
    m = Model(name, rig(hip=0.88, spine=0.17, chest=0.28, head=0.23, shoulder=0.35, upper=0.3, fore=0.29, leg=0.15, thigh=0.4, shin=0.36, lean=0.06))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    extra = [ball(c + (0.11, 0.05, 0.1), (0.14, 0.11, 0.09), CHEST, skin), ball(c + (-0.11, 0.05, 0.1), (0.14, 0.11, 0.09), CHEST, skin)]
    for side, a, f, *_ in SIDES:
        extra.append(ball(m.at[a] + (0, -0.1, 0.02), (0.12, 0.15, 0.12), a, skin))
    humanoid(m, skin, skin, dim, arm=(0.12, 0.095, 0.08), leg=(0.14, 0.11, 0.09), torso=(0.29, 0.23, 0.18), waist=(0.2, 0.16), tris=900, extra=extra)
    face = [ball(hd + (0, 0.14, 0), (0.16, 0.18, 0.17)), ball(hd + (0, 0.05, 0.07), (0.12, 0.1, 0.11)), cap(hd + (0.1, 0.19, 0.12), hd + (-0.1, 0.19, 0.12), 0.04)]
    m.blob(face, skin, HEAD, k=0.05, voxel=0.016, tris=260)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.02), (0.03, 0), (0, 0.02)], 6), hd + (0.06 * side, 0.145, 0.155)), eyes, HEAD, glow=1.0)
    # Ram's horns and a crown between them.
    curl = [hd + (-0.1, 0.24, 0), hd + (-0.24, 0.33, -0.04), hd + (-0.36, 0.28, -0.08), hd + (-0.39, 0.13, -0.02), hd + (-0.33, 0.04, 0.1), hd + (-0.27, 0.06, 0.2)]
    m.both(horn(curl, 0.082, 8), col("e9dcb8"), HEAD, HEAD, angle=60)
    m.solid(move(lathe([(0.15, -0.05), (0.165, 0.05)], 10), hd + (0, 0.27, 0)), plate, HEAD)
    for n in range(5):
        a = (n - 2) * 38
        m.solid(move(blade([(0, 0, 0), (0, 0.08, 0), (0, 0.19, 0.02)], [0.05, 0.045, 0], None, 0.02, (0, 0, 1)), hd + (0, 0.29, 0) + turn(0, a) @ np.array((0, 0, 0.15)), turn(0, a)), plate, HEAD, angle=20)
    # Layered gold on the shoulders, straps, belt, a heavy skirt.
    for part, bone in ((R_ARM, R_ARM), (L_ARM, L_ARM)):
        side = -1 if part == R_ARM else 1
        j = m.at[part]
        for n, (r, y) in enumerate(((0.21, 0.07), (0.18, -0.03), (0.155, -0.12))):
            m.solid(move(lathe([(r, -0.05), (r * 0.98, 0.01), (r * 0.72, 0.09), (0, 0.13)], 11), j + (0.03 * side, y, 0), turn(0, 0, -18 * side)), dark(plate, 0.1 * n), bone, angle=45)
        m.solid(move(horn([(0, 0, 0), (0.05 * side, 0.13, 0), (0.05 * side, 0.27, 0)], 0.05, 6), j + (0.07 * side, 0.14, 0)), col("e9dcb8"), bone, angle=60)
    m.solid(move(lathe([(0.24, -0.06), (0.26, 0), (0.24, 0.06)], 14, (1, 0.82)), h + (0, 0.07, 0)), plate, HIPS)
    m.solid(move(lathe([(0, 0.05), (0.06, 0.04), (0.09, 0)], 8), h + (0, 0.07, 0.2), ALONG_Z), gem, HIPS, glow=0.8)
    flap(m, red, 0, 0.2, 0.3, h[1] + 0.03, 0.24, 0.05, 2, 0.05, plate)
    flap(m, red, 0, -0.18, 0.4, h[1] + 0.03, 0.2, 0.05, 3, 0.05, plate)
    m.solid(tube([c + (-0.24, 0.16, 0.1), c + (0, -0.02, 0.21), s + (0.18, 0.02, 0.14)], 0.032, 5), plate, CHEST, angle=60)
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.115, -0.09), (0.14, 0.09)], 10), m.at[a] + (0, -0.17, 0)), plate, a, angle=30)
    fists(m, skin, 0.1, 70)
    plate_boot(m, plate, light(plate, 0.3))
    # A glaive with a blade like a crescent.
    staff(m, R_HAND, -0.7, 0.9, 0.036, col("4a2a30"))
    j = m.at[R_HAND]
    spine = [j + (0, -0.05, 0.74), j + (0, -0.13, 0.98), j + (0, -0.09, 1.26), j + (0, 0.1, 1.56)]
    m.solid(blade(spine, [0.05, 0.17, 0.15, 0.0], [0.05, 0.05, 0.05, 0.0], 0.03), lambda v: np.where((v[:, 1] < j[1] - 0.12)[:, None], col("fff2c8"), plate), R_HAND, angle=25)
    m.solid(blade([j + (0, 0.02, 0.86), j + (0, 0.16, 0.9), j + (0, 0.28, 1.02)], [0.05, 0.06, 0], None, 0.025), plate, R_HAND, angle=25)
    m.solid(move(lathe([(0, -0.07), (0.055, 0), (0, 0.07)], 6), j + (0, 0, 0.8), ALONG_Z), gem, R_HAND, glow=0.9)
    if more:
        more(m)
    return m.finish()


def warlord(name="warlord", black=col("33353f"), steel=col("5d6272"), red=col("c01a20"), core=col("e8e2e6"), edge=col("c23a34"), hot=0.0, more=None):
    m = Model(name, rig(hip=0.93, spine=0.16, chest=0.27, head=0.27, shoulder=0.33, upper=0.29, fore=0.28, leg=0.14, thigh=0.42, shin=0.39))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    humanoid(m, black, black, dark(black, 0.2), arm=(0.1, 0.085, 0.075), leg=(0.12, 0.1, 0.085), torso=(0.25, 0.21, 0.17), waist=(0.19, 0.15), tris=560)
    # Breastplate with a keel, layered skirt, and a mane of red behind the helm.
    m.solid(move(lathe([(0.2, -0.24), (0.27, -0.06), (0.3, 0.1), (0.24, 0.21), (0.12, 0.25)], 12, (1, 0.74)), c + (0, 0.02, 0)), lambda v: np.where((np.abs(v[:, 0]) < 0.05)[:, None], light(steel, 0.25), steel), CHEST, angle=35)
    m.solid(blade([c + (0, 0.2, 0.17), c + (0, 0.05, 0.25), c + (0, -0.2, 0.17)], [0.05, 0.07, 0.0], None, 0.02, (0, 0, 1)), red, CHEST, angle=20)
    for n in range(8):
        a = n * 45 + 22.5
        m.solid(move(chunk((0.17, 0.32, 0.035), 0.015, 0.8), h + (0, -0.12, 0) + turn(0, a) @ np.array((0, 0, 0.24)), turn(0, a) @ turn(-14)), steel if n % 2 else black, HIPS, weights=skirt_weights(m, 0.4))
    m.solid(move(lathe([(0.21, -0.05), (0.235, 0), (0.21, 0.05)], 12, (1, 0.82)), h + (0, 0.07, 0)), red, HIPS)
    for part in (R_ARM, L_ARM):
        side = -1 if part == R_ARM else 1
        j = m.at[part]
        for n, (r, y) in enumerate(((0.225, 0.08), (0.19, -0.03), (0.16, -0.12))):
            m.solid(move(lathe([(r, -0.05), (r * 0.97, 0.02), (r * 0.68, 0.1), (0, 0.13)], 10), j + (0.04 * side, y, 0), turn(0, 0, -16 * side)), light(steel, 0.12) if n == 0 else steel, part, angle=30)
        for z in (-0.1, 0.0, 0.1):
            m.solid(move(horn([(0, 0, 0), (0.06 * side, 0.12, 0), (0.07 * side, 0.26, 0)], 0.04, 5), j + (0.08 * side, 0.15, z)), light(steel, 0.5), part)
    m.blob([ball(hd + (0, 0.15, 0), (0.185, 0.21, 0.2)), slab(hd + (0, 0.05, 0.09), (0.11, 0.1, 0.11), 0.04)], steel, HEAD, k=0.05, voxel=0.015, tris=220)
    m.solid(move(chunk((0.27, 0.045, 0.05), 0.012), hd + (0, 0.155, 0.185)), col("ff2a1a"), HEAD, glow=1.0)
    m.solid(blade([hd + (0, 0.3, 0.17), hd + (0, 0.1, 0.225), hd + (0, -0.04, 0.2)], [0.03, 0.025, 0.02], None, 0.025, (0, 0, 1)), light(steel, 0.4), HEAD)
    m.both(horn([hd + (-0.15, 0.24, 0.02), hd + (-0.3, 0.3, 0.0), hd + (-0.38, 0.45, 0.03), hd + (-0.34, 0.62, 0.1)], 0.06, 7), light(steel, 0.35), HEAD, HEAD, angle=60)
    crest = [hd + (0, 0.34, 0.12), hd + (0, 0.46, 0.0), hd + (0, 0.46, -0.18), hd + (0, 0.3, -0.36), hd + (0, 0.04, -0.46)]
    m.solid(tube(crest, [0.03, 0.09, 0.1, 0.09, 0.0], 6, 0.55, (1, 0, 0)), red, HEAD, angle=60)
    m.solid(sheet(cloak(0.62, 1.0, c[1] + 0.2, 0.14, -0.2, -0.52, rows=8, cols=11, folds=4, depth=0.05, ragged=0.16), 0.03), lambda v: np.outer(0.8 + 0.3 * np.sin(v[:, 0] * 14), red), CHEST, angle=60, weights=cape_weights(m))
    for a in (R_FORE, L_FORE):
        m.solid(move(lathe([(0.095, -0.11), (0.135, 0.1)], 8), m.at[a] + (0, -0.15, 0)), steel, a, angle=30)
    fists(m, black, 0.09, 60)
    plate_boot(m, steel, light(steel, 0.25))
    # A greatsword as long as he is tall.
    j = m.at[R_HAND]
    n = 6
    spine = [j + (0, 0, 0.24 + 1.4 * t) for t in np.linspace(0, 1, n)]
    m.solid(blade(spine, [0.1, 0.125, 0.12, 0.115, 0.1, 0], None, 0.035), lambda v: np.where((np.abs(v[:, 0] - j[0]) > 0.02)[:, None], edge, core), R_HAND, angle=20, glow=hot)
    m.solid(tube(arc3(j + (0, -0.27, 0.2), j + (0, 0.27, 0.2), (0, 0, 0.1)), [0.02, 0.035, 0.045, 0.035, 0.02], 6), light(steel, 0.2), R_HAND)
    m.solid(tube([j + (0, 0, -0.24), j + (0, 0, 0.24)], 0.032, 6), col("4a2020"), R_HAND)
    m.solid(move(lathe([(0, -0.05), (0.055, 0), (0, 0.05)], 6), j + (0, 0, -0.27)), red, R_HAND, glow=0.6)
    if more:
        more(m)
    return m.finish()


# --- the four kings ---------------------------------------------------------------------------------------------------

def king_bone():
    m = Model("king_bone", rig(hip=0.91, spine=0.16, chest=0.28, head=0.27, shoulder=0.33, upper=0.31, fore=0.3, leg=0.14, thigh=0.41, shin=0.38, lean=0.06))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    pale, iron = col("eee4c8"), col("4a4c5c")
    bones_body(m, pale, rib=(0.215, 0.036), thin=0.05, knob=0.078, tris=(700, 640), cavity=col("7a1420"), ribs=5)
    m.solid(move(lathe([(0, -0.09), (0.08, 0), (0, 0.1)], 7), c + (0, 0.02, 0.1)), col("ff3a20"), CHEST, glow=1.0)     # a burning heart
    skull(m, light(pale, 0.2), 1.35, (0, 0.17, 0.02), tris=460)
    # Crown.
    k = hd + (0, 0.4, -0.02)
    m.solid(move(lathe([(0.2, -0.06), (0.225, -0.03), (0.215, 0.05)], 16), k), GOLD, HEAD, angle=30)
    for n in range(8):
        r = turn(0, n * 45)
        tall = 0.27 if n % 2 == 0 else 0.16
        m.solid(move(blade([(0, 0, 0), (0, tall * 0.45, 0.02), (0, tall, 0.045)], [0.07, 0.05, 0], None, 0.025, (0, 0, 1)), k + r @ np.array((0, 0.03, 0.205)), r), light(GOLD, 0.15), HEAD, angle=20)
        if n % 2 == 0:
            m.solid(move(lathe([(0, -0.035), (0.035, 0), (0, 0.035)], 5), k + r @ np.array((0, 0.0, 0.235))), col("ff2a3a"), HEAD, glow=0.8)
    # Fur mantle, spiked shoulders of bone, a long red cloak.
    fur = col("5a4038")
    rng = np.random.default_rng(4)
    m.solid(move(lathe([(0.44, -0.07), (0.42, 0.05), (0.24, 0.14)], 18, (1, 0.72)), c + (0, 0.17, -0.02)), fur, CHEST, angle=60)
    for n in range(20):
        a = n * 18.0
        r = turn(0, a)
        at = c + (0, 0.13, -0.02) + r @ np.array((0, 0, 0.42)) * (1, 1, 0.74)
        m.solid(move(blade([(0, 0.05, -0.06), (0, 0.0, 0.03), (0, -0.13 - 0.05 * rng.uniform(), 0.06)], [0.06, 0.07, 0], None, 0.03, (0, 0.4, 1)), at, r), dark(fur, 0.25 * rng.uniform()), CHEST, angle=30)
    for part in (R_ARM, L_ARM):
        side = -1 if part == R_ARM else 1
        j = m.at[part]
        m.solid(move(lathe([(0.2, -0.06), (0.2, 0.02), (0.13, 0.12), (0, 0.16)], 10), j + (0.05 * side, 0.05, 0), turn(0, 0, -20 * side)), iron, part, angle=40)
        for q, z in enumerate((-0.1, 0.03, 0.13)):
            m.solid(move(horn([(0, 0, 0), (0.09 * side, 0.13, 0), (0.08 * side, 0.32 - 0.05 * q, 0)], 0.055, 6), j + (0.09 * side, 0.12, z)), pale, part, angle=60)
        m.solid(move(lathe([(0.1, -0.11), (0.14, 0.1)], 9), m.at[R_FORE if side < 0 else L_FORE] + (0, -0.16, 0)), iron, R_FORE if side < 0 else L_FORE, angle=30)
    blood = col("a5182a")
    m.solid(sheet(cloak(0.7, 1.15, c[1] + 0.2, 0.1, -0.2, -0.62, rows=9, cols=13, folds=4, depth=0.06, ragged=0.2, seed=7), 0.03), lambda v: np.outer(0.8 + 0.3 * np.sin(v[:, 0] * 13), blood), CHEST, angle=60, weights=cape_weights(m))
    m.solid(move(lathe([(0.21, -0.05), (0.235, 0), (0.21, 0.05)], 14, (1, 0.8)), h + (0, 0.07, 0)), GOLD, HIPS)
    flap(m, blood, 0, 0.17, 0.3, h[1] + 0.03, 0.2, 0.08, 2, 0.05, GOLD)
    flap(m, blood, 0, -0.14, 0.36, h[1] + 0.03, 0.2, 0.08, 3, 0.05, GOLD)
    fists(m, pale, 0.085, 60)
    plate_boot(m, iron, GOLD)
    # An axe with two faces.
    j = m.at[R_HAND]
    staff(m, R_HAND, -0.5, 1.2, 0.04, col("5a3a2a"))
    for way in (-1, 1):
        ts = np.linspace(-1, 1, 7)
        spine = [j + (0, way * (0.27 - 0.05 * t * t), 0.93 + 0.36 * t) for t in ts]
        wide = [0.02, 0.1, 0.14, 0.16, 0.14, 0.1, 0.02]
        inner_ = [0.0, 0.08, 0.16, 0.2, 0.16, 0.08, 0.0]
        e = blade(spine, wide if way < 0 else inner_, inner_ if way < 0 else wide, 0.035)
        m.solid(e, lambda v, w=way: np.where((np.abs(v[:, 1] - j[1]) > 0.33)[:, None], col("f4f0f0"), col("8f95a8")), R_HAND, angle=25)
    m.solid(move(chunk((0.1, 0.24, 0.2), 0.03), j + (0, 0, 0.93)), GOLD, R_HAND)
    m.solid(move(horn([(0, 0, 0), (0, 0.12, 0), (0, 0.24, 0)], 0.045, 6), j + (0, 0, 1.18), ALONG_Z), GOLD, R_HAND)
    return m.finish()


def king_sand():
    m = Model("king_sand", rig(hip=0.8, spine=0.2, chest=0.3, head=0.24, shoulder=0.47, lift=0.12, upper=0.36, fore=0.36, leg=0.2, thigh=0.36, shin=0.32, lean=0.14))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    rock, deep, fire = col("a87a58"), col("6e4a3a"), col("ff9a2a")
    # Glowing joints first; the slabs around them leave only cracks.
    for b, r in ((CHEST, 0.27), (SPINE, 0.2), (HIPS, 0.21), (R_ARM, 0.13), (L_ARM, 0.13), (R_FORE, 0.11), (L_FORE, 0.11), (R_SHIN, 0.12), (L_SHIN, 0.12), (HEAD, 0.12)):
        m.solid(move(lathe([(0, -r), (r * 0.8, -r * 0.5), (r * 0.8, r * 0.5), (0, r)], 7), m.at[b]), fire, b, glow=1.0)
    rng = np.random.default_rng(11)

    def stone(at, size, bone, tone=rock, rot=None, seed=0, taper=0.85):
        k = np.random.default_rng(seed + 50)
        pts = []
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1):
                    for cut in range(3):
                        q = np.array((x, y, z), float)
                        q[cut] *= 0.62 + 0.2 * k.uniform()
                        q *= 1 + 0.1 * (k.uniform(size=3) - 0.5)
                        q[[0, 2]] *= taper if y > 0 else 1
                        pts.append(q * np.asarray(size) * 0.5)
        m.solid(move(hull(pts), at, rot), np.asarray(tone) * (0.92 + 0.16 * rng.uniform()), bone, angle=18)
    stone(c + (0, 0.1, 0), (0.72, 0.46, 0.5), CHEST, rock, seed=1)
    stone(c + (0.17, 0.02, 0.2), (0.32, 0.34, 0.24), CHEST, light(rock, 0.1), turn(0, 12), 2)
    stone(c + (-0.17, 0.02, 0.2), (0.32, 0.34, 0.24), CHEST, light(rock, 0.1), turn(0, -12), 3)
    stone(c + (0, 0.22, -0.2), (0.6, 0.36, 0.34), CHEST, deep, turn(20), 4)
    stone(s + (0, 0.0, 0.02), (0.42, 0.22, 0.36), SPINE, deep, None, 5)
    stone(h + (0, -0.02, 0), (0.5, 0.24, 0.4), HIPS, rock, None, 6)
    stone(hd + (0, 0.13, 0.02), (0.32, 0.3, 0.32), HEAD, light(rock, 0.12), None, 7)
    stone(hd + (0, 0.24, 0.05), (0.36, 0.12, 0.34), HEAD, deep, turn(8), 8)
    for side in (-1, 1):
        m.solid(move(chunk((0.09, 0.045, 0.05), 0.01), hd + (0.075 * side, 0.15, 0.19), turn(0, 0, -14 * side)), col("ffd050"), HEAD, glow=1.0)
    for n in range(5):                                     # a ridge of slabs down the back
        stone(c + (0, 0.42 - 0.13 * n, -0.36 - 0.02 * n), (0.16, 0.36 - 0.03 * n, 0.12), CHEST if n < 3 else SPINE, light(deep, 0.1), turn(-38 - 6 * n), 20 + n, 0.35)
    for i, (side, a, f, hand, l, sh, foot) in enumerate(SIDES):
        q = 30 + i * 10
        stone(m.at[a] + (0.05 * side, 0.08, 0), (0.42, 0.36, 0.44), a, rock, turn(0, 0, -14 * side), q)
        stone(m.at[a] + (0.08 * side, 0.3, 0), (0.16, 0.3, 0.2), a, deep, turn(0, 0, -20 * side), q + 1, 0.4)
        stone(m.at[a] + (0, -0.2, 0), (0.24, 0.26, 0.26), a, deep, None, q + 2)
        stone(m.at[f] + (0, -0.18, 0.02), (0.34, 0.36, 0.36), f, rock, None, q + 3, 0.75)
        stone(m.at[hand] + (0, -0.04, 0.05), (0.36, 0.32, 0.38), hand, deep, None, q + 4, 1.0)
        for k in (-1, 0, 1):
            stone(m.at[hand] + (0.1 * k, -0.17, 0.14), (0.1, 0.18, 0.13), hand, light(rock, 0.1), turn(-20), q + 5 + k)
        stone(m.at[l] + (0, -0.16, 0), (0.28, 0.32, 0.3), l, rock, None, q + 7, 1.1)
        stone(m.at[sh] + (0, -0.18, 0), (0.32, 0.32, 0.34), sh, deep, None, q + 8, 0.8)
        stone(m.at[foot] + (0, 0.01, 0.06), (0.36, 0.16, 0.44), foot, rock, None, q + 9, 0.85)
    # Old carvings: a gold sun on the breast.
    m.solid(move(lathe([(0, 0.03), (0.09, 0.02), (0.1, 0)], 10), c + (0, 0.14, 0.31), ALONG_Z), GOLD, CHEST, glow=0.35)
    return m.finish(shade=0.7, tint=(0.7, 0.55, 0.65))


def king_ice():
    m = Model("king_ice", rig(hip=1.0, spine=0.17, chest=0.27, head=0.27, shoulder=0.28, upper=0.29, fore=0.28, leg=0.13, thigh=0.46, shin=0.42, lean=0.05))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    cloth, ice, bone, trim = col("27509a"), col("a8ecff"), col("dfe6ee"), col("cfe0f0")
    p = [ball(s + (0, 0.0, 0), (0.17, 0.2, 0.13), SPINE), ball(h, (0.2, 0.15, 0.16), HIPS)]
    m.blob(p, cloth, SPINE, k=0.05, voxel=0.02, tris=120)
    bones = [ring(c + (0, 0.14 - 0.09 * n, 0), 0.2 * (0.9, 1, 0.94, 0.8)[n], 0.032, CHEST, rot=turn(8), squash=(1, 1, 1.3)) for n in range(4)] + [cap(c + (0, 0.17, 0.14), c + (0, -0.1, 0.15), 0.036, 0.028, CHEST)]
    m.blob(bones, bone, CHEST, k=0.02, voxel=0.016, tris=420)
    m.solid(move(lathe([(0, -0.2), (0.13, -0.12), (0.16, 0.02), (0.13, 0.15), (0, 0.2)], 9, (1, 0.72)), c + (0, 0.02, 0)), col("1a2f66"), CHEST, angle=80)
    m.solid(move(lathe([(0, -0.09), (0.07, 0), (0, 0.1)], 6), c + (0, 0.02, 0.1)), col("60f0ff"), CHEST, glow=1.0, angle=10)
    sleeves = []
    for side, a, f, hand, *_ in SIDES:
        sleeves += [cap(m.at[a], m.at[f], 0.1, 0.095, a), cap(m.at[f], m.at[hand] + (0, 0.09, 0), 0.095, 0.08, f), cap(c + (0.1 * side, 0.13, 0), m.at[a], 0.08, 0.1, CHEST)]
    m.blob(sleeves, cloth, R_ARM, k=0.04, voxel=0.02, tris=360)
    cuffs(m, cloth, ice, 0.1, 0.23, 0.25)
    robe(m, cloth, h[1] + 0.08, 0.04, 0.2, 0.6, folds=9, depth=0.11, seg=36, rows=7, hem=ice, ragged=0.05, hold=0.6)
    robe(m, light(cloth, 0.18), h[1] + 0.09, 0.42, 0.22, 0.44, folds=6, depth=0.1, seg=24, rows=5, hem=trim, ragged=0.1, hold=0.6, seed=9)
    m.solid(move(lathe([(0.21, -0.05), (0.24, 0), (0.21, 0.05)], 14, (1, 0.82)), h + (0, 0.1, 0)), trim, HIPS)
    skull(m, light(bone, 0.3), 1.22, (0, 0.17, 0.02), eye=col("40f4ff"), tris=420, socket=col("14264a"))
    # Collar and crown of icicles.
    for n in range(9):
        a = (n - 4) * 27 + 180
        r = turn(0, a)
        m.solid(move(horn([(0, 0, 0), (0, 0.18, 0.05), (0, 0.44 - 0.035 * abs(n - 4), 0.16)], 0.062, 5), c + (0, 0.16, -0.02) + r @ np.array((0, 0, 0.24)), r), mix(ice, col("5aa8e8"), 0.25 * (n % 2)), CHEST, angle=15, glow=0.12)
    k = hd + (0, 0.35, -0.02)
    m.solid(move(lathe([(0.19, -0.05), (0.21, 0.04)], 12), k), trim, HEAD)
    for n in range(9):
        r = turn(0, n * 40)
        tall = (0.4, 0.22, 0.3)[n % 3]
        m.solid(move(horn([(0, 0, 0), (0, tall * 0.5, 0.02), (0, tall, 0.06)], 0.05, 5), k + r @ np.array((0, 0.02, 0.18)), r), ice, HEAD, angle=15, glow=0.25)
    for part in (R_ARM, L_ARM):
        side = -1 if part == R_ARM else 1
        j = m.at[part]
        m.solid(move(lathe([(0.2, -0.06), (0.19, 0.03), (0.12, 0.12), (0, 0.15)], 8), j + (0.04 * side, 0.05, 0), turn(0, 0, -18 * side)), trim, part, angle=25)
        for q in range(4):
            m.solid(move(horn([(0, 0, 0), (0.08 * side, 0.12, 0), (0.12 * side, 0.36 - 0.06 * q, 0)], 0.052, 5), j + (0.07 * side, 0.1, -0.12 + 0.09 * q)), ice, part, angle=15, glow=0.15)
    m.solid(sheet(cloak(0.6, 1.1, c[1] + 0.18, 0.08, -0.19, -0.66, rows=9, cols=13, folds=4, depth=0.06, ragged=0.22, seed=5), 0.03), lambda v: mix(np.tile(dark(cloth, 0.25), (len(v), 1)), np.tile(ice, (len(v), 1)), np.clip((0.5 - v[:, 1]) / 0.6, 0, 0.8)[:, None]), CHEST, angle=60, weights=cape_weights(m))
    fists(m, bone, 0.07, 50)
    staff(m, R_HAND, -0.75, 1.1, 0.034, col("8a9ab8"), 0.01)
    j = m.at[R_HAND] + (0, 0, 1.3)
    m.solid(move(lathe([(0, -0.22), (0.13, 0), (0, 0.26)], 6), j, ALONG_Z), col("7af6ff"), R_HAND, angle=10, glow=1.0)
    for n in range(6):
        r = turn(0, 0, n * 60)
        m.solid(move(blade([(0, 0.1, 0), (0, 0.24, 0.02), (0, 0.42 if n % 2 == 0 else 0.3, 0.06)], [0.03, 0.05, 0], None, 0.025, (0, 0, 1)), j + (0, 0, -0.06), r), ice, R_HAND, angle=15, glow=0.3)
    return m.finish()


def king_dragon():
    m = Model("king_dragon", rig(hip=0.9, spine=0.18, chest=0.3, head=0.26, shoulder=0.35, upper=0.32, fore=0.3, leg=0.16, thigh=0.41, shin=0.37, lean=0.1))
    c, s, h, hd = m.at[CHEST], m.at[SPINE], m.at[HIPS], m.at[HEAD]
    scale, belly, black, ember, horny = col("b3261a"), col("f0a04a"), col("3a2a30"), col("ff9a20"), col("ecdcb4")
    extra = [ball(s + (0, 0.04, 0.08), (0.17, 0.2, 0.12), SPINE, belly), ball(c + (0, 0.02, 0.11), (0.2, 0.18, 0.1), CHEST, belly), cap(c + (0, 0.16, 0.0), hd + (0, 0.06, 0), 0.14, 0.12, CHEST, scale)]
    for side, a, f, *_ in SIDES:
        extra.append(ball(m.at[a] + (0, -0.08, 0), (0.135, 0.16, 0.135), a, scale))
    humanoid(m, scale, scale, scale, arm=(0.12, 0.095, 0.08), leg=(0.16, 0.115, 0.085), torso=(0.3, 0.24, 0.2), waist=(0.21, 0.17), fore=dark(scale, 0.25), shin=dark(scale, 0.25), tris=1000, extra=extra)
    # The head of a dragon: brow, long jaws, a fan of horns.
    face = [ball(hd + (0, 0.14, 0.0), (0.16, 0.15, 0.18)), cap(hd + (0, 0.13, 0.1), hd + (0, 0.08, 0.4), 0.115, 0.07, squash=(1, 1.2, 1)), cap(hd + (0, 0.02, 0.08), hd + (0, -0.005, 0.34), 0.08, 0.045),
            cap(hd + (0.1, 0.22, 0.14), hd + (0.05, 0.2, 0.26), 0.045), cap(hd + (-0.1, 0.22, 0.14), hd + (-0.05, 0.2, 0.26), 0.045), ball(hd + (0.05, 0.115, 0.42), 0.035), ball(hd + (-0.05, 0.115, 0.42), 0.035)]
    m.blob(face, scale, HEAD, k=0.04, voxel=0.015, tris=480, cuts=[slab(hd + (0, 0.045, 0.34), (0.13, 0.012, 0.2), 0.008)], cut_color=ember)
    for side in (-1, 1):
        m.solid(move(lathe([(0, -0.03), (0.034, 0), (0, 0.03)], 6), hd + (0.1 * side, 0.175, 0.2)), col("ffe040"), HEAD, glow=1.0)
        for n in range(3):
            m.solid(move(horn([(0, 0, 0), (0, -0.035, 0.0), (0, -0.075, 0.0)], 0.018, 4), hd + (0.07 * side, 0.06, 0.2 + 0.075 * n)), horny, HEAD)
    m.both(horn([hd + (-0.09, 0.25, -0.02), hd + (-0.18, 0.38, -0.14), hd + (-0.23, 0.45, -0.34), hd + (-0.2, 0.47, -0.55)], 0.07, 7), horny, HEAD, HEAD, angle=60)
    m.both(horn([hd + (-0.14, 0.14, -0.04), hd + (-0.26, 0.17, -0.16), hd + (-0.31, 0.17, -0.32)], 0.045, 6), horny, HEAD, HEAD, angle=60)
    for n in range(5):
        m.solid(move(horn([(0, 0, 0), (0, 0.08, -0.04), (0, 0.15 - 0.012 * n, -0.11)], 0.04, 5), hd + (0, 0.28 - 0.05 * n, 0.04 - 0.1 * n)), black, HEAD if n < 3 else CHEST)
    # Wings: an arm, three fingers, and skin between them.
    root = c + (-0.12, 0.17, -0.17)
    wrist = root + (-0.5, 0.52, -0.16)
    tips = [root + (-1.25, 0.5, -0.4), root + (-1.12, -0.1, -0.5), root + (-0.72, -0.5, -0.46), root + (-0.1, -0.36, -0.2)]
    rows, cols = 5, 4
    m.both(tube([root, root + (-0.24, 0.32, -0.12), wrist], [0.07, 0.05, 0.05], 6), black, R_WING, L_WING, angle=60)
    m.both(horn([wrist, wrist + (-0.02, 0.12, 0.02), wrist + (-0.08, 0.2, 0.06)], 0.045, 5), horny, R_WING, L_WING)
    for tip in tips[:3]:
        m.both(tube(arc3(wrist, tip, (0, 0.06, -0.05), 5), [0.036, 0.032, 0.026, 0.018, 0.0], 5), black, R_WING, L_WING, angle=60)
    ends = [arc3(wrist, t, (0, 0.06, -0.05), rows) for t in tips[:3]] + [arc3(root + (-0.05, 0.05, -0.03), tips[3], (0, 0.0, -0.05), rows)]
    ends[3] = [mix(wrist if i == 0 else ends[3][i], ends[3][i], min(1.0, 0.3 + 0.2 * i)) for i in range(rows)]
    for a, b in zip(ends, ends[1:]):
        g = np.zeros((rows, 5, 3))
        for r in range(rows):
            t = r / (rows - 1)
            for q in range(5):
                u = q / 4
                scallop = 0.2 * math.sin(math.pi * u) * t * t
                p0 = mix(a[r], b[r], u)
                g[r, q] = mix(p0, wrist, scallop) + np.array((0, 0, -0.05)) * math.sin(math.pi * u) * t
        near = sheet(g, 0.018)
        paint = lambda v: mix(np.tile(col("e8622a"), (len(v), 1)), np.tile(col("7a1a1c"), (len(v), 1)), np.clip((np.abs(v[:, 0]) - 0.2) / 1.0, 0, 1)[:, None])
        m.both(near, paint, R_WING, L_WING, angle=60)
    tail = [h + (0, 0.0, -0.1), h + (0, -0.16, -0.36), h + (0.04, -0.42, -0.62), h + (0.1, -0.62, -0.95), h + (0.24, -0.68, -1.25), h + (0.42, -0.62, -1.5)]
    m.solid(tube(tail, [0.17, 0.14, 0.11, 0.08, 0.05, 0.0], 9), scale, TAIL, angle=60)
    for n in range(1, 5):
        m.solid(move(horn([(0, 0, 0), (0, 0.07, -0.03), (0, 0.14, -0.08)], 0.04, 5), tail[n] + (0, 0.12 - 0.02 * n, 0)), black, TAIL)
    # Half armour: one great shoulder of black iron, belt, clawed feet.
    for part in (R_ARM, L_ARM):
        side = -1 if part == R_ARM else 1
        j = m.at[part]
        m.solid(move(lathe([(0.21, -0.07), (0.205, 0.02), (0.13, 0.12), (0, 0.16)], 9), j + (0.04 * side, 0.05, 0), turn(0, 0, -20 * side)), black, part, angle=30)
        m.solid(move(lathe([(0.212, -0.085), (0.222, -0.06), (0.21, -0.04)], 9), j + (0.04 * side, 0.05, 0), turn(0, 0, -20 * side)), ember, part, glow=0.7)
        m.solid(move(horn([(0, 0, 0), (0.08 * side, 0.12, 0), (0.08 * side, 0.3, -0.04)], 0.055, 6), j + (0.1 * side, 0.13, 0)), horny, part, angle=60)
        fo = R_FORE if side < 0 else L_FORE
        m.solid(move(lathe([(0.1, -0.12), (0.14, 0.09)], 8), m.at[fo] + (0, -0.15, 0)), black, fo, angle=30)
        foot = m.at[R_FOOT if side < 0 else L_FOOT]
        for x in (-0.06, 0, 0.06):
            m.solid(move(horn([(0, 0, 0), (0, 0.01, 0.07), (0, -0.04, 0.13)], 0.032, 5), foot + (x, -0.01, 0.17)), horny, R_FOOT if side < 0 else L_FOOT)
    m.solid(move(lathe([(0.23, -0.06), (0.255, 0), (0.23, 0.06)], 12, (1, 0.84)), h + (0, 0.07, 0)), black, HIPS)
    m.solid(move(lathe([(0, 0.05), (0.07, 0.04), (0.09, 0)], 7), h + (0, 0.07, 0.21), ALONG_Z), ember, HIPS, glow=1.0)
    flap(m, black, 0, 0.21, 0.3, h[1] + 0.02, 0.32, 0.1, 2, 0.05, ember)
    feet(m, dark(scale, 0.3), 0.1, 0.25, 70)
    fists(m, dark(scale, 0.2), 0.1, 70)
    # A sword that has not cooled.
    j = m.at[R_HAND]
    spine = [j + (0, y, z) for y, z in ((0, 0.24), (-0.02, 0.55), (0.03, 0.88), (-0.02, 1.2), (0.03, 1.5), (0.1, 1.78))]
    m.solid(blade(spine, [0.09, 0.13, 0.1, 0.13, 0.1, 0], None, 0.035), lambda v: np.where((np.abs(v[:, 0] - j[0]) > 0.02)[:, None], col("ffb030"), col("ff6a18")), R_HAND, angle=20, glow=0.75)
    m.solid(tube(arc3(j + (0, -0.24, 0.26), j + (0, 0.24, 0.26), (0, 0, -0.09)), [0.0, 0.04, 0.05, 0.04, 0.0], 6), black, R_HAND)
    m.solid(tube([j + (0, 0, -0.2), j + (0, 0, 0.24)], 0.034, 6), col("5a2a20"), R_HAND)
    return m.finish()


ALL = [grunt, runner, brute, bomber, caster, elite, warlord, king_bone, king_sand, king_ice, king_dragon]

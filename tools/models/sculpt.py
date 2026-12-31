"""Sculpting kit for the game's models. Runs inside Blender (numpy, OpenVDB, bmesh); see build.py.

Everything is in the game's own axes: Y up, a figure looks towards +Z, its right hand is at -X, one unit is a metre.
A Model collects parts. Soft parts are distance fields melted together (blob), hard parts are plain meshes (lathe, tube,
blade, chunk, hull, sheet). finish() paints shade into the vertices: ambient occlusion, a height gradient, a little noise.
Colours are sRGB 0..1; the fourth channel of a finished vertex says how much it glows.
"""
import math
import struct

import bmesh
import bpy
import numpy as np
import openvdb as vdb
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HIPS, SPINE, CHEST, HEAD, R_ARM, R_FORE, L_ARM, L_FORE, R_LEG, R_SHIN, L_LEG, L_SHIN, R_HAND, L_HAND, R_FOOT, L_FOOT = range(16)
R_WING, L_WING, TAIL, CAPE, HEM = range(16, 21)          # moved by code, not by clips
BONES = 21
PARENT = [-1, 0, 1, 2, 2, 4, 2, 6, 0, 8, 0, 10, 5, 7, 9, 11, 2, 2, 0, 2, 19]


def rig(hip=0.9, spine=0.15, chest=0.25, head=0.25, shoulder=0.27, lift=0.12, upper=0.28, fore=0.26, leg=0.13, thigh=0.4, shin=0.38, lean=0.0):
    """Bone offsets from the parent, in the order of CharacterRig.offsets. `lean` moves the head forward."""
    o = np.zeros((BONES, 3))
    o[R_WING], o[L_WING] = (-0.12, 0.17, -0.17), (0.12, 0.17, -0.17)
    o[TAIL] = (0, 0, -0.1)
    o[CAPE], o[HEM] = (0, 0.18, -0.16), (0, -0.5, -0.06)
    o[HIPS] = (0, hip, 0)
    o[SPINE] = (0, spine, 0)
    o[CHEST] = (0, chest, 0)
    o[HEAD] = (0, head, lean)
    for side, arm, fo, hand, le, sh, foot in ((-1, R_ARM, R_FORE, R_HAND, R_LEG, R_SHIN, R_FOOT), (1, L_ARM, L_FORE, L_HAND, L_LEG, L_SHIN, L_FOOT)):
        o[arm] = (shoulder * side, lift, 0)
        o[fo] = (0, -upper, 0)
        o[hand] = (0, -fore, 0)
        o[le] = (leg * side, -0.05, 0)
        o[sh] = (0, -thigh, 0)
        o[foot] = (0, -shin, 0)
    return o


def col(r, g=None, b=None):
    """col(0.2, 0.3, 0.4) or col('8a5a30')."""
    if isinstance(r, str):
        return np.array([int(r[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])
    return np.array([r, g, b], float)


def mix(a, b, t):
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def dark(c, t):
    return np.asarray(c) * (1 - t)


def light(c, t):
    return np.asarray(c) + (1 - np.asarray(c)) * t


def turn(x=0.0, y=0.0, z=0.0):
    """Rotation matrix from degrees, applied z first, then x, then y."""
    x, y, z = (math.radians(v) for v in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return ry @ rx @ rz


ALONG_Z = turn(90)       # what was built along +Y now points at +Z
I3 = np.eye(3)


# --- distance fields -------------------------------------------------------------------------------------------------

class Prim:
    def __init__(self, f, lo, hi, bone=None, color=None):
        self.f, self.lo, self.hi, self.bone, self.color = f, np.asarray(lo, float), np.asarray(hi, float), bone, color


def ball(c, r, bone=None, color=None, rot=None):
    c = np.asarray(c, float)
    r = np.full(3, r) if np.isscalar(r) else np.asarray(r, float)
    big = float(r.max())

    def f(p):
        q = p - c
        if rot is not None:
            q = q @ rot
        if r.min() == big:
            return np.linalg.norm(q, axis=1) - big
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / (r * r), axis=1)
        return np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -r.min())
    return Prim(f, c - big, c + big, bone, color)


def cap(a, b, ra, rb=None, bone=None, color=None, squash=(1, 1, 1)):
    """A capsule from a to b whose radius changes; squash > 1 makes it thinner along that axis."""
    a, b, rb = np.asarray(a, float), np.asarray(b, float), ra if rb is None else rb
    s = np.asarray(squash, float)
    ba = (b - a) * s
    n = max(float(ba @ ba), 1e-9)

    def f(p):
        pa = (p - a) * s
        t = np.clip(pa @ ba / n, 0, 1)
        return (np.linalg.norm(pa - t[:, None] * ba, axis=1) - (ra + (rb - ra) * t)) / s.max()
    m = max(ra, rb) / s.min()
    return Prim(f, np.minimum(a, b) - m, np.maximum(a, b) + m, bone, color)


def slab(c, half, r=0.02, bone=None, color=None, rot=None):
    c, half = np.asarray(c, float), np.asarray(half, float)
    far = float(np.linalg.norm(half))

    def f(p):
        q = p - c
        if rot is not None:
            q = q @ rot
        q = np.abs(q) - (half - r)
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - r
    return Prim(f, c - far, c + far, bone, color)


def ring(c, big, small, bone=None, color=None, rot=None, squash=(1, 1, 1)):
    """A torus around +Y."""
    c, s = np.asarray(c, float), np.asarray(squash, float)

    def f(p):
        q = p - c
        if rot is not None:
            q = q @ rot
        q = q * s
        return (np.hypot(np.hypot(q[:, 0], q[:, 2]) - big, q[:, 1]) - small) / s.max()
    m = (big + small) / s.min()
    return Prim(f, c - m, c + m, bone, color)


def _smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def _field(prims, cuts, k, p, ck):
    d = None
    for q in prims:
        e = q.f(p)
        d = e if d is None else _smin(d, e, k)
    for q in cuts:
        d = -_smin(-d, q.f(p), ck)
    return d


# --- plain meshes: every builder returns (vertices, faces) --------------------------------------------------------------

def lathe(profile, seg=12, squash=(1, 1), arc=360.0, start=0.0):
    """Turns [(radius, height), ...] around +Y. A radius of 0 closes to a point."""
    v, f, rows = [], [], []
    full = arc >= 359.9
    for r, y in profile:
        if r <= 1e-6:
            rows.append([len(v)])
            v.append((0, y, 0))
            continue
        row = []
        for i in range(seg if full else seg + 1):
            a = math.radians(start + arc * i / seg)
            row.append(len(v))
            v.append((math.sin(a) * r * squash[0], y, math.cos(a) * r * squash[1]))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(seg):
            j = (i + 1) % seg if full else i + 1
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                f.append((a[0], b[j], b[i]))
            elif len(b) == 1:
                f.append((a[i], a[j], b[0]))
            else:
                f.append((a[i], a[j], b[j], b[i]))
    if full:
        if len(rows[0]) > 1:
            f.append(tuple(reversed(rows[0])))
        if len(rows[-1]) > 1:
            f.append(tuple(rows[-1]))
    return np.array(v, float), f


def tube(points, radii, seg=8, flat=1.0, up=(0, 1, 0)):
    """A tube through the points; radius 0 at an end makes a tip. `flat` < 1 squeezes it along `up`."""
    pts = np.asarray(points, float)
    radii = [radii] * len(pts) if np.isscalar(radii) else radii
    v, f, rows = [], [], []
    up = np.asarray(up, float)
    side = None
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-9)
        if side is None:
            side = np.cross(up, d)
            if np.linalg.norm(side) < 0.1:
                side = np.cross((0, 0, 1.0), d)
                if np.linalg.norm(side) < 0.1:
                    side = np.cross((1.0, 0, 0), d)
        side = side - d * (side @ d)
        side /= np.linalg.norm(side)
        other = np.cross(d, side)
        if radii[i] <= 1e-6:
            rows.append([len(v)])
            v.append(p)
            continue
        row = []
        for s in range(seg):
            a = math.tau * s / seg
            row.append(len(v))
            v.append(p + side * math.cos(a) * radii[i] + other * math.sin(a) * radii[i] * flat)
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                f.append((a[0], b[j], b[i]))
            elif len(b) == 1:
                f.append((a[i], a[j], b[0]))
            else:
                f.append((a[i], a[j], b[j], b[i]))
    if len(rows[0]) > 1:
        f.append(tuple(reversed(rows[0])))
    if len(rows[-1]) > 1:
        f.append(tuple(rows[-1]))
    return np.array(v, float), f


def blade(spine, left, right=None, thick=0.02, normal=(1, 0, 0)):
    """A flat thing with a ridge and two sharp edges: swords, leaves, feathers, ears.
    spine: points; left/right: how far each edge is from the spine there. Ends with width 0 are points.
    Vertices come in fours: left edge, ridge, right edge, ridge of the back."""
    pts = np.asarray(spine, float)
    right = left if right is None else right
    n = np.asarray(normal, float)
    n /= np.linalg.norm(n)
    v, f = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-9)
        s = np.cross(n, d)
        s /= max(np.linalg.norm(s), 1e-9)
        t = thick * min(1.0, (left[i] + right[i]) * 6.0)
        v += [p + s * left[i], p + n * t, p - s * right[i], p - n * t]
    for i in range(len(pts) - 1):
        a, b = i * 4, i * 4 + 4
        for k in range(4):
            m = (k + 1) % 4
            f.append((a + k, a + m, b + m, b + k))
    f.append((3, 2, 1, 0))
    e = (len(pts) - 1) * 4
    f.append((e, e + 1, e + 2, e + 3))
    return np.array(v, float), f


def chunk(size, bevel=0.02, taper=1.0, seg=1, jitter=0.0, seed=0):
    """A box with broken edges. `taper` scales its top."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    rng = np.random.default_rng(seed)
    for x in bm.verts:
        k = taper if x.co.y > 0 else 1.0
        x.co = Vector((x.co.x * size[0] * k, x.co.y * size[1], x.co.z * size[2] * k))
        if jitter:
            x.co += Vector(rng.uniform(-jitter, jitter, 3))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=seg, affect='EDGES', profile=0.5)
    return _from_bmesh(bm)


def hull(points):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    r = bmesh.ops.convex_hull(bm, input=list(bm.verts))
    junk = list({g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk:
        bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=0.06, verts=list(bm.verts), edges=list(bm.edges))
    return _from_bmesh(bm)


def _from_bmesh(bm):
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.verts.index_update()
    v = np.array([tuple(x.co) for x in bm.verts], float)
    f = [tuple(x.index for x in face.verts) for face in bm.faces]
    bm.free()
    return v, f


def sheet(grid, thick=0.02):
    """Cloth: rows of points (top to bottom), seen from both sides. Vertex order: rows of the front, then of the back."""
    g = np.asarray(grid, float)
    h, w = g.shape[:2]
    du = np.gradient(g, axis=1)
    dv = np.gradient(g, axis=0)
    n = np.cross(du, dv)
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    v = np.concatenate([(g + n * thick * 0.5).reshape(-1, 3), (g - n * thick * 0.5).reshape(-1, 3)])
    f = []
    o = h * w
    for y in range(h - 1):
        for x in range(w - 1):
            a, b, c, d = y * w + x, y * w + x + 1, (y + 1) * w + x + 1, (y + 1) * w + x
            f.append((a, b, c, d))
            f.append((o + d, o + c, o + b, o + a))
    rim = [(0, x) for x in range(w)] + [(y, w - 1) for y in range(1, h)] + [(h - 1, x) for x in range(w - 2, -1, -1)] + [(y, 0) for y in range(h - 2, 0, -1)]
    for i, p in enumerate(rim):
        q = rim[(i + 1) % len(rim)]
        a, b = p[0] * w + p[1], q[0] * w + q[1]
        f.append((b, a, o + a, o + b))
    return v, f


def cloak(top, bottom, y0, y1, z0, z1, rows=7, cols=9, folds=3, depth=0.03, curl=0.35, ragged=0.0, seed=1):
    """Points for a cape hanging behind a figure. top/bottom = width, z = how far behind, curl wraps the sides forward."""
    rng = np.random.default_rng(seed)
    g = np.zeros((rows, cols, 3))
    tears = rng.uniform(0, 1, cols)
    for r in range(rows):
        t = r / (rows - 1)
        w = top + (bottom - top) * (t ** 0.8)
        for c in range(cols):
            u = c / (cols - 1) * 2 - 1
            y = y0 + (y1 - y0) * t
            if r == rows - 1:
                y += ragged * tears[c]
            z = z0 + (z1 - z0) * (t ** 1.3) + curl * w * 0.5 * (u * u)
            z += depth * t * math.sin(u * math.pi * folds + 0.6)
            g[r, c] = (u * w * 0.5 * (1 - 0.12 * u * u), y, z)
    return g


def move(part, at=(0, 0, 0), rot=None, size=1.0):
    v, f = part
    v = v * np.asarray(size, float)
    if rot is not None:
        v = v @ rot.T
    if np.linalg.det(np.diag(np.broadcast_to(np.asarray(size, float), 3))) < 0:
        f = [tuple(reversed(x)) for x in f]
    return v + np.asarray(at, float), f


def mirror(part):
    v, f = part
    return v * np.array([-1.0, 1, 1]), [tuple(reversed(x)) for x in f]


# --- a model ----------------------------------------------------------------------------------------------------------

def _corner_normals(v, faces, angle):
    """Splits vertices where the surface bends more than `angle` degrees."""
    fn = []
    for f in faces:
        n = np.zeros(3)
        for i in range(len(f)):               # Newell, so uneven faces are fine
            a, b = v[f[i]], v[f[(i + 1) % len(f)]]
            n += np.cross(a, b)
        size = np.linalg.norm(n)
        fn.append(n / size if size > 1e-12 else n)
    fan = {}
    for i, f in enumerate(faces):
        for x in f:
            fan.setdefault(x, []).append(i)
    limit = math.cos(math.radians(angle))
    out_v, out_n, src, seen, tris = [], [], [], {}, []
    for i, f in enumerate(faces):
        ids = []
        for x in f:
            n = np.zeros(3)
            for j in fan[x]:
                if fn[i] @ fn[j] >= limit - 1e-6:
                    n += fn[j]
            n /= max(np.linalg.norm(n), 1e-9)
            key = (x, tuple(np.round(n, 3)))
            if key not in seen:
                seen[key] = len(out_v)
                out_v.append(v[x])
                out_n.append(n)
                src.append(x)
            ids.append(seen[key])
        for k in range(1, len(ids) - 1):
            tris.append((ids[0], ids[k], ids[k + 1]))
    return np.array(out_v), np.array(out_n), np.array(src), tris


class Model:
    def __init__(self, name, offsets=None):
        self.name = name
        self.offsets = rig() if offsets is None else offsets
        self.at = np.zeros((BONES, 3))
        for b in range(BONES):
            self.at[b] = self.offsets[b] + (self.at[PARENT[b]] if PARENT[b] >= 0 else 0)
        self.v, self.n, self.c, self.g, self.b, self.w, self.t, self.free = [], [], [], [], [], [], [], []
        self.count = 0

    def j(self, bone, x=0.0, y=0.0, z=0.0):
        """A point near a joint."""
        return self.at[bone] + (x, y, z)

    def _add(self, v, n, c, bones, weights, tris, glow, ao):
        k = len(v)
        self.v.append(np.asarray(v, float))
        self.n.append(np.asarray(n, float))
        self.c.append(np.broadcast_to(np.asarray(c, float), (k, 3)).copy())
        self.g.append(np.broadcast_to(np.asarray(glow, float), (k,)).copy())
        self.b.append(np.broadcast_to(np.asarray(bones), (k, 4)).copy())
        self.w.append(np.broadcast_to(np.asarray(weights, float), (k, 4)).copy())
        self.free.append(np.full(k, not ao))
        self.t.append(np.asarray(tris, int) + self.count)
        self.count += k

    def blob(self, prims, color, bone=0, k=0.04, voxel=0.016, tris=300, cuts=(), cut_k=0.012, cut_color=None, soft=0.07, glow=0.0, blend=0.012):
        """Melts the prims into one skin. Prims may carry their own bone and colour."""
        lo = np.min([q.lo for q in prims], axis=0) - voxel * 4
        hi = np.max([q.hi for q in prims], axis=0) + voxel * 4
        size = np.ceil((hi - lo) / voxel).astype(int) + 1
        ax = [lo[i] + np.arange(size[i]) * voxel for i in range(3)]
        p = np.stack(np.meshgrid(*ax, indexing="ij"), axis=-1).reshape(-1, 3)
        d = _field(prims, cuts, k, p, cut_k).reshape(size)
        grid = vdb.FloatGrid(voxel * 3)
        grid.copyFromArray(np.clip(d / voxel, -3, 3).astype(np.float32) * voxel)
        grid.gridClass = vdb.GridClass.LEVEL_SET
        pts, t3, t4 = grid.convertToPolygons(isovalue=0.0, adaptivity=0.0)
        v = np.asarray(pts, float) * voxel + lo
        faces = [tuple(int(i) for i in x) for x in t3] + [tuple(int(i) for i in x) for x in t4]
        v, faces = _decimate(v, faces, tris)

        def field(q):
            return _field(prims, cuts, k, q, cut_k)
        # Pull the thinned mesh back onto the real surface, then take smooth normals from the field.
        e = voxel * 0.7
        for step in range(3):
            g = np.stack([field(v + np.eye(3)[i] * e) - field(v - np.eye(3)[i] * e) for i in range(3)], axis=1)
            g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
            if step < 2:
                v = v - g * np.clip(field(v), -voxel, voxel)[:, None]
        each = np.stack([q.f(v) for q in prims], axis=1)
        near = each.min(axis=1, keepdims=True)
        share = np.maximum(1 - (each - near) / soft, 0) ** 2
        total = np.zeros((len(v), BONES))
        for i, q in enumerate(prims):
            total[:, bone if q.bone is None else q.bone] += share[:, i]
        order = np.argsort(-total, axis=1)[:, :4]
        w = np.take_along_axis(total, order, axis=1)
        w /= w.sum(axis=1, keepdims=True)
        tone = np.maximum(1 - (each - near) / blend, 0) + 1e-9 * (each == near)
        tone /= tone.sum(axis=1, keepdims=True)
        c = tone @ np.array([color if q.color is None else q.color for q in prims], float)
        if cuts and cut_color is not None:
            inside = np.min([q.f(v) for q in cuts], axis=0)
            c = mix(c, cut_color, np.clip(1 - np.abs(inside) / (voxel * 1.2), 0, 1)[:, None])
        out = []
        for f in faces:                       # outward is where the field grows
            a, b, x = v[f[0]], v[f[1]], v[f[2]]
            out.append(f if np.cross(b - a, x - a) @ (g[f[0]] + g[f[1]] + g[f[2]]) >= 0 else (f[0], f[2], f[1]))
        self._add(v, g, c, order, w, out, glow, True)
        return self

    def solid(self, part, color, bone=0, angle=40, glow=0.0, ao=True, weights=None, flip=False):
        """A plain mesh. `color` may be one colour or a function of the vertices; `weights` a function returning {bone: array}."""
        v, faces = part
        # Turn the whole thing outside out if it was built inside out.
        inside = 0.0
        for f in faces:
            for k in range(1, len(f) - 1):
                inside += np.dot(v[f[0]], np.cross(v[f[k]], v[f[k + 1]]))
        if (inside < 0) != flip:
            faces = [tuple(reversed(f)) for f in faces]
        vv, n, src, tris = _corner_normals(v, faces, angle)
        c = color(vv) if callable(color) else color
        if isinstance(c, np.ndarray) and c.ndim == 2 and len(c) != len(vv):
            c = c[src]
        if weights is None:
            self._add(vv, n, c, (bone, 0, 0, 0), (1, 0, 0, 0), tris, glow, ao)
        else:
            total = np.zeros((len(vv), BONES))
            for b, x in weights(vv).items():
                total[:, b] += np.maximum(x, 0)
            total /= np.maximum(total.sum(axis=1, keepdims=True), 1e-9)
            order = np.argsort(-total, axis=1)[:, :4]
            w = np.take_along_axis(total, order, axis=1)
            self._add(vv, n, c, order, w / w.sum(axis=1, keepdims=True), tris, glow, ao)
        return self

    def both(self, part, color, right, left, **kw):
        """The same part on both sides; it is given for the character's right (-X)."""
        self.solid(part, color, right, **kw)
        self.solid(mirror(part), color, left, **kw)
        return self

    def finish(self, shade=0.62, ground=0.72, top=1.1, reach=0.4, noise=0.05, floor=True, tint=(0.62, 0.6, 0.8), size=1.0):
        v, n, c = np.concatenate(self.v) * size, np.concatenate(self.n), np.concatenate(self.c)
        g, b, w, t = np.concatenate(self.g), np.concatenate(self.b), np.concatenate(self.w), np.concatenate(self.t)
        free = np.concatenate(self.free)
        area = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1)
        t = t[area > 1e-9]
        n[np.linalg.norm(n, axis=1) < 0.5] = (0, 1, 0)
        reach *= size
        polys = [tuple(int(i) for i in x) for x in t]
        tree = BVHTree.FromPolygons([tuple(x) for x in v], polys)
        dirs = _hemisphere(28)
        ao = np.ones(len(v))
        for i in range(len(v)):
            nn = n[i]
            if free[i] or g[i] > 0.5 or nn @ nn < 0.5:
                continue
            side = np.cross(nn, (0, 1, 0) if abs(nn[1]) < 0.9 else (1, 0, 0))
            side /= np.linalg.norm(side)
            other = np.cross(nn, side)
            start = Vector(v[i] + nn * 0.006 * size)
            blocked = 0.0
            for d in dirs:
                way = side * d[0] + other * d[1] + nn * d[2]
                hit = tree.ray_cast(start, Vector(way), reach)
                if hit[3] is not None:
                    blocked += 1.0 - 0.6 * hit[3] / reach
                elif floor and way[1] < -0.02 and -v[i][1] / way[1] < reach:
                    blocked += 1.0 - 0.6 * (-v[i][1] / way[1]) / reach
            ao[i] = 1.0 - blocked / len(dirs)
        high = max(v[:, 1].max(), 1e-6)
        low = v[:, 1].min()
        h = np.clip((v[:, 1] - low) / (high - low), 0, 1)
        light_ = ground + (top - ground) * h ** 0.8
        light_ *= 0.93 + 0.1 * np.clip(n[:, 1], -0.5, 1)
        deep = np.clip((1 - ao) * 1.35, 0, 1) * shade
        shadow = mix(np.ones(3), np.asarray(tint), 1.0)
        k = (1 - deep)[:, None] * (1 - deep[:, None] * (1 - shadow))
        if noise:
            wob = np.sin(v[:, 0] * 9.1 / size + 1.3) * np.sin(v[:, 1] * 7.7 / size + 0.4) * np.sin(v[:, 2] * 8.3 / size + 2.1)
            light_ *= 1 + noise * wob
        lit = np.where((free | (g > 0.5))[:, None], c, c * k * light_[:, None])
        rgba = np.concatenate([np.clip(lit, 0, 1), g[:, None]], axis=1)
        self.offsets = np.asarray(self.offsets) * size
        self.out = (v, n, rgba, b, w, t)
        return self

    def write(self, path):
        v, n, c, b, w, t = self.out
        with open(path, "wb") as fh:
            fh.write(struct.pack("<4sII", b"SWM1", len(v), len(t) * 3))
            fh.write((np.asarray(self.offsets) * 1.0).astype("<f4").tobytes())
            fh.write(v.astype("<f4").tobytes())
            fh.write(n.astype("<f4").tobytes())
            fh.write((c * 255 + 0.5).astype("u1").tobytes())
            fh.write(b.astype("u1").tobytes())
            fh.write(w.astype("<f4").tobytes())
            fh.write(t.astype("<i4").tobytes())
        print("MODEL %-18s %5d vertices %5d triangles  %.2f x %.2f x %.2f m" % (self.name, len(v), len(t), *(v.max(0) - v.min(0))))


def _hemisphere(count):
    out = []
    for i in range(count):
        r = math.sqrt((i + 0.5) / count)
        a = i * 2.399963
        out.append((r * math.cos(a), r * math.sin(a), math.sqrt(max(0.0, 1 - r * r))))
    return np.array(out)


def _decimate(v, faces, tris):
    mesh = bpy.data.meshes.new("part")
    mesh.from_pydata([tuple(x) for x in v], [], faces)
    mesh.update()
    total = sum(len(f) - 2 for f in faces)
    obj = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(obj)
    if total > tris:
        m = obj.modifiers.new("thin", 'DECIMATE')
        m.decimate_type = 'COLLAPSE'
        m.ratio = tris / total
        m.use_collapse_triangulate = True
    else:
        obj.modifiers.new("tri", 'TRIANGULATE')
    dg = bpy.context.evaluated_depsgraph_get()
    done = obj.evaluated_get(dg).to_mesh()
    done.calc_loop_triangles()
    out_v = np.zeros(len(done.vertices) * 3)
    done.vertices.foreach_get("co", out_v)
    out_f = [tuple(x.vertices) for x in done.loop_triangles]
    obj.evaluated_get(dg).to_mesh_clear()
    bpy.data.objects.remove(obj)
    bpy.data.meshes.remove(mesh)
    return out_v.reshape(-1, 3), out_f

"""The noise every explosion, flame, trail and scorch mark is cut from: game/assets/vfx/noise.png, 256x256, seamless.
Red: soft clouds. Green: round lumps. Blue: thin veins. Each channel is spread evenly over 0..1, so a threshold of 0.3
always cuts away 30 % of the surface. Run from the project root: python tools/make_noise.py, then --import."""
import os
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(11)


def even(a):
    """The same picture with every brightness equally common."""
    order = a.ravel().argsort().argsort()
    return (order / (a.size - 1)).reshape(a.shape)


def clouds(cells, octaves, seed):
    """Gradient noise that repeats after N pixels."""
    r = np.random.default_rng(seed)
    out = np.zeros((N, N))
    for o in range(octaves):
        c = cells * 2 ** o
        ang = r.random((c, c)) * 2 * np.pi
        gx, gy = np.cos(ang), np.sin(ang)
        p = np.arange(N) * c / N
        x, y = np.meshgrid(p, p)
        x0, y0 = x.astype(int), y.astype(int)
        fx, fy = x - x0, y - y0
        u, v = fx ** 3 * (fx * (fx * 6 - 15) + 10), fy ** 3 * (fy * (fy * 6 - 15) + 10)
        dot = lambda i, j: gx[(y0 + j) % c, (x0 + i) % c] * (fx - i) + gy[(y0 + j) % c, (x0 + i) % c] * (fy - j)
        out += (dot(0, 0) * (1 - u) * (1 - v) + dot(1, 0) * u * (1 - v) + dot(0, 1) * (1 - u) * v + dot(1, 1) * u * v) * 0.5 ** o
    return out


def lumps(points):
    """Distance to the nearest of some scattered points, seamless, high in the middle of each lump."""
    p = rng.random((points, 2)) * N
    y, x = np.mgrid[0:N, 0:N]
    best = np.full((N, N), 1e9)
    for px, py in p:
        dx, dy = np.abs(x - px), np.abs(y - py)
        dx, dy = np.minimum(dx, N - dx), np.minimum(dy, N - dy)
        best = np.minimum(best, dx * dx + dy * dy)
    return -np.sqrt(best)


soft = clouds(4, 3, 1)
bent = np.take_along_axis(lumps(26), np.arange(N)[None, :].repeat(N, 0), 1) + 7.0 * clouds(5, 2, 2)
veins = -np.abs(clouds(4, 3, 3))
img = np.stack([even(soft), even(bent), even(veins)], -1)
os.makedirs("game/assets/vfx", exist_ok=True)
Image.fromarray((img * 255).astype(np.uint8)).save("game/assets/vfx/noise.png")

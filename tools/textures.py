"""重新生成 shaders/tex 里的噪声图。平时用不着，图已经放在仓库里了。要先装 requirements.txt 里的库，跑一次大约两分钟。

Regenerates the noise textures in shaders/tex. They are already committed, so you rarely need this.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "shaders"


def worley(size, cells, seed):
    """到最近的点有多远，四边能接上。"""
    rng = np.random.default_rng(seed)
    points = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells), indexing="ij"), -1).reshape(-1, 2) + rng.random((cells * cells, 2))) / cells
    y, x = np.mgrid[0:size, 0:size] / size
    best = np.full((size, size), 9.0)
    for px, py in points:
        dx, dy = np.abs(x - px), np.abs(y - py)
        best = np.minimum(best, np.minimum(dx, 1 - dx) ** 2 + np.minimum(dy, 1 - dy) ** 2)
    return np.sqrt(best) * cells


def smooth(size, cells, seed):
    """平滑的随机起伏，四边能接上。"""
    grid = np.random.default_rng(seed).random((cells, cells))
    at = np.arange(size) * cells / size
    i, f = at.astype(int), at % 1
    f = f * f * f * (f * (f * 6 - 15) + 10)
    a = grid[i % cells][:, i % cells] * (1 - f)[None] + grid[i % cells][:, (i + 1) % cells] * f[None]
    b = grid[(i + 1) % cells][:, i % cells] * (1 - f)[None] + grid[(i + 1) % cells][:, (i + 1) % cells] * f[None]
    return a * (1 - f)[:, None] + b * f[:, None]


def level(a):
    lo, hi = np.percentile(a, [0.5, 99.5])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(size=256):
    fbm = lambda f, base, octaves, seed: sum(f(size, base * 2 ** i, seed + i) * 0.5 ** i for i in range(octaves))
    puffy = level(1 - fbm(worley, 5, 4, 10))
    clouds = level(level(fbm(smooth, 3, 5, 20)) * 0.62 + puffy * 0.38)
    detail = level(fbm(worley, 8, 3, 30))
    waves = level(fbm(smooth, 6, 4, 40) + 0.35 * (1 - np.abs(level(fbm(smooth, 9, 3, 50)) * 2 - 1)))
    white = np.random.default_rng(60).random((size, size))
    image = np.stack([clouds, detail, waves, white], -1)
    (ROOT / "tex").mkdir(exist_ok=True)
    Image.fromarray((image * 255 + 0.5).astype(np.uint8), "RGBA").save(ROOT / "tex/noise.png")


def worley3(size, cells, seed):
    """立体的：到最近的点有多远，六面能接上。"""
    points = np.random.default_rng(seed).random((cells, cells, cells, 3))
    at = (np.arange(size) + 0.5) * cells / size
    i, f = at.astype(int), at % 1
    best = np.full((size, size, size), 9.0, np.float32)
    for dz in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                p = points[np.ix_((i + dz) % cells, (i + dy) % cells, (i + dx) % cells)]
                far = (p[..., 0] + dx - f[None, None, :]) ** 2 + (p[..., 1] + dy - f[None, :, None]) ** 2 + (p[..., 2] + dz - f[:, None, None]) ** 2
                best = np.minimum(best, far.astype(np.float32))
    return np.sqrt(best)


def perlin3(size, cells, seed):
    """立体的平滑起伏，六面能接上。"""
    g = np.random.default_rng(seed).normal(size=(cells, cells, cells, 3))
    g /= np.linalg.norm(g, axis=-1, keepdims=True)
    at = (np.arange(size) + 0.5) * cells / size
    i, f = at.astype(int), at % 1
    s = f * f * f * (f * (f * 6 - 15) + 10)
    out = np.zeros((size, size, size), np.float32)
    for dz in (0, 1):
        for dy in (0, 1):
            for dx in (0, 1):
                v = g[np.ix_((i + dz) % cells, (i + dy) % cells, (i + dx) % cells)]
                dot = v[..., 0] * (f[None, None, :] - dx) + v[..., 1] * (f[None, :, None] - dy) + v[..., 2] * (f[:, None, None] - dz)
                w = lambda k, d: s if d else 1 - s
                out += (dot * w(0, dz)[:, None, None] * w(0, dy)[None, :, None] * w(0, dx)[None, None, :]).astype(np.float32)
    return out


def puffs(size=96):
    """云用的立体噪声。红：一团一团的大形状；绿：边上的小疙瘩。越大越实。"""
    fbm = lambda f, base, octaves, seed, fall: sum(f(size, base * 2 ** i, seed + i) * fall ** i for i in range(octaves))
    round_ = level(-fbm(worley3, 4, 3, 110, 0.5))
    big = level(level(fbm(perlin3, 4, 3, 120, 0.5)) * 0.5 + round_ * 0.5)
    small = level(-fbm(worley3, 5, 3, 130, 0.55))
    (ROOT / "tex/clouds.bin").write_bytes((np.stack([big, small], -1) * 255 + 0.5).astype(np.uint8).tobytes())
    (ROOT / "tex/clouds.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def feathers(size=1024):
    """高空的薄云：像被风扯开的羽毛，头上浓、尾巴越拖越淡，一片一片的。四边能接上。做一次要一分钟。"""
    rng = np.random.default_rng(7)
    f = np.fft.fftfreq(size) * size
    k = np.hypot(f[:, None], f[None])
    k[0, 0] = 1
    ease = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

    def field(lo, hi, fall):
        """波长在 size/hi 到 size/lo 之间的随机起伏，平均 0，标准差 1。"""
        keep = k ** (-fall / 2) / (1 + np.exp(np.clip((lo - k) * 4 / lo, -50, 50))) / (1 + np.exp(np.clip((k - hi) * 4 / hi, -50, 50)))
        a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * keep).real
        return ((a - a.mean()) / a.std()).astype(np.float32)

    def at(a, y, x):
        y0, x0 = np.floor(y).astype(np.int32), np.floor(x).astype(np.int32)
        v, u = y - y0, x - x0
        y0, x0 = y0 % size, x0 % size
        y1, x1 = (y0 + 1) % size, (x0 + 1) % size
        return (a[y0, x0] * (1 - u) + a[y0, x1] * u) * (1 - v) + (a[y1, x0] * (1 - u) + a[y1, x1] * u) * v

    turn = field(1, 4, 3.0) * 0.42                  # 风大致沿着竖直方向吹，慢慢拐弯
    way = np.cos(turn), np.sin(turn)

    def drag(a, steps, fade, hop=1.5):
        """顺着风把噪声拖长。"""
        y, x = np.mgrid[0:size, 0:size].astype(np.float32)
        out = np.zeros_like(a)
        for i in range(steps):
            out += at(a, y, x) * np.float32(np.exp(-i * hop / fade))
            y, x = y - at(way[0], y, x) * hop, x - at(way[1], y, x) * hop
        return (out - out.mean()) / out.std()

    big, mid, fine = drag(field(10, 40, 1.5), 170, 110), drag(field(40, 130, 1.2), 120, 70), drag(field(110, 260, 0.8), 70, 34)
    where = field(1, 5, 2.6) * 0.62 + field(3, 12, 2.4) * 0.30
    d = ease(-0.15, 1.9, where + big * 0.42) * (0.34 + 0.66 * ease(-1.4, 1.9, big * 0.45 + mid * 0.42 + fine * 0.26)) + 0.16 * ease(-0.4, 2.0, where)
    d = np.clip(d / np.quantile(d, 0.997), 0, 1)
    (ROOT / "tex/feather.bin").write_bytes((d * 255 + 0.5).astype(np.uint8).tobytes())
    (ROOT / "tex/feather.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


if __name__ == "__main__":
    noise()
    puffs()
    feathers()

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


def heaps(size=128):
    """写实云用的两张立体噪声。lumps：三层圆鼓包，越靠近鼓包尖越大；swell：平滑的起伏。存成 8 位之前掺一点颗粒，不然大鼓包上会有一圈圈台阶。"""
    fbm = lambda f, n, seed, fall: sum(f(n, 4 * 2 ** i, seed + i) * fall ** i for i in range(3))
    for name, a in (("lumps", level(-fbm(lambda *k: worley3(*k) ** 2, size, 710, 0.5))), ("swell", level(fbm(perlin3, size // 2, 720, 0.45)))):
        (ROOT / f"tex/{name}.bin").write_bytes(np.clip(np.floor(a * 255 + np.random.default_rng(1).random(a.shape)), 0, 255).astype(np.uint8).tobytes())
        (ROOT / f"tex/{name}.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def undersides(size=512):
    """厚云的底面。红：乳状云，一个个往下鼓的圆包，1 是最低的地方，0 是包和包之间的缝；绿：波状云，像从水底往上看海面，1 是往下伸的棱。四边能接上。"""
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
    ease = lambda t: t * t * (3 - 2 * t)

    def wave(k, seed):
        """平滑的随机起伏，大约 -1 到 1。"""
        return smooth(size, k, seed).astype(np.float32) * 2 - 1

    def bags(cells, seed, squash=1.0):
        """大小不一的圆包挤在一起：每个点管一片，离哪个点最“近”就归谁，中间最低。"""
        rng = np.random.default_rng(seed)
        points = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells), indexing="ij"), -1).reshape(-1, 2) + 0.12 + 0.76 * rng.random((cells * cells, 2))) / cells
        reach = rng.uniform(0.62, 1.12, len(points))
        u, v = x + 0.030 * wave(5, seed + 1) + 0.004 * wave(41, seed + 2), y + 0.030 * wave(5, seed + 3) + 0.004 * wave(41, seed + 4)
        out = np.zeros((size, size), np.float32)
        for (py, px), r in zip(points, reach):
            dx, dy = np.abs(u - px) % 1, np.abs(v - py) % 1
            far = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy) * squash) * cells / r
            out = np.maximum(out, np.sqrt(np.clip(1 - far * far, 0, 1)))
        return out

    pouch = level(bags(27, 200) * 0.84 + bags(55, 210) * 0.16)
    ripple = np.zeros_like(x)
    for k, seed, weight in ((9, 230, 0.55), (16, 240, 0.30), (27, 250, 0.15)):
        phase = k * y + (1 if seed != 240 else -1) * 2 * x + 0.95 * wave(3, seed) + 0.42 * wave(7, seed + 1) + 0.16 * wave(15, seed + 2)
        ripple += weight * (1 - np.abs(np.sin(np.pi * phase))) ** 1.15 * (0.45 + 0.55 * ease(np.clip(0.5 + 0.7 * wave(5, seed + 3), 0, 1)))
    ripple = level(ripple)
    (ROOT / "tex/underside.bin").write_bytes((np.stack([np.clip(pouch, 0, 1), ripple], -1) * 255 + 0.5).astype(np.uint8).tobytes())
    (ROOT / "tex/underside.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def tidy(a, least):
    """比 least 小格还小的尖顶都削平，削到这么大为止，别处一点不动。这样不管雪盖到多高，都不会冒出一两小格的碎点。四边是接着的。"""
    size, flat = a.shape[0], a.ravel().tolist()
    order, root = np.argsort(-a.ravel(), kind="stable").tolist(), [None] * a.size         # root：没轮到是 None，负数是这一块有多大，其他是跟着谁

    def top(q):
        while root[q] >= 0:
            if root[root[q]] >= 0: root[q] = root[root[q]]
            q = root[q]
        return q

    for p in order:
        root[p] = -1
        y, x = divmod(p, size)
        for q in ((y - 1) % size * size + x, (y + 1) % size * size + x, y * size + (x - 1) % size, y * size + (x + 1) % size):
            if root[q] is None: continue
            r = top(q)
            if r == p: continue
            if flat[r] == flat[p] or -root[r] < least:
                root[p] += root[r]
                root[r] = p
            else: root[p] = min(root[p], -least)
    for p in reversed(order):
        if root[p] >= 0: flat[p] = flat[root[p]]
    return np.array(flat).reshape(a.shape)


def snowcover(size=1024):
    """积雪先盖哪里、后盖哪里，小的先盖。一个像素管一小格（十六分之一块），64 格一轮，四边能接上。
    一大片一大片的，边上是缓缓的弯。细碎的起伏不能有，不然雪边稀碎，旁边还撒着一堆脱离出来的小块。大片的疏密也画在这张图里：另外拿一张花纹来加的话，两张花纹又会切出小碎块。"""
    rng = np.random.default_rng(300)
    f = np.fft.fftfreq(size) * size
    ease = lambda t: t * t * (3 - 2 * t)

    def field(lo, hi, stretch, fall):
        """顺着风拉长的随机起伏。一轮里起伏 lo 到 hi 次，比这更细的几乎不留，弯才圆。平均是 0，起伏大小是 1。"""
        along, across = f[None] * 0.94 + f[:, None] * 0.34, f[:, None] * 0.94 - f[None] * 0.34
        k = np.hypot(along * stretch, across)
        k[0, 0] = 1
        keep = k ** (-fall / 2) / (1 + np.exp(np.clip((lo - k) * 4 / lo, -50, 50))) * np.exp(-0.7 * (k / hi) ** 2)
        a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * keep).real
        return ease(np.clip((a - a.mean()) / a.std() / 4 + 0.5, 0, 1))

    even = lambda a: (a - a.mean()) / a.std()
    cover = 0.449 + 0.108 * even(field(6.0, 18.0, 1.15, 1.6) + 0.22 * field(18.0, 32.0, 1.2, 1.4)) + 0.048 * even(field(1.0, 4.0, 1.0, 1.0))
    cover = np.fft.ifft2(np.fft.fft2(np.clip(cover, 0, 1)) * np.exp(-2 * (np.pi * 1.5 / size) ** 2 * (f[None] ** 2 + f[:, None] ** 2))).real
    cover = -tidy(-tidy(np.round(cover * 255).astype(int), 600), 160)               # 雪地中间不留小洞：孤零零一个洞，旁边又没有灯，看着像打的补丁
    (ROOT / "tex/snowcover.bin").write_bytes(np.clip(cover, 0, 255).astype(np.uint8).tobytes())
    (ROOT / "tex/snowcover.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def snowfield(size=512):
    """积雪的表面，一个像素管一小格（十六分之一块），32 格一轮，四边能接上。
    红：挂着的、堆着的雪一团团有多厚，小的厚；绿、蓝：雪面往东、往南斜多少，128 是平的，差 100 是走一小格低一小格；透明度：这一小格的深浅。"""
    rng = np.random.default_rng(300)
    f = np.fft.fftfreq(size) * size
    ease = lambda t: t * t * (3 - 2 * t)

    def field(lo, hi, stretch, fall, soft=False):
        """顺着风（往东，偏南二十来度）拉长的随机起伏，0 到 1。一轮里起伏 lo 到 hi 次；soft 是更细的起伏几乎不留，弯才圆。"""
        along, across = f[None] * 0.94 + f[:, None] * 0.34, f[:, None] * 0.94 - f[None] * 0.34
        k = np.hypot(along * stretch, across)
        k[0, 0] = 1
        keep = k ** (-fall / 2) / (1 + np.exp(np.clip((lo - k) * 4 / lo, -50, 50))) * (np.exp(-0.7 * (k / hi) ** 2) if soft else 1 / (1 + np.exp(np.clip((k - hi) * 4 / hi, -50, 50))))
        a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * keep).real
        return ease(np.clip((a - a.mean()) / a.std() / 4 + 0.5, 0, 1))

    def pick(a, y, x):
        i, j = np.floor(y).astype(int), np.floor(x).astype(int)
        u, v = y - i, x - j
        g = lambda p, q: a[p % size, q % size]
        return (g(i, j) * (1 - v) + g(i, j + 1) * v) * (1 - u) + (g(i + 1, j) * (1 - v) + g(i + 1, j + 1) * v) * u

    y, x = np.mgrid[0:size, 0:size].astype(float)
    still = high = field(6.4, 36.0, 1.9, 1.5)
    for _ in range(3):                                                  # 高的地方被风往前推：迎风一侧缓，背风一侧陡
        high = pick(still, y - 0.34 * 20.0 * high, x - 0.94 * 20.0 * high)
    low = 2.2 * (1 - high)                                              # 比最高处低几小格
    lean = lambda axis: np.maximum(np.roll(low, -1, axis) - low, 0) - np.maximum(np.roll(low, 1, axis) - low, 0)              # 旁边比自己低，就往那边斜
    lump = field(3.0, 9.0, 1.15, 1.6, True) + 0.22 * field(9.0, 16.0, 1.2, 1.4, True)
    lump = np.clip((lump - lump.mean()) / lump.std() * 0.142 + 0.449, 0, 1)
    byte = lambda a: np.clip(a + 0.5, 0, 255).astype(np.uint8)
    (ROOT / "tex/snow.bin").write_bytes(np.stack([byte(lump * 255), byte(128 + 100 * lean(1)), byte(128 + 100 * lean(0)), byte(rng.random((size, size)) * 255)], -1).tobytes())
    (ROOT / "tex/snow.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def feathers(size=1024):
    """高空的薄云：一缕一缕被风拉开，粗细不一、有浓有淡，边上带着更细的丝。四边能接上。做一次半分钟左右。"""
    rng = np.random.default_rng(11)
    f = np.fft.fftfreq(size) * size
    k = np.hypot(f[:, None], f[None])
    k[0, 0] = 1
    ease = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

    def field(lo, hi, fall):
        """波长在 size/hi 到 size/lo 之间的随机起伏，平均 0，标准差 1。fall 越大，大的越多、小的越少。"""
        keep = k ** (-fall / 2) / (1 + np.exp(np.clip((lo - k) * 4 / lo, -50, 50))) / (1 + np.exp(np.clip((k - hi) * 4 / hi, -50, 50)))
        a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * keep).real
        return ((a - a.mean()) / a.std()).astype(np.float32)

    def at(a, y, x):
        y0, x0 = np.floor(y).astype(np.int32), np.floor(x).astype(np.int32)
        v, u = y - y0, x - x0
        y0, x0 = y0 % size, x0 % size
        y1, x1 = (y0 + 1) % size, (x0 + 1) % size
        return (a[y0, x0] * (1 - u) + a[y0, x1] * u) * (1 - v) + (a[y1, x0] * (1 - u) + a[y1, x1] * u) * v

    # 风大致往一个方向，但到处有弯、有涡，丝才不会排得像梳子
    turn = field(1, 4, 3.0) * 0.55 + field(4, 14, 2.6) * 0.34 + field(14, 50, 2.4) * 0.14
    way = np.cos(turn), np.sin(turn)

    def drag(a, steps, fade, hop=1.6):
        """顺着风把噪声拖长，头上浓、尾巴淡。"""
        y, x = np.mgrid[0:size, 0:size].astype(np.float32)
        out = np.zeros_like(a)
        for i in range(steps):
            out += at(a, y, x) * np.float32(np.exp(-i * hop / fade))
            y, x = y - at(way[0], y, x) * hop, x - at(way[1], y, x) * hop
        return (out - out.mean()) / out.std()

    # 每一层自己就是从粗到细都有的，不是只有一种粗细
    wide, thread, hair = drag(field(5, 160, 2.1), 90, 80), drag(field(14, 260, 1.7), 60, 46), drag(field(40, 420, 1.3), 30, 20)
    where = field(1, 6, 2.6) * 0.75 + field(5, 20, 2.4) * 0.35
    body = ease(-0.2, 2.3, where + wide * 0.62)
    d = body * (0.30 + 0.70 * ease(-1.7, 2.2, wide * 0.35 + thread * 0.50 + hair * 0.22)) + 0.10 * ease(-0.2, 2.2, where)
    d = np.clip(d / np.quantile(d, 0.998), 0, 1)
    (ROOT / "tex/feather.bin").write_bytes((d * 255 + 0.5).astype(np.uint8).tobytes())
    (ROOT / "tex/feather.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def waves():
    """水波的坡度。画水要在三种大小的波纹上各看几处、相减，才知道水面朝哪边，一个像素十三次；这里先减好，只要两三次。
    一张里四个数：往东、往南走 0.09 格矮多少，走 0.30 格矮多少（平缓的那份，折射用）；最细的一层只要前两个。大的一张铺 23 格，中的 9 格（转了九十度），细的 3.7 格。"""
    h = np.asarray(Image.open(ROOT / "tex/noise.png"))[..., 2].astype(np.float64) / 255

    def fall(k, axis):
        """往前走 k 个像素矮多少。显卡在两个像素之间是直着过渡的，这里也一样。"""
        i, f = int(k), k % 1
        return h - (np.roll(h, -i, axis) * (1 - f) + np.roll(h, -i - 1, axis) * f)

    for name, wide, turned, fine in (("wave1", 23.0, False, False), ("wave2", 9.0, True, False), ("wave3", 3.7, False, True)):
        east, south = (0, 1) if turned else (1, 0)
        d = np.stack([fall(step / wide * 256, a) for step in ((0.09,) if fine else (0.09, 0.30)) for a in (east, south)], -1)
        for k in range(0, d.shape[-1], 2):                             # 前两个、后两个各自放大到用满 8 位
            most = np.abs(d[..., k:k + 2]).max()
            print(name, "第", k + 1, "个数起，乘回", round(float(most), 6))
            d[..., k:k + 2] /= most
        (ROOT / f"tex/{name}.bin").write_bytes((d * 127 + 128 + 0.5).astype(np.uint8).tobytes())
        (ROOT / f"tex/{name}.bin.mcmeta").write_text('{"texture": {"blur": true, "clamp": false}}\n', "utf-8", newline="\n")


def smoke():
    """烟团：4×4 种，每种 16×16 个大像素。颜色是明暗，上面亮下面暗；透明度是离边上多远，光影拿它一格一格地化掉。"""
    rng, n = np.random.default_rng(41), 16
    y, x = np.mgrid[0:n, 0:n] + 0.5
    sheet = np.zeros((n * 4, n * 4, 4), np.uint8)
    for k in range(16):
        m, tone = np.zeros((n, n)), np.zeros((n, n))
        for _ in range(9):
            cx, cy, r = rng.uniform(4.2, 11.8), rng.uniform(4.2, 11.8), rng.uniform(3.0, 5.6)
            r = min(r, cx - 0.2, cy - 0.2, n - 0.2 - cx, n - 0.2 - cy)
            d = 1 - ((x - cx) ** 2 + (y - cy) ** 2) / r ** 2
            tone = np.where(d > m, np.clip(0.78 - 0.26 * (y - cy) / r - 0.10 * (x - cx) / r, 0.4, 1.0), tone)
            m = np.maximum(m, d)
        m = np.clip(m + (rng.random((n, n)) - 0.5) * 0.18 * (m > 0), 0, 1)
        i, j = k // 4 * n, k % 4 * n
        sheet[i:i + n, j:j + n, :3] = np.round(np.clip(tone, 0, 1) * 12)[..., None] / 12 * 255
        sheet[i:i + n, j:j + n, 3] = m * 255
    Image.fromarray(sheet, "RGBA").save(ROOT.parent / "mod/assets/smoke.png", optimize=True)


if __name__ == "__main__":
    noise()
    waves()
    puffs()
    heaps()
    undersides()
    snowfield()
    snowcover()
    feathers()
    smoke()

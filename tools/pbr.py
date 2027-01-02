"""给 GTNH 的每张方块贴图算出凹凸、反光和发光，打成 PBR 材质包（LabPBR 格式，分辨率和原贴图一样）。

python tools/pbr.py --dump 文件夹            用游戏里导出的图集（atlas.raw、sprites.tsv、paths.tsv），最全。再加上 --game，才能写出来源名单
python tools/pbr.py --game .minecraft文件夹  直接读各模组 jar 里的贴图。少数模组在运行时才切出来的贴图读不到，光影会自己算
加 --preview 图片 名字片段,名字片段            只画预览：原图、高低、光滑度、斜光照上去的样子

Works out height, normals, smoothness, metal and glow for every block texture and packs them as a LabPBR resource pack.
"""
import argparse
import collections
import io
import itertools
import json
import os
import re
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

HOME = Path(__file__).resolve().parent.parent
VERSION = "1.1"

# ---------- 每类材质 ----------
# deep 缝陷多深；micro 表面细小的起伏；rim 缝边的倒角；gloss 表面有多光滑；vary 亮处比暗处光滑多少；metal 是不是金属；
# grain 平均至少要歪多少：沙子、粘土这些颜色很匀的贴图，照明暗算出来几乎是平的，放大到这个程度。没写就是不放大
# lumpy 一粒一粒的高低有多大：泥土、沙子、粘土没有缝，但也不是平的；patch 起伏连成多大一片，0 是一粒一粒，1 是一大块一大块
KINDS = {
    "stone":    dict(deep=0.80, micro=0.30, rim=0.22, gloss=0.14, vary=0.10, metal=0, grain=0.034),
    "cobble":   dict(deep=1.00, micro=0.30, rim=0.30, gloss=0.14, vary=0.10, metal=0),
    "brick":    dict(deep=0.90, micro=0.20, rim=0.34, gloss=0.18, vary=0.10, metal=0),
    "polished": dict(deep=0.60, micro=0.05, rim=0.26, gloss=0.64, vary=0.10, metal=0),
    "tile":     dict(deep=0.60, micro=0.04, rim=0.30, gloss=0.78, vary=0.08, metal=0),
    "wood":     dict(deep=0.75, micro=0.16, rim=0.22, gloss=0.28, vary=0.14, metal=0),
    "bark":     dict(deep=1.00, micro=0.30, rim=0.24, gloss=0.07, vary=0.05, metal=0),
    "soil":     dict(deep=0.00, micro=0.40, rim=0.00, gloss=0.03, vary=0.03, metal=0, grain=0.050),       # 草地
    "earth":    dict(deep=0.00, micro=0.40, rim=0.10, gloss=0.03, vary=0.03, metal=0, grain=0.060, lumpy=0.52, patch=0.20),       # 泥土、沙砾
    "sand":     dict(deep=0.00, micro=0.26, rim=0.10, gloss=0.08, vary=0.06, metal=0, grain=0.060, lumpy=0.20, patch=0.55),
    "clay":     dict(deep=0.00, micro=0.26, rim=0.12, gloss=0.26, vary=0.06, metal=0, grain=0.046, lumpy=0.30, patch=0.90),       # 湿的，有点反光
    "snow":     dict(deep=0.00, micro=0.20, rim=0.08, gloss=0.08, vary=0.06, metal=0, grain=0.030),
    "cloth":    dict(deep=0.35, micro=0.30, rim=0.10, gloss=0.02, vary=0.02, metal=0),
    "rubber":   dict(deep=0.60, micro=0.10, rim=0.24, gloss=0.30, vary=0.08, metal=0),
    "plastic":  dict(deep=0.65, micro=0.05, rim=0.28, gloss=0.46, vary=0.10, metal=0),
    "casing":   dict(deep=0.80, micro=0.05, rim=0.34, gloss=0.54, vary=0.16, metal=1),
    "metal":    dict(deep=0.80, micro=0.05, rim=0.34, gloss=0.80, vary=0.12, metal=1),
    "rough_metal": dict(deep=0.90, micro=0.16, rim=0.30, gloss=0.38, vary=0.14, metal=1),
    "panel":    dict(deep=0.80, micro=0.04, rim=0.30, gloss=0.50, vary=0.14, metal=1),       # 机器正面：灰的是金属，大片黑的是屏幕，鲜艳的是塑料和灯
    "gem":      dict(deep=0.50, micro=0.10, rim=0.34, gloss=0.90, vary=0.06, metal=0),
    "ice":      dict(deep=0.20, micro=0.06, rim=0.10, gloss=0.90, vary=0.04, metal=0),
    "glass":    dict(deep=0.00, micro=0.00, rim=0.00, gloss=0.94, vary=0.00, metal=0),
    "ore":      dict(deep=0.55, micro=0.28, rim=0.22, gloss=0.14, vary=0.08, metal=0),       # 底下的石头；矿点另算
}
# 格雷每种材料有一套图标，文件夹名就是质感
SETS = {"SHINY": ("metal", 0.88), "METALLIC": ("metal", 0.74), "MAGNETIC": ("metal", 0.62), "HEAVY": ("metal", 0.60), "DULL": ("rough_metal", 0.42), "ROUGH": ("stone", 0.18), "SAND": ("sand", 0.08), "FINE": ("sand", 0.12), "FLINT": ("gem", 0.62), "LAPIS": ("stone", 0.42), "QUARTZ": ("gem", 0.80),
        "GLASS": ("gem", 0.94), "WOOD": ("wood", 0.26), "PAPER": ("cloth", 0.05), "LEAF": ("cloth", 0.10), "POWDER": ("sand", 0.06), "FIERY": ("rough_metal", 0.40), "FLUID": ("gem", 0.80), "NONE": ("casing", 0.50)}
ROCK, WOOD, IRON, GROUND, CLOTH, CARPET, GLASS, CLAY, SAND_, GRASS, ANVIL, ICE, PACKED, CIRCUITS = ("field_151576_e", "field_151575_d", "field_151573_f", "field_151578_c", "field_151580_n", "field_151593_r", "field_151592_s", "field_151571_B", "field_151595_p", "field_151577_b", "field_151574_g", "field_151588_w", "field_151598_x", "field_151594_q")
SKIP = {"field_151586_h", "field_151587_i", "field_151585_k", "field_151582_l", "field_151584_j", "field_151581_o", "field_151567_E", "field_151570_A", "field_151572_C", "field_151568_F"}      # 水、岩浆、植物、树叶、火、传送门：光影另有画法


TECH = {"gregtech", "ic2", "miscutils", "bartworks", "tectech", "goodgenerator", "enderio", "appliedenergistics2", "nuclearcontrol", "gendustry", "draconicevolution", "opencomputers", "computronics", "galacticraftcore", "galacticraftmars", "galaxyspace", "railcraft", "buildcraft", "logisticspipes", "projectred", "openmodularturrets"}              # 机器类的模组


DYES = r"light_?blue|light_?gr[ae]y|black|red|green|brown|blue|purple|cyan|silver|gr[ae]y|pink|lime|yellow|magenta|orange|white"
def family(name):
    """去掉编号和染料颜色的名字。同一样东西的不同颜色、不同样式算一家，材质一样。"""
    mod, _, own = name.partition(":") if ":" in name else ("minecraft", "", name)
    return mod.lower() + ":" + re.sub(r"\d+", "#", re.sub(rf"(?<![a-z])({DYES})(?![a-z])", "*", re.sub(r"([a-z])([A-Z])", r"\1_\2", own).lower())).removesuffix(".png")


def looks():
    """名字里看不出材质的，看过图以后定下来的种类，一家一行（tools/looks.tsv）。"""
    f = Path(__file__).resolve().parent / "looks.tsv"
    return dict(x.split("\t")[:2] for x in f.read_text("utf-8").splitlines() if "\t" in x) if f.exists() else {}
LOOKS = looks()


def kind_of(name, users):
    """这张贴图是什么材质。返回 (种类, 光滑度或 None)，不用做的返回 None。先查看过图的表，再看名字，最后看用它的方块登记的是什么材料。"""
    seen = LOOKS.get(family(name))
    if seen: return None if seen == "none" else (seen, None)
    got = by_name(name, users)
    return by_material(name, users) if got == "?" else got


def by_material(name, users):
    mats = collections.Counter(u.split("|")[1] for u in users.split(";") if u)
    main_ = mats.most_common(1)[0][0] if mats else ""
    for some, answer in (({IRON, ANVIL}, "casing"), ({WOOD}, "wood"), ({GLASS}, "glass"), ({CLOTH, CARPET}, "cloth"), ({ICE, PACKED}, "ice"), ({SAND_}, "sand"), ({CLAY}, "clay"), ({GROUND}, "earth"), ({GRASS}, "soil"), ({CIRCUITS}, "plastic"), ({ROCK}, "stone")):
        if main_ in some: return (answer, None)
    return ("casing" if name.partition(":")[0].lower() in TECH else "stone", None)


def by_name(name, users):
    """从名字看材质；看不出来返回 "?"。"""
    mod, _, own = name.partition(":") if ":" in name else ("minecraft", "", name)
    mod, low = mod.lower(), re.sub(r"tileentities|/te/", "/", own.lower())              # 只看贴图自己的名字，模组名里也有 rail、log 这些字
    short = re.sub(r":\d+$|\.png$", "", low).split("/")[-1]
    has = lambda pattern, where=low: re.search(pattern, where) is not None
    mats = {}
    for u in users.split(";"):
        if u: mats[u.split("|")[1]] = mats.get(u.split("|")[1], 0) + 1
    main_ = max(mats, key=mats.get) if mats else ""                       # 用这张贴图最多的那种材料。石头的贴图也会被个别木桌子借用
    if has(r"^fluids?/|[_.]flow(ing)?$|[_.]still$|^flowing|^liquid|/liquid|molten|\blava(_|\b)|^water_|crop|sapling|flower|mushroom_(red|brown)$|leaves|leaf\b|vine|fire_layer|portal|starfield|^rail_|tracks/|torch|wheat|stage_?\d|tallgrass|fern\b|reeds|cobweb|\bweb\b|bush|seagrass|kelp|coral|moss_carpet|invisible|transparent$|void$|glyph"):
        return None
    if mats and set(mats) <= SKIP:
        return None
    if mod == "cropsnh" or mod == "harvestcraft" and not has(r"sink|market|oven|churn|quern|presser|apiary|comb|block"):
        return None
    if mod == "ztones":
        return ("tile", None)
    if mod.startswith(("storagedrawers", "bibliocraft", "bibliowoods")) or has(r"drawers?_", short):
        return ("wood", None)
    m = re.match(r"(gregtech|bartworks|goodgenerator|miscutils):materialicons/([^/]+)/(.+)", name, re.I)
    if m:
        what, piece = m.group(2).upper(), m.group(3).lower()
        base, gloss = next((v for k, v in SETS.items() if k in what), ("gem", 0.90) if re.search(r"GEM|DIAMOND|EMERALD|RUBY|OPAL|NETHERSTAR|CRYSTAL", what) else ("casing", 0.58))
        if piece.startswith("ore"):
            return ("speck", gloss, base)
        if "pipe" in piece or "wire" in piece or "foil" in piece:
            return ("rough_metal" if base == "rough_metal" else "metal" if base in ("metal", "casing") else base, gloss * 0.9)
        return (base, gloss)
    if has(r"^(furnace|dispenser|dropper|piston|observer|stonecutter|smoker|blast_furnace)_"):
        return ("stone", 0.18)
    if has(r"(grass|snow|mycel|podzol|nylium).*overlay"):
        return ("soil", None)
    if has(r"(grass|mycel|podzol|nylium)\w*side|side\w*(grass|mycel|podzol)"):
        return ("earth", None)
    if has(r"infopanel"):
        return ("plastic", 0.80)
    if has(r"overlay|controllerfaces|_front|front_|frontactive|screen|monitor|terminal|display|interface|largeturbine|/te_|hatch|lights?_\d|drive|_glow|glow$", short) or "controllerfaces" in low:
        return ("panel", None)
    if has(r"glass|pane\b") or mod == "railcraft" and has(r"tank.*gauge"):
        return ("glass", None)
    if has(r"cable|wiring|insulat|(?<!trip_)wire(?!less|d)") and not has(r"coil|bare|superconduct"):
        return ("rubber", None)
    if re.search(r"(?<![a-zA-Z])[Oo]re(?![a-z])|(?<=[a-z0-9])Ore(?![a-z])|_ore|^ore(?=[A-Z_])", own.split("/")[-1]) and not has(r"core|store|more|before|forest|border|explore|score", short):
        return ("ore", None)
    if has(r"wool|carpet|cloth|bed_|banner|canvas|curtain|sail"):
        return ("cloth", None)
    boxy = has(r"crate|barrel|chest|crafting_?table|workbench|(?<![a-z])table(?!t)|door_(oak|birch|spruce|jungle|acacia|dark)|trapdoor|ladder") and main_ not in (IRON, ANVIL) and (mod not in TECH or has("barrel"))
    if (has(r"plank|wood|\blog(?![iog])|_log(?![iog])|bookshelf|timber|bamboo") or boxy) and not has(r"iron|steel|metal|petrified|driftwood_ore"):
        if has(r"log|bark|trunk", short) and not has(r"top|stripped|inner|end|catalog|planks?", short):
            return ("bark", None)
        return ("wood", None)
    if has(r"hardened_?clay|terracotta(?!.*glazed)"):
        return ("stone", 0.20)
    if has(r"concrete|plascrete"):
        return ("stone", 0.26)
    if has(r"brick|coke.?oven") and not has(r"iron|steel|metal|plated"):
        return ("brick", 0.62 if has(r"polish|glaz|quartz|marble") else None)
    if has(r"cobble|mossy"):
        return ("cobble", None)
    if has(r"obsidian"):
        return ("gem", 0.84)
    if has(r"marble|quartz|polished|smooth|slab|pillar|column|tile|chisel(l)?ed|purpur|prismarine|basalt_s|terrazzo|ceramic|porcelain"):
        return ("tile" if has(r"ceramic|porcelain|glazed") else "polished", None)
    if has(r"glazed|terracotta_"):
        return ("tile", None)
    if has(r"machine_casing|machine_|casing|hull|coil|boiler|turbine|reactor|frame|girder|sheetmetal|plate|steel|iron|copper|bronze|brass|tin_|_tin|silver|gold|titanium|tungsten|aluminium|aluminum|chrome|platinum|osmium|iridium|naquad|neutronium|metal|anvil|hopper|cauldron|generator|machine|solar|capacitor|conduit|block_electric|engine|pump|tank|vent|grate|catwalk|pipe|nozzle|factory|technical|laboratory|valve|gauge"):
        if has(r"coil", short):
            return ("rough_metal", 0.52)
        if has(r"rust|corrod|weathered|oxidi[sz]ed"):
            return ("rough_metal", 0.26)
        if has(r"(iron|gold|copper|silver|steel|platinum|titanium|aluminum|aluminium|chrome|bronze|brass|tin|lead|nickel|osmium|iridium|electrum|invar)_?block|block_?(iron|gold|copper|silver|steel|platinum|titanium|aluminum|aluminium|chrome|bronze|brass|tin|lead|nickel)|storage", short):
            return ("metal", 0.82)
        return ("casing", None)
    if has(r"rubber"):
        return ("rubber", None)
    if has(r"plastic|polymer"):
        return ("plastic", None)
    if has(r"packed_ice|blue_ice|\bice\b|_ice|ice_|icepillar"):
        return ("ice", None)
    if has(r"diamond|emerald|crystal|gem|amethyst|ruby|sapphire|jewel|lapis_block"):
        return ("gem", None)
    if has(r"clay") and not has(r"dirt|grass|podzol|farmland|soil"):
        return ("clay", None)
    if has(r"grass|podzol|mycel|turf"):
        return ("soil", None)
    if has(r"dirt|farmland|soil|mud|peat|gravel|ground|loam|silt"):
        return ("earth", None)
    if has(r"sandstone|sand_stone"):
        return ("stone", 0.16)
    if has(r"\bsand(?!snake|st)|sand_|_sand|soul_"):
        return ("sand", None)
    return "?"


# ---------- 算 ----------

def luma(c): return c @ np.array([0.2126, 0.7152, 0.0722], np.float32)
def vivid(c):
    hi = c.max(-1)
    return (hi - c.min(-1)) / np.maximum(hi, 0.05)
def roll(a, dy, dx): return np.roll(a, (dy, dx), (1, 2))
def box(a, r):
    """每个像素周围 (2r+1)² 的平均，四边接起来算（方块是一块接一块铺的）。"""
    for axis in (1, 2): a = sum(np.roll(a, k, axis) for k in range(-r, r + 1)) / (2 * r + 1)
    return a


def islands(mask):
    """连在一起的像素编成一组，返回每个像素属于哪组（最后一号是没有）、每组几个像素。"""
    n, h, w = mask.shape
    lab = np.where(mask, np.arange(n * h * w).reshape(n, h, w), n * h * w)
    for _ in range(4 * max(h, w)):
        new = lab
        for d in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            new = np.minimum(new, roll(lab, *d))
        new = np.where(mask, new, n * h * w)
        if np.array_equal(new, lab): break
        lab = new
    flat = lab.ravel()
    size = np.bincount(flat, minlength=n * h * w + 1)
    size[n * h * w] = 0
    return lab, size


def opened(mask, dy, dx):
    """只留下至少 dy×dx 这么大的连续块。"""
    for what, way in ((np.logical_and, -1), (np.logical_or, 1)):            # 先缩一圈，再涨回来
        for size, axis in ((dy, 1), (dx, 2)): mask = what.reduce([np.roll(mask, way * k, axis) for k in range(size)])
    return mask


def groups_of(mask, low):
    """每一组：编号、多大、平均多低、横竖里较长的一边占几格。"""
    lab, size = islands(mask)
    total = np.bincount(lab.ravel(), np.where(mask, low, 0).ravel(), minlength=size.size)
    ids, wide, long = lab[mask].astype(np.int64), mask.shape[2], np.zeros(size.size, np.int64)
    for v in np.nonzero(mask)[1:]:                                          # 数它占了几行、几列，不用首尾相减：贴图首尾相接，跨边的小点相减会得出一整条那么长
        long = np.maximum(long, np.bincount(np.unique(ids * wide + v) // wide, minlength=size.size))
    return lab, size, total / np.maximum(size, 1), long


def step_of(lab, size, mask, jump, ok, e):
    """每一组的边上，颜色跳了多少。真的缝跳得多，光滑的明暗过渡几乎不跳。"""
    total, count = np.zeros(size.size), np.zeros(size.size)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        rim = mask & ~roll(mask, dy, dx) & roll(ok, dy * e, dx * e)
        if dy: rim[:, slice(0, e) if dy > 0 else slice(-e, None)] = False    # 贴图首尾相接的地方不算，不然渐变的一头碰上另一头，也像跳变
        if dx: rim[:, :, slice(0, e) if dx > 0 else slice(-e, None)] = False
        total += np.bincount(lab[rim], jump(dy * e, dx * e)[rim], minlength=size.size); count += np.bincount(lab[rim], minlength=size.size)
    return total / np.maximum(count, 1)


def slope_of(l, solid):
    """整张贴图从一角到另一角慢慢变亮变暗的大斜坡（画师画上去的光照），返回每一格比平常亮几倍。突然变暗的缝和洞不参与，免得把坡带歪。"""
    n, h, w = l.shape
    y, x = np.mgrid[0:h, 0:w]
    x, y = (x.ravel() + 0.5) / w - 0.5, (y.ravel() + 0.5) / h - 0.5
    A = np.stack([np.ones(h * w), x, y, x * x - 1 / 12, y * y - 1 / 12, x * y], 1)
    q, k = np.log(np.maximum(l, 0.02)).reshape(n, -1).astype(np.float64), solid.reshape(n, -1).astype(np.float64)
    stiff = np.diag([1e-6, 1e-6, 1e-6, 0.6, 0.6, 0.2]) * (h * w / 256)                      # 尽量用平的坡，实在不行才用弯的
    for _ in range(8):
        fit = np.linalg.solve(np.einsum("ni,ij,ik->njk", k, A, A) + stiff, np.einsum("ni,ij,ni->nj", k, A, q)[..., None])[..., 0]
        off = q - fit @ A.T
        k = solid.reshape(n, -1) / (1 + (off / np.maximum(1.5 * np.median(np.abs(off), 1), 0.03)[:, None]) ** 2)
    return np.exp((fit[:, 1:] @ A[:, 1:].T).reshape(n, h, w)).astype(np.float32)


def work(rgba, kinds, glosses, bases, names, e, sheet, under):
    """一批同样大小的贴图一起算，返回法线图和反光图（0 到 255）、深浅。
    rgba: N×H×W×4，0 到 1；e: 几个像素算 16×16 的一格；sheet: 是好几块拼成的大图；under: 每张矿石底下的石头，没找到的是 NaN。"""
    n, h, w = rgba.shape[:3]
    c, a = rgba[..., :3], rgba[..., 3]
    solid, unit = a > 0.3, e * e
    P = {k: np.array([KINDS[x].get(k, 0) for x in bases], np.float32)[:, None, None] for k in ("deep", "micro", "rim", "gloss", "vary", "metal", "grain", "lumpy", "patch")}
    gloss = np.where(np.isnan(glosses), P["gloss"][:, 0, 0], glosses)[:, None, None].astype(np.float32)
    count = np.maximum(solid.sum((1, 2)), 1)
    mean = (c * solid[..., None]).sum((1, 2)) / count[:, None]
    l, m = luma(c), np.maximum(luma(mean), 0.06)[:, None, None]
    sat, msat, rel = vivid(c), vivid(mean)[:, None, None], np.clip((l - m) / m, -1, 1)
    is_ = lambda *k: np.array([x in k for x in kinds])[:, None, None]
    named = lambda pattern: np.array([re.search(pattern, x, re.I) is not None for x in names])[:, None, None]
    middle = lambda q: np.nanmedian(np.where(solid, q, np.nan).reshape(n, -1), 1)[:, None, None]        # 每张贴图自己的中间值
    iron = is_("casing", "metal", "panel")
    plate = iron & (solid.mean((1, 2)) > 0.98)[:, None, None] & (not sheet)

    # 外壳上从左上亮到右下暗的大斜坡是画上去的光照，不是高低，先减掉
    slope = slope_of(l, solid)
    l, shown = np.where(iron, l / np.clip(slope, 0.25, 4), l), l
    m = np.where(iron, np.maximum((l * solid).sum((1, 2)) / count, 0.06)[:, None, None], m)
    pale = is_("brick") & (middle(l) < 0.86 * m)                                         # 深色的砖配浅色的缝（黑曜石砖）
    m = np.where(pale, m, np.minimum(m, np.maximum(1.1 * middle(l), 0.06)))              # 有一小块特别亮的（炉火、灯），平均会被它抬高，按中间值算
    rel = np.clip((l - m) / m, -1, 1)

    # 高低：比整张暗的、比整张灰的是缝；慢慢变暗的不是；太小的一两个点不是；同一条缝一样深
    dark, grey = np.maximum(-rel, 0) * 2.3, (msat - sat) * 3.0
    grey = np.where(((grey >= 0.30) & solid).mean((1, 2))[:, None, None] < 0.52, grey, np.minimum(grey, 0))             # 大半张都“灰”，是里面有一小块特别鲜艳（炉火），不能说明什么
    mortar = is_("brick") & (np.abs(((grey >= 0.30) & solid).mean((1, 2)) - 0.30) < 0.22)[:, None, None]           # 彩色的砖配灰色的缝：只看颜色，砖面上的暗斑不管
    pale &= ~mortar
    low0 = np.where(mortar, grey, np.where(pale, rel * 1.3, np.maximum(dark - np.maximum(-grey, 0), np.where(is_("brick", "cobble", "stone"), grey, 0))))       # “比整张灰的是缝”只适合砌出来的墙；机器上灰的多半是边框
    around = box(l * solid, 3 * e) / np.maximum(box(solid.astype(np.float32), 3 * e), 0.05)
    low = np.where(~mortar & ~pale & (np.abs(around - l) < 0.13 * np.maximum(l, 0.05)), 0, low0)
    inside = np.ones_like(solid)
    inside[:, :e] = inside[:, -e:] = inside[:, :, :e] = inside[:, :, -e:] = False
    inside |= ~plate                                    # 钢板的边框下面单独处理，不和里面的混在一起算
    jump = lambda dy, dx: np.abs(l - roll(l, dy, dx)) / m + 0.5 * np.abs(sat - roll(sat, dy, dx))
    mask = (low >= np.where(is_("stone", "ore"), 0.48, np.where(is_("gem"), 0.85, 0.30))) & solid & inside               # 宝石、黑曜石里深浅不一的是花纹，磨得很平
    lab, size, level, long = groups_of(mask, low)
    level = np.where(size < 2 * unit, 0, np.where(size < 4 * unit, level * 0.5, level))
    level = np.where(step_of(lab, size, mask, jump, inside & solid, e) < np.where(size > 0.15 * h * w, 0.17, 0.09), 0, level)
    tidy = is_("brick", "wood", "polished", "tile", "casing", "metal", "stone", "gem")            # 这些材料上，又短又小的暗斑是花纹，不是洞
    level = level[lab] * ~(tidy & ((long < 5 * e) & (size < 9 * unit))[lab])
    # 机器上颜色差得不多、但边缘很利落的纹路（AE2 控制器的回纹）也算
    faint = (low0 >= 0.13) & solid & inside & is_("casing", "panel", "metal", "polished", "tile")
    lab, size, soft, long = groups_of(faint, low0)
    good = (step_of(lab, size, faint, jump, inside & solid, e) >= 0.15) & (long >= 5 * e) & (size <= 0.6 * h * w)
    level = np.maximum(level, np.where(good[lab] & faint, np.maximum(soft[lab], 0.35), 0))
    mask = mask | (good[lab] & faint)
    depth = np.clip(np.round(np.clip(level - 0.10, 0, 1) * 4) / 4, 0, 1) * mask
    # 很淡、但又细又长又直的，也是缝（浅色的砖、石英、混凝土）
    made = named(r"brick|tile|slab|smooth|panel|bevel|concrete|polish|carved|encased|pillar|column|square|ornate")
    calm = ~is_("cobble", "soil", "earth", "sand", "clay", "snow", "bark", "cloth", "ore", "gem") & (~is_("stone") | made)              # 天然石头的纹路不算缝，砌出来的才算
    fade = (around - l) / np.maximum(around, 0.06)
    thin = (fade >= np.where(iron, 0.075, 0.035)) & solid & calm
    lines = (opened(thin, 1, 6 * e) | opened(thin, 6 * e, 1)) & ~opened(thin, 3 * e, 3 * e)
    depth = np.maximum(depth, np.where(lines, np.where((fade > 0.09) & ~is_("polished", "tile"), 0.5, 0.25), 0))
    # 外壳、机器：画了边框的，四条边整条往下收，不要断断续续
    inner = l[:, 2 * e:-2 * e, 2 * e:-2 * e].mean((1, 2))
    for where in ((slice(None), slice(0, e)), (slice(None), slice(-e, None)), (slice(None), slice(None), slice(0, e)), (slice(None), slice(None), slice(-e, None))):
        darker = (inner - l[where].mean((1, 2))) / np.maximum(inner, 0.06)
        depth[where] = np.where(plate & (darker > 0.10)[:, None, None], 0.4, np.where(plate & (darker > -0.30)[:, None, None], 0, depth[where]))
    # 机器正面大片很黑的是玻璃、屏幕；屏幕上的字和玻璃一样平
    tells = named(r"screen|monitor|terminal|display|computer") & is_("panel")
    black = (shown < 0.17) & solid & is_("panel")
    black = opened(np.where(tells, ~opened(~black, 3 * e, 3 * e), black), 3 * e, 3 * e)
    lab, size = islands(black)
    screen = black & (size[lab] >= 9 * unit)
    depth = np.where(screen & tells, 0.25, depth) * P["deep"]
    # 矿石：和底下石头不一样的是矿点，凸出来；石头低一层。认得出底下是哪种石头的，一格一格比；认不出的，看颜色偏了多少
    hue = c / np.maximum(l, 0.05)[..., None]
    base = np.concatenate([middle(hue[..., k])[..., None] for k in range(3)], -1)
    away = np.sqrt(((hue - base) ** 2).sum(-1)) * np.clip(l / 0.12, 0, 1)
    odd = np.where(np.isnan(under[..., 0]), (away > np.maximum(0.14, 2.5 * middle(away))) | (rel > 0.45) | named("coal") & (rel < -0.30), (np.abs(c - under).max(-1) > 0.02) & ((away > 0.12) | (l - luma(np.nan_to_num(under)) > 0.10) | named("coal")))
    speck = is_("ore") & odd & solid
    speck &= (speck.mean((1, 2)) < 0.65)[:, None, None]
    depth = np.where(is_("ore"), np.where(speck, 0, np.maximum(depth, 0.35)), depth)
    seam = depth > np.where(is_("ore"), 0.36, 0)
    share = (depth > 0).mean((1, 2))[:, None, None]
    depth *= np.where((share > np.where(iron, 0.74, 0.62)) & ~is_("ore"), 0.0, 1.0)                                 # 大半张都是“缝”，说明看反了，不做
    # 泥土、沙子、粘土：按明暗分成几级高低，一粒一粒的。照每张贴图自己的明暗范围算，颜色再匀的也有。草方块侧面那一条绿的不动，上面还要盖一层草
    def spread(q):                                                                     # 减去平均，除以起伏的大小
        mid = (q * solid).sum((1, 2))[:, None, None] / count[:, None, None]
        wide = np.sqrt((((q - mid) ** 2) * solid).sum((1, 2))[:, None, None] / count[:, None, None])
        return np.where(solid, np.clip((q - mid) / np.maximum(1.5 * wide, 1e-3), -1, 1), 0)
    z = spread(l)
    z = spread((1 - P["patch"]) * z + P["patch"] * box(box(z, e), e) * 2.5)            # 和周围匀一匀，孤零零一个暗点不会陷成一个洞
    step = np.clip(np.round((0.28 - 0.66 * z) * 4) / 4, 0, 1)                           # 0 是表面
    green = (c[..., 1] > c[..., 0] * 1.06) & (c[..., 1] > c[..., 2] * 1.06)
    lumps = np.where((P["lumpy"] > 0) & solid & ~green & (l.max((1, 2)) - l.min((1, 2)) > 0.004)[:, None, None], step * P["lumpy"], 0)          # 纯色的没有起伏
    depth, seam = np.maximum(depth, lumps), seam & (lumps == 0)
    height = 1 - depth

    # 法线：缝边倒个角，再按明暗加一点细小的起伏
    tilt = np.where(plate, 0.16, 0.0)                                                  # 钢板四边微微倒角，太阳一照边上有一道亮线
    drop = lambda dy, dx: np.minimum(roll(height, -dy * e, -dx * e) - height, 0)          # 旁边比这里低多少
    nx, ny = (drop(0, -1) - drop(0, 1)) * P["rim"], (drop(-1, 0) - drop(1, 0)) * P["rim"]
    ramp = np.zeros((h, w), np.float32); ramp[:, e:2 * e] = -1; ramp[:, -2 * e:-e] = 1
    nx, ny = nx + ramp[None] * tilt * (nx == 0), ny + ramp.T[None] * tilt * (ny == 0)
    low_ = (depth > 0) & (lumps == 0)
    nx, ny = np.where(low_, 0, nx), np.where(low_, 0, ny)
    even = np.where(solid, l, m)
    ev, eh = (roll(even, 1, 0) + 2 * even + roll(even, -1, 0)) / 4, (roll(even, 0, 1) + 2 * even + roll(even, 0, -1)) / 4             # 横竖都先和旁边匀一匀，斜边上不会一格亮一格暗
    gx, gy = (roll(ev, 0, -1) - roll(ev, 0, 1)) / m, (roll(eh, -1, 0) - roll(eh, 1, 0)) / m
    calmly = lambda g: np.sign(g) * np.maximum(np.abs(g) - 0.04, 0)                       # 差一点点的不算，免得到处是麻点
    flat = np.where(seam, 0.35, 1.0)
    much = lambda x, y: (np.hypot(x, y) * solid).sum((1, 2))[:, None, None] / count[:, None, None]                  # 平均歪多少
    fx, fy = np.clip(calmly(gx) * P["micro"], -0.30, 0.30), np.clip(calmly(gy) * P["micro"], -0.30, 0.30)
    weak = much(fx, fy) < P["grain"]                                                      # 太平了：不去掉小的起伏，整张放大到该有的程度，最多 4 倍
    more = np.minimum(P["grain"] / np.maximum(much(gx, gy), 1e-4), 4.0)
    fx, fy = np.where(weak, np.clip(gx * more, -0.30, 0.30), fx), np.where(weak, np.clip(gy * more, -0.30, 0.30), fy)
    nx, ny = nx - fx * flat, ny - fy * flat
    size_ = np.maximum(np.sqrt(nx * nx + ny * ny) / 0.62, 1)
    nx, ny = nx / size_, ny / size_
    ao = np.clip(1 - np.where(P["lumpy"] > 0, 0.6, 1.0) * np.maximum(box(height, e) - height, 0) - 0.16 * np.where(seam, depth, 0), 0.45, 1)

    # 反光
    s = np.clip(gloss + P["vary"] * rel * 1.5, 0, 1) * np.where(seam, 0.55, 1)
    f0 = np.where(P["metal"] > 0.5, 1.0, 0.04) * np.ones_like(l)
    paint = (sat > 0.45) & (sat > middle(sat) + 0.22) & (c.max(-1) > 0.25)                 # 比整张都鲜艳的那几块才是漆、塑料；青铜、金整张都是这个颜色，仍然是金属
    f0 = np.where(is_("panel", "casing") & paint, 0.04, f0)
    s = np.where(is_("panel") & paint, 0.50, s)
    f0, s = np.where(screen, 0.04, f0), np.where(screen, 0.86, s)
    # 亮着的灯：名字里写明在运转的才算
    lit = named(r"active|_on$|_on[_.:]|glow|(?<![a-z])lit(?![a-z])|powered|running|lights?(?![ _]?(blue|gr[ae]y|green))") & ~named(r"inactive|unlit|unpowered|off($|[_.:])")
    led = lit & is_("panel", "casing") & (sat > 0.55) & (c.max(-1) > 0.72)
    glow = np.where(led, np.clip((c.max(-1) - 0.6) * 1.6, 0.15, 0.7), 0.0)
    # 矿点：宝石很光滑，别的是金属
    jewel = named(r"diamond|emerald|lapis|redstone|quartz|coal|amethyst|ruby|sapphire|peridot|topaz|tanzanite|malachite|olivine|garnet|jasper|tourmaline|opal|crystal|gem|cinnabar|amber|sulfur|salt|infused|apatite|certus|fluix|glowstone")
    s, f0 = np.where(speck, np.where(jewel, 0.88, 0.70), s), np.where(speck & ~jewel, 0.92, f0)
    loose = is_("speck")
    s = np.where(loose, gloss + 0.10 * rel, s)
    f0 = np.where(loose & (P["metal"] > 0.5), 1.0, f0)
    # 沙子里零星的反光
    spark = is_("sand") & (rel > 0.16) & (((np.arange(h)[:, None] * 7 + np.arange(w) * 13) % 11 == 0)[None])
    s = np.where(spark, 0.55, s)

    normal = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, ao, np.maximum(height, 1 / 255)], -1)
    spec = np.stack([np.clip(s, 0, 1), np.where(f0 >= 0.9, 1.0, 10 / 255), np.zeros_like(s), np.where(glow > 0, glow, 1.0)], -1)
    keep = solid[..., None]
    normal = np.where(keep, normal, np.array([0.5, 0.5, 1, 1], np.float32)); spec = np.where(keep, spec, np.array([0, 10 / 255, 0, 1], np.float32))
    return (normal * 255 + 0.5).astype(np.uint8), (spec * 255 + 0.5).astype(np.uint8), depth


def bedrock(ores, rocks):
    """每张矿石是画在哪种石头上的：找一模一样的像素最多的那张。返回那张石头，找不到的返回 None。"""
    if not rocks: return [None] * len(ores)
    pool = np.stack([x[..., :3] for x in rocks]).astype(np.int16)
    found = []
    for a in ores:
        same = np.zeros(len(pool), np.float32)
        for i in range(0, len(pool), 512): same[i:i + 512] = (np.abs(pool[i:i + 512] - a[..., :3].astype(np.int16)).max(-1) <= 4).mean((1, 2))
        k = int(same.argmax())
        found.append(rocks[k] if 0.30 <= same[k] < 0.98 else None)
    return found


# ---------- 读贴图 ----------

def from_dump(folder):
    folder = Path(folder)
    rows = [x.split("\t") for x in (folder / "sprites.tsv").read_text("utf-8").splitlines()]
    path = {x.split("\t")[0]: x.split("\t")[1] for x in (folder / "paths.tsv").read_text("utf-8").splitlines()}
    side = int(round(((folder / "atlas.raw").stat().st_size / 4) ** 0.5))
    atlas = np.memmap(folder / "atlas.raw", np.uint8, "r", shape=(side, side, 4))
    for name, x, y, w, h, *rest in rows:
        x, y, w, h = int(x), int(y), int(w), int(h)
        ns, p = path[name].split(":", 1)
        yield name, f"assets/{ns}/{p}", rest[-1], np.asarray(atlas[y:y + h, x:x + w])


def from_game(game):
    game = Path(game)
    jars = sorted((game / "mods").rglob("*.jar"))
    for up in [game, *game.parents]:
        jars += sorted((up / "libraries/com/mojang/minecraft/1.7.10").glob("*.jar"))[:1]
    seen = set()
    for jar in jars:
        with zipfile.ZipFile(jar) as z:
            for n in z.namelist():
                m = re.match(r"assets/([^/]+)/(textures/blocks/|(?=mcpatcher/ctm/))(.+)\.png$", n)
                if not m or n in seen or re.search(r"_[ns]\.png$", n): continue
                seen.add(n)
                try: im = Image.open(io.BytesIO(z.read(n))).convert("RGBA")
                except Exception: continue
                a = np.asarray(im)
                k = min(a.shape[:2])
                if k < 8 or k > 512 or a.shape[0] % k or a.shape[1] % k: continue
                name = f"{m.group(1)}:{m.group(3)}"
                yield name, n, "", a[:k, :k]


def credits(game, spaces):
    """每个命名空间来自哪个模组、谁做的，从各 jar 的 mcmod.info 里读。返回 {(模组, 作者, 网址): 几张贴图}。"""
    best = {}
    for jar in sorted((Path(game) / "mods").rglob("*.jar")):
        with zipfile.ZipFile(jar) as z:
            names = z.namelist()
            here = collections.Counter(n.split("/")[1].lower() for n in names if re.match(r"assets/[^/]+/textures/blocks/.*\.png$", n, re.I))
            text = re.sub(r",(\s*[\]}])", r"\1", z.read("mcmod.info").decode("utf-8", "replace")) if "mcmod.info" in names else "[]"          # 有的多写了逗号
        try: info = json.loads(text, strict=False)
        except ValueError: info = []
        info = [i for i in (info.get("modList", []) if isinstance(info, dict) else info) if isinstance(i, dict)]
        for space, n in here.items():
            if n > best.get(space, (0,))[0]: best[space] = (n, next((i for i in info if str(i.get("modid", "")).lower() == space), info[0] if info else {}), jar.stem)
    best["minecraft"] = (0, {"name": "Minecraft", "authorList": ["Mojang Studios"], "url": "https://www.minecraft.net/"}, "")
    best["carpentersblockscachedresources"] = best.get("carpentersblocks", (0, {}, "Carpenter's Blocks"))                 # 它自己运行时存的一份
    out = collections.Counter()
    for space, n in spaces.items():
        _, i, jar = best.get(space, (0, {}, space))
        who, url = i.get("authorList") or i.get("authors") or [], str(i.get("url") or "").strip()
        who = re.sub(r"\s*\|.*", "", ", ".join(map(str, who)) if isinstance(who, list) else str(who)) or {"littletiles": "CreativeMD"}.get(space, "?")
        out[i.get("name") or jar, who, url if re.match(r"https?://", url) and not url.endswith("/MyMod") else ""] += n
    return out


def notice(rows):
    """放进包里的说明：是什么、怎么用、照着谁的贴图算的。"""
    lines = [f"- {name} | {who}" + (f" | {url}" if url else "") for (name, who, url), _ in sorted(rows.items(), key=lambda x: (x[0][0] != "Minecraft", x[0][0].lower()))]
    return f"""# GTNH-Lumen PBR {VERSION}

Normal (`_n`) and specular (`_s`) maps for {sum(rows.values())} block textures of GT New Horizons, in LabPBR format.
为 GT New Horizons 的 {sum(rows.values())} 张方块贴图制作的凹凸图（`_n`）与反光图（`_s`），采用 LabPBR 格式。

Put the zip in `.minecraft/resourcepacks`, enable it under Options, Resource Packs, then turn on "PBR resource pack support" on the Materials page of the shader settings.
将 zip 放入 `.minecraft/resourcepacks`，在“选项”“资源包”中启用，再在光影设置的“材质”页启用“PBR 材质支持”。

## Sources and rights / 来源与版权

- These maps were calculated by a program from the block textures of Minecraft and the mods below. None of the original textures are included.
  这些贴图由程序根据 Minecraft 原版与下列模组的方块贴图计算生成，不含任何原始贴图。
- The original textures belong to their authors. Mojang, the mod authors and the GTNH team did not take part in this pack and do not endorse it.
  原始贴图归各自的作者所有。Mojang、各模组的作者与 GTNH 团队没有参与制作，也没有为其背书。
- The pack is not covered by the MIT licence of GTNH-Lumen. It is free, for non-commercial use only. Keep this list when you share it.
  该材质包不在 GTNH-Lumen 的 MIT 许可证范围内，免费提供，仅供非商业使用。转发时请保留本名单。
- Are you the author of one of these mods and want your part taken out? Open an issue and it will be removed: https://github.com/lvykkkkk/GTNH-Lumen/issues
  如果您是其中某个模组的作者，且不希望相关部分包含在内，请在上述网址提交 issue，该部分将被移除。

## Mods / 模组

Names and authors as written in each mod's own files. Many of these mods are now maintained by the GTNH team: https://github.com/GTNewHorizons
名称与作者取自各模组自身的文件。其中不少模组现由 GTNH 团队维护。

""" + "\n".join(lines) + "\n"


def build(sprites):
    groups, rocks = {}, {}
    for name, path, users, a in sprites:
        got = kind_of(name, users)
        if got is None or a.shape[0] < 8 or a.shape[0] != a.shape[1] or (a[..., 3] > 76).mean() < 0.02: continue
        kind, gloss = got[0], got[1]
        base, size = got[2] if len(got) > 2 else kind, a.shape[0]
        sheet = size > 16 and re.search(r"-(ctm[hv]?|[vr]\d+)$", name) is not None                     # 凿子模组：一张图里拼着好几块 16×16
        if kind in ("stone", "polished", "sand", "soil", "earth", "clay") and (a[..., 3] > 250).all(): rocks.setdefault(size, []).append(np.asarray(a))
        groups.setdefault((size, 1 if sheet else max(1, size // 16), sheet), []).append((name, path, kind, np.nan if gloss is None else gloss, base, a))
    jobs = []
    for (size, e, sheet), items in sorted(groups.items()):
        found = iter(bedrock([x[5] for x in items if x[2] == "ore"], rocks.get(size)))
        step = max(1, 1024 * 256 // (size * size))
        for i in range(0, len(items), step):
            part = items[i:i + step]
            jobs.append((part, [next(found) if x[2] == "ore" else None for x in part], e, sheet))
    with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) // 2)) as pool:
        for part, (n, s, d) in zip([x[0] for x in jobs], pool.map(lambda x: one(*x), jobs)):
            for k, x in enumerate(part): yield x[0], x[1], x[2], x[5], n[k], s[k], d[k]


def one(part, stones, e, sheet):
    rgba = np.stack([x[5] for x in part]).astype(np.float32) / 255
    under = np.full(rgba.shape[:3] + (3,), np.nan, np.float32)
    for k, b in enumerate(stones):
        if b is not None: under[k] = b[..., :3].astype(np.float32) / 255
    return work(rgba, [x[2] for x in part], np.array([x[3] for x in part], np.float32), [x[4] for x in part], [x[0] for x in part], e, sheet, under)


def png(a, colors=False):
    im = Image.fromarray(a, "RGBA")
    b = io.BytesIO(); im.save(b, "PNG", optimize=False, compress_level=9)
    return b.getvalue()


def preview(out, sprites, wanted):
    """原图｜高低｜光滑度（金属偏黄）｜左上角斜光照着的样子，每种一行。"""
    rows = []
    left = {w: 3 for w in wanted}                       # 每个片段最多画 3 张
    def pick():
        for x in sprites:
            for w in wanted:
                if w in x[0] and left[w] > 0:
                    left[w] -= 1
                    yield x
                    break
    for name, path, kind, a, n, s, d in build(pick()):
        size, T = a.shape[0], 96
        up = lambda im: np.asarray(Image.fromarray(im).resize((T, T), Image.NEAREST))
        N = n[..., :2].astype(np.float32) / 127.5 - 1
        z = np.sqrt(np.maximum(1 - (N ** 2).sum(-1), 0.05))
        light = np.array([-0.55, -0.55, 0.63]); half = np.array([-0.30, -0.30, 0.905])
        dif = np.clip(N[..., 0] * light[0] + N[..., 1] * light[1] + z * light[2], 0, 1)
        shade = np.ones_like(dif)
        H = 1 - d
        for k in range(1, 3): shade = np.minimum(shade, np.where(np.roll(H, (k, k), (0, 1)) > H + 0.22 * k, 0.45, 1))
        sp = np.clip(N[..., 0] * half[0] + N[..., 1] * half[1] + z * half[2], 0, 1) ** (2 + 60 * (s[..., 0] / 255.0) ** 2) * (s[..., 0] / 255.0) * 0.8
        base = (a[..., :3] / 255.0) ** 2.2
        metal = (s[..., 1:2] > 229)
        lit = base * (0.25 + 1.1 * dif * shade)[..., None] * (n[..., 2:3] / 255.0) + sp[..., None] * shade[..., None] * np.where(metal, base * 1.6, 0.5) + base * np.where(s[..., 3:4] < 255, s[..., 3:4] / 90.0, 0)
        lit = (np.clip(lit, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)
        g = np.stack([s[..., 0], np.where(metal[..., 0], s[..., 0] * 0.85, s[..., 0]), np.where(metal[..., 0], s[..., 0] * 0.3, s[..., 0])], -1).astype(np.uint8)
        rows.append((name, kind, np.concatenate([up(a[..., :3].copy()), up(np.repeat(n[..., 3:4], 3, -1).copy()), up(g), up(lit)], 1)))
    from PIL import ImageDraw, ImageFont
    font = ImageFont.load_default(13)
    cols, W, H = 4, 96 * 4 + 8, 96 + 18
    sheet = Image.new("RGB", (cols * W, (len(rows) + cols - 1) // cols * H), (30, 30, 34)); draw = ImageDraw.Draw(sheet)
    for i, (name, kind, im) in enumerate(rows):
        x, y = i % cols * W, i // cols * H
        sheet.paste(Image.fromarray(im), (x, y)); draw.text((x + 2, y + 97), f"{kind}  {name[-46:]}", font=font, fill=(255, 230, 150))
    sheet.save(out, quality=92)
    print(len(rows), "张", sheet.size)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dump"); p.add_argument("--game"); p.add_argument("--out"); p.add_argument("--preview", nargs=2)
    a = p.parse_args()
    sprites = from_dump(a.dump) if a.dump else from_game(a.game)
    if a.preview: return preview(a.preview[0], sprites, a.preview[1].split(","))
    out = Path(a.out or HOME / f"dist/GTNH-Lumen-PBR-{VERSION}.zip")
    out.parent.mkdir(exist_ok=True)
    done, kinds = 0, {}
    stamp = (2026, 1, 1, 0, 0, 0)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_STORED) as z:
        def put(n, b, how=zipfile.ZIP_STORED):
            i = zipfile.ZipInfo(n, stamp); i.compress_type = how; z.writestr(i, b)
        put("pack.mcmeta", json.dumps({"pack": {"pack_format": 1, "description": "\u00a7bGTNH-Lumen PBR\u00a7r  \u51f9\u51f8\u3001\u53cd\u5149\u3001\u53d1\u5149"}}, ensure_ascii=True).encode())
        seen, spaces = set(), collections.Counter()
        made = build(sprites)
        with ThreadPoolExecutor() as pool:
            while part := list(itertools.islice(made, 2048)):
                for (name, path, kind, *_), (n, s) in zip(part, pool.map(lambda x: (png(x[4]), png(x[5])), part)):
                    stem = path[:-4] if path.endswith(".png") else path
                    if stem in seen: continue                       # 同一个文件，有的模组用两个名字登记
                    seen.add(stem)
                    put(stem + "_n.png", n); put(stem + "_s.png", s)
                    done += 1; kinds[kind] = kinds.get(kind, 0) + 1; spaces[path.split("/")[1].lower()] += 1
        if a.game: put("CREDITS.txt", notice(credits(a.game, spaces)).encode(), zipfile.ZIP_DEFLATED)
        else: print("没有给 --game，包里就没有来源名单，不要拿去发布")
    print(done, "张贴图，", {k: v for k, v in sorted(kinds.items(), key=lambda x: -x[1])}); print(out, round(out.stat().st_size / 1e6, 1), "MB")


if __name__ == "__main__":
    main()

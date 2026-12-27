"""按规则把 GTNH 的方块归类，写成 shaders/block.properties。

数据来自游戏本身：blocks.tsv 是在 GTNH 2.9.3 里导出来的（名字、材质、渲染类型、亮度、子项）。
换了整合包版本，重新导一份再跑一次就行。

Sorts every GTNH block into a material class and writes shaders/block.properties.
"""
import collections
import csv
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROCK, IRON, WOOD, PLANTS, LEAVES, VINE, WATER, LAVA = "field_151576_e", "field_151573_f", "field_151575_d", "field_151585_k", "field_151584_j", "field_151582_l", "field_151586_h", "field_151587_i"

rows = list(csv.DictReader(open(HERE / "blocks.tsv", encoding="utf-8"), delimiter="\t", quoting=csv.QUOTE_NONE))
names = {r["名字"]: r for r in rows}
taken = {}                                  # 名字 -> 编号。先写的规则优先
split = collections.defaultdict(list)       # 编号 -> 带子项的写法


def light(r):
    return int(r["亮度"]) if r["亮度"].isdigit() else 0


def put(block, rule):
    n = 0
    for name, r in names.items():
        if name not in taken and rule(name, r):
            taken[name] = block
            n += 1
    return n


def named(pattern, skip="$^"):
    p, s = re.compile(pattern, re.I), re.compile(skip, re.I)
    return lambda name, r: bool(p.search(name)) and not s.search(name)


def exact(text):
    want = set(re.split(r"\s*\n\s*|\s{2,}", text.strip()))
    return lambda name, r: name in want


def some(block, name, *metas):
    """只取某几个子项。"""
    if name in names:
        split[block].append(f"{name}:{','.join(map(str, metas))}")
        taken.setdefault(name, None)


# ---------- 两格高的植物：下半截、上半截分开，上半截摆得多 ----------
for plant in ("minecraft:double_plant", "Botania:doubleFlower1", "Botania:doubleFlower2"):
    some(10002, plant, *range(8))
    some(10003, plant, *range(8, 16))
some(10002, "BiomesOPlenty:foliage", 3)
some(10003, "BiomesOPlenty:foliage", 6)
some(10001, "BiomesOPlenty:foliage", 1, 2, 4, 5, 8, 9, 10, 11, 12)
some(10006, "BiomesOPlenty:foliage", 0, 7, 13, 14, 15)                     # 贴地的苜蓿、落叶堆不动
some(10002, "BiomesOPlenty:plants", 10)
some(10003, "BiomesOPlenty:plants", 9)
some(10001, "BiomesOPlenty:plants", 0, 1, 2, 3, 4, 6, 7, 8, 11, 14)
some(10006, "BiomesOPlenty:plants", 5, 12, 13, 15)
some(10002, "BiomesOPlenty:flowers", 13)
some(10003, "BiomesOPlenty:flowers", 14)
some(10001, "BiomesOPlenty:flowers", *range(13), 15)

# ---------- 一节一节往上叠的植物：整根一起摆，根部只有最底下那节暗 ----------
for plant in ("minecraft:reeds", "BiomesOPlenty:bamboo", "GalaxySpace:barnardaCreed"):
    taken[plant] = 10007
some(10007, "BiomesOPlenty:coral1", 8, 9, 10, 11)                          # 巨藻
some(10001, "BiomesOPlenty:coral1", 12, 13, 14, 15)

# ---------- 只有菜单里的某些选项才用得上的编号，默认画法不变 ----------
put(10008, exact("minecraft:grass  BiomesOPlenty:originGrass  BiomesOPlenty:longGrass  BiomesOPlenty:newBopGrass  Natura:GrassBlock"))
put(10032, exact("minecraft:redstone_wire"))
put(10033, exact("minecraft:redstone_block  ExtraUtilities:color_blockRedstone  chisel:redstone_block"))
put(10034, exact("minecraft:sand  minecraft:snow  minecraft:ice  minecraft:packed_ice  BiomesOPlenty:hardSand  etfuturum:blue_ice  etfuturum:frosted_ice  GalacticraftMars:tile.denseIce  ThaumicExploration:meltyIce  witchery:snowstairs  witchery:snowslab  witchery:snowdoubleslab  witchery:perpetualice  witchery:icestairs  witchery:iceslab  witchery:icedoubleslab"))
some(10036, "minecraft:snow_layer", 0)                                   # 薄薄一层，近处换成光影画的雪；叠厚了的照原样
some(10034, "minecraft:snow_layer", *range(1, 8))
put(10034, named(r"^chisel:(packed)?ice(_pillar|_stairs\.\d)?$"))

# ---------- 灯火 ----------
put(10024, named(r"soul_?(torch|lantern|fire|campfire)"))
put(10023, exact("minecraft:redstone_torch  minecraft:powered_repeater  minecraft:powered_comparator  minecraft:lit_redstone_ore  etfuturum:deepslate_lit_redstone_ore  Automagy:blockTorchInversion"))
# 阳光穿过会染上颜色的玻璃：画在半透明那一层的才算
put(10060, lambda n, r: r["渲染层"] == "1" and re.search(r"glass", n, re.I) and not re.search(r"fluid|spectre|quantum|shadedglass_active", n, re.I))
# 里面是一层层星空的（lib/portal.glsl 自己画）
put(10050, exact("""minecraft:end_portal  HardcoreEnderExpansion:temple_end_portal"""))
put(10051, exact("""Botania:starfield"""))
put(10052, exact("""EnderStorage:enderChest  Automagy:blockHungryMaw"""))
put(10025, lambda n, r: light(r) > 0 and re.search(r"portal(?!frame|_frame)", n, re.I))
put(10021, lambda n, r: light(r) >= 8 and re.search(r"torch|candle|(?<!jacko)lantern|chandelier|candelabra", n, re.I))
put(10022, lambda n, r: (light(r) > 0 and re.search(r"furnace|oven|smoker|jackolantern|lit_pumpkin|campfire|brazier|hellfire|safetyflame|distilleryburning", n, re.I)) or n == "minecraft:fire")

# ---------- 液体 ----------
put(10010, exact("minecraft:water  minecraft:flowing_water  IC2:fluidDistilledWater  IC2:fluidHotWater  GalaxySpace:unknowwater  " + "  ".join(f"hydroenergy:tile.water{i}" for i in range(16))))
put(10011, exact("minecraft:lava  minecraft:flowing_lava  IC2:fluidPahoehoeLava"))
put(10012, lambda n, r: r["材质"] == LAVA)                                # 熔融金属：发自己颜色的光
FLUID = re.compile(r"fluid|liquid|molten|oil$|fuel|blood$|honey$|poison$|life|brew|sludge|distillation|hootch|sunshine|seed|vapor|spiritflowing|hollowtears|methane|cracked|tar$|promotor|steam|plasma|mutagen", re.I)
FLOWS = lambda r: r["材质"] == WATER or r["渲染类型"] == "42"                 # 42 是 Forge 画液体的方式，有的模组材质不是水
THICK = re.compile(r"blockOil$|tar$|asphalt|creosote|sludge|honey$|blood$|lifeEssence|blockFluid(Milk|Mushroom|Vishroom|Death)|liquid\.(glue|slime)$|biomass|constructionfoam|uumatter|redplasma|pigiron|fluid\.ender$|FluidEnder$|goo$|concrete$|coloredFluidBlock|juice", re.I)
put(10014, lambda n, r: FLOWS(r) and THICK.search(n))                      # 浓稠的：石油、焦油、血、蜂蜜、混凝土……看不穿
put(10013, lambda n, r: FLOWS(r) and (FLUID.search(n) or r["渲染类型"] == "42"))            # 其他液体

# ---------- 花草树叶 ----------
NOT_PLANT = r"web$|manapod|chandelier|stoneformations|witchsladder|crittersnare|glowglobe|daylightcollector|plantmine|trollvidr|unripetrollber|tile\.trollber|dreamcatcher|spike$|ectoplasm|circle"
put(10005, exact("minecraft:vine  BiomesOPlenty:willow  BiomesOPlenty:ivy  BiomesOPlenty:treeMoss  BiomesOPlenty:flowerVine  BiomesOPlenty:wisteria  BiomesOPlenty:moss  Botania:solidVine  witchery:spanishmoss  WitchingGadgets:WG_RoseVine  etfuturum:cave_vine  etfuturum:cave_vine_plant  GalacticraftMars:tile.cavernVines  TwilightForest:tile.TrollVidr"))
put(10005, named(r"^harvestcraft:pam(Apple|Almond|Apricot|Avocado|Banana|Cashew|Cherry|Chestnut|Coconut|Date|Dragonfruit|Durian|Fig|Grapefruit|Lemon|Lime|Mango|Nutmeg|Olive|Orange|Papaya|Peach|Pear|Pecan|Peppercorn|Persimmon|Pistachio|Plum|Pomegranate|Starfruit|Vanillabean|Walnut|Gooseberry|Cinnamon|Maple|Paperbark)$"))
put(10006, exact("minecraft:waterlily  minecraft:cocoa  minecraft:pumpkin_stem  minecraft:melon_stem  BiomesOPlenty:lilyBop  TwilightForest:tile.HugeLilyPad  TwilightForest:tile.HugeWaterLily  witchery:lilypad  witchery:leapinglily  ProjRed|Exploration:projectred.exploration.lily  IC2:blockCrop  cropsnh:cropSticks  Botania:buriedPetals  etfuturum:pink_petals  etfuturum:glow_lichen  Forestry:pods  harvestcraft:beehive  Botania:mushroom  minecraft:brown_mushroom  minecraft:red_mushroom  BiomesOPlenty:mushrooms  Forestry:mushroom  etfuturum:chorus_plant  etfuturum:chorus_flower  TConstruct:trap.punji  Botania:specialFlower  Botania:flower_structurelib"))
# 树叶里不开花的：针叶树、棕榈、竹子、热带的树。一种树叶占四个子项：平常的、不会枯的、等着查枯不枯的、两样都是。
# 原版的树叶不拆：那一行要留着完整的 minecraft:leaves；云杉和丛林的树，光影按颜色就认得出（season.glsl 的 evergreen）
SHY = re.compile(r"云杉|红木|松树|杉树|棕榈|竹叶|红树|丛林|桉树|桃花心木")
for name, r in names.items():
    if name in taken or r["材质"] != LEAVES or name.startswith("minecraft:"): continue
    listed = [x.split("=", 1) for x in r["子项"].split(" | ") if "=" in x]
    kinds = {int(k): bool(SHY.search(v)) for k, v in listed}
    if len(kinds) != len(listed) or max(kinds, default=0) > 3: continue                   # 林业的树叶全是一个子项，分不出来
    if kinds and all(kinds.values()): taken[name] = 10009
    elif any(kinds.values()): [some(10009 if shy else 10004, name, *range(k, 16, 4)) for k, shy in kinds.items()]
put(10004, lambda n, r: (r["材质"] == LEAVES or re.search(r"leaves", n, re.I)) and not re.search(r"berr(y|ies)|tile\.null|pile", n, re.I))
put(10001, lambda n, r: r["渲染类型"] in ("1", "6") and not re.search(NOT_PLANT, n, re.I) and r["材质"] != ROCK)
put(10001, exact("Botania:flower  Botania:shinyFlower  Botany:flower  Natura:N Crops  Forestry:saplingGE  HardcoreEnderExpansion:crossed_decoration  TwilightForest:tile.TFPlant  witchery:grassper  ThaumicTinkerer:infusedGrainBlock  ThaumicMachina:metaphysicalRose"))

# ---------- 金属 ----------
POLISHED = r"gt\.blockmetal\d+|^miscutils:blockBlock|gt\.sheetmetal|bw\.sheetmetal|^minecraft:(iron|gold|diamond|emerald|lapis)_block|^chisel:(gold|iron|copper|bronze|silver|steel|tin|titanium|platinum|aluminum|tungstensteel|stainlesssteel|castiron|lead|cobalt|electrum|invar|uranium|nickel|ardite|manyullyn|brass|sheetmetal|gold2|iron2|gold_block|iron_block).*|metalblock|metalsblock|blockmetalstorage|werkstoffblocks\.|^etfuturum:.*copper_block|ingotstorage|blockingot"
# 名字像金属、贴图画的其实不是的（焦炉砖、木板、瓷砖、蜂箱……）：方块名和哪几个子项，* 是全部。由每张贴图的材质倒推出来，不要手改
NOT = dict(x.split("\t") for x in (HERE / "notmetal.tsv").read_text("utf-8").splitlines())


def shiny(block, rule):
    for name, r in names.items():
        if name in taken or not rule(name, r): continue
        which = NOT.get(name)
        if which is None: taken[name] = block
        elif which != "*": some(block, name, *[m for m in range(16) if str(m) not in which.split(",")])


shiny(10040, lambda n, r: re.search(POLISHED, n, re.I) and not re.search(r"ore|bars|door", n, re.I))
MACHINE = r"casing|gt\.blockmachines|blockmachine|gt\.blockframes|bw\.frames|blockframegt|coil|hull|gt\.blockfencemetal|gt\.blockreinforced|machin"
shiny(10041, lambda n, r: re.search(MACHINE, n, re.I) and not re.search(r"glass|ore", n, re.I) and r["材质"] != WOOD)
NOT_METAL = r"glass|bars|pane|lamp|light|rail|wire|cable|pipe|conduit|rune|marking|stone|brick|concrete|plank|wood|crystal|quartz|obsidian|painting|book|desk|table|shelf|chair|carpet|wool|sign|button|lever|glow|torch|totem|altar|jar|flower|grass|hay|thatch|canvas|tank"
shiny(10041, lambda n, r: r["材质"] == IRON and light(r) == 0 and not re.search(NOT_METAL, n, re.I))

# ---------- 矿石 ----------
ORE = lambda n, r: re.search(r"(^|[^a-z])ores?([^a-z]|$)|blockores|Ore(s|[A-Z0-9_.]|$)", n) and not re.search(r"core|store|ore\.berries|berry", n, re.I) and light(r) == 0
put(10031, lambda n, r: ORE(n, r) and r["渲染层"] == "1")                       # 格雷、GT++ 的矿石：石头照普通方块画，矿点在半透明那一层
put(10030, ORE)

# ---------- 怪物不会刷在上面的方块（凿子的方块、格雷的混凝土砖……） ----------
# 照各个模组的代码（canCreatureSpawn）和整合包的设置整理出来的，不要手改。只有“标出会刷怪的地方”用得上，已经有编号的不动
for name, which in (x.split("\t") for x in (HERE / "nospawn.tsv").read_text("utf-8").splitlines()):
    if name in names and name not in taken:
        if which == "*": taken[name] = 10035
        else: some(10035, name, *which.split(","))

TITLES = {10001: "花草、庄稼：随风摆，透光", 10002: "两格高的植物，下半截", 10003: "两格高的植物，上半截", 10004: "树叶（带 minecraft:leaves 的这一行，Angelica 会自动把所有模组的树叶也加进来）", 10005: "藤蔓、挂在树上的果子", 10006: "贴地、贴水、贴墙的植物：不摆",
          10007: "一节一节往上叠的植物：整根一起摆", 10008: "草方块：跟着季节变颜色", 10009: "不开花的树叶：针叶树、棕榈、热带的树，其他都和 10004 一样", 10010: "水", 10011: "岩浆", 10012: "熔融金属：发自己颜色的光", 10013: "其他液体", 10014: "浓稠的液体：石油、焦油、血、蜂蜜、混凝土……看不穿",
          10021: "火把、蜡烛、灯笼", 10022: "火、炉子、南瓜灯", 10023: "红石火把、中继器", 10024: "灵魂火", 10025: "传送门",
          10030: "矿石", 10031: "矿石，石头和矿点分两层画的：只有矿点发光", 10032: "红石线", 10033: "红石块", 10034: "雪、冰、沙子：太阳照着会闪", 10035: "怪物不会刷在上面的", 10036: "地上薄薄一层雪：压到贴地，边上往外漫开", 10040: "金属块：亮面", 10041: "机器外壳：微微有光泽",
          10050: "末地门", 10051: "星空创造仪", 10052: "末影箱：里面是星空", 10060: "染色玻璃"}


def earlier(a, b, ids):
    """Angelica 会把所有模组的树叶整个塞进有 minecraft:leaves 的那一行。同一种树叶两行都有时，先读到的算数，先后要看编号在 fastutil 散列表里的位置（从后往前走）。
    照它的算法排一遍，看 a 是不是先读到。撞在一起、挨着往后挪的那一串里，谁前谁后要看放进去的次序，说不准；所以 a、b 还得隔着空位，不在同一串里。"""
    n = 32
    while len(ids) > -(-n * 3 // 4): n *= 2
    spot, t = {}, [None] * n
    for k in ids:
        h = k * 0x9E3779B9 & 0xFFFFFFFF; p = (h ^ h >> 16) & n - 1
        while t[p] is not None: p = p + 1 & n - 1
        t[p] = k; spot[k] = p
    around = t[-1] is not None and t[0] is not None                              # 有一串绕过了表尾，也说不准
    return spot[b] < spot[a] and None in t[spot[b]:spot[a]] and not around


def main():
    groups = collections.defaultdict(list)
    for name, block in taken.items():
        if block:
            groups[block].append(name)
    if not earlier(10009, 10004, sorted(set(groups) | set(split))): raise SystemExit("10009 会被 10004 盖掉，针叶树又要开花了：换一个编号")
    out = ["# 由 tools/blockmap.py 生成，不要手改。GTNH 2.9.3，%d 个方块里归类了 %d 个；其余的按普通方块画，会发光的自动按贴图颜色发光" % (len(names), len(taken)), "#if MC_VERSION == 10710"]
    for block in sorted(set(groups) | set(split)):
        items = sorted(groups[block], key=lambda n: (not n.startswith("minecraft:"), n.lower())) + split[block]
        text = " ".join(f'"{n}"' if " " in n else n for n in items)
        out += [f"# {TITLES[block]}", f"block.{block} = {text}"]
    out += ["#endif", ""]
    (HERE.parent / "shaders/block.properties").write_text("\n".join(out), "utf-8", newline="\n")
    # 会发光的物品：拿在手里、掉在地上、摆在展示框里时，火苗、灯芯自己发亮
    lamps = [n for n, r in names.items() if light(r) >= 7 and re.search(r"torch|candle|lantern|lamp|chandelier|candelabra|glowstone|lightgem|luminator|froglight|end_rod|glowglobe|redstoneLight", n, re.I)]
    both = sorted({x for n in lamps for x in (n, n.split(":")[0].lower() + ":" + n.split(":", 1)[1])}, key=lambda n: (not n.startswith("minecraft:"), n.lower(), n))
    f = HERE.parent / "shaders/item.properties"
    keep = [x for x in f.read_text("utf-8").splitlines() if x and "20010" not in x and not x.startswith("# 会发光的物品")]
    f.write_text("\n".join([*keep, "# 会发光的物品：火苗、灯芯自己发亮（tools/blockmap.py 生成）", "item.20010 = " + " ".join(f'"{n}"' if " " in n else n for n in both), ""]), "utf-8", newline="\n")
    print(20010, "会发光的物品", len(lamps))
    for block in sorted(set(groups) | set(split)):
        print(block, TITLES[block].split("：")[0], len(groups[block]) + len(split[block]), " ".join(groups[block][:7])[:150])


main()

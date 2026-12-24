"""所有选项只在这里写一次。build.py 会据此生成：
  lib/settings.glsl 里的选项部分、shaders.properties 里的菜单、中英文说明。

加一个选项：在对应的页里加一行，再到着色器里用它。
  B 开关   P 强弱（菜单里显示百分比，0 显示“关”）   E 几选一   N 带单位的数
"""


def B(key, on, zh, note, en):
    return dict(kind="B", key=key, default=on, zh=zh, note=note, en=en)


def P(key, default, values, zh, note, en, names={}):
    values = values.split()
    label = lambda v: ("关", "Off") if float(v) == 0 else (f"{round(float(v) * 100)}%",) * 2
    return dict(kind="P", key=key, default=default, values=values, zh=zh, note=note, en=en, labels={**{v: label(v) for v in values}, **names})


def S(key, default, values, zh, note, en):
    """往两边调的：0 是不变，负的往一边，正的往另一边。"""
    values = values.split()
    label = lambda v: ("不变", "Neutral") if float(v) == 0 else (f"{round(float(v) * 100):+d}",) * 2
    return dict(kind="P", key=key, default=default, values=values, zh=zh, note=note, en=en, labels={v: label(v) for v in values})


def E(key, default, choices, zh, note, en, slider=False):
    return dict(kind="E", key=key, default=default, values=[c[0] for c in choices], zh=zh, note=note, en=en, labels={c[0]: c[1:] for c in choices}, slider=slider)


def N(key, default, values, zh, note, en, unit=("", ""), const="", zero=None):
    values = values.split()
    short = lambda v: v[:-2] if v.endswith(".0") else v                       # 加载器不认 suffix，单位直接写进每个值的名字里
    labels = {v: (short(v) + (" " if unit[0] == "格" else "") + unit[0], short(v) + unit[1]) for v in values} if unit[0] or const else {}
    if zero:
        labels[zero[0]] = zero[1:]
    return dict(kind="N", key=key, default=default, values=values, zh=zh, note=note, en=en, unit=unit, const=const, labels=labels)


GRID = ("格", " blocks")

# 预设页上的两组：编号、中文名、英文名、说明
MODES = [("0", "平时", "Everyday", "什么都不加"), ("1", "看得清", "See clearly", "夜里和矿洞更亮，雾淡一半，矿石微微发亮"), ("2", "看得远", "See far", "几乎没有雾，远处清清楚楚"),
         ("3", "有气氛", "Atmospheric", "雾和光柱更浓，早晚有薄雾，矿洞深处没入黑暗"), ("4", "夜里真黑", "Truly dark", "没有灯的地方几乎看不见，想要紧张感的时候用")]
LOOKS = [("0", "默认", "Default", "自然，明暗分明"), ("2", "鲜艳", "Vivid", "天更蓝，草更绿"), ("3", "清新", "Fresh", "亮、淡、通透"), ("4", "偏暖", "Warm", "一直像下午四五点"), ("5", "偏冷", "Cool", "偏蓝、偏灰"), ("9", "原味", "Plain", "最接近贴图本来的颜色")]

# 天空预设：编号、中文名、英文名、说明、天气（没写的是 0）、别的（和云那一页调的乘在一起，没写的是 1；low 是云底再高多少格）
SKIES = [
    (1, "晴空小云", "Fair", "几朵小云，天很蓝", dict(cover=-0.075, kind=0.28, wisps=0.55), {}),
    (2, "棉花云", "Cotton", "一朵一朵的白云", dict(cover=0.0, kind=0.52, wisps=0.30), {}),
    (3, "高耸云山", "Towering", "高高堆起来的云", dict(cover=0.02, kind=1.0, wisps=0.15), {}),
    (4, "大片碎云", "Broken sheets", "云多，铺成一片一片", dict(cover=0.25, kind=0.05), {}),
    (5, "鱼鳞天", "Mackerel sky", "高处一小块一小块排满天", dict(cover=-0.11, kind=0.30, wisps=0.10, scales=1.0), {}),
    (6, "丝状卷云", "Wispy", "高处一丝一丝的", dict(cover=-0.15, kind=0.25, wisps=1.25, veil=0.10), {}),
    (7, "薄云日晕", "Veil and halo", "天上蒙一层薄云，太阳外面一圈光环", dict(cover=-0.095, kind=0.20, wisps=0.35, veil=1.0), {}),
    (8, "层层叠叠", "Layered", "低处云山，高处鱼鳞云和卷云，一起出现", dict(cover=0.0, kind=0.92, wisps=0.6, scales=0.9), {}),
    (9, "满天小朵云", "Popcorn", "很多小小的云", dict(cover=0.065, kind=0.52, wisps=0.3), dict(size=0.5, thick=0.43)),
    (10, "圆滚滚的云", "Smooth", "边缘光滑，像动画里的云", dict(cover=0.0, kind=0.52), dict(size=1.4, detail=0.0, shade=0.5, light=1.25)),
    (11, "薄纱云", "Gauze", "很淡，像一层纱", dict(cover=0.31, kind=0.05), dict(dense=0.09, detail=2.0, shade=0.25)),
    (12, "飞碟云", "Lenticular", "荚状云：光滑的一大片，停在天上不动", dict(cover=-0.14, kind=0.28, wisps=0.25, lens=1.0), {}),
    (13, "雷雨云", "Thunderstorm", "远处的巨大云柱，顶上摊平", dict(cover=-0.06, kind=0.55, wisps=0.2, storm=1.0), {}),
    (14, "鼓包云", "Mammatus", "乳状云：厚厚一层，底下挂着一个个圆包", dict(cover=0.80, kind=0.38, bags=1.0, dark=0.15), {}),
    (15, "波浪云", "Wave sky", "厚厚一层，底面像翻着浪的海", dict(cover=0.82, kind=0.42, waves=1.0, dark=0.10), {}),
    (16, "灰蒙蒙的阴天", "Overcast", "看不见太阳，光线很柔", dict(cover=1.10, kind=0.45, waves=0.35, dark=0.05), dict(detail=0.75)),
    (17, "暴雨前的黑云", "Before the storm", "又黑又厚，缝里透一点光", dict(cover=0.36, kind=0.05, dark=0.35), dict(thick=2.0, dense=4.0, shade=2.5, light=0.80)),
    (18, "脚下的云海", "Sea of clouds", "云压得很低，爬上高山能踩在云上", dict(cover=0.41, kind=0.05), dict(low=-60.0, thick=0.43)),
    (19, "火烧云", "Burning sunset", "平时是鱼鳞云，日出日落时满天通红", dict(cover=-0.11, kind=0.30, wisps=0.5, scales=1.0), dict(high=1.8, dusk=1.7)),
    (20, "万里无云", "Clear", "什么云都没有", dict(cover=-1.0, kind=0.3), {}),
]
ANY_DAY = "每天都不一样：每隔六七分钟随机配一种天，慢慢变过去，同一个服务器里大家看到的一样"
WEATHER = "cover kind wisps scales veil lens bags waves storm dark drop calm gain front scud murk".split()
TUNE = dict(size=1.0, thick=1.0, low=0.0, dense=1.0, detail=1.0, light=1.0, shade=1.0, high=1.0, dusk=1.0)
GIVEN = {"-1.0": ("跟着预设", "From preset")}


def look(key, zh):
    """某个维度单独的风格。"""
    return E(key, "-1", [("-1", "跟随全局", "Same as global"), *(l[:3] for l in LOOKS)], "颜色", f"只在{zh}用的颜色。“跟随全局”就是用预设页选的那种", "Colours")


# 每一页：代号、中文名、英文名、说明、里面的选项。选项的位置也可以放一整页，就是下一级菜单
PAGES = [
    ("PRESETS", "预设", "Presets", "想换一种感觉，在这里选就行：天上什么样、拿来干什么、什么颜色。后面各页是在它们的基础上微调", [
        E("CLOUD_TYPE", "0", [("0", "每天都不一样", "Always changing"), *((str(i), zh, en) for i, zh, en, *_ in SKIES)], "天空",
          ANY_DAY + "。也可以固定成喜欢的一种", "Sky", True),
        E("MODE", "0", [m[:3] for m in MODES], "用途", "。".join(f"{m[1]}：{m[3]}" for m in MODES[1:]), "Purpose"),
        E("LOOK", "0", [l[:3] for l in LOOKS], "颜色", "。".join(f"{l[1]}：{l[3]}" for l in LOOKS[1:]), "Colours"),
    ]),
    ("LIGHT", "光线和灯", "Lighting", "太阳、月亮、火把和各种灯", [
        P("SUN_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.2 1.5 2.0", "阳光亮度", "太阳直接照到的地方有多亮。调大更像夏天正午，调小像薄云天", "Sunlight"),
        S("SUN_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "阳光冷暖", "往右更金黄，往左更清冷", "Sunlight warmth"),
        P("SHADE_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0", "阴影里有多亮", "树荫、屋檐下、背光面的亮度。越小明暗对比越强", "Shade brightness"),
        N("SUN_TILT", "-32.0", "-60.0 -45.0 -32.0 -20.0 -10.0 0.0 10.0 20.0 32.0 45.0 60.0", "太阳倾斜角度", "太阳从头顶偏向一边多少，影子的方向会跟着变。0 是正午直直照下来", "Sun path tilt", ("°", "°")),
        P("NIGHT_BRIGHTNESS", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "夜晚亮度", "月光和星光有多亮。晚上太黑就调大", "Night brightness"),
        E("MOON_COLOR", "0", [("0", "淡蓝", "Pale blue"), ("1", "深蓝", "Deep blue"), ("2", "银白", "Silver"), ("3", "紫色", "Violet"), ("4", "血月", "Blood moon")], "月光颜色", "夜里月光、夜空和云边的颜色。血月建议把“夜晚亮度”调到 200%", "Moonlight colour"),
        P("CAVE_BRIGHTNESS", "1.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0 5.0", "洞里最低亮度", "完全没有光的地方有多亮。也会跟着游戏设置里的“亮度”变", "Darkest cave light"),
        P("TORCH_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.2 1.5 2.0", "灯光亮度", "火把、灯照在周围有多亮", "Block light"),
        P("TORCH_REACH", "1.0", "0.6 0.8 1.0 1.25 1.5 2.0", "灯光照多远", "越大离灯远的地方也越亮。只改变观感，不影响刷怪", "Block light reach"),
        P("TORCH_WARMTH", "1.0", "0.0 0.5 0.75 1.0 1.25", "火把颜色", "关是白光，数字越大越偏橙。只影响火把，其他灯看它自己的颜色", "Torch warmth"),
        P("FLICKER", "0.0", "0.0 0.5 1.0 1.5 2.0", "火光摇曳", "灯光轻轻忽明忽暗，像真的火", "Flickering"),
        P("HAND_LIGHT", "1.0", "0.0 0.5 0.75 1.0 1.25 1.5", "手持光源", "手里拿着火把、灯时照亮四周的范围", "Held light"),
        B("COLORED_LIGHT", True, "彩色灯光", "灯照在周围的光带颜色：火把偏橙、荧石偏黄、红石灯偏红，模组的灯按它自己的贴图颜色。关掉就全部当成火把的颜色", "Coloured light"),
        E("LAMP_RANGE", "0", [("0", "64 格", "64 blocks"), ("1", "128 格", "128 blocks")], "彩色灯光范围", "离你多远以内的灯有自己的颜色，再远的都按火把的颜色。128 格给高配显卡用", "Coloured light range"),
        P("LAMP_SATURATION", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5", "彩灯浓度", "彩色灯光的颜色有多浓", "Coloured light strength"),
        B("GLASS_LIGHT", True, "染色玻璃透光", "阳光穿过染色玻璃，照到地上带着玻璃的颜色。要开着“彩色灯光”才有用；附近没有染色玻璃时不占性能", "Stained glass light"),
        P("GLASS_TINT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5", "玻璃染色浓度", "隔着染色玻璃看出去、照进来的颜色有多浓", "Glass tint"),
        P("GLOW_STRENGTH", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "发光方块的亮度", "荧石、岩浆灯、机器指示灯这些本身有多亮", "Emissive blocks"),
    ]),
    ("SHADOW", "影子", "Shadows", "太阳、月亮照出来的影子，和墙角的暗部", [
        B("SHADOWS", True, "太阳和月亮的影子", "最影响画面的一项，也占不少显卡。关掉以后露天的地方一律当作照得到太阳", "Sun and moon shadows"),
        B("CONTACT_SHADOWS", True, "近处的细小影子", "生物、箱子、机器脚下的影子。从画面里直接算出来，不费处理器，但只能算到 1 到 2 格远", "Contact shadows"),
        N("shadowMapResolution", "2048", "1024 1536 2048 3072 4096 6144 8192", "影子清晰度", "影子图的边长（像素）。越大影子边缘越清楚，占的显存和显卡越多", "Shadow sharpness", const="int"),
        N("shadowDistance", "112.0", "64.0 80.0 96.0 112.0 128.0 160.0 192.0 256.0 320.0", "影子距离", "离你多少格以内有影子。越远越费处理器和显卡，而且同样清晰度下会变模糊一点", "Shadow distance", GRID, "float"),
        N("SHADOW_SAMPLES", "4", "2 3 4 6 8 12 16", "影子边缘取样次数", "次数越多，影子的虚边越干净", "Shadow edge samples"),
        P("SHADOW_SOFTNESS", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "影子柔和度", "越大边缘越虚。挡光的东西离得越远，影子本来就越虚", "Shadow softness"),
        B("CREATURE_SHADOWS", False, "生物的影子", "要把附近每只生物多画一遍，生物多的时候很费处理器。关着时你自己仍然有影子", "Creature shadows"),
        B("MACHINE_SHADOWS", False, "特殊机器的影子", "箱子、管道里的物品、部分机器是游戏单独画的，开了才有影子。机器多的基地里非常费处理器，普通方块和格雷机器的影子不受影响", "Shadows of special machines"),
        B("PLANT_SHADOWS", True, "花草的影子", "关掉后草和花不再投影，草地看起来更干净，也省一点显卡。树叶的影子不受影响", "Plant shadows"),
        B("CLOUD_SHADOWS", True, "云的影子", "云飘过去时，地面和水面会暗下来。整个天都是厚云时，树没有影子。几乎不费性能", "Cloud shadows"),
        P("CLOUD_SHADOW_DARK", "1.0", "0.25 0.5 0.75 1.0 1.3", "云影深浅", "云飘过时地面暗下去多少", "Cloud shadow strength"),
        N("AO_SAMPLES", "5", "0 4 5 6 8 12 16 24", "角落阴影取样次数", "墙角、方块接缝处会自然变暗。次数越多越细腻", "Corner shading samples", zero=("0", "关", "Off")),
        P("AO_STRENGTH", "1.0", "0.5 0.75 1.0 1.25 1.5 2.0 3.0", "角落阴影强度", "越大越有立体感，太大会显脏", "Corner shading strength"),
        P("AO_RADIUS", "1.0", "0.5 0.75 1.0 1.5 2.0", "角落阴影范围", "从墙角往外暗多远", "Corner shading radius"),
        B("FINE_EFFECTS", False, "特效按全分辨率算", "角落阴影、近处的细小影子、光柱和云，平时按一半的分辨率算再放大。打开后更细腻，显卡在这几样上的负担变成四倍，给高配显卡用", "Full-resolution effects"),
    ]),
    ("SKY", "天空", "Sky", "天空的颜色、太阳月亮、星星、极光", [
        P("SKY_DEPTH", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "天空蓝的深浅", "越大头顶的蓝越深，像高原上的天", "Sky depth"),
        P("SUNSET", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "晚霞浓度", "日出日落时天边有多红", "Sunset strength"),
        P("SUN_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "太阳大小", "天上那个圆盘有多大，不影响亮度", "Sun size"),
        P("SUN_HALO", "1.0", "0.0 0.5 1.0 2.0 3.0", "太阳光晕", "太阳周围那圈亮光有多大", "Sun halo"),
        P("MOON_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0 4.0", "月亮大小", "调大就是巨大的月亮", "Moon size"),
        P("STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "调大满天星更清楚", "Star brightness"),
        P("STAR_COUNT", "1.0", "0.5 1.0 1.5 2.0 3.0", "星星数量", "星星有多密", "Star count"),
        P("MILKY_WAY", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 4.0", "银河亮度", "晴朗的夜里，一条斜着的星河", "Milky Way"),
        E("SHOOTING_STARS", "1", [("0", "关", "Off"), ("1", "偶尔", "Rare"), ("2", "经常", "Often"), ("4", "流星雨", "Meteor shower")], "流星", "夜里偶尔划过一颗。流星雨：几秒钟就有一颗", "Shooting stars", True),
        E("AURORA", "1", [("0", "关", "Off"), ("1", "有些夜晚", "Some nights"), ("2", "每晚", "Every night")], "极光", "夜空里飘动的光带。有些夜晚：大约每四晚出现一次", "Aurora"),
        E("AURORA_COLOR", "0", [("0", "绿紫", "Green and violet"), ("1", "蓝青", "Blue and cyan"), ("2", "粉红", "Pink"), ("3", "彩虹", "Rainbow")], "极光颜色", "极光的颜色。彩虹：不同地方颜色不一样", "Aurora colours"),
        P("AURORA_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "极光亮度", "极光有多亮", "Aurora brightness"),
    ]),
    ("CLOUD", "云", "Clouds", "几种云各要多少，想怎么混就怎么混；还有大小、高低、快慢", [
        E("CLOUD_KIND", "-1.0", [("-1.0", *GIVEN["-1.0"]), ("0.0", "平铺", "Flat"), ("0.25", "偏平", "Low"), ("0.5", "一朵一朵", "Puffy"), ("0.75", "高耸", "Tall"), ("1.0", "云山", "Towering")], "低处云的形状", "从平平的一片到高高堆起来的云山。下面几种云可以和它随便混着来，“跟着预设”就是用“预设”里选的天空那一份", "Low cloud shape", True),
        P("CLOUD_COVER", "1.0", "0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.7 2.0 2.5", "云量", "越大云越多，最大接近阴天", "Cloud cover"),
        P("CLOUD_WISPS", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5 2.0", "卷云", "高处一丝一丝的云有多少", "Cirrus", GIVEN),
        P("CLOUD_SCALES", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5", "鱼鳞云", "高处一小块一小块排成片的云有多少", "Mackerel clouds", GIVEN),
        P("CLOUD_VEIL", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5", "薄云和日晕", "蒙在整个天上的薄云有多厚，越厚太阳外面那圈光环越清楚", "Veil and halo", GIVEN),
        P("CLOUD_LENS", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0", "飞碟云", "荚状云有多少。光滑的一大片，停在天上不动", "Lenticular clouds", GIVEN),
        P("CLOUD_STORM", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0", "雷雨云", "远处那种巨大云柱有多少，顶上是摊平的。有它的时候更费显卡", "Thunderstorms", GIVEN),
        P("CLOUD_BAGS", "-1.0", "-1.0 0.0 0.5 1.0", "云底的圆包", "低处的云往下鼓出一个个圆包。云多的时候才明显，可以把“云量”调大", "Mammatus", GIVEN),
        P("CLOUD_WAVES", "-1.0", "-1.0 0.0 0.5 1.0", "云底的波浪", "低处的云底面像翻着浪的海。云多的时候才明显，可以把“云量”调大", "Waves", GIVEN),
        P("CLOUD_SIZE", "1.0", "0.5 0.75 1.0 1.4 2.0 3.0", "云朵大小", "调小是一朵一朵的小云，调大是大片大片的云团", "Cloud size"),
        N("CLOUD_HEIGHT", "190.0", "130.0 160.0 190.0 230.0 280.0 350.0 450.0", "云有多高", "云底的高度。调低可以站在山顶看云海", "Cloud height", GRID),
        N("CLOUD_THICKNESS", "140.0", "60.0 100.0 140.0 200.0 280.0", "云有多厚", "越厚越像高高堆起来的积雨云", "Cloud thickness", GRID),
        P("CLOUD_DENSITY", "1.0", "0.3 0.5 0.75 1.0 1.5 2.0", "云的浓密程度", "越小越透，像薄纱；越大越实", "Cloud density"),
        P("CLOUD_DETAIL", "1.0", "0.0 0.5 0.75 1.0 1.3 1.6 2.0", "云边细节", "越大边缘越碎，越小越圆滑", "Cloud detail"),
        P("CLOUD_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.25 1.5", "云的亮度", "调小像要下雨的灰云，调大更白", "Cloud brightness"),
        P("CLOUD_SHADE", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "云的明暗对比", "越大背光面越黑，越有立体感", "Cloud shading"),
        P("CLOUD_SPEED", "1.0", "0.0 0.5 1.0 2.0 4.0 8.0 16.0", "风速", "云飘得多快。调到很大，云会像快进一样", "Wind speed"),
        P("CLOUD_CHANGE", "1.0", "0.0 0.5 1.0 2.0 4.0 8.0", "云形变化", "云自己鼓起来、散开、翻卷得多快。关掉就只飘，形状不变", "Cloud evolution"),
        P("HIGH_CLOUDS", "1.0", "0.0 0.5 1.0 1.5 2.0", "高处的云有多浓", "卷云、鱼鳞云和薄云一起变浓或变淡", "High cloud strength"),
        N("CLOUD_STEPS", "12", "6 8 10 12 16 20 28 40 56", "云的精细度", "越大云的边缘和明暗越细，越费显卡", "Cloud quality"),
        B("CLOUDS", True, "立体云", "关掉就用游戏自带的方块云", "Volumetric clouds"),
    ]),
    ("RAIN", "天气", "Weather", "下雨、打雷、下雪时的样子。装了 GTNH Lumen Fix，周围哪里下雨、哪里下雪分得更准，雨声雷声也会跟着变", [
        E("RAIN_SIZE", "0", [("0", "时大时小", "Varies"), ("1", "总是小雨", "Always light"), ("2", "总是中雨", "Always moderate"), ("3", "总是大雨", "Always heavy")], "雨有多大", "游戏里的雨不分大小，这里按时间让它有大有小，同一个服务器里大家看到的一样。打雷时一定是大雨。下雪也跟着这一项", "Rain intensity"),
        P("RAIN_STREAKS", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "雨丝和雪花", "有多明显。嫌挡视线就调小", "Rain streaks and snowflakes"),
        P("RAIN_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "雨雪天的雾", "下雨、下雪时远处有多朦胧。大雨、大雪天本来就更白", "Rain fog"),
        P("STORM_WIND", "1.0", "0.0 0.5 1.0 2.0 3.0", "雨天的风", "下雨、打雷时风变大多少，雨丝也会斜得更厉害", "Storm wind"),
        P("WET_SURFACES", "1.0", "0.0 0.5 1.0 1.5 2.0", "雨天湿地面", "下雨时地面变深、反光。下雪的地方和沙漠不会湿", "Wet ground"),
        P("PUDDLES", "1.0", "0.0 0.5 1.0 1.5 2.0", "积水", "下雨时地上一滩滩能照见天空的水洼，雨越大越多", "Puddles"),
        P("LIGHTNING", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "闪电的光", "打雷时云里一闪一闪，闪电劈下来会照亮地面。怕闪就调小或关掉", "Lightning flashes"),
        P("SNOW_COVER", "1.0", "0.0 0.25 0.5 0.75 1.0", "下雪时盖白", "在下雪的地方，露天的地面、屋顶慢慢变白，雪停了再化。只是看起来，不会真的放雪", "Snow cover"),
        E("RAINBOW", "1", [("0", "关", "Off"), ("1", "雨后", "After rain"), ("2", "晴天也有", "Always")], "彩虹", "背对太阳看，太阳不太高的时候才有", "Rainbow"),
    ]),
    ("AIR", "雾和光柱", "Fog and light shafts", "远处发白的空气、清晨的薄雾、从缝隙里照进来的光", [
        P("FOG_AMOUNT", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0 5.0", "空气感", "远处景物发白的程度。关就只留视野尽头的过渡", "Air haze"),
        P("EDGE_FOG", "0.8", "0.4 0.55 0.7 0.8 0.9 1.0", "视野尽头的雾", "从视距的百分之多少开始变淡。越小雾越近、越有意境；不要就完全不遮，会看见区块边缘。装了 Distant Horizons 就按远景的距离算", "Fog at view distance", {"1.0": ("不要", "None")}),
        P("GROUND_FOG", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0", "低处的薄雾", "贴着地面、水面的一层雾，山谷和湖边最好看", "Ground fog"),
        E("GROUND_FOG_WHEN", "0", [("0", "清晨", "At dawn"), ("1", "早晚", "Dawn and dusk"), ("2", "全天", "All day"), ("3", "夜里和清晨", "Night and dawn")], "薄雾什么时候有", "要先把“低处的薄雾”打开才有用", "Ground fog time"),
        N("GROUND_FOG_TOP", "72.0", "56.0 64.0 72.0 80.0 96.0 128.0", "薄雾到多高", "海平面是 63", "Ground fog height", GRID),
        P("CAVE_FOG", "0.0", "0.0 0.5 1.0 2.0 3.0", "洞里的黑雾", "在地下时，远处逐渐没入黑暗，更有探险的感觉", "Cave darkness"),
        B("LIGHT_SHAFTS", True, "光柱", "阳光从树叶、窗户、云的缝里照进来的光束", "Light shafts"),
        P("SHAFT_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0", "光柱强度", "光束有多明显。清晨、傍晚和屋里看窗外时最好看", "Light shaft strength"),
        N("SHAFT_STEPS", "5", "4 5 6 8 12 16 24 32", "光柱精细度", "越大光束越细腻、噪点越少，越费显卡", "Light shaft quality"),
    ]),
    ("WATER", "水", "Water", "水的颜色、波浪、倒影", [
        E("WATER_COLOR", "0", [("0", "清澈青绿", "Clear teal"), ("1", "深海蓝", "Deep blue"), ("2", "热带浅蓝", "Tropical"), ("3", "翡翠绿", "Emerald"), ("4", "原版蓝", "Classic blue"), ("5", "浑浊河水", "Muddy")], "水的颜色", "同时改变水面、水底和潜到水下时的颜色", "Water colour"),
        P("WATER_CLARITY", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "水的清澈度", "站在岸上往水里看，越大看得越深", "Water clarity"),
        P("UNDERWATER_CLARITY", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 4.0", "水下能见度", "潜到水里时能看多远", "Underwater visibility"),
        P("WATER_WAVES", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "水波高度", "关是一面镜子", "Wave height"),
        P("WAVE_SPEED", "1.0", "0.0 0.5 1.0 1.5 2.0", "水波速度", "水面波纹动得多快。关就是静止的", "Wave speed"),
        P("WAVE_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "水波大小", "越小越像细碎的涟漪，越大越像缓缓的浪", "Wave size"),
        B("WATER_REFLECTIONS", True, "水面倒影", "水面映出岸边的树和房子。关掉就只映天空", "Water reflections"),
        P("REFLECTION_STRENGTH", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "倒影强度", "越大越像镜子，越小越能看见水底", "Reflection strength"),
        N("REFLECTION_STEPS", "10", "6 8 10 14 20 28 40 56", "倒影精细度", "越大倒影越完整、断开的地方越少，越费显卡", "Reflection quality"),
        P("REFRACTION", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "水底扭曲", "透过水面看水底时晃动的程度", "Refraction"),
        B("CAUSTICS", True, "水底光纹", "阳光透过水面，在水底晃动的亮纹", "Caustics"),
        P("CAUSTICS_STRENGTH", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "光纹强度", "水底那些晃动的亮纹有多亮", "Caustics strength"),
        P("SUN_GLITTER", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "水面波光", "太阳照在水面上闪闪发亮的那一片", "Sun glitter"),
        P("FOAM", "1.0", "0.0 0.5 1.0 1.5 2.0", "岸边水沫", "水和岸接触的地方有一圈浅浅的白边", "Shore foam"),
    ]),
    ("PLANTS", "花草树叶", "Plants and leaves", "随风摆动、逆光时透亮的样子", [
        B("WAVING_PLANTS", True, "花草随风摆", "草、花、庄稼会轻轻摇", "Waving plants"),
        B("WAVING_LEAVES", True, "树叶随风摆", "树叶会轻轻动", "Waving leaves"),
        P("WAVE_AMOUNT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0", "风力", "摆动的幅度", "Wind strength"),
        P("SWAY_SPEED", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0", "摆动快慢", "摆得快还是慢，不改变幅度", "Sway speed"),
        P("LIGHT_THROUGH_LEAVES", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "树叶透光", "逆着光看花草树叶时，光会透过来", "Light through leaves"),
        P("ROOT_SHADE", "1.0", "0.0 0.5 1.0 1.4", "根部变暗", "草和花的根部暗、梢头亮，草地才有层次", "Darker roots"),
    ]),
    ("SURFACE", "方块质感", "Materials", "金属的光泽、砖缝的凹凸、矿石发光", [
        P("RELIEF", "0.6", "0.0 0.3 0.45 0.6 0.8 1.0 1.5 2.0", "贴图凹凸", "只改明暗，没有厚度，更省。开着“立体贴图”时，它只管那些很小的部件", "Surface relief"),
        P("CARVE", "1.0", "0.0 0.5 1.0 1.5 2.0", "立体贴图", "砖缝、木板缝、机器接缝真的陷下去，侧着看有厚度，太阳斜照时还有影子。做到多远看下一项", "3D textures"),
        N("CARVE_RANGE", "32.0", "16.0 24.0 32.0 48.0 64.0 96.0 128.0 192.0", "立体贴图的距离", "离你多少格以内的方块有立体效果，远处慢慢变平。越远越费显卡；屏幕分辨率越高，调远越看得出来", "3D texture distance", GRID),
        B("PBR_PACK", False, "使用 PBR 材质包", "先装上带 PBR 的材质包再打开，用包里画好的凹凸和反光；包里没有的方块还是自动推算。没装就别开，会白占显存", "Use PBR resource pack"),
        B("METAL_SHINE", True, "金属光泽", "机器外壳、金属块会反射天空和阳光", "Metal shine"),
        P("METAL_STRENGTH", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "金属光泽强度", "越大越像抛光的金属，越小越像磨砂", "Metal shine strength"),
        B("GLOSSY_REFLECTIONS", False, "光滑方块的倒影", "金属块、磨光的石头、雨天的积水会映出周围的东西，不只是天空。配合 PBR 材质包效果最好。光滑方块多的地方很费显卡", "Reflections on smooth blocks"),
        B("GLOWING_ORES", False, "矿石发光", "矿石的矿点微微发亮，挖矿时更好认", "Glowing ores"),
        P("ORE_GLOW", "1.0", "0.5 1.0 2.0 3.0 5.0", "矿石多亮", "要先打开“矿石发光”", "Ore glow"),
        P("LAVA_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.25 1.5 2.0", "岩浆亮度", "岩浆本身有多亮，不影响它照亮四周", "Lava brightness"),
    ]),
    ("WORLDS", "各个维度", "Dimensions", "下界、末地、暮色森林、星球各调各的，不影响主世界", [
        ("IN_NETHER", "下界", "Nether", "只在下界起作用", [
            look("NETHER_LOOK", "下界"),
            P("NETHER_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "亮度", "没有灯的地方有多亮。看不清路就调大", "Brightness"),
            P("NETHER_FOG", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "雾", "远处的红雾有多浓。关掉能一直看到视距尽头", "Fog"),
            P("NETHER_RED", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "红光", "地面和雾里的红色有多重。嫌太红就调小，关就是灰的", "Red glow"),
        ]),
        ("IN_END", "末地", "End", "只在末地起作用", [
            look("END_LOOK", "末地"),
            P("END_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "亮度", "末地的地面有多亮", "Brightness"),
            P("END_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾", "远处有多朦胧", "Fog"),
            P("END_NEBULA", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星云", "天上紫色、蓝色的星云有多亮", "Nebula"),
        ]),
        ("IN_TWILIGHT", "暮色森林", "Twilight Forest", "只在暮色森林起作用", [
            look("TWILIGHT_LOOK", "暮色森林"),
            P("TWILIGHT_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "亮度", "暮色森林一直是黄昏，觉得暗就调大", "Brightness"),
            P("TWILIGHT_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾", "林子里有多朦胧。调大很有童话感", "Fog"),
        ]),
        ("IN_SPACE", "星球和太空", "Planets and space", "月球、火星、小行星带，和其他模组的世界", [
            look("SPACE_LOOK", "星球和太空"),
            P("SPACE_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "亮度", "阳光和影子里一起变亮或变暗", "Brightness"),
            P("SPACE_SHADE", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "背光面有多亮", "没有大气的星球，背着太阳的一面本来是全黑的。调大看得清，调小更像真的太空", "Shade brightness"),
            P("SPACE_FAR_SUN", "1.0", "0.0 0.25 0.5 0.75 1.0", "离太阳远就暗", "冥王星、海卫这些离太阳很远，模组设定白天也昏暗。关掉就和地球一样亮", "Dimmer far from the sun"),
            P("SPACE_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾", "有大气的星球，远处有多朦胧", "Fog"),
            P("SPACE_THICK_FOG", "1.0", "0.0 0.25 0.5 0.75 1.0", "模组设定的浓雾", "金星本来有一层浓雾，只能看清几十格。嫌碍事就调小", "Thick fog set by mods"),
            P("SPACE_STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "只管星球和太空里的星星，主世界的在“天空”那页", "Star brightness"),
        ]),
    ]),
    ("PICTURE", "画面色彩", "Picture", "整体的亮度、颜色、对比", [
        E("TONE_CURVE", "0", [("0", "电影", "Filmic"), ("1", "胶片", "Soft film"), ("2", "柔和", "Gentle"), ("3", "原色", "Neutral")],
          "明暗曲线", "太亮的地方怎么压下来。电影：对比强；胶片：高光发白、过渡柔；柔和：反差最小；原色：最接近贴图本来的颜色", "Tone curve"),
        P("EXPOSURE", "1.0", "0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0", "画面亮度", "整体调亮或调暗", "Exposure"),
        P("CONTRAST", "1.0", "0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5", "对比度", "越大亮的越亮、暗的越暗；越小画面越平", "Contrast"),
        P("SATURATION", "1.0", "0.0 0.4 0.6 0.8 0.9 1.0 1.1 1.2 1.35 1.5 2.0", "颜色鲜艳度", "所有颜色一起变浓或变淡。关就是黑白", "Saturation"),
        S("VIBRANCE", "0.0", "-0.6 -0.3 0.0 0.25 0.5 0.75 1.0 1.5", "自然饱和度", "只让灰淡的颜色变浓，本来就鲜艳的不动，不容易过头", "Vibrance"),
        S("TEMPERATURE", "0.0", "-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "冷暖", "往左偏蓝，往右偏黄", "Temperature"),
        S("TINT", "0.0", "-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0", "偏绿 / 偏紫", "往左偏绿，往右偏紫红", "Tint"),
        S("SHADOW_LIFT", "0.0", "-1.0 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "暗部", "往右把暗的地方提亮，看得更清；往左压得更黑", "Shadow lift"),
        P("HIGHLIGHT_SOFT", "0.0", "0.0 0.25 0.5 0.75 1.0", "压低亮部", "云、沙子、雪地太刺眼就调大", "Soften highlights"),
        P("MIDTONE", "1.0", "0.7 0.8 0.9 1.0 1.1 1.2 1.35", "中间亮度", "不动最亮和最暗的，只调中间", "Midtones"),
        P("EYE_ADAPT", "1.0", "0.0 0.5 1.0 1.5 2.0", "眼睛适应", "进屋、下矿时慢慢变亮，出门时慢慢变暗。越大变化越明显", "Eye adaptation"),
        E("EDGE_LINES", "0", [("0", "关", "Off"), ("1", "黑线", "Dark"), ("2", "亮线", "Light")], "描边", "给物体的轮廓勾线，像漫画", "Outlines"),
        P("SHARPEN", "0.5", "0.0 0.25 0.5 0.75 1.0 1.5", "锐化", "补回抗锯齿损失的清晰度，只在细节多的地方起作用", "Sharpen"),
        B("TAA", True, "抗锯齿", "把前后许多帧叠在一起，抹平锯齿和噪点。关掉以后画面更锐，但影子、云会有颗粒", "Anti-aliasing"),
    ]),
    ("LENS", "镜头效果", "Lens", "像相机拍出来的效果，大多默认关着，平时玩用不着", [
        B("BLOOM", True, "泛光", "很亮的东西周围有一圈柔和的光晕", "Bloom"),
        P("BLOOM_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "泛光强度", "光晕有多亮。灯、太阳、发光机器周围的那圈光", "Bloom strength"),
        P("BLOOM_SPREAD", "1.0", "0.5 0.75 1.0 1.5 2.0", "泛光大小", "越大光晕散得越开，画面越朦胧", "Bloom size"),
        P("SUN_STAR", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "太阳星芒", "太阳四周一圈细细的光芒，像相机拍的。眼睛直接看是没有的，所以默认关着", "Sun starburst"),
        P("LENS_FLARE", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "镜头光斑", "看向太阳时，画面里一串彩色光斑", "Lens flare"),
        E("DOF_MODE", "0", [("0", "关", "Off"), ("1", "准星对焦", "Focus on crosshair"), ("2", "只虚化远处", "Blur distance only")], "景深", "准星对焦：看哪里哪里清楚，其他地方虚掉。平时玩建议关着，会挡视线，也费显卡", "Depth of field"),
        P("DOF_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "虚化程度", "虚得多厉害", "Blur amount"),
        N("DOF_DISTANCE", "48.0", "16.0 24.0 32.0 48.0 64.0 96.0 128.0", "从多远开始虚", "只对“只虚化远处”有用", "Blur starts at", GRID),
        E("MOTION_BLUR", "0", [("0", "关", "Off"), ("1", "轻微", "Slight"), ("2", "适中", "Medium"), ("3", "明显", "Strong"), ("4", "夸张", "Extreme")], "动态模糊", "快速转头、奔跑时画面带一点拖影，更像电影", "Motion blur", True),
        P("CHROMA", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0", "边缘色散", "画面四周红蓝微微错开，像老镜头", "Chromatic aberration"),
        P("RAIN_LENS", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5", "镜头水珠", "下雨时露天的地方，镜头上挂着往下滑的水珠", "Rain on lens"),
        P("UNDERWATER_WOBBLE", "0.5", "0.0 0.25 0.5 1.0 1.5 2.0", "水下画面晃动", "潜在水里时画面轻轻起伏。觉得晕就关掉", "Underwater wobble"),
        P("VIGNETTE", "0.5", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "四角变暗", "画面四个角压暗一点。嫌挡视线就关掉", "Vignette"),
        P("GRAIN", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0", "胶片颗粒", "画面上一层细小的噪点，像老电影", "Film grain"),
        E("BLACK_BARS", "0", [("0", "关", "Off"), ("1", "1.85:1", "1.85:1"), ("2", "2:1", "2:1"), ("3", "2.35:1", "2.35:1")], "电影黑边", "上下加黑边", "Letterbox"),
    ]),
    ("MISC", "其他", "Other", "选中方块的线框，和检查问题用的视图", [
        E("OUTLINE_COLOR", "0", [("0", "原版黑", "Vanilla black"), ("1", "白", "White"), ("2", "青", "Cyan"), ("3", "橙", "Orange"), ("4", "彩虹", "Rainbow")], "选中方块的线框", "准星对着方块时的那圈线", "Block outline"),
        E("DEBUG_VIEW", "0", [("0", "关", "Off"), ("1", "材质", "Materials"), ("2", "法线", "Normals"), ("3", "光照", "Light"), ("4", "本色", "Albedo")], "开发者视图", "检查问题用的，平时保持关闭", "Debug view"),
    ]),
]

PROFILES = {
    "FAST": ("流畅", "Fast", "!CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=1536 shadowDistance=80.0 SHADOW_SAMPLES=3 AO_SAMPLES=4 CLOUD_STEPS=8 SHAFT_STEPS=4 REFLECTION_STEPS=8 CARVE=0.0 CARVE_RANGE=32.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "BALANCED": ("均衡", "Balanced", "!CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=2048 shadowDistance=112.0 SHADOW_SAMPLES=4 AO_SAMPLES=5 CLOUD_STEPS=12 SHAFT_STEPS=5 REFLECTION_STEPS=10 CARVE=1.0 CARVE_RANGE=32.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "BEAUTY": ("精美", "Beauty", "CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=3072 shadowDistance=128.0 SHADOW_SAMPLES=6 AO_SAMPLES=8 CLOUD_STEPS=16 SHAFT_STEPS=8 REFLECTION_STEPS=14 CARVE=1.0 CARVE_RANGE=48.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "EXTREME": ("极致", "Extreme", "CREATURE_SHADOWS MACHINE_SHADOWS shadowMapResolution=4096 shadowDistance=160.0 SHADOW_SAMPLES=8 AO_SAMPLES=12 CLOUD_STEPS=20 SHAFT_STEPS=12 REFLECTION_STEPS=14 CARVE=1.0 CARVE_RANGE=48.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "ULTIMATE": ("旗舰", "Ultimate", "CREATURE_SHADOWS MACHINE_SHADOWS shadowMapResolution=8192 shadowDistance=256.0 SHADOW_SAMPLES=16 AO_SAMPLES=24 CLOUD_STEPS=40 SHAFT_STEPS=24 REFLECTION_STEPS=40 CARVE=1.0 CARVE_RANGE=128.0 FINE_EFFECTS GLOSSY_REFLECTIONS LAMP_RANGE=1 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
}
NAMES = {"zh": "画质", "zh_note": "一键切换整套画质，只影响精细程度和帧数，不改样子。默认“均衡”，“旗舰”给高配显卡用。只改里面某一项也可以，改完会显示“自定义”", "en_note": "Switches the whole quality preset"}



def pages(of=PAGES):
    """所有的页，包括下一级的。"""
    for p in of:
        yield p
        yield from pages([o for o in p[4] if isinstance(o, tuple)])


def own(page):
    """直接放在这一页的选项。"""
    return [o for o in page[4] if isinstance(o, dict)]


ALL = [o for page in pages() for o in own(page)]
QUICK = "EXPOSURE NIGHT_BRIGHTNESS CAVE_BRIGHTNESS FOG_AMOUNT"           # 首页上直接放的几项


def settings():
    """settings.glsl 里的选项部分。"""
    out = []
    for page in pages():
        out.append(f"// ---------- {page[1]} ----------")
        for o in own(page):
            if o["kind"] == "B":
                line = ("" if o["default"] else "//") + f"#define {o['key']}"
            elif o.get("const"):
                line = f"const {o['const']} {o['key']} = {o['default']};"
            else:
                line = f"#define {o['key']} {o['default']}"
            tail = "" if o["kind"] == "B" else f"[{' '.join(o['values'])}] "
            out.append(f"{line:<40}// {tail}{o['zh']}")
        out.append("")
    out.append("// 开关类选项要在哪里用 #ifdef 提到过，加载器才认")
    out += [f"#ifdef {o['key']}\n#endif" for o in ALL if o["kind"] == "B"]
    return "\n".join(out) + "\n"


def skies():
    """settings.glsl 里的天空预设。"""
    number = lambda v: f"{v:.4g}" + ("" if "." in f"{v:.4g}" else ".0")
    out = []
    for i, zh, en, note, weather, tune in SKIES:
        assert set(weather) <= set(WEATHER) and set(tune) <= set(TUNE), zh
        out.append(f"#{'if' if i == SKIES[0][0] else 'elif'} CLOUD_TYPE == {i}                 // {zh}")
        out.append("#define DAY_NOW Weather(" + ", ".join(number(weather.get(k, 0.0)) for k in WEATHER) + ")")
        out.append("const float " + ", ".join(f"DAY_{k.upper()} = {number(v)}" for k, v in {**TUNE, **tune}.items()) + ";")
    return "\n".join(out + ["#else", "const float " + ", ".join(f"DAY_{k.upper()} = {number(v)}" for k, v in TUNE.items()) + ";", "#endif"]) + "\n"


def menu():
    """shaders.properties 里的菜单部分。"""
    out = ["sliders = " + " ".join(o["key"] for o in ALL if o["kind"] in "PN" or o.get("slider")), ""]
    out += [f"profile.{k} = {v[2]}" for k, v in PROFILES.items()]
    out += ["", "screen = <profile> [PRESETS] " + QUICK + " " + " ".join(f"[{p[0]}]" for p in PAGES if p[0] != "PRESETS"), "screen.columns = 2"]
    out += [f"screen.{p[0]} = " + " ".join(o["key"] if isinstance(o, dict) else f"[{o[0]}]" for o in p[4]) for p in pages()]
    return "\n".join(out) + "\n"


def table():
    """配套模组的“预设”页要列的东西：一组一行开头，下面每行是值、中文名、英文名、说明、图片。"""
    groups = [("CLOUD_TYPE", "天空", "Sky", "sky", [("0", "每天都不一样", "Always changing", ANY_DAY.split("：")[1]), *((str(i), zh, en, note) for i, zh, en, note, *_ in SKIES)]),
              ("MODE", "用途", "Purpose", "mode", MODES), ("LOOK", "颜色", "Colours", "look", LOOKS)]
    return "".join(f"{key}\t{zh}\t{en}\n" + "".join("\t".join(i) + f"\t{pic}_{i[0]}.jpg\n" for i in items) for key, zh, en, pic, items in groups)


def lang(i):
    """i：0 中文，1 英文。"""
    zh = i == 0
    out = [f"profile.comment={NAMES['zh_note' if zh else 'en_note']}"]
    out += [f"profile.{k}={v[i]}" for k, v in PROFILES.items()] + [""]
    for key, a, b, note, _ in pages():
        out.append(f"screen.{key}={a if zh else b}")
        out.append(f"screen.{key}.comment={note if zh else b}")
    for page in pages():
        out.append("")
        for o in own(page):
            out.append(f"option.{o['key']}={o['zh'] if zh else o['en']}")
            out.append(f"option.{o['key']}.comment={o['note'] if zh else o['en']}")              # 不写的话菜单里会露出一串代码
            out += [f"value.{o['key']}.{v}={label[i]}" for v, label in o.get("labels", {}).items()]
    return "\n".join(out) + "\n"


def replace(path, start, end, body):
    s = path.read_text("utf-8")
    a, b = s.index(start) + len(start), s.index(end)
    path.write_text(s[:a] + "\n" + body + s[b:], "utf-8", newline="\n")


def write(root):
    keys = [o["key"] for o in ALL]
    assert len(keys) == len(set(keys)), "选项名字重复了"
    assert all(o["note"] for o in ALL) and all(p[3] for p in pages()), "有的选项没写说明"
    for o in ALL:
        assert o["kind"] == "B" or o["default"] in o["values"], (o["key"], "默认值不在可选的值里")
    replace(root / "lib/settings.glsl", "// <<< 选项由 tools/options.py 生成，别直接改这里", "// >>> 选项结束", settings())
    replace(root / "lib/settings.glsl", "// <<< 天空预设由 tools/options.py 生成，别直接改这里", "// >>> 天空预设结束", skies())
    replace(root / "shaders.properties", "# <<< 菜单由 tools/options.py 生成，别直接改这里", "# >>> 菜单结束", menu())
    for i, name in enumerate(("zh_CN", "en_US")):
        (root / f"lang/{name}.lang").write_text(lang(i), "utf-8", newline="\n")
    return len(keys)

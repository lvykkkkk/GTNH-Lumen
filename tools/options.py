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
    label = lambda v: ("默认", "Neutral") if float(v) == 0 else (f"{round(float(v) * 100):+d}",) * 2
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
ZERO = {"0.0": ("0%", "0%")}                              # 是一种成分，不是开关，0 不能写成“关”

# 预设页上的几组：编号、中文名、英文名、说明
ARTS = [("0", "默认", "Default", "写实光照与方块风格的平衡方案"), ("1", "写实", "Realistic", "照片级色彩：植被饱和度降低，阴影边缘更柔和，水体接近天然河水，远景带有轻微的大气雾"),
        ("2", "像素", "Pixel", "云、太阳、月亮与星星均由方块构成；阴影、环境光遮蔽、火把光、水波与倒影按贴图像素对齐")]
MODES = [("0", "标准", "Standard", "不附加调整"), ("1", "高可见度", "High visibility", "提高夜间与洞穴亮度，雾浓度减半，矿石微弱发光"), ("2", "远景清晰", "Clear distance", "几乎移除雾效，远处景物清晰可见"),
         ("3", "氛围增强", "Atmospheric", "增强雾与体积光，清晨与傍晚出现薄雾，洞穴深处逐渐变暗"), ("4", "真实黑夜", "True darkness", "无光源区域接近全黑，适合注重生存难度的玩法")]
LOOKS = [("0", "默认", "Default", "自然色彩，明暗对比适中"), ("2", "鲜艳", "Vivid", "提高天空与植被的饱和度"), ("3", "清新", "Fresh", "亮度较高，色彩清淡通透"), ("4", "暖色调", "Warm", "整体偏向午后暖光"), ("5", "冷色调", "Cool", "整体偏蓝灰"), ("9", "原版色彩", "Vanilla colours", "最接近贴图的原始颜色")]

# 天空预设：编号、中文名、英文名、说明、天气（没写的是 0）、别的（和云那一页调的乘在一起，没写的是 1；low 是云底再高多少格）
SKIES = [
    (1, "淡积云", "Fair-weather cumulus", "少量扁平的小型积云，天空晴朗", dict(cover=-0.075, kind=0.28, wisps=0.22), {}),
    (2, "中积云", "Cumulus", "成朵分布的积云", dict(cover=0.0, kind=0.52, wisps=0.12), {}),
    (3, "浓积云", "Towering cumulus", "垂直发展旺盛的高大积云", dict(cover=0.02, kind=1.0, wisps=0.06), {}),
    (4, "层积云", "Stratocumulus", "云量较多、成片分布的低云", dict(cover=0.25, kind=0.05), {}),
    (5, "高积云", "Altocumulus", "高空成片排列的小块云，俗称鱼鳞云", dict(cover=-0.11, kind=0.30, wisps=0.04, scales=1.25), {}),
    (6, "卷云", "Cirrus", "高空丝缕状薄云", dict(cover=-0.15, kind=0.25, wisps=1.25, veil=0.10), {}),
    (7, "卷层云", "Cirrostratus", "覆盖全天的薄云，太阳周围出现日晕", dict(cover=-0.095, kind=0.20, wisps=0.14, veil=1.0), {}),
    (8, "多层云", "Layered clouds", "低空浓积云与高空高积云、卷云同时出现", dict(cover=0.0, kind=0.92, wisps=0.24, scales=0.9), {}),
    (9, "碎积云", "Scattered cumulus", "大量小型积云", dict(cover=0.065, kind=0.52, wisps=0.12), dict(size=0.5, thick=0.43)),
    (10, "平滑积云", "Smooth cumulus", "轮廓圆润，接近动画风格", dict(cover=0.0, kind=0.52), dict(size=1.4, detail=0.0, shade=0.5, light=1.25)),
    (11, "薄云", "Thin clouds", "半透明的低密度云层", dict(cover=0.31, kind=0.05), dict(dense=0.09, detail=2.0, shade=0.25)),
    (12, "荚状云", "Lenticular", "表面光滑、位置固定的透镜状云", dict(cover=-0.14, kind=0.28, wisps=0.1, lens=1.0), {}),
    (13, "积雨云", "Cumulonimbus", "远方的高大云柱，顶部呈砧状", dict(cover=-0.06, kind=0.55, wisps=0.08, storm=1.0), {}),
    (14, "乳状云", "Mammatus", "厚云层，底部布满悬垂的圆形突起", dict(cover=0.80, kind=0.38, bags=1.0, dark=0.15), {}),
    (15, "波状云", "Asperitas", "厚云层，底部呈波浪状起伏", dict(cover=0.82, kind=0.42, waves=1.0, dark=0.10), {}),
    (16, "阴天", "Overcast", "云层完全遮蔽太阳，光线柔和", dict(cover=1.10, kind=0.45, waves=0.35, dark=0.05), dict(detail=0.75)),
    (17, "暴雨将至", "Before the storm", "浓厚的深色云层，缝隙间透出少量光线", dict(cover=0.36, kind=0.05, dark=0.35), dict(thick=2.0, dense=4.0, shade=2.5, light=0.80)),
    (18, "云海", "Sea of clouds", "云底高度较低，登上高山可俯瞰云层", dict(cover=0.41, kind=0.05), dict(low=-60.0, thick=0.43)),
    (19, "火烧云", "Burning sunset", "日间为高积云，日出与日落时全天呈红色", dict(cover=-0.11, kind=0.30, wisps=0.2, scales=1.25), dict(high=1.8, dusk=1.7)),
    (20, "晴朗无云", "Clear", "天空中没有云", dict(cover=-1.0, kind=0.3), {}),
]
ANY_DAY = "动态变化：每隔一段时间随机组合一种天空并平滑过渡，同一服务器中的玩家看到的天空一致"
WEATHER = "cover kind wisps scales veil lens bags waves storm dark drop calm gain front scud murk".split()
TUNE = dict(size=1.0, thick=1.0, low=0.0, dense=1.0, detail=1.0, light=1.0, shade=1.0, high=1.0, dusk=1.0)
GIVEN = {"-1.0": ("跟随预设", "Follow preset")}
STYLE = ("0", "跟随风格", "Follow style")               # 像素风格里的几样，也可以单独开关


def look(key, zh):
    """某个维度单独的风格。"""
    return E(key, "-1", [("-1", "跟随全局", "Follow global"), *(l[:3] for l in LOOKS)], "色彩风格", f"{zh}使用的色彩风格。“跟随全局”采用“预设”页的设置", "Colour style")


# 每一页：代号、中文名、英文名、说明、里面的选项。选项的位置也可以放一整页，就是下一级菜单
PAGES = [
    ("PRESETS", "预设", "Presets", "整体风格、天空、用途与色彩的预设组合。其余各页在所选预设的基础上微调", [
        E("ART", "0", [a[:3] for a in ARTS], "风格", "。".join(f"{a[1]}：{a[3]}" for a in ARTS[1:]), "Style"),
        E("CLOUD_TYPE", "0", [("0", "动态变化", "Dynamic"), *((str(i), zh, en) for i, zh, en, *_ in SKIES)], "天空",
          ANY_DAY + "。也可固定为指定的一种", "Sky", True),
        E("MODE", "0", [m[:3] for m in MODES], "用途", "。".join(f"{m[1]}：{m[3]}" for m in MODES[1:]), "Purpose"),
        E("LOOK", "0", [l[:3] for l in LOOKS], "色彩风格", "。".join(f"{l[1]}：{l[3]}" for l in LOOKS[1:]), "Colour style"),
    ]),
    ("LIGHT", "光照", "Lighting", "阳光、月光与洞穴的基础光照", [
        P("SUN_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.2 1.5 2.0", "阳光亮度", "阳光直射区域的亮度。调高接近盛夏正午，调低接近薄云天气", "Sunlight brightness"),
        S("SUN_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "阳光色温", "正值偏金黄，负值偏冷", "Sunlight temperature"),
        ("TIMES", "分时段光照", "Lighting by time of day", "分别调整早晨、正午与傍晚的光照，时段之间平滑过渡。仅作用于主世界，不改变天空颜色，无性能开销", [
            P("DAWN_LIGHT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5 2.0", "早晨亮度", "日出前后地面与墙面的亮度，直射区域与阴影区域同步变化", "Dawn brightness"),
            S("DAWN_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "早晨色温", "负值偏冷蓝，正值偏金黄", "Dawn temperature"),
            P("NOON_LIGHT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5 2.0", "正午亮度", "上午 8 时至下午 4 时的亮度。感到刺眼时可适当调低", "Midday brightness"),
            S("NOON_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "正午色温", "负值偏清冷，正值偏暖", "Midday temperature"),
            P("DUSK_LIGHT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5 2.0", "傍晚亮度", "日落前后的亮度。调低时地面呈剪影效果，晚霞更突出；调高时地面更易辨认", "Dusk brightness"),
            S("DUSK_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "傍晚色温", "正值偏金红，负值偏冷", "Dusk temperature"),
        ]),
        P("SHADE_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0", "阴影区亮度", "树荫、屋檐下与背光面的亮度。数值越小，明暗对比越强", "Shaded area brightness"),
        S("SHADE_WARMTH", "0.0", "-1.0 -0.5 0.0 0.5 1.0 1.5", "阴影区色温", "无阳光直射区域的颜色倾向。负值偏蓝，与暖色阳光的对比更强；正值偏黄，画面更柔和", "Shaded area temperature"),
        P("BOUNCE", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "地面反射光", "阳光经地面反射后，对屋檐底部、桥底与背光墙面的照明强度。数值越小，这些区域越暗，立体感越强", "Bounced light"),
        N("SUN_TILT", "-32.0", "-60.0 -45.0 -32.0 -20.0 -10.0 0.0 10.0 20.0 32.0 45.0 60.0", "太阳轨道倾角", "太阳轨道偏离天顶的角度，决定阴影方向。0° 时正午阳光垂直照射。启用“昼夜长短随节气变化”后，此项不生效", "Sun path angle", ("°", "°")),
        P("NIGHT_BRIGHTNESS", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "夜间亮度", "月光与星光的亮度", "Night brightness"),
        E("MOON_COLOR", "0", [("0", "淡蓝", "Pale blue"), ("1", "深蓝", "Deep blue"), ("2", "银白", "Silver"), ("3", "紫色", "Violet"), ("4", "血月", "Blood moon")], "月光颜色", "夜间月光、夜空与云层边缘的颜色。选择“血月”时，建议将“夜间亮度”设为 200%", "Moonlight colour"),
        P("MOON_PHASE_LIGHT", "0.0", "0.0 0.5 1.0", "月相影响亮度", "夜间亮度随月相变化：满月最亮，新月最暗。关闭时各夜亮度相近；设为 100% 时，新月之夜需要携带光源", "Moon phase brightness"),
        P("CAVE_BRIGHTNESS", "1.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0 5.0", "洞穴最低亮度", "完全无光区域的基础亮度，同时受游戏视频设置中“亮度”的影响", "Minimum cave brightness"),
        ("LAMPS", "光源", "Light sources", "火把、彩色光照与手持光源的亮度、颜色和光晕", [
            P("TORCH_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.2 1.5 2.0", "方块光亮度", "火把、灯具等光源对周围的照明亮度", "Block light brightness"),
            P("TORCH_REACH", "1.0", "0.6 0.8 1.0 1.25 1.5 2.0", "方块光范围", "数值越大，远离光源的位置越亮。仅为视觉效果，不影响怪物生成", "Block light reach"),
            P("TORCH_WARMTH", "1.0", "0.0 0.5 0.75 1.0 1.25", "火把色温", "关闭时为白光，数值越大越偏橙色。仅影响火把，其他光源采用自身颜色", "Torch temperature"),
            P("DAY_LAMPS", "1.0", "0.0 0.25 0.5 0.75 1.0", "日间方块光强度", "白天露天区域中方块光的可见程度。调低可减轻基地地面在白天的橙黄色调。室内、洞穴与夜间不受影响", "Daytime block light"),
            P("FLICKER", "0.0", "0.0 0.5 1.0 1.5 2.0", "火光闪烁", "光源亮度的轻微波动幅度", "Flickering"),
            P("HAND_LIGHT", "1.0", "0.0 0.5 0.75 1.0 1.25 1.5", "手持光源范围", "手持火把或灯具时的照明范围", "Held light range"),
            E("HAND_TINT", "0", [("0", "与火把一致", "Same as torches"), ("1", "白光", "White"), ("2", "冷白", "Cool white"), ("3", "暖黄", "Warm yellow")], "手持光源颜色", "手持光源的统一颜色，与所持物品无关。采矿时使用白光可准确辨认矿石颜色", "Held light colour"),
            B("COLORED_LIGHT", True, "彩色光照", "光源按自身颜色照亮周围：火把偏橙，荧石偏黄，红石灯偏红，模组光源依据其贴图颜色。关闭后统一采用火把的颜色", "Coloured lighting"),
            E("LAMP_RANGE", "0", [("0", "64 格", "64 blocks"), ("1", "128 格", "128 blocks")], "彩色光照范围", "此距离内的光源使用自身颜色，更远的光源采用火把的颜色。128 格适用于高性能显卡", "Coloured lighting range"),
            P("LAMP_SATURATION", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5", "彩色光照饱和度", "彩色光照的颜色浓度", "Coloured lighting saturation"),
            E("LAMP_FOG", "0", [("0", "关", "Off"), ("1", "50%", "50%"), ("2", "100%", "100%"), ("3", "150%", "150%"), ("4", "200%", "200%")], "光源光晕", "火把、彩色光源与岩浆周围空气的发光雾气，在夜间、洞穴与雨天较为明显，白天不可见。需启用“彩色光照”。性能开销较低", "Light source glow", True),
            B("GLASS_LIGHT", True, "染色玻璃透光", "阳光穿过染色玻璃后带有玻璃的颜色。需启用“彩色光照”；附近没有染色玻璃时无性能开销", "Stained glass light"),
            P("GLASS_TINT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5", "玻璃染色浓度", "染色玻璃对透射光线与背后景物的染色程度", "Glass tint"),
            P("GLOW_STRENGTH", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "发光方块亮度", "荧石、灯具与机器指示灯等发光表面自身的亮度", "Emissive block brightness"),
        ]),
    ]),
    ("SHADOW", "阴影", "Shadows", "日月阴影、接触阴影与环境光遮蔽", [
        B("SHADOWS", True, "实时阴影", "太阳与月亮投射的阴影，对画面影响最大，性能开销较高。关闭后，露天区域均视为受阳光直射", "Real-time shadows"),
        B("CONTACT_SHADOWS", True, "接触阴影", "生物、箱子与机器底部的细小阴影，基于屏幕空间计算，有效范围为 1 至 2 格，不占用处理器", "Contact shadows"),
        N("shadowMapResolution", "2048", "1024 1536 2048 3072 4096 6144 8192", "阴影贴图分辨率", "阴影贴图的边长（像素）。数值越大，阴影边缘越清晰，显存与显卡开销越高", "Shadow map resolution", const="int"),
        N("shadowDistance", "112.0", "64.0 80.0 96.0 112.0 128.0 160.0 192.0 256.0 320.0", "阴影渲染距离", "渲染阴影的最大距离。数值越大，处理器与显卡开销越高；分辨率不变时，阴影清晰度会相应降低", "Shadow distance", GRID, "float"),
        N("SHADOW_SAMPLES", "4", "2 3 4 6 8 12 16", "阴影采样次数", "阴影边缘的采样次数。数值越大，边缘噪点越少", "Shadow samples"),
        P("SHADOW_SOFTNESS", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "阴影柔和度", "阴影边缘的模糊程度。遮挡物距离越远，边缘越柔和", "Shadow softness"),
        P("SHADOW_DEPTH", "1.0", "0.25 0.5 0.75 1.0", "阴影强度", "阴影的深浅程度。调低后阴影区域保留部分阳光，更易辨认。洞穴与室内深处不受影响", "Shadow strength"),
        P("MOON_SHADOW", "1.0", "0.0 0.25 0.5 0.75 1.0", "月光阴影强度", "夜间月光阴影的深浅程度。关闭后不再区分月光直射区域与阴影区域", "Moon shadow strength"),
        E("SHADOW_FADE", "1", [("0", "短", "Short"), ("1", "标准", "Normal"), ("2", "长", "Long")], "阴影淡出范围", "阴影在“阴影渲染距离”边界处的过渡范围。移动时若可见明显的阴影边界，请选择“长”", "Shadow fade-out"),
        B("FAR_SHADOWS", False, "远景阴影", "为“阴影渲染距离”以外的山体、树木与建筑补充阴影，太阳高度较低时效果明显，建议与 Distant Horizons 配合使用。基于屏幕空间计算，转动视角时屏幕边缘的阴影可能变化。需启用“实时阴影”。性能开销较低", "Distant shadows"),
        B("OWN_SHADOW", True, "玩家阴影", "显示玩家自身的日月阴影", "Player shadow"),
        B("CREATURE_SHADOWS", False, "实体阴影", "生物等实体投射的阴影，每秒更新约 60 次。实体较多时处理器开销较高。关闭时仍保留玩家阴影", "Entity shadows"),
        P("CREATURE_SHADOW_RANGE", "0.25", "0.15 0.25 0.35 0.5 0.75 1.0", "实体阴影距离", "渲染实体阴影的最大距离，以“阴影渲染距离”的百分比表示。需启用“实体阴影”", "Entity shadow distance"),
        B("MACHINE_SHADOWS", False, "方块实体阴影", "箱子、管道内物品与部分机器等由游戏单独渲染的方块的阴影。机器密集时处理器开销很高。普通方块与格雷科技机器的阴影不受此项影响", "Block entity shadows"),
        B("PLANT_SHADOWS", True, "植被阴影", "草与花投射的阴影。关闭可降低显卡开销。树叶的阴影不受影响", "Plant shadows"),
        B("CLOUD_SHADOWS", True, "云层阴影", "云层经过时地面与水面变暗；全天厚云时，物体不产生阴影。性能开销极低", "Cloud shadows"),
        P("CLOUD_SHADOW_DARK", "1.0", "0.25 0.5 0.75 1.0 1.3", "云层阴影强度", "云层阴影的深浅程度", "Cloud shadow strength"),
        N("AO_SAMPLES", "5", "0 4 5 6 8 12 16 24", "环境光遮蔽采样", "墙角与接缝处环境光遮蔽的采样次数。数值越大，结果越细腻", "Ambient occlusion samples", zero=("0", "关", "Off")),
        P("AO_STRENGTH", "1.0", "0.5 0.75 1.0 1.25 1.5 2.0 3.0", "环境光遮蔽强度", "墙角与接缝处的变暗程度", "Ambient occlusion strength"),
        E("PIXEL_LIGHT", "0", [STYLE, ("1", "关", "Off"), ("2", "开", "On")], "像素化光影", "使阴影、环境光遮蔽与火把光按贴图像素对齐。选择“像素”风格时自动启用", "Pixelated lighting"),
        P("AO_RADIUS", "1.0", "0.5 0.75 1.0 1.5 2.0", "环境光遮蔽半径", "墙角变暗区域的范围", "Ambient occlusion radius"),
        B("FINE_EFFECTS", False, "全分辨率特效", "环境光遮蔽、接触阴影与体积光默认以半分辨率计算。启用后改为全分辨率，相关显卡开销约为原来的四倍，适用于高性能显卡", "Full-resolution effects"),
    ]),
    ("SKY", "天空", "Sky", "天空颜色、晚霞与太阳。月亮与星空、极光、附加天体分列于子页", [
        P("SKY_BRIGHTNESS", "1.0", "0.4 0.55 0.7 0.85 1.0 1.15 1.3 1.5", "天空亮度", "白天天空的亮度。调低呈深蓝色，调高偏白。远处的雾同步变化，地面亮度不变", "Sky brightness"),
        P("SKY_VIVID", "1.0", "0.0 0.25 0.5 0.75 1.0 1.25 1.5", "天空饱和度", "天空颜色的浓度。关闭时为灰白色", "Sky saturation"),
        S("SKY_HUE", "0.0", "-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "天空色相", "负值偏青，正值偏紫。仅影响天空的蓝色部分，不影响晚霞", "Sky hue"),
        P("SKY_DEPTH", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "天顶蓝色深度", "数值越大，天顶的蓝色越深", "Zenith depth"),
        P("SUNSET", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "晚霞强度", "日出与日落时地平线附近的霞光强度", "Sunset strength"),
        E("SUNSET_COLOR", "0", [("0", "自然", "Natural"), ("1", "金黄", "Gold"), ("2", "粉紫", "Pink"), ("3", "血红", "Blood red"), ("4", "蓝紫", "Violet")], "晚霞颜色", "日出与日落时地平线、云层与阳光的颜色。提高“晚霞强度”可使效果更明显", "Sunset colour"),
        E("SKY_SHAPE", "0", [STYLE, ("1", "圆形", "Round"), ("2", "方形", "Square")], "日月形状", "方形为 Minecraft 原版样式，星星同时变为方形", "Sun and moon shape"),
        P("SUN_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "太阳大小", "太阳圆盘的显示大小，不影响光照亮度", "Sun size"),
        P("SUN_HALO", "1.0", "0.0 0.5 1.0 2.0 3.0", "太阳光晕", "太阳周围光晕的范围", "Sun halo"),
        ("IN_NIGHT", "月亮与星空", "Moon and stars", "夜空中的月亮、星星、银河与流星", [
            P("MOON_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0 4.0", "月亮大小", "月亮的显示大小", "Moon size"),
            E("MOON_FACE", "0", [("0", "简洁", "Plain"), ("1", "环形山", "Craters")], "月面样式", "“环形山”显示月面细节，亮度较柔和，建议配合较大的“月亮大小”使用。对方形月亮无效", "Moon surface"),
            P("MOON_GLOW", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "月亮光晕", "月亮周围光晕的强度。关闭后仅显示月面", "Moon glow"),
            P("NIGHT_SKY", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0", "夜空亮度", "夜空底色的亮度。关闭时为纯黑背景，星空最为清晰。地面亮度由“夜间亮度”控制", "Night sky brightness"),
            P("STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "星星的亮度", "Star brightness"),
            P("STAR_COUNT", "1.0", "0.5 1.0 1.5 2.0 3.0", "星星密度", "星星的数量", "Star density"),
            P("STAR_TWINKLE", "1.0", "0.0 0.5 1.0 1.5 2.0", "星星闪烁", "星星亮度变化的幅度。关闭后亮度恒定", "Star twinkle"),
            P("STAR_COLORS", "1.0", "0.0 0.5 1.0 1.5 2.0", "星星色彩", "星星颜色（橙色至蓝色）的浓度。关闭后均为白色", "Star colours"),
            P("MILKY_WAY", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 4.0", "银河亮度", "晴朗夜空中银河的亮度", "Milky Way brightness"),
            E("SHOOTING_STARS", "1", [("0", "关", "Off"), ("1", "少量", "Rare"), ("2", "较多", "Frequent"), ("4", "流星雨", "Meteor shower")], "流星", "夜间流星的出现频率。选择“流星雨”时，每隔数秒出现一颗", "Shooting stars", True),
            E("COMET", "0", [("0", "关", "Off"), ("1", "部分夜晚", "Some nights"), ("2", "每晚", "Every night")], "彗星", "西南方夜空中的彗星，带有蓝、黄两条彗尾，彗尾始终背向太阳。“部分夜晚”约每四晚出现一次", "Comet"),
        ]),
        ("IN_AURORA", "极光", "Aurora", "夜空中的动态光带", [
            E("AURORA", "1", [("0", "关", "Off"), ("1", "部分夜晚", "Some nights"), ("2", "每晚", "Every night"), ("3", "仅寒冷地区", "Cold regions only")], "极光", "夜空中的动态光带。“部分夜晚”约每四晚出现一次；“仅寒冷地区”在可降雪的区域每晚出现", "Aurora"),
            E("AURORA_COLOR", "0", [("0", "绿紫", "Green and violet"), ("1", "蓝青", "Blue and cyan"), ("2", "粉红", "Pink"), ("3", "彩虹", "Rainbow")], "极光颜色", "极光的配色。“彩虹”随位置变化", "Aurora colours"),
            P("AURORA_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "极光亮度", "极光的亮度", "Aurora brightness"),
            P("AURORA_LIGHT", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0", "极光环境光", "极光对地面、水面与云层的染色强度，在雪地上最为明显。无性能开销", "Aurora ambient light"),
        ]),
        ("IN_PLANET", "附加天体", "Extra planet", "在主世界的天空中增加一颗天体", [
            E("EXTRA_PLANET", "0", [("0", "关", "Off"), ("1", "带环土星", "Ringed planet"), ("2", "蓝色巨行星", "Blue giant"), ("3", "红色行星", "Red planet"), ("4", "第二颗月亮", "Second moon")], "天体类型", "天体受太阳照射，位于东方或西方时会呈现盈亏变化。夜间最清晰，白天受大气影响呈淡蓝色，并可在水面形成倒影", "Planet type"),
            P("PLANET_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "天体大小", "天体的显示大小", "Planet size"),
            E("PLANET_PLACE", "0", [("0", "南方", "South"), ("1", "北方", "North"), ("2", "东方低空", "Low in the east"), ("3", "西方低空", "Low in the west"), ("4", "环绕运行", "Orbiting")], "天体位置", "前四项位置固定。南方：全天为半圆；北方：夜间最圆、最亮；东方：傍晚最圆；西方：清晨最圆。环绕运行：东升西落，约一小时一周", "Planet position"),
        ]),
    ]),
    ("CLOUD", "云", "Clouds", "云量、运动与渲染精度。各类云的比例见“云层组合”", [
        P("CLOUD_COVER", "1.0", "0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.7 2.0 2.5", "云量", "云层覆盖天空的比例，最大值接近阴天", "Cloud cover"),
        P("NIGHT_CLOUDS", "1.0", "0.0 0.25 0.5 0.75 1.0", "夜间云量", "夜间保留的云量比例。调低便于观察星空，云层在日落后逐渐消散，日出前后恢复。降雨时不生效", "Night cloud cover"),
        E("SKY_PACE", "1", [("0", "3 分钟", "3 minutes"), ("1", "7 分钟", "7 minutes"), ("2", "15 分钟", "15 minutes"), ("3", "30 分钟", "30 minutes")], "天空变化间隔", "“天空”设为“动态变化”时，更换天空的间隔。同一服务器中，此项设置相同的玩家看到的天空一致", "Sky change interval"),
        E("CLOUD_BLOCKS", "0", [STYLE, ("1", "写实云", "Realistic"), ("2", "方块云", "Blocks")], "云的样式", "写实云：轮廓柔和，可翻滚变形。方块云：以方块构成写实云的外形，同样会飘移、生长与消散，为“像素”风格的默认样式", "Cloud style"),
        E("BRICK_SIZE", "0", [("0", "小", "Small"), ("1", "标准", "Standard"), ("2", "大", "Large")], "方块云尺寸", "单个云方块的大小。较小时更精细，显卡开销较高；较大时更接近原版云。仅对方块云有效", "Cloud block size"),
        ("CLOUD_MIX", "云层组合", "Cloud types", "分别设置各类云的比例，可任意组合", [
            E("CLOUD_KIND", "-1.0", [("-1.0", *GIVEN["-1.0"]), ("0.0", "层状", "Stratiform"), ("0.25", "扁平", "Flat"), ("0.5", "朵状", "Puffy"), ("0.75", "高耸", "Tall"), ("1.0", "浓积云", "Towering")], "低云形态", "低空云层的垂直发展程度，从平铺的层状云到高大的浓积云。“跟随预设”采用“天空”预设的设置", "Low cloud shape", True),
            P("CLOUD_WISPS", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5 2.0", "卷云", "高空丝缕状云的数量", "Cirrus", GIVEN),
            P("CLOUD_SCALES", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5", "高积云", "高空成片小块云（鱼鳞云）的覆盖范围", "Altocumulus", GIVEN),
            P("CLOUD_VEIL", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0 1.5", "卷层云与日晕", "覆盖全天的薄云厚度。云层越厚，太阳周围的日晕越明显", "Cirrostratus and halo", GIVEN),
            P("HIGH_CLOUDS", "1.0", "0.0 0.5 1.0 1.5 2.0", "高云浓度", "卷云、高积云与卷层云的整体浓度", "High cloud density"),
            P("CLOUD_LENS", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0", "荚状云", "表面光滑、位置固定的透镜状云的数量。不会在“动态变化”中自动出现", "Lenticular clouds", GIVEN),
            P("CLOUD_STORM", "-1.0", "-1.0 0.0 0.25 0.5 0.75 1.0", "积雨云", "远方高大砧状云的数量。启用时显卡开销增加", "Cumulonimbus", GIVEN),
            P("CLOUD_BAGS", "-1.0", "-1.0 0.0 0.5 1.0", "乳状云", "低云底部圆形突起的强度。云量较大时效果明显，可适当提高“云量”", "Mammatus", GIVEN),
            P("CLOUD_WAVES", "-1.0", "-1.0 0.0 0.5 1.0", "波状云", "低云底部波浪状起伏的强度。云量较大时效果明显，可适当提高“云量”", "Asperitas", GIVEN),
            P("NIGHT_SHINE", "0.0", "0.0 0.5 1.0 1.5 2.0", "夜光云", "日落后与日出前的数分钟内，太阳一侧的高空出现蓝白色细纹状云。自然界中较为罕见", "Noctilucent clouds"),
        ]),
        ("CLOUD_FORM", "云层尺寸与高度", "Size and height", "云的大小、高度、厚度与渲染距离", [
            P("CLOUD_SIZE", "1.0", "0.5 0.75 1.0 1.4 2.0 3.0", "云朵大小", "数值较小时为分散的小型云，较大时为成片的云团", "Cloud size"),
            N("CLOUD_HEIGHT", "190.0", "130.0 160.0 190.0 230.0 280.0 350.0 450.0", "云底高度", "云层底部的高度。调低后可在高山上俯瞰云海", "Cloud base height", GRID),
            N("CLOUD_THICKNESS", "140.0", "60.0 100.0 140.0 200.0 280.0", "云层厚度", "云层的垂直厚度", "Cloud thickness", GRID),
            P("CLOUD_DENSITY", "1.0", "0.3 0.5 0.75 1.0 1.5 2.0", "云层密度", "数值越小越通透，越大越厚实", "Cloud density"),
            P("CLOUD_DETAIL", "1.0", "0.0 0.5 0.75 1.0 1.3 1.6 2.0", "云层边缘细节", "数值越大，边缘越细碎；越小越圆滑", "Cloud edge detail"),
            E("CLOUD_RANGE", "1", [("0", "近", "Near"), ("1", "标准", "Standard"), ("2", "远", "Far")], "云层渲染距离", "远：云层延伸至地平线。近：仅头顶附近有云，显卡开销较低", "Cloud distance"),
        ]),
        ("CLOUD_PAINT", "云层色彩", "Colour and shading", "云的亮度、立体感与霞光", [
            P("CLOUD_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.25 1.5", "云层亮度", "调低呈灰色，调高更白", "Cloud brightness"),
            P("CLOUD_SHADE", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "云层明暗对比", "数值越大，背光面越暗，立体感越强", "Cloud contrast"),
            S("CLOUD_TINT", "0.0", "-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "云层色温", "正值偏暖，负值偏蓝灰", "Cloud temperature"),
            P("CLOUD_GLOW", "1.0", "0.0 0.5 1.0 1.5 2.0", "云层边缘透光", "逆光观察时，云层边缘的透光强度", "Cloud edge glow"),
            P("CLOUD_DUSK", "1.0", "0.0 0.5 1.0 1.5 2.0", "云层霞光强度", "日出与日落时，霞光对云层的染色程度。关闭后保持灰白色", "Sunset on clouds"),
        ]),
        P("CLOUD_BILLOW", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0", "云层翻涌强度", "云体表面鼓包的隆起幅度，真实风格与方块风格均有效。翻涌快慢由“云形变化速度”决定。性能开销极低", "Cloud billowing"),
        E("BILLOW_WAY", "0", [("0", "自动", "Automatic"), ("1", "由内向外", "Outward"), ("2", "由外向内", "Inward"), ("3", "顺风", "Downwind"), ("4", "逆风", "Upwind")], "云层翻涌方向", "鼓包的移动方向。自动：由内向外，并略微顺风。需启用“云层翻涌强度”", "Billowing direction"),
        P("CLOUD_SPEED", "1.0", "0.0 0.5 1.0 2.0 4.0 8.0 16.0", "云层移动速度", "云层随风移动的速度", "Cloud speed"),
        E("WIND_SHIFT", "1", [("0", "固定", "Fixed"), ("1", "慢", "Slow"), ("2", "中", "Medium"), ("3", "快", "Fast")], "风向变化", "风向随时间转变的快慢，影响云层、雨雪与植被。高空与低空的风向不同，两层云的移动方向有别。慢：约 1 小时转过一周；中：约 30 分钟；快：约 20 分钟。固定：始终由东向西，与原版云层一致。性能开销可忽略", "Wind shifts"),
        P("CLOUD_CHANGE", "1.0", "0.0 0.5 1.0 2.0 4.0 8.0", "云形变化速度", "云层变形、生长与消散的速度。关闭后仅移动，形状不变", "Cloud evolution speed"),
        E("CLOUD_SHARP", "1", [("0", "半分辨率", "Half"), ("1", "全分辨率", "Full")], "云层分辨率", "云层的渲染分辨率。全分辨率：边缘清晰，与方块一致。半分辨率：边缘较柔和，显卡开销较低", "Cloud resolution"),
        N("CLOUD_STEPS", "12", "6 8 10 12 16 20 28 40 56", "云层采样步数", "数值越大，云层边缘与明暗越细腻，显卡开销越高", "Cloud steps"),
        B("CLOUDS", True, "体积云", "关闭后使用游戏原版的云", "Volumetric clouds"),
    ]),
    ("RAIN", "天气", "Weather", "降雨、雷暴与降雪效果。安装 GTNH Lumen Fix 后，可准确区分各区域的降雨与降雪，并同步调整雨声与雷声", [
        E("RAIN_SIZE", "0", [("0", "动态变化", "Dynamic"), ("1", "小雨", "Light"), ("2", "中雨", "Moderate"), ("3", "大雨", "Heavy")], "降雨强度", "原版降雨不区分强度。“动态变化”按世界时间改变强度，同一服务器中的玩家看到的强度一致；雷暴时始终为大雨。降雪同样适用", "Rain intensity"),
        E("CLOUD_TURN", "0", [("0", "围绕太阳", "Around the sun"), ("1", "随风推移", "With the wind")], "天气过渡方式", "围绕太阳：转晴时云层自太阳处散开并向外消退；转雨时云层向太阳聚拢，最后遮蔽太阳。随风推移：云层从上风方向推进，并从同侧开始消散。方块云以逐块出现与消失的方式过渡", "Weather transition"),
        E("CLOUD_TURN_SPEED", "0", [("0", "约 10 秒", "About 10 s"), ("1", "约 30 秒", "About 30 s"), ("2", "约 1～2 分钟", "About 1-2 min")], "天气过渡时长", "云层聚拢与散开所需的时间。单人游戏中，时长越长，降雨前云层出现得越早", "Weather transition time"),
        P("RAIN_DARK", "1.0", "0.0 0.5 0.75 1.0 1.25", "雨天变暗程度", "降雨与降雪时天空和地面的变暗程度。关闭后亮度与晴天相近，但不显示太阳", "Rain darkening"),
        E("DRY_TIME", "0", [("0", "标准", "Normal"), ("1", "快", "Fast"), ("2", "慢", "Slow")], "地面干燥时间", "雨后积水与湿润地面的持续时间。快：约 30 秒；标准：约 2 分钟；慢：10 分钟以上，雨后彩虹的持续时间相应延长", "Drying time"),
        P("RAIN_STREAKS", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "雨雪可见度", "雨丝与雪花的可见程度", "Rain and snow visibility"),
        P("RAIN_RIPPLES", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0", "雨滴涟漪", "雨滴在水面与积水上产生的涟漪强度", "Rain ripples"),
        P("RAIN_SPLASH", "1.0", "0.0 0.5 1.0 1.5 2.0", "雨滴飞溅", "地面与屋顶的雨滴飞溅，以及屋檐与树叶的滴水", "Rain splashes"),
        P("RAIN_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "雨雪天雾浓度", "降雨与降雪时远处的雾浓度，随降水强度增加", "Rain fog"),
        P("STORM_WIND", "1.0", "0.0 0.5 1.0 2.0 3.0", "雨天风力", "降雨与雷暴时风力的增幅，影响雨丝的倾斜角度与植被的摆动", "Storm wind"),
        P("SANDSTORM", "0.5", "0.0 0.5 1.0 1.5 2.0", "沙尘暴", "其他区域降雨时，沙漠、恶地等无降水区域出现沙尘：天空泛黄，流沙贴地移动，远处能见度降低", "Sandstorms"),
        P("BLIZZARD", "0.0", "0.0 0.5 1.0 1.5 2.0", "暴风雪", "大雪时随风移动的雪雾强度。小雪时不出现", "Blizzards"),
        P("WET_SURFACES", "1.0", "0.0 0.5 1.0 1.5 2.0", "湿润地面", "降雨时地面变暗并产生反光。降雪区域与沙漠不受影响", "Wet surfaces"),
        P("PUDDLES", "1.0", "0.0 0.5 1.0 1.5 2.0", "积水", "降雨时地面出现可反射天空的积水，数量随雨势增加", "Puddles"),
        P("LIGHTNING", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "闪电亮度", "云层闪光与闪电照亮地面的强度。对闪光敏感者可调低或关闭", "Lightning brightness"),
        E("LIGHTNING_COLOR", "0", [("0", "自然", "Natural"), ("1", "紫色", "Violet"), ("2", "蓝色", "Blue"), ("3", "金色", "Gold"), ("4", "红色", "Red")], "闪电颜色", "闪电、云层闪光及其照亮地面的颜色", "Lightning colour"),
        P("SNOW_COVER", "1.0", "0.0 0.25 0.5 0.75 1.0", "降雪积雪", "降雪时露天地面与屋顶逐渐积雪，雪停后融化。仅为视觉效果，不会放置雪方块", "Snow accumulation"),
        P("SNOW_RELIEF", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0", "积雪立体效果", "积雪的厚度、边缘阴影与表面起伏，适用于光影积雪、雪块与雪层。启用“彩色光照”时，积雪还会沿台阶与树冠的边缘下垂", "Snow relief"),
        E("SNOW_LAYER", "1", [("0", "原版", "Vanilla"), ("1", "光影积雪", "Shader snow")], "原版雪外观", "使原版雪层与雪块采用光影积雪的外观，薄雪边缘自然过渡。仅为视觉效果，不影响碰撞与采集。薄雪部分需启用“彩色光照”", "Vanilla snow appearance"),
        E("FOOTPRINTS", "2", [("0", "关", "Off"), ("1", "仅雪地", "Snow only"), ("2", "雪地与沙地", "Snow and sand")], "脚印", "玩家与生物经过雪地、沙地时留下脚印，形状取自各生物的模型，约 10 分钟后消失；降雪或沙尘天气时约 2 至 3 分钟后被覆盖。仅为视觉效果。需安装 GTNH Lumen Fix", "Footprints"),
        P("FOOTPRINT_DEPTH", "1.0", "0.5 0.75 1.0 1.5 2.0", "脚印深度", "脚印的凹陷深度，同时随地面类型、移动方式与生物体型变化", "Footprint depth"),
        E("RAINBOW", "1", [("0", "关", "Off"), ("1", "雨后", "After rain"), ("2", "始终", "Always")], "彩虹", "背向太阳且太阳高度较低时可见", "Rainbow"),
        P("RAINBOW_STRENGTH", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "彩虹强度", "彩虹的颜色浓度", "Rainbow strength"),
    ]),
    ("SEASONS", "季节与节气", "Seasons", "四季植被颜色、冬季降雪、昼夜长短，以及随二十四节气变化的气候。需先设置“季节”。仅作用于主世界的画面与声音，不影响时间、怪物生成、睡眠与作物", [
        E("SEASON", "0", [("0", "关", "Off"), ("1", "春", "Spring"), ("2", "夏", "Summer"), ("3", "秋", "Autumn"), ("4", "冬", "Winter"), ("5", "随节气变化", "Follow solar terms")], "季节",
          "春：植被嫩绿，部分树木开花。夏：植被浓绿。秋：树叶呈黄、橙、红色。冬：植被枯黄，露天地面覆盖薄雪。固定季节时停留在春分、夏至、秋分或冬至；“随节气变化”按世界日期推进。针叶树与丛林树木基本不变，作物颜色不变。性能开销极低", "Season"),
        N("SEASON_DAYS", "365", "8 16 32 64 128 365", "全年天数", "一年包含的游戏日数，一个游戏日为现实 20 分钟，仅在“随节气变化”时生效。每年第 0 天为立春（南半球为立秋）。设为 365 天并安装 GTNH Lumen Fix 时，与 GTNH 的日期一致", "Days in a year", (" 天", " days"), zero=("365", "365 天（同 GTNH）", "365 days (GTNH)")),
        E("HEMISPHERE", "0", [("0", "北半球", "Northern"), ("1", "南半球", "Southern")], "所在半球", "南半球：正午太阳位于北方，季节与北半球相反，第 0 天为立秋。太阳位置的变化需安装 GTNH Lumen Fix", "Hemisphere"),
        E("LATITUDE", "1", [("0", "赤道附近", "Near the equator"), ("1", "中纬度 35°", "35° temperate"), ("2", "高纬度 55°", "55° high latitude"), ("3", "极圈内 68°", "68° polar circle")], "所在纬度",
          "纬度越高，冬季越长，昼夜长短差异越大。赤道附近：全年变化很小，植被不变色，无降雪。中纬度：相当于北京、东京。高纬度：夏季日落在 21 时以后，冬季在 16 时前后。极圈内：夏至前后为极昼，冬至前后为极夜", "Latitude"),
        B("SUN_SEASON", True, "昼夜长短随节气变化", "夏季日出早、日落晚、正午太阳较高，冬季相反。仅改变画面，不影响游戏时间、怪物生成、睡眠与太阳能发电，因此夏季傍晚天空尚亮时即可能生成怪物。需安装 GTNH Lumen Fix。启用后“太阳轨道倾角”不生效", "Seasonal day length"),
        B("SEASON_SNOW", True, "冬季降雪", "中纬度约在小雪至雨水期间，将降雨改为降雪，包括雪花、天色与地面积雪，并移除雨声与湿润地面。纬度越高，雪季越长；沙漠、丛林等炎热区域不受影响。仅为视觉效果", "Winter snowfall"),
        P("TERM_CLIMATE", "1.0", "0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0", "气候随节气变化", "天空、云与雾随节气缓慢变化。立春至清明：清晨有薄雾，天色柔和。夏至前后：云层高大，天空明亮。白露至霜降：云层稀薄，天空湛蓝，清晨有雾。小雪至大寒：云量增加，光线偏冷。性能开销极低", "Seasonal climate"),
        P("SEASON_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.25", "季节效果强度", "季节对植被的染色程度，以及冬季薄雪的厚度", "Season strength"),
        B("TERM_NOTICE", True, "节气提示", "节气更替当日早晨与进入世界时，在屏幕上方短暂显示节气名称与说明。需选择“随节气变化”并安装 GTNH Lumen Fix", "Solar term notice"),
    ]),
    ("AIR", "雾与体积光", "Fog and volumetric light", "远景雾、地面薄雾与阳光光束", [
        P("FOG_AMOUNT", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0 5.0", "大气雾浓度", "远处景物受大气影响的程度。关闭后仅保留视距边缘的过渡", "Atmospheric fog"),
        ("FOG_TIMES", "分时段雾", "Fog by time of day", "分别调整早晨、正午、傍晚与夜间的雾浓度，与“大气雾浓度”相乘，时段之间平滑过渡。仅作用于主世界，无性能开销", [
            P("DAWN_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 5.0", "早晨雾浓度", "日出前后远处的雾浓度", "Dawn fog"),
            P("NOON_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 5.0", "正午雾浓度", "白天远处的雾浓度。调低可获得更通透的远景", "Midday fog"),
            P("DUSK_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 5.0", "傍晚雾浓度", "日落前后远处的雾浓度，雾的颜色受晚霞影响", "Dusk fog"),
            P("NIGHT_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0 5.0", "夜间雾浓度", "夜间远处的雾浓度", "Night fog"),
        ]),
        E("FOG_TINT", "0", [("0", "跟随天空", "Follow the sky"), ("1", "偏蓝", "Blue"), ("2", "偏暖", "Warm"), ("3", "灰白", "Grey"), ("4", "偏紫", "Violet")], "大气雾颜色", "远处的雾与地平线附近天空的颜色倾向。提高“大气雾浓度”可使效果更明显。仅作用于主世界", "Fog colour"),
        P("BIOME_FOG", "0.0", "0.0 0.5 1.0 1.5", "群系雾差异", "不同生物群系的雾差异：沼泽偏绿且较浓，丛林湿润偏白，沙漠与恶地偏土黄。跨越群系时平滑过渡。仅作用于主世界", "Biome fog"),
        P("INDOOR_HAZE", "1.0", "0.0 0.25 0.5 1.0", "室内雾浓度", "玩家位于室内或洞穴时，近处空气的雾浓度。不影响窗外的雾", "Indoor fog"),
        P("EDGE_FOG", "0.8", "0.4 0.55 0.7 0.8 0.9 1.0", "视距边缘雾", "雾从视距的指定百分比处开始出现，数值越小，雾越近。关闭后区块边缘可见。安装 Distant Horizons 时，按其渲染距离计算", "View distance fog", {"1.0": ("关", "None")}),
        P("GROUND_FOG", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0", "地面薄雾", "贴近地面与水面的薄雾，在山谷与湖边较为明显", "Ground fog"),
        E("GROUND_FOG_WHEN", "0", [("0", "清晨", "At dawn"), ("1", "早晚", "Dawn and dusk"), ("2", "全天", "All day"), ("3", "夜间与清晨", "Night and dawn")], "薄雾出现时段", "需启用“地面薄雾”", "Ground fog time"),
        N("GROUND_FOG_TOP", "72.0", "56.0 64.0 72.0 80.0 96.0 128.0", "薄雾最大高度", "薄雾顶部的 Y 坐标，海平面为 63", "Ground fog height", GRID),
        P("MIST_PATCHES", "0.5", "0.0 0.5 1.0 1.5", "薄雾不均匀度", "数值越大，薄雾浓淡差异越大，呈团状缓慢流动。需启用“地面薄雾”，或将“用途”设为“氛围增强”", "Ground fog patchiness"),
        P("CAVE_FOG", "0.0", "0.0 0.5 1.0 2.0 3.0", "洞穴远处变暗", "位于地下时，远处逐渐变暗的程度", "Cave distance darkening"),
        B("LIGHT_SHAFTS", True, "体积光", "阳光穿过树叶、窗户与云隙时形成的光束", "Volumetric light"),
        P("SHAFT_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0", "体积光强度", "光束的可见程度，在清晨、傍晚与从室内望向窗外时最为明显", "Volumetric light strength"),
        P("SHAFT_OUTDOOR", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "室外体积光", "玩家位于室外时的光束强度，与“体积光强度”相乘", "Outdoor volumetric light"),
        P("SHAFT_INDOOR", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "室内体积光", "玩家位于室内或洞穴时，窗户与洞口处的光束强度，与“体积光强度”相乘", "Indoor volumetric light"),
        B("RIPPLE_SHAFTS", False, "水下光束分散", "水波将水下阳光分割为多道晃动的光束，朝向太阳时最为明显；亮度由“水下光束强度”控制。需启用“体积光”与“实时阴影”。性能开销较低", "Underwater ray splitting"),
        N("SHAFT_STEPS", "5", "4 5 6 8 12 16 24 32", "体积光采样次数", "数值越大，光束越细腻，噪点越少，显卡开销越高", "Volumetric light samples"),
        P("LAVA_VIEW", "1.0", "0.1 0.25 0.5 0.75 1.0", "岩浆内浑浊度", "玩家位于岩浆中时，视野的遮蔽程度", "Lava opacity"),
    ]),
    ("WATER", "水体", "Water", "水的颜色、波浪与反射", [
        E("WATER_COLOR", "0", [("0", "清澈青绿", "Clear teal"), ("1", "深海蓝", "Deep blue"), ("2", "热带浅蓝", "Tropical"), ("3", "翡翠绿", "Emerald"), ("4", "原版蓝", "Vanilla blue"), ("5", "浑浊河水", "Muddy"), ("6", "自定义", "Custom")], "水体颜色", "水面、水底与水下视野的颜色。选择“自定义”后，在“自定义水色”页中调整", "Water colour"),
        ("WATER_OWN", "自定义水色", "Custom water colour", "仅在“水体颜色”设为“自定义”时生效。红、绿、蓝三个分量共同决定水色", [
            P("WATER_RED", "0.12", "0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0", "红色分量", "数值越大，水体越浑浊、越偏暖。清水中的红色分量很低", "Red", ZERO),
            P("WATER_GREEN", "0.62", "0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0", "绿色分量", "与蓝色分量相近时呈青色，高于蓝色分量时呈绿色", "Green", ZERO),
            P("WATER_BLUE", "0.75", "0.0 0.12 0.25 0.38 0.5 0.62 0.75 0.88 1.0", "蓝色分量", "数值越大越偏蓝。三个分量均为最大时呈乳白色，均较小时接近黑色", "Blue", ZERO),
        ]),
        P("WATER_BIOME", "0.5", "0.0 0.25 0.5 0.75 1.0", "群系水色", "采用生物群系自带的水体颜色，例如沼泽偏绿。普通群系不受影响。关闭后各处水色一致", "Biome water colour"),
        E("PIXEL_WATER", "0", [STYLE, ("1", "关", "Off"), ("2", "开", "On")], "像素化水面", "使水波、倒影与岸边泡沫按贴图像素对齐。选择“像素”风格时自动启用", "Pixelated water"),
        P("WATER_TEXTURE", "0.0", "0.0 0.25 0.5 0.75 1.0", "原版水面贴图", "在水面叠加原版动态贴图，并降低水体透明度", "Vanilla water texture"),
        P("WATER_CLARITY", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "水体清澈度", "从水面上方观察时的可见深度", "Water clarity"),
        P("WATER_WAVES", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "波浪高度", "水面波纹的幅度。关闭后水面完全平静", "Wave height"),
        P("WAVE_SPEED", "1.0", "0.0 0.5 1.0 1.5 2.0", "波浪速度", "水面波纹的移动速度。关闭后静止", "Wave speed"),
        P("WAVE_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "波浪尺度", "数值越小，波纹越细碎；越大越平缓", "Wave scale"),
        P("WATER_SWELL", "0.0", "0.0 0.5 1.0 1.5 2.0", "水面起伏", "水面高度的涌动幅度，最大不超过半格，在湖泊与海岸较为明显", "Swell"),
        P("WAKE", "1.0", "0.0 0.5 1.0 1.5 2.0", "水面交互波纹", "玩家、生物与船只移动，以及物品落水时产生的波纹。需安装 GTNH Lumen Fix", "Interactive ripples"),
        B("WATER_REFLECTIONS", True, "水面反射", "水面反射周围的地形与建筑。关闭后仅反射天空", "Water reflections"),
        P("REFLECTION_STRENGTH", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0 3.0", "反射强度", "数值越大，反射越强；越小，越易看清水底", "Reflection strength"),
        N("REFLECTION_STEPS", "10", "6 8 10 14 20 28 40 56", "反射采样步数", "数值越大，反射越完整，显卡开销越高", "Reflection steps"),
        P("REFRACTION", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "折射强度", "透过水面观察水底时的扭曲程度", "Refraction"),
        B("CAUSTICS", True, "水底焦散", "阳光穿过水面后，在水底形成的动态光纹", "Caustics"),
        P("CAUSTICS_STRENGTH", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "焦散强度", "水底光纹的亮度", "Caustics strength"),
        P("CAUSTICS_SIZE", "1.0", "0.5 0.75 1.0 1.5 2.0", "焦散尺度", "水底光纹的网格大小", "Caustics scale"),
        P("SUN_GLITTER", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "水面高光", "太阳在水面上形成的闪烁高光强度", "Sun glitter"),
        P("FOAM", "1.0", "0.0 0.5 1.0 1.5 2.0", "岸边泡沫", "水体与岸边接触处的泡沫强度", "Shore foam"),
        P("FOAM_WIDTH", "1.0", "0.5 0.75 1.0 1.5 2.0", "泡沫宽度", "岸边泡沫的宽度", "Foam width"),
        P("WATERFALL_FOAM", "0.0", "0.0 0.5 1.0 1.5", "瀑布泡沫", "下落水流表面的白色泡沫强度", "Waterfall foam"),
        P("CAVE_WATER", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "洞穴水体亮度", "地下与无天光区域的水体亮度", "Cave water brightness"),
        ("DIVING", "水下视野", "Underwater", "玩家位于水下时的画面效果", [
            P("UNDERWATER_CLARITY", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 4.0", "水下能见度", "水下的可视距离", "Underwater visibility"),
            P("UNDERWATER_LIGHT", "1.0", "0.5 0.75 1.0 1.25 1.5 2.0", "水下亮度", "玩家位于水下时的整体画面亮度", "Underwater brightness"),
            P("DEEP_DARK", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "水深变暗程度", "天光随水深衰减的程度。关闭后，深水与浅水亮度相同", "Depth darkening"),
            P("UNDERWATER_RAYS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "水下光束强度", "阳光自水面射入形成的光束亮度。需启用“体积光”与“实时阴影”", "Underwater light rays"),
            B("SNELL", True, "水面全反射", "自水下仰视时，仅头顶圆形区域可见水面以上的景物，其余区域反射水底，与真实水体一致。关闭后水面完全透明", "Total internal reflection"),
        ]),
    ]),
    ("PLANTS", "植被", "Plants and leaves", "植被的摆动、透光与颜色", [
        B("WAVING_PLANTS", True, "花草摆动", "草、花与作物随风摆动", "Waving plants"),
        B("WAVING_LEAVES", True, "树叶摆动", "树叶随风摆动", "Waving leaves"),
        P("WAVE_AMOUNT", "1.0", "0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0", "摆动幅度", "植被随风摆动的幅度", "Sway amount"),
        P("SWAY_SPEED", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0", "摆动速度", "植被摆动的快慢，不影响幅度", "Sway speed"),
        P("LIGHT_THROUGH_LEAVES", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "植被透光", "逆光时，光线透过花草与树叶的强度", "Leaf translucency"),
        P("STEP_ASIDE", "1.0", "0.0 0.5 1.0 1.5 2.0", "植被避让", "玩家经过时，附近的花草向两侧倒伏，离开后恢复。安装 GTNH Lumen Fix 后，对其他玩家与生物同样有效", "Interactive plants"),
        P("GRASS_HEIGHT", "1.0", "0.25 0.5 0.75 1.0 1.25", "草的高度", "高草与蕨的显示高度，不影响花与作物", "Grass height"),
        P("GUSTS", "1.0", "0.0 0.5 1.0 1.5 2.0", "阵风强度", "风力随时间与位置变化的程度。关闭后风力恒定", "Gusts"),
        P("INDOOR_SWAY", "0.0", "0.0 0.25 0.5 1.0", "室内植被摆动", "室内与洞穴等无天光区域的摆动幅度。关闭后静止", "Indoor sway"),
        P("ROOT_SHADE", "1.0", "0.0 0.5 1.0 1.4", "根部变暗", "花草根部的变暗程度，用于增强层次感", "Root shading"),
        S("GREEN_HUE", "0.0", "-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "植被色相", "负值偏黄，正值偏蓝。仅影响草与树叶的绿色", "Foliage hue"),
        P("GREEN_VIVID", "1.0", "0.0 0.25 0.5 0.75 0.9 1.0 1.15 1.3 1.5", "植被饱和度", "草与树叶绿色的浓度。关闭时为灰色", "Foliage saturation"),
    ]),
    ("SURFACE", "材质", "Materials", "表面凹凸、金属与玻璃反射，以及自发光", [
        P("RELIEF", "0.6", "0.0 0.3 0.45 0.6 0.8 1.0 1.5 2.0", "法线凹凸", "依据贴图明暗生成的凹凸光影，无实际深度，性能开销较低。启用“视差贴图”时，仅作用于细小部件", "Normal relief"),
        P("CARVE", "1.0", "0.0 0.5 1.0 1.5 2.0", "视差贴图", "砖缝、木板缝与机器接缝具有实际深度，侧视可见厚度，斜光下产生阴影。作用距离见“视差贴图距离”", "Parallax mapping"),
        N("CARVE_RANGE", "32.0", "16.0 24.0 32.0 48.0 64.0 96.0 128.0 192.0", "视差贴图距离", "视差效果的最大距离，远处逐渐过渡为平面。数值越大，显卡开销越高；屏幕分辨率越高，提高此项的效果越明显", "Parallax distance", GRID),
        B("PBR_PACK", False, "PBR 材质支持", "使用资源包提供的 LabPBR 法线与高光贴图；未提供的方块仍采用自动推算的结果。未安装 PBR 资源包时请勿启用，否则会额外占用显存", "PBR resource pack support"),
        B("METAL_SHINE", True, "金属反射", "机器外壳与金属方块反射天空与阳光", "Metal reflections"),
        P("METAL_STRENGTH", "1.0", "0.25 0.5 1.0 1.5 2.0 3.0", "金属反射强度", "数值越大越接近抛光金属，越小越接近磨砂表面", "Metal reflection strength"),
        B("GLOSSY_REFLECTIONS", False, "光滑表面反射", "金属方块、磨制石材与雨天积水反射周围景物，而不仅是天空。建议配合 PBR 资源包使用。光滑方块较多时显卡开销较高", "Glossy surface reflections"),
        P("GLASS_SHINE", "1.0", "0.0 0.5 0.75 1.0 1.5 2.0", "玻璃与冰反射", "玻璃与冰表面对天空和太阳的反射强度。关闭后不产生反射", "Glass and ice reflections"),
        P("LAMP_RELIEF", "0.5", "0.0 0.5 1.0 1.5", "方块光凹凸", "光源从侧面照射时，表面凹凸呈现的明暗差异。需启用“法线凹凸”或“视差贴图”。性能开销极低", "Block light relief"),
        P("SNOW_SPARKLE", "1.0", "0.0 0.5 1.0 1.5 2.0", "雪地与沙地闪光", "阳光或月光照射下，近处雪、冰与沙表面的闪光强度", "Snow and sand sparkle"),
        ("GLOWS", "自发光", "Emissive objects", "矿石、红石、岩浆、传送门、附魔物品与信标的发光效果", [
            B("GLOWING_ORES", False, "矿石发光", "矿石纹理微弱发光，便于采矿时辨认", "Glowing ores"),
            P("ORE_GLOW", "1.0", "0.5 1.0 2.0 3.0 5.0", "矿石发光亮度", "需启用“矿石发光”", "Ore glow brightness"),
            E("ORE_GLOW_WHEN", "0", [("0", "始终", "Always"), ("1", "仅暗处", "Only in the dark")], "矿石发光条件", "选择“仅暗处”时，受方块光或阳光照射的矿石不发光。需启用“矿石发光”", "Ore glow condition"),
            B("ORE_PULSE", False, "矿石脉冲", "矿石亮度周期性变化，各方块不同步。需启用“矿石发光”", "Ore pulse"),
            P("REDSTONE_GLOW", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "红石元件亮度", "红石火把与中继器的发光强度。高于 100% 时，通电的红石线与红石块同样发光，亮度随信号强度增加", "Redstone brightness"),
            P("LAVA_BRIGHTNESS", "1.0", "0.5 0.75 1.0 1.25 1.5 2.0", "岩浆亮度", "岩浆表面的亮度，不影响其对周围的照明", "Lava brightness"),
            P("LAVA_FLOW", "0.5", "0.0 0.25 0.5 1.0 1.5 2.0", "岩浆流动效果", "岩浆表面的明暗流动与裂纹。关闭后仅显示原始贴图", "Lava flow"),
            S("LAVA_COLOR", "0.0", "-1.0 -0.5 0.0 0.5 1.0", "岩浆色相", "负值偏红，正值偏黄", "Lava hue"),
            P("PORTAL_GLOW", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "传送门亮度", "下界传送门与末地传送门的发光强度", "Portal brightness"),
            P("GLINT", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "附魔光效强度", "附魔装备与物品表面流动光效的强度", "Enchantment glint"),
            P("BEAM_GLOW", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0", "信标光柱亮度", "信标光柱的发光强度", "Beacon beam brightness"),
        ]),
    ]),
    ("WORLDS", "维度", "Dimensions", "分别调整下界、末地、暮色森林与各星球，不影响主世界", [
        ("IN_NETHER", "下界", "Nether", "仅作用于下界", [
            look("NETHER_LOOK", "下界"),
            E("NETHER_COLOR", "0", [("0", "原版红色", "Red"), ("1", "蓝色", "Blue"), ("2", "紫色", "Violet"), ("3", "绿色", "Green"), ("4", "灰白", "Pale grey")], "整体色调", "雾与地面环境光的颜色。岩浆与火把保持原有颜色", "Overall tint"),
            P("NETHER_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "环境亮度", "无光源区域的亮度", "Ambient brightness"),
            P("NETHER_FOG", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "雾浓度", "远处雾的浓度。关闭后可见至视距边缘", "Fog"),
            P("NETHER_RED", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "色调强度", "“整体色调”对雾与地面的染色程度。关闭后为灰色", "Tint strength"),
            P("NETHER_HEAT", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "热浪扭曲", "远处景物受热空气影响的扭曲程度，近处与手持物品不受影响。易产生眩晕者建议关闭", "Heat haze"),
        ]),
        ("IN_END", "末地", "End", "仅作用于末地", [
            look("END_LOOK", "末地"),
            E("END_COLOR", "0", [("0", "原版紫色", "Violet"), ("1", "蓝色", "Blue"), ("2", "青色", "Cyan"), ("3", "红色", "Red"), ("4", "黑白", "Black and white")], "天空颜色", "天空、星云、雾与环境光的颜色", "Sky colour"),
            E("END_HOLE", "0", [("0", "关", "Off"), ("1", "小", "Small"), ("2", "大", "Large")], "黑洞", "天空中的黑洞，包含吸积盘与引力透镜效果。仅在可见时产生显卡开销", "Black hole"),
            P("END_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "环境亮度", "末地地表的亮度", "Ambient brightness"),
            P("END_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾浓度", "远处雾的浓度", "Fog"),
            P("END_NEBULA", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星云亮度", "天空中星云的亮度", "Nebula brightness"),
            P("END_STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "末地星空的亮度，与“月亮与星空”页的“星星亮度”相乘", "Star brightness"),
        ]),
        ("IN_TWILIGHT", "暮色森林", "Twilight Forest", "仅作用于暮色森林", [
            look("TWILIGHT_LOOK", "暮色森林"),
            E("TWILIGHT_COLOR", "0", [("0", "原版", "Vanilla"), ("1", "青绿", "Teal"), ("2", "粉紫", "Pink violet"), ("3", "深蓝", "Deep blue")], "整体色调", "天空、雾与环境光的颜色", "Overall tint"),
            P("TWILIGHT_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "环境亮度", "暮色森林的整体亮度", "Ambient brightness"),
            P("TWILIGHT_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾浓度", "林间雾的浓度", "Fog"),
            P("TWILIGHT_STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "暮色森林星空的亮度", "Star brightness"),
        ]),
        ("IN_SPACE", "星球与太空", "Planets and space", "月球、火星、小行星带与其他模组的维度", [
            look("SPACE_LOOK", "星球与太空"),
            P("SPACE_BRIGHTNESS", "1.0", "0.4 0.6 0.8 1.0 1.25 1.5 2.0 3.0", "整体亮度", "直射光与环境光的整体亮度", "Overall brightness"),
            P("SPACE_SHADE", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "背光面亮度", "无大气星球背光面的亮度。调低更接近真实的太空环境", "Unlit side brightness"),
            P("SPACE_FAR_SUN", "1.0", "0.0 0.25 0.5 0.75 1.0", "日照随距离衰减", "冥王星、海卫等远离太阳的星球，按模组设定白天较暗。关闭后与地球亮度一致", "Sunlight falloff"),
            P("SPACE_FOG", "1.0", "0.0 0.5 1.0 1.5 2.0 2.5 3.0", "雾浓度", "有大气的星球，远处雾的浓度", "Fog"),
            P("SPACE_THICK_FOG", "1.0", "0.0 0.25 0.5 0.75 1.0", "模组浓雾强度", "金星等星球由模组设定的浓雾强度", "Mod-defined fog"),
            P("SPACE_STARS", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "星星亮度", "星球与太空中星星的亮度，不影响主世界", "Star brightness"),
            P("SPACE_MILKY_WAY", "0.0", "0.0 0.5 1.0 1.5 2.0 3.0", "银河亮度", "无大气环境中银河的亮度，白天同样可见；大气越厚越不明显。同时受“月亮与星空”页中“银河亮度”的影响", "Milky Way brightness"),
            P("SPACE_GLARE", "0.0", "0.0 0.5 1.0 1.5 2.0", "太阳眩光", "无大气环境中，太阳周围的眩光与星芒强度。太阳被遮挡时不显示", "Sun glare"),
        ]),
    ]),
    ("PICTURE", "画面色彩", "Picture", "整体亮度、色彩与对比度", [
        E("TONE_CURVE", "0", [("0", "电影", "Filmic"), ("1", "胶片", "Film"), ("2", "柔和", "Soft"), ("3", "中性", "Neutral"), ("4", "清淡", "Light"), ("5", "浓郁", "Rich")],
          "色调映射", "高亮度区域的压缩方式。电影：对比度高。胶片：高光柔和。柔和：反差最小。中性：最接近贴图原始颜色。清淡：高光柔和、饱和度低。浓郁：对比度与饱和度最高", "Tone mapping"),
        P("EXPOSURE", "1.0", "0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.75 2.0", "画面亮度", "画面的整体亮度", "Exposure"),
        P("CONTRAST", "1.0", "0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5", "对比度", "明暗区域之间的差异。数值越大，亮部越亮，暗部越暗", "Contrast"),
        P("SATURATION", "1.0", "0.0 0.4 0.6 0.8 0.9 1.0 1.1 1.2 1.35 1.5 2.0", "饱和度", "全部颜色的浓度。关闭时为黑白画面", "Saturation"),
        S("VIBRANCE", "0.0", "-0.6 -0.3 0.0 0.25 0.5 0.75 1.0 1.5", "自然饱和度", "仅提高低饱和度颜色的浓度，避免过度饱和", "Vibrance"),
        S("TEMPERATURE", "0.0", "-1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "色温", "负值偏蓝，正值偏黄", "Temperature"),
        S("TINT", "0.0", "-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0", "色调偏移", "负值偏绿，正值偏洋红", "Tint"),
        ("COLOR_OWN", "RGB 通道", "RGB channels", "分别调整红、绿、蓝三个通道的强度", [
            P("COLOR_RED", "1.0", "0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3", "红色通道", "调高偏红，调低偏青", "Red"),
            P("COLOR_GREEN", "1.0", "0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3", "绿色通道", "调高偏绿，调低偏洋红", "Green"),
            P("COLOR_BLUE", "1.0", "0.7 0.8 0.9 0.95 1.0 1.05 1.1 1.2 1.3", "蓝色通道", "调高偏蓝，调低偏黄", "Blue"),
        ]),
        S("SHADOW_LIFT", "0.0", "-1.0 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0", "暗部亮度", "正值提亮暗部，负值压低暗部", "Shadow level"),
        P("HIGHLIGHT_SOFT", "0.0", "0.0 0.25 0.5 0.75 1.0", "高光压缩", "降低云、沙地与雪地等高亮区域的亮度", "Highlight compression"),
        P("MIDTONE", "1.0", "0.7 0.8 0.9 1.0 1.1 1.2 1.35", "中间调亮度", "仅调整中间调，不影响最亮与最暗的区域", "Midtones"),
        P("DARK_FADE", "0.5", "0.0 0.25 0.5 0.75 1.0", "暗部去饱和", "模拟人眼的暗视觉：低亮度区域饱和度降低并略微偏冷，受光源照射的区域不变。不高于 50% 时仅作用于夜间露天区域；高于 50% 时同时作用于洞穴，可能影响矿石辨认", "Dark desaturation"),
        E("SPLIT_TONE", "0", [("0", "关", "Off"), ("1", "青橙", "Teal and orange"), ("2", "蓝金", "Blue and gold"), ("3", "绿紫", "Green and violet"), ("4", "粉青", "Pink and cyan")], "分离色调", "暗部偏向前一种颜色，亮部偏向后一种颜色，不改变明暗", "Split toning"),
        P("SPLIT_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0", "分离色调强度", "需先设置“分离色调”", "Split toning strength"),
        ("EYE_OWN", "自动曝光", "Auto exposure", "画面亮度随环境明暗自动调整", [
            P("EYE_ADAPT", "1.0", "0.0 0.5 1.0 1.5 2.0", "自动曝光强度", "进入室内或洞穴时逐渐提亮，返回室外时逐渐降低", "Auto exposure strength"),
            E("EYE_SPEED", "6.0", [("24.0", "25%", "25%"), ("12.0", "50%", "50%"), ("6.0", "100%", "100%"), ("3.0", "200%", "200%"), ("1.5", "400%", "400%")], "曝光适应速度", "亮度变化的速度。数值越小，适应所需的时间越长", "Adaptation speed", True),
            P("EYE_LIMIT", "1.0", "0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0", "暗处最大提亮", "低亮度环境中自动提亮的上限。关闭后不提亮", "Maximum brightening"),
            P("NIGHT_VISION", "1.0", "0.0 0.25 0.5 0.75 1.0 1.25 1.5", "夜视亮度", "夜视效果生效时的提亮程度", "Night vision brightness"),
        ]),
        ("LINES_OWN", "描边", "Outlines", "为物体轮廓添加线条", [
            E("EDGE_LINES", "0", [("0", "关", "Off"), ("1", "深色", "Dark"), ("2", "亮色", "Light")], "描边", "为物体轮廓添加线条，呈现漫画风格", "Outlines"),
            P("LINE_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0", "描边强度", "线条的可见程度。需启用“描边”", "Outline strength"),
            N("LINE_RANGE", "120.0", "16.0 32.0 48.0 80.0 120.0 200.0 320.0", "描边距离", "描边的最大距离，自该距离的一半处开始逐渐淡出", "Outline distance", GRID),
        ]),
        ("RETRO", "复古画面", "Retro screen", "模拟早期游戏机的低分辨率与有限颜色，不影响界面", [
            E("RETRO_PIXELS", "0", [("0", "关", "Off"), *((str(i), f"{i}×{i}", f"{i}x{i}") for i in (2, 3, 4, 6, 8))], "画面像素化", "将相邻像素合并为一个较大的像素。数值越大，画面越粗糙", "Pixelation"),
            E("RETRO_COLORS", "0", [("0", "关", "Off"), *((str(i), f"{i} 级", f"{i} levels") for i in (32, 16, 8, 4)), ("1", "四色绿屏", "4-colour green")], "颜色级数", "限制每个颜色通道的级数，并以抖动方式过渡。“四色绿屏”模拟早期掌上游戏机", "Colour levels"),
        ]),
        P("SHARPEN", "0.5", "0.0 0.25 0.5 0.75 1.0 1.5", "锐化", "补偿抗锯齿造成的清晰度损失，仅作用于细节区域", "Sharpening"),
        B("TAA", True, "时域抗锯齿", "综合多帧画面以消除锯齿与噪点。关闭后画面更锐利，但阴影与云会出现噪点", "Temporal anti-aliasing"),
        E("TAA_STYLE", "1", [("0", "清晰优先", "Favour sharpness"), ("1", "标准", "Standard"), ("2", "稳定优先", "Favour stability")], "抗锯齿倾向", "清晰优先：拖影少、细节锐利，静止时可能略有闪烁。稳定优先：画面最稳定，运动时略微模糊。需启用“时域抗锯齿”。无额外性能开销", "Anti-aliasing preference"),
        E("COLOR_HELP", "0", [("0", "关", "Off"), ("1", "红色弱", "Protanomaly"), ("2", "绿色弱", "Deuteranomaly"), ("3", "蓝色弱", "Tritanomaly")], "色觉辅助", "调整易混淆的颜色，便于区分矿石、线缆与指示灯", "Colour vision aid"),
        E("COMPARE_VIEW", "0", [("0", "关", "Off"), ("1", "左侧为原始画面", "Original on the left")], "对比预览", "左半屏显示未经本页调整的画面，右半屏显示当前效果。抗锯齿不参与对比", "Compare"),
    ]),
    ("LENS", "镜头效果", "Lens", "模拟相机的光学效果，多数默认关闭", [
        B("BLOOM", True, "泛光", "高亮区域周围的柔和光晕", "Bloom"),
        P("BLOOM_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0", "泛光强度", "光晕的亮度", "Bloom strength"),
        P("BLOOM_SPREAD", "1.0", "0.5 0.75 1.0 1.5 2.0", "泛光范围", "光晕的扩散范围", "Bloom radius"),
        S("BLOOM_TINT", "0.0", "-1.0 -0.5 -0.25 0.0 0.25 0.5 1.0", "泛光色温", "负值偏蓝，正值偏金黄", "Bloom temperature"),
        P("SUN_STAR", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "太阳星芒", "太阳周围的星芒，属相机成像效果", "Sun starburst"),
        P("LENS_FLARE", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "镜头光斑", "朝向太阳时出现的镜头光斑", "Lens flare"),
        E("DOF_MODE", "0", [("0", "关", "Off"), ("1", "准星对焦", "Focus on crosshair"), ("2", "仅虚化远景", "Blur distance only"), ("3", "固定距离", "Fixed distance")], "景深", "准星对焦：以准星所指位置为焦点。仅虚化远景：超过“对焦距离”的区域虚化。固定距离：仅“对焦距离”处清晰，适合截图。显卡开销较高，常规游戏时建议关闭", "Depth of field"),
        P("DOF_STRENGTH", "1.0", "0.25 0.5 0.75 1.0 1.5 2.0 3.0", "虚化强度", "焦点以外区域的模糊程度", "Blur strength"),
        N("DOF_DISTANCE", "48.0", "4.0 8.0 16.0 24.0 32.0 48.0 64.0 96.0 128.0", "对焦距离", "“仅虚化远景”时为虚化的起始距离，“固定距离”时为焦点距离。对“准星对焦”无效", "Focus distance", GRID),
        E("MOTION_BLUR", "0", [("0", "关", "Off"), ("1", "轻微", "Slight"), ("2", "适中", "Medium"), ("3", "明显", "Strong"), ("4", "强烈", "Extreme")], "动态模糊", "快速转动视角或移动时的拖影强度", "Motion blur", True),
        P("WIDE_FIX", "0.0", "0.0 0.25 0.5 0.75 1.0", "广角畸变校正", "校正视野角度较大时画面两侧的拉伸，画面上下边缘会略微裁切。建议视野角度高于 90 时使用", "Wide-angle correction"),
        P("CHROMA", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0 3.0", "边缘色散", "画面边缘红、蓝通道的偏移程度", "Chromatic aberration"),
        P("LENS_DIRT", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5", "镜头污渍", "朝向强光源时，镜头上显现的灰尘与污渍", "Lens dirt"),
        P("RAIN_LENS", "0.0", "0.0 0.25 0.5 0.75 1.0 1.5", "镜头水珠", "降雨时位于露天区域，镜头上出现下滑的水珠", "Rain on lens"),
        P("UNDERWATER_WOBBLE", "0.5", "0.0 0.25 0.5 1.0 1.5 2.0", "水下画面扰动", "玩家位于水下时画面的轻微起伏。易产生眩晕者建议关闭", "Underwater distortion"),
        P("VIGNETTE", "0.5", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "暗角", "画面四角的变暗程度", "Vignette"),
        P("HURT_EDGE", "0.0", "0.0 0.5 1.0 1.5", "低生命值警示", "生命值低于 40% 时，画面边缘呈现红色脉动，生命值越低越明显。创造模式下不生效", "Low health warning"),
        P("SPEED_LINES", "0.0", "0.0 0.5 1.0 1.5", "速度线", "高速移动、飞行或坠落时，画面边缘出现的线条。步行与疾跑时不出现", "Speed lines"),
        P("GRAIN", "0.0", "0.0 0.25 0.5 1.0 1.5 2.0", "胶片颗粒", "画面上细微噪点的强度", "Film grain"),
        E("BLACK_BARS", "0", [("0", "关", "Off"), ("1", "1.85:1", "1.85:1"), ("2", "2:1", "2:1"), ("3", "2.35:1", "2.35:1")], "电影遮幅", "在画面上下添加黑边，以获得指定的宽高比", "Letterbox"),
        E("GUIDE_LINES", "0", [("0", "关", "Off"), ("1", "三分线", "Thirds"), ("2", "中心十字", "Centre cross"), ("3", "对角线", "Diagonals"), ("4", "黄金比例", "Golden ratio")], "构图参考线", "用于建筑与截图的构图参考。按 F1 隐藏界面时同步隐藏，不会出现在截图中", "Framing guides"),
    ]),
    ("MISC", "其他", "Other", "怪物生成标记、暗处可见度、方块选框与粒子", [
        E("SPAWN_MARKS", "0", [("0", "关", "Off"), ("1", "手持光源时", "When holding a light"), ("2", "始终", "Always")], "怪物生成标记",
          "标记光照不足、可生成怪物的地面：红色斜纹表示全天可生成，黄色斜纹表示仅夜间可生成。性能开销极低", "Mob spawn markers"),
        N("SPAWN_RANGE", "24.0", "16.0 24.0 32.0 48.0", "生成标记距离", "显示生成标记的最大距离，边缘逐渐淡出", "Marker distance", GRID),
        P("MOB_LIGHT", "0.0", "0.0 0.5 1.0 1.5 2.0", "暗处生物可见度", "提高夜间与洞穴中生物的亮度，不影响箱子、机器与画", "Creature visibility in the dark"),
        P("EYE_GLOW", "1.0", "0.0 0.5 1.0 1.5 2.0 3.0", "怪物眼睛亮度", "蜘蛛、末影人等怪物眼睛的发光强度", "Glowing eyes"),
        P("ITEM_LIGHT", "0.0", "0.0 0.5 1.0 1.5 2.0", "暗处掉落物可见度", "提高掉落物与经验球在暗处的亮度", "Item visibility in the dark"),
        E("OUTLINE_COLOR", "0", [("0", "原版黑色", "Vanilla black"), ("1", "白色", "White"), ("5", "红色", "Red"), ("3", "橙色", "Orange"), ("6", "绿色", "Green"), ("2", "青色", "Cyan"), ("7", "紫色", "Purple"), ("4", "彩虹", "Rainbow")], "方块选框颜色", "准星所指方块的选框颜色", "Block outline colour"),
        P("OUTLINE_STRENGTH", "1.0", "0.0 0.25 0.5 0.75 1.0 1.5 2.0", "方块选框强度", "选框的可见程度。关闭后不显示", "Block outline strength"),
        B("NEAR_PARTICLES", True, "近处粒子淡化", "烟雾、火星与方块碎屑等粒子靠近镜头约一格时逐渐淡出。不影响雨雪", "Fade nearby particles"),
        P("PARTICLE_GLOW", "1.0", "0.5 0.75 1.0 1.5 2.0 3.0", "粒子亮度", "火星、魔法粒子与传送门粒子等发光粒子的亮度", "Particle brightness"),
        E("DEBUG_VIEW", "0", [("0", "关", "Off"), ("1", "材质", "Materials"), ("2", "法线", "Normals"), ("3", "光照", "Light"), ("4", "反照率", "Albedo")], "调试视图", "用于排查问题，常规使用时请保持关闭", "Debug view"),
    ]),
]

PROFILES = {
    "FAST": ("流畅", "Fast", "!CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=1536 shadowDistance=80.0 SHADOW_SAMPLES=3 AO_SAMPLES=4 CLOUD_STEPS=8 CLOUD_SHARP=0 SHAFT_STEPS=4 REFLECTION_STEPS=8 CARVE=0.0 SNOW_RELIEF=0.0 CARVE_RANGE=32.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "BALANCED": ("均衡", "Balanced", "!CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=2048 shadowDistance=112.0 SHADOW_SAMPLES=4 AO_SAMPLES=5 CLOUD_STEPS=12 CLOUD_SHARP=1 SHAFT_STEPS=5 REFLECTION_STEPS=10 CARVE=1.0 SNOW_RELIEF=1.0 CARVE_RANGE=32.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "BEAUTY": ("精美", "Beauty", "CREATURE_SHADOWS !MACHINE_SHADOWS shadowMapResolution=3072 shadowDistance=128.0 SHADOW_SAMPLES=6 AO_SAMPLES=8 CLOUD_STEPS=16 CLOUD_SHARP=1 SHAFT_STEPS=8 REFLECTION_STEPS=14 CARVE=1.0 SNOW_RELIEF=1.0 CARVE_RANGE=48.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "EXTREME": ("极致", "Extreme", "CREATURE_SHADOWS MACHINE_SHADOWS shadowMapResolution=4096 shadowDistance=160.0 SHADOW_SAMPLES=8 AO_SAMPLES=12 CLOUD_STEPS=20 CLOUD_SHARP=1 SHAFT_STEPS=12 REFLECTION_STEPS=14 CARVE=1.0 SNOW_RELIEF=1.0 CARVE_RANGE=48.0 !FINE_EFFECTS !GLOSSY_REFLECTIONS LAMP_RANGE=0 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
    "ULTIMATE": ("旗舰", "Ultimate", "CREATURE_SHADOWS MACHINE_SHADOWS shadowMapResolution=8192 shadowDistance=256.0 SHADOW_SAMPLES=16 AO_SAMPLES=24 CLOUD_STEPS=40 CLOUD_SHARP=1 SHAFT_STEPS=24 REFLECTION_STEPS=40 CARVE=1.0 SNOW_RELIEF=1.0 CARVE_RANGE=128.0 FINE_EFFECTS GLOSSY_REFLECTIONS LAMP_RANGE=1 LIGHT_SHAFTS WATER_REFLECTIONS CLOUDS TAA BLOOM"),
}
NAMES = {"zh": "画质", "zh_note": "切换整套画质预设，仅影响渲染精度与性能，不改变画面风格。默认为“均衡”，“旗舰”适用于高性能显卡。单独修改其中任意一项后显示为“自定义”", "en_note": "Switches the whole quality preset"}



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
HOT = ("HOT", "常用设置", "Common settings", "汇总最常调整的选项，与其所在页面中的设置同步")
HOT_ONES = ("SEASON SPAWN_MARKS GLOWING_ORES MOB_LIGHT ITEM_LIGHT SHADE_BRIGHTNESS TORCH_WARMTH HAND_LIGHT LAMP_FOG CREATURE_SHADOWS MACHINE_SHADOWS shadowDistance CARVE PBR_PACK "
            "CLOUD_BLOCKS CLOUD_COVER EXTRA_PLANET AURORA WATER_COLOR WATER_CLARITY RAIN_DARK STEP_ASIDE GREEN_VIVID SATURATION BLOOM_STRENGTH VIGNETTE")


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
    out += ["", "screen = <profile> [PRESETS] [HOT] " + QUICK + " " + " ".join(f"[{p[0]}]" for p in PAGES if p[0] != "PRESETS"), "screen.columns = 2"]
    out.append("screen.HOT = " + HOT_ONES)
    out += [f"screen.{p[0]} = " + " ".join(o["key"] if isinstance(o, dict) else f"[{o[0]}]" for o in p[4]) for p in pages()]
    return "\n".join(out) + "\n"


def table():
    """配套模组的“预设”页要列的东西：一组一行开头，下面每行是值、中文名、英文名、说明、图片。"""
    groups = [("ART", "风格", "Style", "art", ARTS), ("CLOUD_TYPE", "天空", "Sky", "sky", [("0", "动态变化", "Dynamic", ANY_DAY.split("：")[1]), *((str(i), zh, en, note) for i, zh, en, note, *_ in SKIES)]),
              ("MODE", "用途", "Purpose", "mode", MODES), ("LOOK", "色彩风格", "Colour style", "look", LOOKS)]
    return "".join(f"{key}\t{zh}\t{en}\n" + "".join("\t".join(i) + f"\t{pic}_{i[0]}.jpg\n" for i in items) for key, zh, en, pic, items in groups)


def lang(i):
    """i：0 中文，1 英文。"""
    zh = i == 0
    out = [f"profile.comment={NAMES['zh_note' if zh else 'en_note']}"]
    out += [f"profile.{k}={v[i]}" for k, v in PROFILES.items()] + [""]
    for key, a, b, note, *_ in [HOT, *pages()]:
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
    assert set(HOT_ONES.split()) <= set(keys), "热门页里有不存在的选项"
    assert all(o["note"] for o in ALL) and all(p[3] for p in pages()), "有的选项没写说明"
    for o in ALL:
        assert o["kind"] == "B" or o["default"] in o["values"], (o["key"], "默认值不在可选的值里")
    replace(root / "lib/settings.glsl", "// <<< 选项由 tools/options.py 生成，别直接改这里", "// >>> 选项结束", settings())
    replace(root / "lib/settings.glsl", "// <<< 天空预设由 tools/options.py 生成，别直接改这里", "// >>> 天空预设结束", skies())
    replace(root / "shaders.properties", "# <<< 菜单由 tools/options.py 生成，别直接改这里", "# >>> 菜单结束", menu())
    for i, name in enumerate(("zh_CN", "en_US")):
        (root / f"lang/{name}.lang").write_text(lang(i), "utf-8", newline="\n")
    return len(keys)

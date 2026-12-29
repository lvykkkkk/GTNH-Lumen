"""打包，成品放在 dist/。只用 Python 自带的库。

python tools/build.py                      只打光影包
python tools/build.py --game 路径          连配套小模组一起打。路径是 GTNH 的 .minecraft 文件夹，编译时要用里面的模组
                                           要有 JDK 21：放在 PATH 或 JAVA_HOME 里，或者用 --jdk 指定

Builds the release files into dist/. Without --game only the shader pack is built. Point --game at the .minecraft
folder of a GTNH instance to also compile the companion mod against the jars found there (needs JDK 21).
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

import options

VERSION = "0.8.1"
HOME = Path(__file__).resolve().parent.parent
ROOT, MOD, DIST = HOME / "shaders", HOME / "mod", HOME / "dist"
GLSL = "#version 430 compatibility"

# 入口文件 -> (顶点程序, 片元程序, 额外的宏)
SHADOW = {
    "shadow": ("shadow", "shadow", "THINGS"),                  # 生物、单独画的机器。地形走下面两个
    "shadow_solid": ("shadow", "shadow", "SOLID"),
    "shadow_cutout": ("shadow", "shadow", ""),
}
WORLD = {
    "prepare": ("prepare", "prepare", ""),
    "gbuffers_terrain": ("terrain", "terrain", "CUTOUT"),
    "gbuffers_terrain_solid": ("terrain", "terrain", ""),
    "gbuffers_terrain_cutout": ("terrain", "terrain", "CUTOUT"),
    "gbuffers_entities": ("object", "object", "CREATURE"),
    "gbuffers_block": ("object", "object", ""),
    "gbuffers_hand": ("object", "object", "HAND"),
    "gbuffers_spidereyes": ("object", "object", "EYES"),
    "gbuffers_entities_translucent": ("object", "object", "BLENDED EARLY CREATURE"),
    "gbuffers_block_translucent": ("object", "object", "BLENDED EARLY"),
    "gbuffers_hand_water": ("object", "object", "BLENDED ALWAYS_AFTER"),
    "gbuffers_textured": ("object", "object", "BLENDED"),
    "gbuffers_textured_lit": ("object", "object", "BLENDED"),
    "gbuffers_particles": ("air", "air", ""),
    "gbuffers_particles_translucent": ("air", "air", ""),
    "gbuffers_clouds": ("air", "air", "CLOUD"),
    "gbuffers_weather": ("air", "air", "WEATHER"),
    "gbuffers_basic": ("plain", "plain", "NO_TEXTURE"),        # 不要写 gbuffers_line：有它的话 Angelica 就不替我们把线撑出宽度，线框、钓鱼线全都看不见
    "gbuffers_armor_glint": ("plain", "plain", "ENCHANTED"),
    "gbuffers_beaconbeam": ("plain", "plain", "POWER=4.0*BEAM_GLOW"),
    "gbuffers_lightning": ("plain", "plain", "NO_TEXTURE POWER=12.0"),
    "gbuffers_damagedblock": ("plain", "plain", "RAW"),
    "gbuffers_skybasic": ("plain", "skypart", "NO_TEXTURE SKY"),
    "gbuffers_skytextured": ("plain", "skypart", "SKY"),
    "gbuffers_water": ("water", "water", ""),
    "dh_terrain": ("distant", "distant", ""),                 # Distant Horizons 的远景，没装它就不会用到
    "dh_water": ("distant", "distant", "WATER"),
    "deferred1": ("cloud", "cloud", ""),                      # 云、极光，只有主世界有。这一步搬旧的，新的在 deferred2.csh
    "deferred2": ("half", "half", ""),
    "deferred3": ("light", "light", ""),
    "composite1": ("taa", "taa", ""),                         # 前面还有四个计算着色器，见 COMPUTE
    "composite2": ("quad", "bloom1", ""),
    "composite3": ("quad", "bloom2", ""),
    "composite4": ("quad", "lens1", ""),
    "composite5": ("quad", "lens", ""),
    "final": ("final", "final", ""),
}
# 计算着色器的入口文件 -> 程序。画水的四步挨个跑，见 lib/pool.glsl
COMPUTE = {"deferred": "voxels", "composite": "pool1", "composite_a": "pool2", "composite_b": "water2", "composite_c": "pool3", "final": "final"}
# 文件夹 -> (维度宏, 有没有影子)。哪个维度用哪个文件夹写在 dimension.properties
FOLDERS = {"world0": ("", True), "world-1": ("NETHER", False), "world1": ("END", True), "twilight": ("OTHER TWILIGHT", True), "other": ("OTHER", True)}


def entries():
    """每个维度的入口文件。没变的不重写：别的工具可能正在读，读到删了一半、写了一半的就会得出莫名其妙的结果。"""
    made = {}
    for folder, (place, shadow) in FOLDERS.items():
        (ROOT / folder).mkdir(exist_ok=True)
        for name, (vertex, fragment, define) in {**(SHADOW if shadow else {}), **WORLD}.items():
            if vertex == "cloud" and place: continue
            for kind, program in (("vsh", vertex), ("fsh", fragment)):
                words = " ".join((place, define)).split()
                lines = [GLSL] + ["#define " + w.replace("=", " ") for w in words] + [f'#include "/program/{program}.{kind}"', ""]
                made[ROOT / folder / f"{name}.{kind}"] = "\n".join(lines)
        # 计算着色器：传播彩色灯光、水面、调色
        for name, program in COMPUTE.items():
            lines = [GLSL] + ["#define " + w for w in place.split()] + [f'#include "/program/{program}.csh"', ""]
            made[ROOT / folder / f"{name}.csh"] = "\n".join(lines)
        if place not in ("NETHER", "END"):                                      # 平地上的积雪，赶在光照前面算
            lines = [GLSL] + ["#define " + w for w in place.split()] + ['#include "/program/snow.csh"', ""]
            made[ROOT / folder / "deferred3.csh"] = "\n".join(lines)
        if not place:                                                          # 更新云场，只有主世界有云
            made[ROOT / folder / "prepare.csh"] = f'{GLSL}\n#include "/program/skyfield.csh"\n'
            made[ROOT / folder / "prepare_a.csh"] = f'{GLSL}\n#include "/program/dusk.csh"\n'          # 写实云的第二步：哪里晒得到太阳
            for name, program in (("deferred1", "knots"), ("deferred1_a", "blocks"), ("deferred1_b", "edges")):                      # 方块云，每帧整张现画，分三步，见 lib/blockdraw.glsl
                made[ROOT / folder / f"{name}.csh"] = f'{GLSL}\n#include "/program/{program}.csh"\n'
            made[ROOT / folder / "deferred2.csh"] = f'{GLSL}\n#include "/program/skynew.csh"\n'          # 画云的第二步，排在 deferred1 后面
            made[ROOT / folder / "deferred_b.csh"] = f'{GLSL}\n#include "/program/ridge.csh"\n'          # 远处的山挡住太阳，见 lib/ridge.glsl
            made[ROOT / folder / "deferred_a.csh"] = f'{GLSL}\n#include "/program/bricks.csh"\n'          # 同一阶段的第二个计算着色器，名字后面加 _a
    for old in [*ROOT.glob("*.[vf]sh"), *(f for folder in FOLDERS for f in (ROOT / folder).glob("*.[vfc]sh"))]:
        if old not in made:
            old.unlink()
    for path, text in made.items():
        if not path.exists() or path.read_text("utf-8") != text:
            path.write_text(text, "utf-8", newline="\n")


def clash(keys):
    """变量不能和选项、和 settings.glsl 里定义的名字重名：展开后是语法错误，Angelica 碰到不报错，而是一直卡在加载光影。"""
    word = re.compile(r"\b(?:float|bool|u?int|[iub]?vec[234]|mat[234])\s+(" + "|".join(keys) + r")\b")
    for f in sorted([*ROOT.glob("lib/*.glsl"), *ROOT.glob("program/*")]):
        for n, line in enumerate(f.read_text("utf-8").split("\n"), 1) if f.name != "settings.glsl" else ():
            if m := word.search(line):
                raise SystemExit(f"{f.name} 第 {n} 行：变量 {m[1]} 和设置里的名字重名，换一个")


def bundle(to, files):
    """打成压缩包。文件按名字排，时间写死：同样的源码每次打出来一模一样。"""
    to.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(to, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in sorted(files.items(), key=lambda f: (f[0] != "META-INF/MANIFEST.MF", f[0])):
            entry = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.external_attr = 0o644 << 16
            z.writestr(entry, data)
    print(to.relative_to(HOME), to.stat().st_size, "字节")


def shaders():
    print(options.write(ROOT), "个选项")
    clash({*(o["key"] for o in options.ALL), *re.findall(r"^#define (\w+)", (ROOT / "lib/settings.glsl").read_text("utf-8"), re.M)})
    entries()
    files = {f"shaders/{f.relative_to(ROOT).as_posix()}": f.read_bytes() for f in ROOT.rglob("*") if f.is_file()}
    bundle(DIST / f"GTNH-Lumen-Shaders-{VERSION}.zip", {**files, "LICENSE": (HOME / "LICENSE").read_bytes(), "THIRD_PARTY.md": (HOME / "THIRD_PARTY.md").read_bytes()})


# ---------- 配套小模组 ----------

def tool(name, jdk):
    """找 javac、java。"""
    for home in (jdk, os.environ.get("JAVA_HOME")):
        if home and (found := shutil.which(name, path=str(Path(home) / "bin"))):
            return found
    return shutil.which(name) or sys.exit(f"找不到 {name}：装一个 JDK 21，或者用 --jdk 指定它在哪")


def one(folder, pattern):
    return next(iter(sorted(folder.glob(pattern), reverse=True)), None) or sys.exit(f"{folder} 里没有 {pattern}")


def libraries(game):
    """启动器放库的文件夹，在 .minecraft 里或者往上几层。"""
    return next((p / "libraries" for p in (game, *game.parents) if (p / "libraries/net/minecraftforge/forge").is_dir()), None) or sys.exit(f"从 {game} 往上找不到装着 Forge 的 libraries 文件夹")


def jars(game):
    """编译要用的：整合包里的几个模组，和启动器放库的文件夹里的几个库。"""
    return [one(game / "mods", p) for p in ("angelica-*.jar", "gtnhlib-*.jar", "*unimixins-all*.jar")] + \
           [one(libraries(game), p) for p in ("net/minecraftforge/forge/1.7.10-*/forge-*-universal.jar", "org/apache/logging/log4j/log4j-api/*/log4j-api-*.jar", "com/google/guava/guava/1*/guava-1*.jar", "org/joml/joml/*/joml-*.jar")]


def java(compiler, out, sources, classpath=()):
    listing = out.parent / f"{out.name}.txt"
    listing.write_text("\n".join('"' + p.as_posix() + '"' for p in sorted(sources)), "utf-8")
    subprocess.run([compiler, "--release", "8", "-Xlint:-options", "-proc:none", "-encoding", "UTF-8", "-cp", os.pathsep.join(map(str, classpath)) or ".", "-d", out, f"@{listing}"], check=True)


def mod(game, jdk):
    for f, pattern in (("src/lumenfix/LumenFix.java", r'version = "([^"]+)"'), ("src/mcmod.info", r'"version": "([^"]+)"')):
        if re.search(pattern, (MOD / f).read_text("utf-8"))[1] != VERSION:
            sys.exit(f"mod/{f} 里的版本号不是 {VERSION}")
    compiler, classpath = tool("javac", jdk), jars(game)
    with tempfile.TemporaryDirectory() as tmp:
        stubs, out = Path(tmp) / "stubs", Path(tmp) / "out"
        java(compiler, stubs, (MOD / "stubs").rglob("*.java"))              # 游戏本体只用到几个字段，拿存根代替，不打进包里
        java(compiler, out, (MOD / "src").rglob("*.java"), [stubs, *classpath])
        files = {f.relative_to(out).as_posix(): f.read_bytes() for f in out.rglob("*.class")}
    pictures = {f"assets/gtnhlumenfix/presets/{f.name}": f.read_bytes() for f in (MOD / "assets/presets").glob("*.jpg")}
    table = options.table()
    if missing := [n for n in re.findall(r"\w+\.jpg", table) if f"assets/gtnhlumenfix/presets/{n}" not in pictures]:
        sys.exit(f"mod/assets/presets 里缺图：{' '.join(missing)}")
    files |= {**pictures, "assets/gtnhlumenfix/presets/presets.tsv": table.encode("utf-8"), **{f"assets/gtnhlumenfix/lang/{f.name}": f.read_bytes() for f in (MOD / "assets/lang").glob("*.lang")}}
    files["assets/gtnhlumenfix/smoke.png"] = (MOD / "assets/smoke.png").read_bytes()
    files |= {f.name: f.read_bytes() for f in (MOD / "src/mcmod.info", MOD / "src/mixins.lumenfix.late.json", HOME / "LICENSE")}
    bundle(DIST / f"gtnh-lumen-fix-{VERSION}.jar", {**files, "META-INF/MANIFEST.MF": b"Manifest-Version: 1.0\r\n\r\n"})


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("--game", type=Path, help="GTNH 的 .minecraft 文件夹 / .minecraft folder of a GTNH instance")
    a.add_argument("--jdk", type=Path, help="JDK 21 在哪 / path to JDK 21")
    a = a.parse_args()
    shaders()
    if a.game:
        mod(a.game.resolve(), a.jdk)

"""用 Angelica 自带的解析器检查一遍。改完着色器一定要跑：显卡能编译的，它不一定读得懂，
而它读不懂时不报错，会一直卡在加载光影。要先装 requirements.txt 里的库，还要 JDK 21。

python tools/parse.py --game 路径 [选项=值 …]          路径是 GTNH 的 .minecraft 文件夹

Runs the shaders through Angelica's own parser. Always do this after editing: when Angelica cannot parse a shader
it does not report an error, it hangs while loading the pack.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import build
import glsl

HERE = Path(__file__).resolve().parent
LIBRARIES = ("org/apache/logging/log4j/*/*/*.jar", "com/google/guava/guava/*/*.jar", "org/anarres/jcpp/*/*.jar", "org/lwjgl/lwjgl/lwjgl/2.9.4*/*.jar", "it/unimi/dsi/fastutil*/*/*.jar", "org/joml/joml/*/*.jar", "com/google/code/gson/gson/*/*.jar")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--game", type=Path, required=True)
    a.add_argument("--jdk", type=Path)
    a.add_argument("options", nargs="*")
    a = a.parse_args()
    source = glsl.Source({k: {"true": True, "false": False}.get(v, v) for k, v in (x.split("=") for x in a.options)})
    game = a.game.resolve()
    libraries = build.libraries(game)
    jars = [m for m in (game / "mods").glob("*.jar") if any(k in m.name.lower() for k in ("angelica-", "gtnhlib", "unimixins", "hodgepodge"))] + [j for p in LIBRARIES for j in libraries.glob(p)]
    classpath = os.pathsep.join(map(str, jars))
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([build.tool("javac", a.jdk), "-proc:none", "-encoding", "UTF-8", "-cp", classpath, "-d", tmp, HERE / "Parse.java"], check=True)
        code = Path(tmp) / "code"
        code.mkdir()
        for path in sorted([*glsl.PACK.glob("*/*.vsh"), *glsl.PACK.glob("*/*.fsh"), *glsl.PACK.glob("*/*.csh")]):
            if path.parent.name not in ("program", "lib"):
                (code / f"{path.parent.name}-{path.name}").write_text(source.text(f"{path.parent.name}/{path.name}"), "utf-8", newline="\n")
        out = subprocess.run([build.tool("java", a.jdk), "-Xmx1200m", "-XX:+UseParallelGC", "-Dfile.encoding=UTF-8", "-Dstdout.encoding=UTF-8", "-Djava.util.concurrent.ForkJoinPool.common.parallelism=6", "-cp", f"{tmp}{os.pathsep}{classpath}", "Parse", code, glsl.PACK / "shaders.properties"], capture_output=True, text=True, encoding="utf-8", errors="replace").stdout
    print(out[-5000:].strip())
    sys.exit("，0 处有问题" not in out)


if __name__ == "__main__":
    main()

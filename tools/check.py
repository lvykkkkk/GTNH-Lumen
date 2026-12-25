"""把所有维度的所有程序、各种选项组合都用显卡驱动编译一遍，看有没有写错。要先装 requirements.txt 里的库。

python tools/check.py quick        只查默认选项，十几秒
python tools/check.py              每个选项的每个值都轮一遍，要好几分钟；加 1/4 就只跑四份里的第一份，可以几份同时跑
加上 distant 就当成装了 Distant Horizons 来编译

Compiles every program of every dimension with the graphics driver, for many option combinations.
"""
import re
import sys

import glfw

import glsl
import options


def minus():
    """能取负数的选项，前面不能再紧挨着写一个负号：Angelica 直接换成文字，变成 --1.0，读不懂，整个光影就加载不了。显卡驱动查不出这个。"""
    names = [o["key"] for o in options.ALL if o["kind"] != "B" and any(v.startswith("-") for v in o["values"])]
    bad = re.compile(r"-\s*(" + "|".join(names) + r")\b")
    found = [f"{f.relative_to(glsl.PACK)}:{i}: {line.strip()[:120]}" for d in ("lib", "program") for f in sorted((glsl.PACK / d).iterdir()) for i, line in enumerate(f.read_text("utf-8").split("\n"), 1) if bad.search(line.split("//")[0])]
    if found:
        raise SystemExit("负号紧挨着可能是负数的选项，改用 abs() 或者 (0.0 - 选项)：\n" + "\n".join(found))


def main():
    minus()
    glsl.DISTANT = "distant" in sys.argv
    glfw.init()
    glfw.window_hint(glfw.VISIBLE, False)
    glfw.window_hint(glfw.OPENGL_PROFILE, glfw.OPENGL_COMPAT_PROFILE)
    glfw.window_hint(glfw.CONTEXT_VERSION_MAJOR, 4)
    glfw.window_hint(glfw.CONTEXT_VERSION_MINOR, 6)
    glfw.make_context_current(glfw.create_window(64, 64, "check", None, None))
    toggles = [o["key"] for o in options.ALL if o["kind"] == "B"]
    many = [o for o in options.ALL if o["kind"] != "B"]
    off = {k: False for k in toggles}
    sets = [{}, off, {k: True for k in toggles}]
    sets += [{k: not next(o["default"] for o in options.ALL if o["key"] == k)} for k in toggles]
    # 其他选项：第 1 组全取第 1 个值，第 2 组全取第 2 个……每个值都轮到一次
    sets += [{o["key"]: o["values"][i % len(o["values"])] for o in many} for i in range(max(len(o["values"]) for o in many))]
    n = bad = 0
    part = next((a for a in sys.argv[1:] if "/" in a), "1/1").split("/")
    for number, chosen in enumerate(sets if "quick" not in sys.argv else sets[:1]):
        if number % int(part[1]) != int(part[0]) - 1:
            continue
        source = glsl.Source(chosen)
        for path in sorted([*glsl.PACK.glob("*/*.vsh"), *glsl.PACK.glob("*/*.csh")]):
            if path.parent.name in ("program", "lib"):
                continue
            n += 1
            try:
                glsl.gl.glDeleteProgram(glsl.Program(f"{path.parent.name}/{path.stem}", source, path.suffix == ".csh").id)
            except SystemExit as e:
                bad += 1
                print(str(chosen)[:200], str(e)[:900])
                if bad > 4:
                    return
    print(f"编译了 {n} 个，{bad} 个有错")


if __name__ == "__main__":
    main()

"""把所有维度的所有程序、各种选项组合都用显卡驱动编译一遍，看有没有写错。要先装 requirements.txt 里的库。

python tools/check.py quick        只查默认选项，十几秒
python tools/check.py              每个选项的每个值都轮一遍，要好几分钟；加 1/4 就只跑四份里的第一份，可以几份同时跑
加上 distant 就当成装了 Distant Horizons 来编译

Compiles every program of every dimension with the graphics driver, for many option combinations.
"""
import itertools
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


class Images:
    """shaders.properties 里的自定义图像。加载器最多只建 16 张，多的只在日志里说一句，用到的地方全读出 0，整屏就是黑的；显卡驱动查不出来。

    Custom images: the loader creates 16 at most and silently drops the rest, which turns the whole screen black."""

    def __init__(self):
        self.rows, stack = [], []                       # 每张图：在哪些条件里面、名字、给取样用的名字
        for line in (glsl.PACK / "shaders.properties").read_text("utf-8").split("\n"):
            m = re.match(r"#(if|ifdef|ifndef|elif|else|endif)\b\s*(.*)$", line)
            if m and m[1] in ("if", "ifdef", "ifndef"):
                stack.append([self.python({"if": "", "ifdef": "defined ", "ifndef": "!defined "}[m[1]] + m[2])])
            elif m and m[1] == "elif":
                stack[-1] = [f"not ({stack[-1][-1]})" if len(stack[-1]) == 1 else stack[-1][0] + f" and not ({stack[-1][-1]})", self.python(m[2])]
            elif m and m[1] == "else":
                stack[-1] = [" and ".join(f"not ({x})" if i == len(stack[-1]) - 1 else x for i, x in enumerate(stack[-1]))]
            elif m:
                stack.pop()
            m = re.match(r"image\.(\w+)\s*=\s*(\w+)", line)
            if m:
                self.rows.append((" and ".join(f"({x})" for level in stack for x in level) or "True", m[1], m[2]))
        self.names = {x for _, *both in self.rows for x in both}
        self.default = {o["key"]: o["default"] for o in options.ALL}

    @staticmethod
    def python(text):
        text = re.sub(r"defined\s*\(?\s*(\w+)\s*\)?", r"on('\1')", text)
        text = re.sub(r"(?<!['\w])([A-Z_][A-Z0-9_]*)(?!['\w(])", r"num('\1')", text)
        return re.sub(r"!(?!=)", " not ", text).replace("&&", " and ").replace("||", " or ").strip()

    def made(self, chosen):
        """这一套设置会建哪些图。"""
        value = {**self.default, **chosen}
        near = {"on": lambda k: value.get(k, False) is not False, "num": lambda k: float(value.get(k, 0))}
        return [(a, b) for when, a, b in self.rows if eval(when, near)]

    def count(self):
        """条件里提到的选项，所有组合都数一遍。"""
        kind = {o["key"]: o for o in options.ALL}
        keys = sorted({k for when, *_ in self.rows for k in re.findall(r"'(\w+)'", when) if k in kind})
        ways = [[True, False] if kind[k]["kind"] == "B" else kind[k]["values"] for k in keys]
        most, worst = max(((len(self.made(dict(zip(keys, v)))), v) for v in itertools.product(*ways)), key=lambda x: x[0])
        if most > 16:
            raise SystemExit(f"自定义图像最多 16 张，这样设置有 {most} 张，多的不会建，整屏会变黑：{dict(zip(keys, worst))}\n" + " ".join(a for a, _ in self.made(dict(zip(keys, worst)))))
        return most

    def missing(self, program, chosen):
        """这个程序用到、这套设置却没建的图；一个程序最多写 8 张。"""
        have, used = {x for both in self.made(chosen) for x in both}, []
        for i in range(glsl.gl.glGetProgramiv(program, glsl.gl.GL_ACTIVE_UNIFORMS)):
            name = glsl.gl.glGetActiveUniform(program, i)[0]
            used.append((name.decode() if isinstance(name, bytes) else str(name)).split("[")[0])
        lost, writes = [x for x in used if x in self.names and x not in have], [x for x in used if x.endswith("_img") or x.startswith("colorimg")]
        return ("用到了没有建的图：" + " ".join(lost) if lost else "") + (f"一个程序最多接 8 张能写的图，这里有 {len(writes)} 张" if len(writes) > 8 else "")


def main():
    minus()
    images = Images()
    most = images.count()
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
                name = f"{path.parent.name}/{path.stem}"
                program = glsl.Program(name, source, path.suffix == ".csh").id
                lost = images.missing(program, chosen)
                glsl.gl.glDeleteProgram(program)
                if lost:
                    raise SystemExit(f"{name} {lost}")
            except SystemExit as e:
                bad += 1
                print(str(chosen)[:200], str(e)[:900])
                if bad > 4:
                    return
    print(f"编译了 {n} 个，{bad} 个有错。自定义图像最多的一套设置有 {most} 张，上限 16 张")


if __name__ == "__main__":
    main()

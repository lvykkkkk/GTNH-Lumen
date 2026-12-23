"""读光影源码、展开 #include、套上选项，再交给显卡驱动编译。给 check.py 和 parse.py 用。"""
import re
from pathlib import Path

from OpenGL import GL as gl

PACK = Path(__file__).resolve().parent.parent / "shaders"
DISTANT = False                 # 当成装了 Distant Horizons 来编译


def distant(name, kind):
    """Angelica 给远景程序补上的东西。"""
    names = "UNKNOWN LEAVES STONE WOOD METAL DIRT LAVA DEEPSLATE SNOW SAND TERRACOTTA NETHER_STONE WATER GRASS AIR ILLUMINATED".split()
    text = "".join(f"#define DH_BLOCK_{n} {i}\n" for i, n in enumerate(names))
    if DISTANT or "/dh_" in name:
        text += "#define DISTANT_HORIZONS\n"
    if "/dh_" in name and "vert" in str(kind).lower():
        text += "int dhMaterialId;\n"
    return text


class Source:
    def __init__(self, options=None):
        self.options = options or {}

    def text(self, path):
        out = []
        for line in (PACK / path.lstrip("/")).read_text("utf-8").split("\n"):
            m = re.match(r'\s*#include\s+"([^"]+)"', line)
            out.append(self.text(m[1]) if m else self.option(line))
        return "\n".join(out)

    def option(self, line):
        m = re.match(r"(\s*)(//)?\s*#define\s+(\w+)(\s+[^\s/]+)?(.*)$", line)
        if m and m[3] in self.options:
            v = self.options[m[3]]
            return f"//#define {m[3]}" if v is False else f"#define {m[3]}" if v is True else f"#define {m[3]} {v}"
        m = re.match(r"(\s*const\s+\w+\s+)(\w+)(\s*=\s*)([^;]+)(;.*)$", line)
        if m and m[2] in self.options:
            return f"{m[1]}{m[2]}{m[3]}{self.options[m[2]]}{m[5]}"
        return line


class Program:
    def __init__(self, name, source, compute=False):
        self.vs, self.fs = ("", source.text(name + ".csh")) if compute else (source.text(name + ".vsh"), source.text(name + ".fsh"))
        self.id = gl.glCreateProgram()
        for kind, text in ((gl.GL_COMPUTE_SHADER, self.fs),) if compute else ((gl.GL_VERTEX_SHADER, self.vs), (gl.GL_FRAGMENT_SHADER, self.fs)):
            s = gl.glCreateShader(kind)
            head, _, rest = text.partition("\n")
            gl.glShaderSource(s, head + "\n#define MC_VERSION 10710\n" + distant(name, kind) + rest)
            gl.glCompileShader(s)
            if not gl.glGetShaderiv(s, gl.GL_COMPILE_STATUS):
                log = gl.glGetShaderInfoLog(s).decode()
                lines = text.split("\n")
                where = sorted({int(x) for x in re.findall(r"0\((\d+)\)", log)})
                raise SystemExit(f"{name} 编译失败\n{log}\n" + "\n".join(f"{i}: {lines[i - 2]}" for i in where[:8] if 1 < i <= len(lines) + 1))
            gl.glAttachShader(self.id, s)
        for i, a in enumerate(("mc_Entity", "mc_midTexCoord", "at_tangent", "at_midBlock")):
            gl.glBindAttribLocation(self.id, 10 + i, a)
        gl.glLinkProgram(self.id)
        if not gl.glGetProgramiv(self.id, gl.GL_LINK_STATUS):
            raise SystemExit(f"{name} 链接失败\n{gl.glGetProgramInfoLog(self.id).decode()}")

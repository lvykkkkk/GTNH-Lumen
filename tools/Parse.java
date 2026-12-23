import com.gtnewhorizons.angelica.shadow.org.antlr.v4.runtime.ParserRuleContext;
import com.gtnewhorizons.angelica.shadow.org.antlr.v4.runtime.tree.ParseTree;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.ShaderParser;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.Transformer;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.grammar.GLSLParser;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;

/**
 * 用 Angelica 自带的解析器检查光影代码。显卡能编译不等于 Angelica 能读懂：
 * 它要是把函数里的某一句误认成“函数声明”，删没用到的函数时就会死循环，游戏卡死在加载光影。
 * 参数是一个文件夹，里面每个文件是一段已经展开 #include 的完整代码。
 */
public final class Parse {
    private static final List<String> BAD = new ArrayList<>();

    private static void walk(ParseTree t, String file) {
        if (t instanceof GLSLParser.Function_prototypeContext) {
            final ParserRuleContext up = ((ParserRuleContext) t).getParent().getParent();
            if (!(up instanceof GLSLParser.External_declarationContext)) BAD.add(file + "：被误认成函数声明 -> " + t.getText() + "   （在 " + up.getText().substring(0, Math.min(90, up.getText().length())) + "）");
        }
        for (int i = 0; i < t.getChildCount(); i++) walk(t.getChild(i), file);
    }

    private static Method of(String c, String m) throws Exception {
        for (Method x : Class.forName(c).getDeclaredMethods()) if (x.getName().equals(m)) { x.setAccessible(true); return x; }
        throw new NoSuchMethodException(m);
    }

    /** 解析之前的改名。 */
    private static String before(String s, String name) throws Exception {
        final String u = "com.gtnewhorizons.angelica.glsm.GlslTransformUtils";
        s = (String) of(u, "replaceTexture").invoke(null, s);
        s = (String) of(u, "renameReservedWords").invoke(null, s, 430);
        return (String) of("com.gtnewhorizons.angelica.glsm.CompatShaderTransformer", "fixupQualifiers").invoke(null, s, name.endsWith(".fsh"));
    }

    /** 画生物、机器、物品的程序，Angelica 要把旧式的写法换成新的，会塞进去一些函数和变量。 */
    private static void attributes(Transformer t, boolean vertex, int kind) throws Exception {
        final String at = "net.coderbot.iris.pipeline.transform.";
        final Class<?> patch = Class.forName(at + "Patch"), inputs = Class.forName("net.coderbot.iris.gbuffer_overrides.matching.InputAvailability"), many = Class.forName(at + "parameter.AttributeParameters"), one = Class.forName("com.gtnewhorizons.angelica.glsm.ffp.Instancing");
        final Object p = many.getConstructor(patch, boolean.class, boolean.class, inputs, boolean.class, one).newInstance(patch.getField("ATTRIBUTES").get(null), false, false, inputs.getMethod("of", boolean.class, boolean.class).invoke(null, (kind & 1) == 0, (kind & 2) == 0), (kind & 4) != 0, one.getField("NONE").get(null));
        final Class<?> type = p.getClass().getField("type").getType();
        p.getClass().getField("type").set(p, type.getField(vertex ? "VERTEX" : "FRAGMENT").get(null));
        of(at + "AttributeTransformer", "transform").invoke(null, t, p, 430);
    }

    public static void main(String[] a) throws Exception {
        final Method cpp = Class.forName("net.coderbot.iris.shaderpack.preprocessor.JcppProcessor").getMethod("glslPreprocessSource", String.class, Iterable.class);
        int n = 0;
        try (java.util.stream.Stream<Path> files = Files.list(Paths.get(a[0]))) {
            for (Path p : (Iterable<Path>) files.sorted()::iterator) {
                n++;
                final String name = p.getFileName().toString();
                try {
                    final String s = (String) cpp.invoke(null, new String(Files.readAllBytes(p), "UTF-8"), new ArrayList<>());
                    final boolean old = name.contains("-gbuffers_") || name.contains("-shadow");
                    for (int kind = 0; kind < (old ? 8 : 1); kind++) {                  // 有没有贴图、有没有光照贴图、是不是附魔光效
                        final GLSLParser.Translation_unitContext full = ShaderParser.parseShader(before(s.substring(s.indexOf("#version")), name)).full();
                        walk(full, name);
                        final Transformer change = new Transformer(full);
                        if (old) attributes(change, name.endsWith(".vsh"), kind);
                        walk(full, name + "（改写之后 " + kind + "）");
                        final Thread t = new Thread(() -> change.removeUnusedFunctions());
                        t.setDaemon(true);
                        t.start();
                        t.join(4000);
                        if (t.isAlive()) BAD.add(name + "：删没用到的函数时停不下来 " + kind);
                    }
                } catch (Throwable e) {
                    BAD.add(name + "：读不懂 " + (e.getCause() == null ? e : e.getCause()));
                }
            }
        }
        BAD.stream().distinct().limit(30).forEach(System.out::println);
        System.out.println("检查了 " + n + " 段代码，" + BAD.size() + " 处有问题");
        Runtime.getRuntime().halt(0);
    }
}

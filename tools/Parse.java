import com.gtnewhorizons.angelica.shadow.org.antlr.v4.runtime.ParserRuleContext;
import com.gtnewhorizons.angelica.shadow.org.antlr.v4.runtime.tree.ParseTree;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.ShaderParser;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.Transformer;
import com.gtnewhorizons.angelica.shadow.org.taumc.glsl.grammar.GLSLParser;
import kroppeb.stareval.function.Type;
import kroppeb.stareval.parser.Parser;
import kroppeb.stareval.resolver.ExpressionResolver;
import net.coderbot.iris.parsing.IrisFunctions;
import net.coderbot.iris.parsing.IrisOptions;
import net.coderbot.iris.parsing.VectorType;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 用 Angelica 自带的解析器检查光影代码。显卡能编译不等于 Angelica 能读懂：
 * 它要是把函数里的某一句误认成“函数声明”，删没用到的函数时就会死循环，游戏卡死在加载光影。
 * 参数是一个文件夹，里面每个文件是一段已经展开 #include 的完整代码；还有 shaders.properties，查里面自己算的那些变量。
 */
public final class Parse {
    private static final List<String> BAD = java.util.Collections.synchronizedList(new ArrayList<>());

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

    /** shaders.properties 里自己算的变量。写错了 Angelica 只在日志里提一句，光影照样加载，那个数一直是 0。 */
    private static int expressions(Path file) throws Exception {
        final Map<String, Type> known = new HashMap<>();
        for (String s : "worldDay worldTime moonPhase biome_precipitation biome_category".split(" ")) known.put(s, Type.Int);
        for (String s : "rainStrength thunderStrength currentPlayerHealth frameTime frameTimeCounter temperature".split(" ")) known.put(s, Type.Float);
        for (String s : "cameraPosition previousCameraPosition".split(" ")) known.put(s, VectorType.VEC3);
        known.put("lightningBoltPosition", VectorType.VEC4);
        known.put("is_sneaking", Type.Boolean);
        final Map<String, String> all = new LinkedHashMap<>();
        final List<String[]> each = new ArrayList<>();
        int depth = 0;                                                      // 在几层 #if 里面。几个分支里可以各写一遍，每一遍都查
        final Pattern p = Pattern.compile("^(?:uniform|variable)\\.(\\w+)\\.(\\w+)\\s*=\\s*(.+)$");
        for (String line : Files.readAllLines(file)) {
            if (line.startsWith("#if")) depth++;
            if (line.startsWith("#endif")) depth--;
            final Matcher m = p.matcher(line);
            if (!m.matches()) continue;
            if (!m.group(1).equals("float")) BAD.add("shaders.properties：这里只用了 float，" + m.group(2) + " 是 " + m.group(1));
            known.put(m.group(2), Type.Float);
            each.add(new String[]{m.group(2), m.group(3)});
            if (all.put(m.group(2), m.group(3)) != null && depth == 0) BAD.add("shaders.properties：" + m.group(2) + " 写了两遍");
        }
        each.forEach(e2 -> {
            final String name = e2[0], text = e2[1];
            try {
                new ExpressionResolver(IrisFunctions.functions, known::get, true).resolveExpression(Type.Float, Parser.parse(text, IrisOptions.options));
            } catch (Throwable e) {
                BAD.add("shaders.properties：算不出 " + name + " = " + text + "   " + e);
            }
        });
        return all.size();
    }

    public static void main(String[] a) throws Exception {
        final Method cpp = Class.forName("net.coderbot.iris.shaderpack.preprocessor.JcppProcessor").getMethod("glslPreprocessSource", String.class, Iterable.class);
        final Path[] files;
        try (java.util.stream.Stream<Path> all = Files.list(Paths.get(a[0]))) { files = all.sorted().toArray(Path[]::new); }
        java.util.Arrays.asList(files).parallelStream().forEach(p -> {                  // 几段同时查，游戏里 Angelica 自己也是这么做的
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
                        t.join(20000);
                        if (t.isAlive()) BAD.add(name + "：删没用到的函数时停不下来 " + kind);
                    }
                } catch (Throwable e) {
                    BAD.add(name + "：读不懂 " + (e.getCause() == null ? e : e.getCause()));
                }
        });
        final int many = expressions(Paths.get(a[1]));
        BAD.stream().distinct().limit(30).forEach(System.out::println);
        System.out.println("检查了 " + files.length + " 段代码、" + many + " 个自己算的变量，" + BAD.size() + " 处有问题");
        Runtime.getRuntime().halt(0);
    }
}

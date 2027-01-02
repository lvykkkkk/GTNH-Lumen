package lumenfix;

import com.gtnewhorizon.gtnhmixins.ILateMixinLoader;
import com.gtnewhorizon.gtnhmixins.LateMixin;

import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;

/** 直接改别的模组的代码，只有绕不过去的才放在这里。Angelica 的这几个类要到标题画面才用得上，这时候改还来得及。 */
@LateMixin
public final class Patches implements ILateMixinLoader {
    @Override
    public String getMixinConfig() { return "mixins.lumenfix.late.json"; }

    @Override
    public List<String> getMixins(Set<String> loaded) {
        final List<String> all = new ArrayList<>();
        if (loaded.contains("RandomThings")) all.add("LapisLamp");
        if (loaded.contains("angelica")) Collections.addAll(all, "DayNumber", "SnowColumns", "SunPlace", "SunShadow", "SunTurn", lit() ? "TreeNumberLit" : "TreeNumber");
        if (loaded.contains("distanthorizons") && loaded.contains("angelica")) Collections.addAll(all, "FarBuffer", "FarSection", "FarDraw", "FarDepth");
        return all;
    }

    /** Angelica 2.3 给搭区块的 prepareEncode 末尾加了一个“这个方块多亮”，补丁得照着写才接得上。只看类文件里怎么写的，不加载它：现在就加载，后面便改不到了。 */
    static boolean lit() {
        try (InputStream in = Patches.class.getClassLoader().getResourceAsStream("com/gtnewhorizons/angelica/rendering/celeritas/AngelicaChunkBuilderMeshingTask.class")) {
            if (in == null) return false;
            final StringBuilder all = new StringBuilder();
            final byte[] some = new byte[8192];
            for (int n; (n = in.read(some)) > 0; ) all.append(new String(some, 0, n, StandardCharsets.ISO_8859_1));
            return all.indexOf("terrain/material/Material;IB)Lcom/gtnewhorizons/angelica/") >= 0;
        } catch (java.io.IOException e) {
            return false;
        }
    }

    /** 这个类打上补丁没有，要改的那个函数还在不在。不在就报错，那一项不启用。 */
    static void check(Class<?> c, String method, Class<?>... takes) throws NoSuchMethodException {
        if (!Hooked.class.isAssignableFrom(c)) throw new IllegalStateException("没能改到 " + c.getName() + "，多半是它加载得太早");
        c.getDeclaredMethod(method, takes);
    }
}

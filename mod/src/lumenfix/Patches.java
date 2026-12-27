package lumenfix;

import com.gtnewhorizon.gtnhmixins.ILateMixinLoader;
import com.gtnewhorizon.gtnhmixins.LateMixin;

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
        if (loaded.contains("angelica")) Collections.addAll(all, "DayNumber", "SnowColumns", "SunPlace", "SunShadow", "SunTurn", "TreeNumber");
        if (loaded.contains("distanthorizons") && loaded.contains("angelica")) Collections.addAll(all, "FarBuffer", "FarSection", "FarDraw", "FarDepth");
        return all;
    }

    /** 这个类打上补丁没有，要改的那个函数还在不在。不在就报错，那一项不启用。 */
    static void check(Class<?> c, String method, Class<?>... takes) throws NoSuchMethodException {
        if (!Hooked.class.isAssignableFrom(c)) throw new IllegalStateException("没能改到 " + c.getName() + "，多半是它加载得太早");
        c.getDeclaredMethod(method, takes);
    }
}

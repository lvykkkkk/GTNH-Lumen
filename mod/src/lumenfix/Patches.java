package lumenfix;

import com.gtnewhorizon.gtnhmixins.ILateMixinLoader;
import com.gtnewhorizon.gtnhmixins.LateMixin;

import java.util.Collections;
import java.util.List;
import java.util.Set;

/** 直接改别的模组的代码，只有绕不过去的才放在这里。 */
@LateMixin
public final class Patches implements ILateMixinLoader {
    @Override
    public String getMixinConfig() { return "mixins.lumenfix.late.json"; }

    @Override
    public List<String> getMixins(Set<String> loaded) {
        return loaded.contains("RandomThings") ? Collections.singletonList("LapisLamp") : Collections.emptyList();
    }
}

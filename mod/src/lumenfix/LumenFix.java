package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.Loader;
import cpw.mods.fml.common.Mod;
import cpw.mods.fml.common.event.FMLLoadCompleteEvent;
import net.minecraftforge.common.MinecraftForge;
import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;

/**
 * GTNH-Lumen 光影的配套小补丁，只在客户端起作用，服务器不需要装。
 *
 * 有些模组物品和机器自带着色器（宇宙素的星空、鸿蒙之眼的恒星、反物质……）。开着光影时，Angelica 会在它们
 * 画到一半时把光影包的程序换回来，于是颜色全错。任何光影包都有这个问题。这里让它等模组画完再换（Guard）。
 * 它们画的半透明部分另外放一层，不然会变成一块黑（Later）。
 * 另外给 GTNH-Lumen 省时间（Fast、Calm、Thrift、Order），再补几处小毛病（Quirks、Steady），给它的预设做一页带图的界面（Presets），
 * 告诉它周围哪里下雨、哪里下雪、什么时候要下，雨声雷声也跟着变（Weather）。
 */
@Mod(modid = "gtnhlumenfix", name = "GTNH Lumen Fix", version = "0.3", acceptableRemoteVersions = "*", dependencies = "after:angelica")
public final class LumenFix {
    static final Logger LOG = LogManager.getLogger("GTNH Lumen Fix");

    @Mod.EventHandler
    public void loaded(FMLLoadCompleteEvent event) {
        if (!FMLCommonHandler.instance().getSide().isClient() || !Loader.isModLoaded("angelica")) return;
        start("模组自带的着色器画完之前，不换回光影包的程序", Guard::install);
        start("手里拿着没登记名字的物品时不崩溃", Steady::install);
        start("用 GTNH-Lumen 时转头、走动不重画影子图", Calm::install);
        start("用 GTNH-Lumen 时影子图每秒重画一百多次就够，不用每帧", Thrift::install);
        start("用 GTNH-Lumen 时，机器自带着色器画的半透明部分单独画", Later::install);
        start("用 GTNH-Lumen 时共用画布、少加屏障", Fast::install);
        start("用 GTNH-Lumen 时，主画布比光影的画布先建", Order::install);
        start("光影设置里的“预设”页带图", Presets::install);
        start("用 GTNH-Lumen 时，周围哪里下雨哪里下雪、雨声雷声", Weather::install);
        start("水下贴图、天空画完后的混合方式", () -> MinecraftForge.EVENT_BUS.register(new Quirks()));
    }

    private interface Part { void install() throws Exception; }

    /** 各管各的：Angelica 更新后哪一项对不上，就只停那一项。 */
    private static void start(String what, Part part) {
        try {
            part.install();
            LOG.info("已启用：" + what);
        } catch (Throwable t) {
            LOG.warn("Angelica 的内部结构变了，这一项没有启用，不影响游戏：" + what, t);
        }
    }
}

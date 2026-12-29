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
 * 用材质包时，登记了两次的贴图也都有材质（Twins）。
 * 另外给 GTNH-Lumen 省时间（Fast、Calm、Thrift、Order），再补几处小毛病（Quirks、Steady），给它的预设做一页带图的界面（Presets），
 * 告诉它周围哪里下雨、哪里下雪、什么时候要下，雨声雷声也跟着变（Weather）；让太阳、雨雪和日历跟着二十四节气走（Season、Sun、Terms）；
 * 告诉它每片树叶长在哪棵树上，一整棵树才是同一种颜色（Trees、Grove）。
 * 火和冒烟的机器上面有一股股像素烟团（Smoke）。
 * 装了远景模组时，只画看得见的远景（FarFaces、Faces、FarMap），任何光影包都管用；再告诉 GTNH-Lumen 四周的地面有多高，远处的山才挡得住太阳（Hills）。
 */
@Mod(modid = "gtnhlumenfix", name = "GTNH Lumen Fix", version = "0.8.1", acceptableRemoteVersions = "*", dependencies = "after:angelica")
public final class LumenFix {
    static final Logger LOG = LogManager.getLogger("GTNH Lumen Fix");

    @Mod.EventHandler
    public void loaded(FMLLoadCompleteEvent event) {
        if (!FMLCommonHandler.instance().getSide().isClient() || !Loader.isModLoaded("angelica")) return;
        start("模组自带的着色器画完之前，不换回光影包的程序", Guard::install);
        start("手里拿着没登记名字的物品时不崩溃", Steady::install);
        start("用材质包时，登记了两次的贴图（原版泥土、凿子模组的大理石……）也有材质", Twins::install);
        start("用 GTNH-Lumen 时转头、走动不重画影子图", Calm::install);
        start("用 GTNH-Lumen 时影子图每秒重画六十来次就够，不用每帧", Thrift::install);
        start("用 GTNH-Lumen 时，机器自带着色器画的半透明部分单独画", Later::install);
        start("用 GTNH-Lumen 时共用画布、少加屏障", Fast::install);
        start("用 GTNH-Lumen 时，主画布比光影的画布先建", Order::install);
        start("光影设置里的“预设”页带图", Presets::install);
        start("用 GTNH-Lumen 时，周围哪里下雨哪里下雪、雨声雷声", Weather::install);
        start("用 GTNH-Lumen 时，光影的日历和左上角显示的日子一样", Season::installCalendar);
        start("用 GTNH-Lumen 时，冬天的雨换成雪", Season::installColumns);
        start("用 GTNH-Lumen 时，太阳、昼夜长短跟着节气走", Sun::install);
        start("用 GTNH-Lumen 时，换节气的时候说一声", Terms::install);
        start("用 GTNH-Lumen 时，一整棵树是同一种季节颜色", Trees::install);
        start("用 GTNH-Lumen 时，脚印、趟水的波纹、草给别人让路", Tracks::install);
        start("用 GTNH-Lumen 时，火和冒烟的机器上有一股股烟", Smoke::install);
        if (Loader.isModLoaded("distanthorizons")) {
            start("远景只画看得见的地方", FarFaces::install);
            start("用 GTNH-Lumen 时，远处的山挡得住太阳", Hills::install);
        }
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

package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.PipelineManager;
import net.coderbot.iris.rendertarget.IRenderTargetExt;
import net.minecraft.client.Minecraft;
import net.minecraft.client.shader.Framebuffer;

/**
 * 保证游戏的主画布比光影的画布先建。
 *
 * 显卡有一小块专用内存，用来整片跳过被挡住的东西，谁先建谁先分到。Angelica 在标题画面就建好一套光影画布，之后游戏
 * 切全屏、改窗口大小又会重建主画布，主画布反而排到最后，什么都分不到。结果只要是开着光影启动游戏，树叶和花草多的地方
 * 每帧就多花半毫秒到一毫秒，一直到退出游戏都是这样，中途关掉光影也不会好（RTX 3060，2026-12-23 实测）。
 * 这里一发现主画布换过，就把光影的画布拆掉、主画布重建、再把光影的画布建回来。要花零点几秒，只在进世界和改窗口大小之后做一次。
 */
public final class Order {
    private static final int CALM = 20;                 // 窗口大小连着这么多帧没变才动手，免得拖窗口时一直重建
    private int good = -1, seen = -1, calm;             // 主画布每重建一次，编号加一。good 是顺序正确的那一张

    static void install() throws Exception {
        PipelineManager.class.getMethod("destroyPipeline");
        IRenderTargetExt.class.getMethod("iris$getDepthBufferVersion");
        FMLCommonHandler.instance().bus().register(new Order());
    }

    @SubscribeEvent
    public void frame(TickEvent.RenderTickEvent event) {
        final Minecraft mc = Minecraft.func_71410_x();
        if (event.phase != TickEvent.Phase.START || mc.field_71441_e == null || !Iris.enabled || !String.valueOf(Iris.getCurrentPackName()).startsWith("GTNH-Lumen")) return;
        final PipelineManager manager = Iris.getPipelineManager();
        final Framebuffer main = mc.func_147110_a();
        final int version = ((IRenderTargetExt) main).iris$getDepthBufferVersion();
        if (version == good || !(manager.getPipelineNullable() instanceof DeferredWorldRenderingPipeline)) return;
        if (version != seen) {
            seen = version;
            calm = 0;
        }
        if (good >= 0 && ++calm < CALM) return;         // 刚进世界那次不用等
        manager.destroyPipeline();
        main.func_147613_a(mc.field_71443_c, mc.field_71440_d);
        good = ((IRenderTargetExt) main).iris$getDepthBufferVersion();
        manager.preparePipeline(Iris.getCurrentDimensionName());
        main.func_147610_a(true);                       // 建画布的时候解绑了，接着这一帧还要往上画
        LumenFix.LOG.info("主画布排到光影的画布前面");
    }
}

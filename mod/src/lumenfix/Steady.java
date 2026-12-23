package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.WorldRenderingPipeline;
import net.coderbot.iris.uniforms.FrameUpdateNotifier;

import java.lang.reflect.Field;
import java.util.List;

/**
 * 手里拿着没有登记名字的物品时，不让游戏崩溃。
 *
 * 光影包能知道手里拿的是什么（拿着火把照亮四周就靠它）。Angelica 每一帧都去查手里物品的登记名，有的模组会给出没登记过的
 * 物品，查出来是空的，它没有防备，整个游戏就崩了，和用哪个光影包无关。这里把每帧要做的这些小查询各自包一层，出错的那一项沿用上一次的结果。
 */
public final class Steady {
    private static Field notifier, listeners;
    private static boolean told;
    private WorldRenderingPipeline done;

    static void install() throws Exception {
        notifier = Fast.open(DeferredWorldRenderingPipeline.class, "updateNotifier");
        listeners = Fast.open(FrameUpdateNotifier.class, "listeners");
        FMLCommonHandler.instance().bus().register(new Steady());
    }

    @SubscribeEvent
    @SuppressWarnings("unchecked")
    public void frame(TickEvent.RenderTickEvent event) throws IllegalAccessException {
        if (event.phase != TickEvent.Phase.START || !Iris.enabled) return;
        final WorldRenderingPipeline now = Iris.getPipelineManager().getPipelineNullable();
        if (now == done) return;
        done = now;
        if (now instanceof DeferredWorldRenderingPipeline) ((List<Runnable>) listeners.get(notifier.get(now))).replaceAll(Steady::wrap);
    }

    private static Runnable wrap(Runnable real) {
        return () -> {
            try {
                real.run();
            } catch (RuntimeException e) {
                if (!told) LumenFix.LOG.warn("光影要的一项数据没查到，先沿用上一次的（多半是手里的物品没有登记名字）", e);
                told = true;
            }
        };
    }
}

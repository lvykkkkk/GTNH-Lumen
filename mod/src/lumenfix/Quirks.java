package lumenfix;

import com.gtnewhorizons.angelica.glsm.GLSMBlend;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.WorldRenderingPipeline;
import net.minecraftforge.client.event.EntityViewRenderEvent;
import net.minecraftforge.client.event.RenderBlockOverlayEvent;

/** 开着光影时的两处小毛病，换哪个光影包都有。 */
public final class Quirks {
    /** 光影包可以声明不要原版那层“水下贴图”（灰蒙蒙的格子），Angelica 读了这个设置却没有照做。这里照做。 */
    @SubscribeEvent
    public void overlay(RenderBlockOverlayEvent event) {
        if (event.overlayType != RenderBlockOverlayEvent.OverlayType.WATER) return;
        final WorldRenderingPipeline now = Iris.getPipelineManager().getPipelineNullable();
        if (now != null && !now.shouldRenderUnderwaterOverlay()) event.setCanceled(true);
    }

    /**
     * 画完天空，混合方式还停在“叠加发光”。原版接着画云会改回来；光影自己画云，就少了这一步。
     * 有些物品（格雷的凝聚态单元）开了混合却不说怎么混，结果变成一团白。天空画完后会设置一次雾，趁这时改回来。
     */
    @SubscribeEvent
    public void fog(EntityViewRenderEvent.RenderFogEvent event) {
        if (event.fogMode == 0 && Iris.getPipelineManager().getPipelineNullable() instanceof DeferredWorldRenderingPipeline) GLSMBlend.tryBlendFuncSeparate(770, 771, 1, 0);
    }
}

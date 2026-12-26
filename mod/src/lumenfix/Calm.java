package lumenfix;

import com.gtnewhorizons.angelica.client.rendering.AngelicaFogService;
import com.gtnewhorizons.angelica.compat.mojang.Camera;
import com.gtnewhorizons.angelica.rendering.celeritas.CeleritasWorldRenderer;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.ShadowRenderer;
import net.coderbot.iris.shaderpack.ShadowCullState;
import net.minecraft.client.Minecraft;
import net.minecraft.entity.Entity;
import org.embeddedt.embeddium.impl.render.chunk.RenderSectionManager;
import org.embeddedt.embeddium.impl.render.chunk.lists.RenderListManager;
import org.embeddedt.embeddium.impl.render.terrain.SimpleWorldRenderer;
import org.joml.Math;
import org.joml.Vector3d;

import java.lang.reflect.Field;

/**
 * 转头、走动时少重画影子图。
 *
 * 影子图是按 2 格一档对齐的，没跨档时旧图照样能用；光影包又把影子范围设成“只看距离”，和朝向无关。
 * 可是 Angelica 只要镜头动了一点点，就让影子的区块列表也作废，整张图每帧重画。
 * 这里抢在它前面登记镜头状态：主画面照常更新，影子只在跨档时才重来。拆放方块、太阳移动引起的重画不受影响。
 * 算出来的镜头状态要是和它的对不上，它会照老办法全部重来，不会出错，只是没省到。
 */
final class Calm {
    private static float step = 2.0f;               // 影子图按几格对齐，从光影包的设置里读
    private static Field drawing, renderer, culling, lastState, sections, mainList, shadowList, interval;
    private static int cellX, cellY, cellZ;

    private Calm() { }

    static void install() throws Exception {
        drawing = Fast.open(DeferredWorldRenderingPipeline.class, "isRenderingShadow");
        renderer = Fast.open(DeferredWorldRenderingPipeline.class, "shadowRenderer");
        culling = Fast.open(ShadowRenderer.class, "packCullingState");
        interval = Fast.open(ShadowRenderer.class, "intervalSize");
        lastState = Fast.open(SimpleWorldRenderer.class, "lastCameraState");
        sections = Fast.open(SimpleWorldRenderer.class, "renderSectionManager");
        mainList = Fast.open(RenderSectionManager.class, "renderListManager");
        shadowList = Fast.open(RenderSectionManager.class, "shadowRenderListManager");
    }

    /** 光影包刚加载好。 */
    static void prepare(Object pipeline) throws IllegalAccessException {
        final Object shadows = drawing == null ? null : Thrift.unwrap(renderer.get(pipeline));
        if (shadows != null) {
            culling.set(shadows, ShadowCullState.DISTANCE);
            step = interval.getFloat(shadows);
        }
        cellX = Integer.MIN_VALUE;
    }

    /** 每次换程序都会来问一下；只在马上要画影子的那一刻做事。 */
    static void beforeShadows(Object pipeline) throws IllegalAccessException {
        if (drawing == null || ShadowRenderer.ACTIVE || !drawing.getBoolean(pipeline)) return;
        final CeleritasWorldRenderer world = CeleritasWorldRenderer.getInstanceOrNull();
        final Entity eye = Minecraft.func_71410_x().field_71451_h;
        final Object last = world == null || eye == null ? null : lastState.get(world);
        if (last == null) return;
        final float t = Camera.INSTANCE.getPartialTicks();
        final Object now = new SimpleWorldRenderer.CameraState(
            Math.lerp(eye.field_70142_S, eye.field_70165_t, t), Math.lerp(eye.field_70137_T, eye.field_70163_u, t) + eye.func_70047_e(), Math.lerp(eye.field_70136_U, eye.field_70161_v, t),
            eye.field_70125_A, eye.field_70177_z, AngelicaFogService.INSTANCE.getFogCutoff());
        if (now.equals(last)) return;
        final Object manager = sections.get(world), shadows = manager == null ? null : shadowList.get(manager);
        if (shadows == null || step <= 0.0f) return;
        final Vector3d p = Camera.INSTANCE.getEntityPos();
        final int x = cell(p.x), y = cell(p.y), z = cell(p.z);
        if (x != cellX || y != cellY || z != cellZ) {
            cellX = x;
            cellY = y;
            cellZ = z;
            ((RenderListManager) shadows).setNeedsUpdate(true);
        }
        ((RenderListManager) mainList.get(manager)).setNeedsUpdate(true);
        lastState.set(world, now);
    }

    /** 画影子用的区块名单，还没有就是空的。 */
    static RenderListManager shadows() throws IllegalAccessException {
        final CeleritasWorldRenderer world = sections == null || shadowList == null ? null : CeleritasWorldRenderer.getInstanceOrNull();
        final Object manager = world == null ? null : sections.get(world);
        return manager == null ? null : (RenderListManager) shadowList.get(manager);
    }

    private static int cell(double at) { return (int) java.lang.Math.floor((float) at / step); }
}

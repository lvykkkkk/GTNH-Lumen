package lumenfix;

import com.gtnewhorizons.angelica.glsm.RenderSystem;
import com.gtnewhorizons.angelica.glsm.backend.BackendManager;
import com.gtnewhorizons.angelica.glsm.hooks.GLSMHooks;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gbuffer_overrides.matching.ProgramTable;
import net.coderbot.iris.gbuffer_overrides.matching.RenderCondition;
import net.coderbot.iris.gbuffer_overrides.matching.InputAvailability;
import net.coderbot.iris.gl.framebuffer.GlFramebuffer;
import net.coderbot.iris.gl.framebuffer.ParityFramebuffer;
import net.coderbot.iris.pipeline.ClearPass;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.WorldRenderingPipeline;
import net.coderbot.iris.rendertarget.RenderTargets;

import java.lang.reflect.Field;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import com.google.common.collect.ImmutableList;

/**
 * 省处理器时间，只在用 GTNH-Lumen 的时候做：
 * 1. 画到同一组图的程序共用一个画布。Angelica 给每套程序各建一个，画门、箱子、机器时来回换，一帧要多花零点几毫秒。
 * 2. Angelica 每换一次程序都加一道显存屏障，一帧上百道。画东西的时候用不着，只在后面的全屏处理里加。
 * 3. 每张图有两份，Angelica 每帧都清两份；不往那份上画东西的，不用清。
 * 4. 门这类方块，Angelica 会切到地形的程序去画，画完再切回来；GTNH-Lumen 里两套程序都能画，就不切了。
 * 5. 全屏处理的每个阶段都排着九十多个空步骤，去掉。
 */
@SuppressWarnings("unchecked")
final class Fast {
    /** 图像写入、贴图读取、存储缓冲：和 Angelica 自己加的一样。 */
    private static final int BARRIER = 0x20 | 0x8 | 0x2000;
    private static Field table, before, after, shadow, attachments, barrierOn, clears, targets;
    private static Object cleared;               // 已经精简过的清除列表
    private static WorldRenderingPipeline seen;
    private static boolean quiet, compute;

    private Fast() { }

    static void install() throws Exception {
        final Class<?> pass = DeferredWorldRenderingPipeline.Pass.class;
        table = open(DeferredWorldRenderingPipeline.class, "table");
        before = open(pass, "framebufferBeforeTranslucents");
        after = open(pass, "framebufferAfterTranslucents");
        shadow = open(pass, "shadowViewport");
        attachments = open(GlFramebuffer.class, "attachments");
        barrierOn = open(RenderSystem.class, "supportsCompute");
        clears = open(DeferredWorldRenderingPipeline.class, "clearPasses");
        targets = open(DeferredWorldRenderingPipeline.class, "renderTargets");
        GLSMHooks.PROGRAM_CHANGE.addListener((byte) 120, event -> {
            if (!Iris.enabled) return;
            final WorldRenderingPipeline now = Iris.getPipelineManager().getPipelineNullable();
            if (now != seen) changed(now);
            if (quiet && event.postBind && event.newProgram != 0) calm(now);
            if (!quiet || !event.postBind || event.newProgram == 0 || ((DeferredWorldRenderingPipeline) now).isRenderingLevelGeometry()) return;
            if (compute) BackendManager.RENDER_BACKEND.memoryBarrier(BARRIER);
            fewerClears(now);
        });
    }

    static Field open(Class<?> c, String name) throws NoSuchFieldException {
        final Field f = c.getDeclaredField(name);
        f.setAccessible(true);
        return f;
    }

    private static void changed(WorldRenderingPipeline now) {
        seen = now;
        final boolean mine = now instanceof DeferredWorldRenderingPipeline && String.valueOf(Iris.getCurrentPackName()).startsWith("GTNH-Lumen");
        attempt("屏障", () -> {
            if (quiet == mine) return;
            if (mine) compute = barrierOn.getBoolean(null);            // 记下显卡本来支不支持，换别的光影时原样还回去
            barrierOn.setBoolean(null, !mine && compute);
            quiet = mine;
        });
        if (!mine) {
            Thrift.forget();
            Later.forget();
            return;
        }
        attempt("画布", () -> share(now));
        attempt("空步骤", () -> noEmptySteps(now));
        attempt("影子", () -> Calm.prepare(now));
        attempt("影子图少画几次", () -> Thrift.prepare(now));
        attempt("半透明部分单独画", () -> Later.prepare(now));
    }

    private interface Work { void run() throws Exception; }

    /** 各管各的，哪一项做不成就只少那一项。 */
    private static void attempt(String what, Work work) {
        try {
            work.run();
        } catch (Throwable t) {
            LumenFix.LOG.warn("这一项没省成，不影响游戏：" + what, t);
        }
    }

    private static void noEmptySteps(Object pipeline) throws Exception {
        int gone = 0;
        for (String name : new String[]{"beginRenderer", "prepareRenderer", "deferredRenderer", "compositeRenderer", "shadowCompositeRenderer"}) {
            final Object stage = Later.unwrap(open(DeferredWorldRenderingPipeline.class, name).get(pipeline));
            if (stage == null) continue;
            final Field steps = open(stage.getClass(), "passes");
            final ImmutableList.Builder<Object> kept = ImmutableList.builder();
            final List<Object> all = (List<Object>) steps.get(stage);
            for (Object step : all) if (!empty(step)) kept.add(step);
            final List<Object> left = kept.build();
            gone += all.size() - left.size();
            steps.set(stage, left);
        }
        LumenFix.LOG.info("去掉 " + gone + " 个空步骤");
    }

    /** 只有计算着色器的步骤，而且一个计算着色器也没有。 */
    private static boolean empty(Object step) throws Exception {
        if (!step.getClass().getSimpleName().equals("ComputeOnlyPass")) return false;
        final Object[] computes = (Object[]) open(step.getClass().getSuperclass(), "computes").get(step);
        for (Object c : computes) if (c != null) return false;
        return true;
    }

    private static boolean tired;

    private static void calm(WorldRenderingPipeline pipeline) {
        if (tired) return;
        try {
            Calm.beforeShadows(pipeline);
        } catch (Throwable t) {
            tired = true;
            LumenFix.LOG.warn("影子图照老办法重画，不影响游戏", t);
        }
    }

    private static void share(WorldRenderingPipeline pipeline) throws Exception {
        final Map<String, Object> same = new HashMap<>();
        final int[] count = {0};
        cleared = null;
        ((ProgramTable<?>) table.get(pipeline)).forEach(pass -> {
            try {
                if (pass == null || shadow.getBoolean(pass)) return;
                for (Field f : new Field[]{before, after}) {
                    final Object mine = f.get(pass), first = same.putIfAbsent(key(mine), mine);
                    if (first != null && first != mine) {
                        f.set(pass, first);
                        count[0]++;
                    }
                }
            } catch (IllegalAccessException e) {
                throw new IllegalStateException(e);
            }
        });
        // 门是单独画的方块，Angelica 按“地形”给它换程序；换成和其他单独画的方块同一套，一扇门省两次切换
        final List<Object> rows = (List<Object>) open(ProgramTable.class, "table").get(table.get(pipeline));
        final int wide = InputAvailability.NUM_VALUES, door = RenderCondition.TERRAIN_OPAQUE.ordinal() * wide, block = RenderCondition.BLOCK_ENTITIES.ordinal() * wide;
        for (int i = 0; i < wide; i++) rows.set(door + i, rows.get(block + i));
        LumenFix.LOG.info("共用画布：" + count[0] + " 个并成 " + same.size() + " 个");
    }

    /** 窗口大小一变，Angelica 会重建清除列表，所以每次都看一眼。 */
    private static void fewerClears(Object pipeline) {
        try {
            final Object all = clears.get(pipeline);
            if (all == cleared) return;
            final Set<Integer> drawn = new HashSet<>();                    // 光照之前会往上画东西的图
            ((ProgramTable<?>) table.get(pipeline)).forEach(pass -> {
                try {
                    if (pass == null || shadow.getBoolean(pass)) return;
                    final Object one = before.get(pass), odd = one instanceof ParityFramebuffer ? ((ParityFramebuffer) one).getOdd() : null;
                    drawn.addAll(textures(one));
                    if (odd != null) drawn.addAll(textures(odd));
                } catch (IllegalAccessException e) {
                    throw new IllegalStateException(e);
                }
            });
            final ImmutableList.Builder<ClearPass> need = ImmutableList.builder();
            for (ClearPass c : (List<ClearPass>) all) {
                if (java.util.Collections.disjoint(textures(c.getFramebuffer()), drawn)) ((RenderTargets) targets.get(pipeline)).destroyFramebuffer(c.getFramebuffer());
                else need.add(c);
            }
            cleared = need.build();
            clears.set(pipeline, cleared);
        } catch (Throwable t) {
            LumenFix.LOG.warn("没能精简清除，不影响游戏", t);
        }
    }

    private static java.util.Collection<Integer> textures(Object framebuffer) throws IllegalAccessException {
        return ((Map<Integer, Integer>) attachments.get(framebuffer)).values();
    }

    /** 画到哪几张图上。两个画布这一项一样，就可以互相代替。 */
    private static String key(Object framebuffer) throws IllegalAccessException {
        final Object odd = framebuffer instanceof ParityFramebuffer ? ((ParityFramebuffer) framebuffer).getOdd() : null;
        return attachments.get(framebuffer) + (odd == null ? "" : "/" + attachments.get(odd));
    }
}

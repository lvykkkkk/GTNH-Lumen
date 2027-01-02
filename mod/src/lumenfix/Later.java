package lumenfix;

import com.google.common.collect.ImmutableSet;
import com.gtnewhorizons.angelica.glsm.GLSMAttribStack;
import com.gtnewhorizons.angelica.glsm.GLSMBlend;
import com.gtnewhorizons.angelica.glsm.GLSMCurrentAttribs;
import com.gtnewhorizons.angelica.glsm.GLSMDepthStencilAlpha;
import com.gtnewhorizons.angelica.glsm.GLSMFramebuffer;
import com.gtnewhorizons.angelica.glsm.GLSMMatrices;
import com.gtnewhorizons.angelica.glsm.GLSMPrograms;
import com.gtnewhorizons.angelica.glsm.GLSMTextures;
import com.gtnewhorizons.angelica.glsm.RenderSystem;
import com.gtnewhorizons.angelica.glsm.StateSet;
import com.gtnewhorizons.angelica.glsm.backend.BackendManager;
import com.gtnewhorizons.angelica.glsm.hooks.GLSMHooks;
import com.gtnewhorizons.angelica.rendering.tesr.TesrAttribution;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gl.blending.BlendModeOverride;
import net.coderbot.iris.gl.framebuffer.GlFramebuffer;
import net.coderbot.iris.gl.program.Program;
import net.coderbot.iris.layer.GbufferPrograms;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.ShadowRenderer;
import net.coderbot.iris.pipeline.WorldRenderingPhase;
import net.coderbot.iris.postprocess.CompositeRenderer;
import net.coderbot.iris.rendertarget.RenderTarget;
import net.coderbot.iris.rendertarget.RenderTargets;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.RenderHelper;
import net.minecraft.client.renderer.tileentity.TileEntityRendererDispatcher;
import net.minecraft.client.renderer.tileentity.TileEntitySpecialRenderer;
import net.minecraft.tileentity.TileEntity;
import net.minecraft.world.World;

import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 机器用自带着色器画的半透明东西（神之锻炉的光晕和光束、黑洞……），只在用 GTNH-Lumen 时管。
 *
 * 光影在算光照之前，画布上存的是材质、天空还是黑的。这时把半透明的颜色混上去，混到的不是最后看到的画面，结果就是一块黑。
 * 做法：
 * 1. 一发现哪种机器这样画，就把这种机器推迟到其他实心的东西都画完之后、算光照之前再画，前后遮挡才对。
 * 2. 半透明的部分画到单独一张图上（colortex11，带透明度），光影算完光照再叠上去，见 light.fsh。
 * 画面里没有这种机器时，那张图不清空也不叠加，一点时间都不花：有没有东西由 extraLayer 告诉光影。
 */
final class Later {
    private static final int LAYER = 11, FRAMEBUFFER = 0x8D40, NEVER = 0x200;
    private static Field before, fullScreen, stage, targets, current;
    private static DeferredWorldRenderingPipeline now;
    private static GlFramebuffer layer;
    private static final List<TileEntity> waiting = new ArrayList<>();
    private static float part;
    private static boolean replaying, veils, foreign, covered, loose, tired;
    private static int back, func = 0x203, texture, light, asks;
    private static boolean painted, told;                                       // 这一帧那张图上有没有东西，光影现在以为有没有

    private Later() { }

    static void install() throws Exception {
        before = Fast.open(DeferredWorldRenderingPipeline.class, "isBeforeTranslucent");
        fullScreen = Fast.open(DeferredWorldRenderingPipeline.class, "isRenderingFullScreenPass");
        targets = Fast.open(DeferredWorldRenderingPipeline.class, "renderTargets");
        current = Fast.open(DeferredWorldRenderingPipeline.class, "current");
        stage = Fast.open(DeferredWorldRenderingPipeline.class, "deferredRenderer");
        GLSMHooks.VANILLA_BLEND_CHANGE.addListener(event -> { if (foreign) update(); });
    }

    static Object unwrap(Object renderer) { return renderer instanceof Stage ? ((Stage) renderer).real : renderer; }

    /** 换了别的光影。 */
    static void forget() {
        now = null;
        layer = null;
        light = 0;
        told = false;
        waiting.clear();
    }

    /** 光影包刚加载好，或者换了维度。 */
    static void prepare(Object pipeline) throws Exception {
        forget();
        if (stage == null) return;
        final RenderTargets all = (RenderTargets) targets.get(pipeline);
        final RenderTarget t = all.get(LAYER);
        if (t == null || t.getWidth() < 64) return;                             // 旧版光影没有这张图
        final Object real = stage.get(pipeline);
        if (!(real instanceof Stage)) {
            final Field unsafe = Fast.open(Class.forName("sun.misc.Unsafe"), "theUnsafe");
            final Stage s = (Stage) unsafe.getType().getMethod("allocateInstance", Class.class).invoke(unsafe.get(null), Stage.class);
            for (Field f : CompositeRenderer.class.getDeclaredFields()) {
                if (Modifier.isStatic(f.getModifiers())) continue;
                f.setAccessible(true);
                f.set(s, f.get(real));
            }
            s.real = (CompositeRenderer) real;
            stage.set(pipeline, s);
        }
        layer = all.createGbufferFramebuffer(ImmutableSet.of(), new int[]{LAYER});
        texture = t.getMainTexture();
        final Field program = Fast.open(Class.forName(CompositeRenderer.class.getName() + "$Pass"), "program");
        for (Object step : (List<?>) Fast.open(CompositeRenderer.class, "passes").get(unwrap(stage.get(pipeline)))) {
            final Program p = (Program) program.get(step);
            final int at = p == null ? -1 : BackendManager.RENDER_BACKEND.getUniformLocation(p.getProgramId(), "extraLayer");
            if (at < 0) continue;
            light = p.getProgramId();
            asks = at;
        }
        if (light == 0) LumenFix.LOG.warn("光影里没有叠加半透明的那一步，这些机器的半透明部分不会显示");
        now = (DeferredWorldRenderingPipeline) pipeline;
    }

    private static void tell(boolean on) {
        if (told == on || light == 0) return;
        told = on;
        GLSMPrograms.glUseProgram(light);
        GLSMPrograms.glUniform1i(asks, on ? 1 : 0);
    }

    /** 正好在“实心的画完了、马上算光照”的时候插进来。 */
    static final class Stage extends CompositeRenderer {
        private CompositeRenderer real;

        /** 不会真的走到这里：对象是直接分配出来的，所有事都转交给原来那个。 */
        private Stage() { super(null, null, null, null, null, null, null, null); }

        @Override
        public void renderAll() {
            painted = false;
            replay();
            tell(painted);
            real.renderAll();
        }

        @Override
        public void recalculateSizes() { real.recalculateSizes(); }

        @Override
        public void destroy() { real.destroy(); }
    }

    /** 套在原来的绘制程序外面：该推迟时记下来，其他时候照常画。 */
    private static final class Wait extends TileEntitySpecialRenderer {
        private final TileEntitySpecialRenderer real;

        private Wait(TileEntitySpecialRenderer real) { this.real = real; }

        @Override
        public void func_147500_a(TileEntity t, double x, double y, double z, float partial) {
            if (postponable()) {
                part = partial;
                waiting.add(t);
            } else real.func_147500_a(t, x, y, z, partial);
        }

        @Override
        public void func_147497_a(TileEntityRendererDispatcher d) {
            super.func_147497_a(d);
            real.func_147497_a(d);
        }

        @Override
        public void func_147496_a(World w) { real.func_147496_a(w); }
    }

    private static boolean postponable() {
        try {
            return !replaying && !tired && now != null && !ShadowRenderer.ACTIVE && Iris.enabled && Iris.getPipelineManager().getPipelineNullable() == now
                && now.isRenderingLevelGeometry() && now.getPhase() == WorldRenderingPhase.BLOCK_ENTITIES && before.getBoolean(now);
        } catch (IllegalAccessException e) {
            return false;
        }
    }

    /** 模组自带的着色器接手了（true）或者画完了（false）。 */
    static void foreign(boolean on) {
        foreign = on;
        update();
        if (on || !loose) return;
        loose = false;
        try {
            current.set(now, null);                                             // 让管线下次重新设好自己的状态
        } catch (IllegalAccessException e) {
            throw new IllegalStateException(e);
        }
    }

    /**
     * 模组自带着色器画的时候，混合开着还是关着，决定这一笔算半透明还是实心。有的机器用同一个着色器先画实心的、再画半透明的，中途才开混合。
     * 推迟的机器一共画两遍：第一遍只留实心的，第二遍只留半透明的，画到单独一层。几台机器叠在一起时前后才不会错。
     */
    private static void update() {
        final boolean blend = foreign && layer != null && !tired && GLSMBlend.isEffectiveBlendEnabled();
        if (!replaying) {
            if (blend && postponable()) remember();
            return;
        }
        if (foreign && !loose) {
            loose = true;
            BlendModeOverride.restore();                                        // 光影给自己的程序锁着混合方式，模组的设置要先放开才算数
        }
        final boolean into = blend && veils;
        if (into != covered) {
            covered = into;
            if (into) {
                if (!painted) RenderSystem.clearTexImage(texture, 0xDE1, 0, 0x1908, 0x1401);     // 这一帧头一次用，先清空
                painted = true;
                back = GLSMFramebuffer.getDrawFramebuffer();
                layer.bind();
            } else GLSMFramebuffer.glBindFramebuffer(FRAMEBUFFER, back);
            GLSMBlend.setLayerBlending(into);                                  // 透明度也要叠对：叠加发光的只加亮，不挡住后面
        }
        show(blend == veils);
    }

    /** 这一遍不该画的：颜色和深度都不写。 */
    private static void show(boolean on) {
        GLSMBlend.glColorMask(on, on, on, on);
        final int f = GLSMDepthStencilAlpha.getDepthState().getFunc();
        if (f != NEVER) func = f;
        if (on == (f == NEVER)) GLSMDepthStencilAlpha.glDepthFunc(on ? func : NEVER);
    }

    private static void remember() {
        final Class<?> who = TesrAttribution.currentRenderable;
        final TileEntityRendererDispatcher d = TileEntityRendererDispatcher.field_147556_a;
        final Map<Class<?>, TileEntitySpecialRenderer> all = d.field_147559_m;
        final TileEntitySpecialRenderer real = who == null ? null : all.get(who);
        if (real == null || real instanceof Wait) return;
        final Wait w = new Wait(real);
        w.func_147497_a(d);
        all.put(who, w);
        LumenFix.LOG.info("半透明的部分以后单独画：" + who.getName());
    }

    private static void replay() {
        if (waiting.isEmpty()) return;
        final List<TileEntity> all = new ArrayList<>(waiting);
        waiting.clear();
        final DeferredWorldRenderingPipeline p = now;
        if (p == null || tired) return;
        final WorldRenderingPhase phase = p.getPhase();
        final int depth = GLSMAttribStack.pushState(StateSet.BLOCK_ENTITY_PASS);
        GLSMMatrices.glMatrixMode(0x1700);
        GLSMMatrices.glPushMatrix();
        replaying = true;
        try {
            before.setBoolean(p, true);
            fullScreen.setBoolean(p, false);
            GLSMDepthStencilAlpha.glDepthMask(true);
            GLSMDepthStencilAlpha.enableAlphaTest();
            GLSMTextures.glActiveTexture(0x84C0);
            GLSMTextures.enableTexture();
            GLSMCurrentAttribs.glColor4f(1f, 1f, 1f, 1f);
            GLSMBlend.disableBlend();
            RenderHelper.func_74519_b();
            Minecraft.func_71410_x().field_71460_t.func_78463_b(part);
            GbufferPrograms.beginBlockEntities();
            try {
                for (int i = 0; i < 2; i++) {
                    veils = i == 1;
                    show(!veils);
                    for (TileEntity t : all) if (!t.func_145837_r()) TileEntityRendererDispatcher.field_147556_a.func_147544_a(t, part);
                }
            } finally {
                GbufferPrograms.endBlockEntities();
            }
        } catch (Throwable e) {
            tired = true;
            LumenFix.LOG.warn("推迟绘制停用，这些机器照老办法画，不影响游戏", e);
        } finally {
            foreign(false);
            replaying = veils = false;
            show(true);
            GLSMMatrices.glMatrixMode(0x1700);
            GLSMMatrices.glPopMatrix();
            p.setPhase(phase);
            p.beginPass(null);
            try {
                before.setBoolean(p, false);
                fullScreen.setBoolean(p, true);
            } catch (IllegalAccessException e) {
                throw new IllegalStateException(e);
            }
            GLSMAttribStack.popStateTo(depth);
        }
    }
}

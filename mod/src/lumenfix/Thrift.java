package lumenfix;

import com.gtnewhorizons.angelica.compat.mojang.Camera;
import com.gtnewhorizons.angelica.glsm.GLSMDepthStencilAlpha;
import com.gtnewhorizons.angelica.glsm.GLSMFramebuffer;
import com.gtnewhorizons.angelica.glsm.GLSMRasterizer;
import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gl.framebuffer.GlFramebuffer;
import com.gtnewhorizons.angelica.glsm.texture.DepthBufferFormat;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.ShadowRenderer;
import net.coderbot.iris.rendertarget.DepthTexture;
import net.coderbot.iris.shadows.ShadowRenderTargets;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.EntityRenderer;
import org.joml.Vector3d;

import java.lang.reflect.Field;
import java.util.List;

/**
 * 影子图不必每一帧都重画。
 *
 * Angelica 会把没变过的地形影子存一份，可是每帧都要整张拷回来、再把人和机器画上去，4096 的图光拷贝就要将近 1 毫秒；
 * 它还连着拷一张颜色图，GTNH-Lumen 根本没用到。这里做三件事：
 * 1. 离上次画不到 16 毫秒就沿用，也就是每秒更新六十来次，生物走动时影子看不出区别。走过一档（2 格）时照常马上画，影子不会错位。
 * 2. 不拷、也不建那张用不到的颜色图，省时间也省 128 MB 显存里的一半。
 * 3. 画影子时只写深度，不写颜色。
 */
final class Thrift extends ShadowRenderer {
    private static final long REST = 15_500_000L;
    private static final int DEPTH = 0x100;
    private static Field renderer, targets, source, interval;
    private static Thrift now;
    private static boolean everyFrame;                                         // 只给测试用：打开就和原来一样每帧都画

    private Object pipeline;
    private ShadowRenderer real;
    private ShadowRenderTargets maps;
    private GlFramebuffer depth, spare;
    private float step;
    private long drawn;                         // 上次画完的时刻，0 是还没画过
    private int x, y, z;
    private boolean resting;

    /** 不会真的走到这里：对象是直接分配出来的，所有事都转交给原来那个。 */
    private Thrift() { super(null, null, null, null, null); }

    static void install() throws Exception {
        renderer = Fast.open(DeferredWorldRenderingPipeline.class, "shadowRenderer");
        targets = Fast.open(ShadowRenderer.class, "targets");
        interval = Fast.open(ShadowRenderer.class, "intervalSize");
        source = Fast.open(ShadowRenderTargets.class, "depthSourceFb");
        FMLCommonHandler.instance().bus().register(new Clock());
    }

    static ShadowRenderer unwrap(Object shadows) { return shadows instanceof Thrift ? ((Thrift) shadows).real : (ShadowRenderer) shadows; }

    /** 换了别的光影。 */
    static void forget() { now = null; }

    /** 光影包刚加载好，或者换了维度。 */
    static void prepare(Object pipeline) throws Exception {
        now = null;
        if (renderer == null) return;
        final Object shadows = renderer.get(pipeline);
        if (shadows == null) return;
        if (shadows instanceof Thrift) {
            now = (Thrift) shadows;
            now.drawn = 0;
            return;
        }
        final Field unsafe = Fast.open(Class.forName("sun.misc.Unsafe"), "theUnsafe");
        final Thrift t = (Thrift) unsafe.getType().getMethod("allocateInstance", Class.class).invoke(unsafe.get(null), Thrift.class);
        t.pipeline = pipeline;
        t.real = (ShadowRenderer) shadows;
        t.maps = (ShadowRenderTargets) targets.get(shadows);
        t.step = interval.getFloat(shadows);
        t.depth = (GlFramebuffer) source.get(t.maps);
        if (t.step <= 0.0f) return;
        t.fewerCopies();
        renderer.set(pipeline, t);
        now = t;
    }

    /** 颜色图用不到：影子只写深度，存档时也不拷它。 */
    @SuppressWarnings("unchecked")
    private void fewerCopies() throws Exception {
        final List<GlFramebuffer> owned = (List<GlFramebuffer>) Fast.open(ShadowRenderTargets.class, "ownedFramebuffers").get(maps);
        for (GlFramebuffer f : owned) f.noDrawBuffers();
        final DepthTexture dot = new DepthTexture(1, 1, DepthBufferFormat.DEPTH);
        spare = new GlFramebuffer();
        spare.addDepthAttachment(dot.getTextureId());
        spare.noDrawBuffers();
        owned.add(spare);                                                       // 换光影时它会跟着一起删
        final Field cache = Fast.open(ShadowRenderTargets.class, "terrainColorCache");
        if (cache.get(maps) != null) return;
        final int n = maps.getRenderTargetCount();
        final int[] ids = new int[n];
        final GlFramebuffer[] from = new GlFramebuffer[n], to = new GlFramebuffer[n];
        for (int i = 0; i < n; i++) {
            if (maps.get(i) == null) continue;
            ids[i] = i == 0 ? dot.getTextureId() : com.gtnewhorizons.angelica.glsm.GLSMTextures.glGenTextures();   // 删光影时会按这个号删
            from[i] = to[i] = spare;                                            // 两边都没有颜色，拷贝等于什么也不做
        }
        cache.set(maps, ids);
        Fast.open(ShadowRenderTargets.class, "terrainColorSrcFb").set(maps, from);
        Fast.open(ShadowRenderTargets.class, "terrainColorCacheFb").set(maps, to);
    }

    /** 每一帧开始的时候，先决定这一帧歇不歇。歇的话，清空影子图那一下也得躲开。 */
    public static final class Clock {
        @SubscribeEvent
        public void frame(TickEvent.RenderTickEvent event) throws IllegalAccessException {
            final Thrift t = now;
            if (t == null || event.phase != TickEvent.Phase.START || Iris.getPipelineManager().getPipelineNullable() != t.pipeline) return;
            t.resting = !everyFrame && t.drawn != 0 && System.nanoTime() - t.drawn < REST;
            source.set(t.maps, t.resting ? t.spare : t.depth);
        }
    }

    @Override
    public void renderShadows(EntityRenderer levelRenderer, Camera camera) {
        final Vector3d p = camera.getEntityPos();
        final int a = cell(p.x), b = cell(p.y), c = cell(p.z);
        if (resting && a == x && b == y && c == z && maps.isTerrainSnapshotValid()) {
            // 和画完影子以后的状态保持一样
            final Minecraft mc = Minecraft.func_71410_x();
            GLSMRasterizer.enableCull();
            GLSMDepthStencilAlpha.glDepthFunc(0x203);
            mc.func_147110_a().func_147610_a(false);
            GLSMRasterizer.glViewport(0, 0, mc.field_71443_c, mc.field_71440_d);
            mc.field_71424_I.func_76318_c("culling");
            return;
        }
        if (resting) {                                                          // 刚好走过一档，还是得画，把刚才躲开的那一下补上
            resting = false;
            try {
                source.set(maps, depth);
            } catch (IllegalAccessException e) {
                throw new IllegalStateException(e);
            }
            depth.bind();
            GLSMFramebuffer.glClear(DEPTH);
        }
        real.renderShadows(levelRenderer, camera);
        drawn = System.nanoTime();
        x = a;
        y = b;
        z = c;
    }

    private int cell(double at) { return (int) Math.floor((float) at / step); }

    @Override
    public void setUsesImages(boolean usesImages) { real.setUsesImages(usesImages); }

    @Override
    public boolean shadowTerrainAlwaysRelays() { return real.shadowTerrainAlwaysRelays(); }

    @Override
    public void setPlayerReflectionCaptureEnabled(boolean on) { real.setPlayerReflectionCaptureEnabled(on); }

    @Override
    public void addDebugText(List<String> messages) { real.addDebugText(messages); }
}

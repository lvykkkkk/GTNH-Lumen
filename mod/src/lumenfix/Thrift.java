package lumenfix;

import com.gtnewhorizons.angelica.compat.mojang.Camera;
import com.gtnewhorizons.angelica.glsm.GLSMDepthStencilAlpha;
import com.gtnewhorizons.angelica.glsm.GLSMFramebuffer;
import com.gtnewhorizons.angelica.glsm.GLSMRasterizer;
import com.gtnewhorizons.angelica.glsm.backend.BackendManager;
import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gl.framebuffer.GlFramebuffer;
import net.coderbot.iris.gl.texture.DepthCopyStrategy;
import com.gtnewhorizons.angelica.glsm.texture.DepthBufferFormat;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.ShadowRenderer;
import net.coderbot.iris.rendertarget.DepthTexture;
import net.coderbot.iris.shadows.ShadowRenderTargets;
import net.coderbot.iris.uniforms.CelestialUniforms;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.EntityRenderer;
import org.embeddedt.embeddium.impl.render.chunk.lists.RenderListManager;
import org.joml.Vector3d;
import org.joml.Vector4f;

import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.List;

/**
 * 影子图不必每一帧都重画。
 *
 * Angelica 会把没变过的地形影子存一份，可是每帧都要整张拷回来、再把人和机器画上去，4096 的图光拷贝就要将近 1 毫秒；
 * 它还连着拷一张颜色图，GTNH-Lumen 根本没用到。这里做四件事：
 * 1. 离上次画不到 16 毫秒就沿用，也就是每秒更新六十来次，生物走动时影子看不出区别。走过一档（2 格）时照常马上画，影子不会错位。
 * 2. 不拷、也不建那张用不到的颜色图，省时间也省 128 MB 显存里的一半。
 * 3. 画影子时只写深度，不写颜色。
 * 4. 地形的影子少整张重画。太阳每一刻都在走，Angelica 隔两刻就当影子过时了，每次还隔一帧连画两遍，一秒二三十遍，一遍两三毫秒，
 *    每隔几帧就卡一下。连画的第二遍和第一遍几乎一样，这里不要它，均匀地隔 90 毫秒画一遍：树影晃得和原来一样连贯。
 *    花草树叶不摆的时候，影子真的挪了一点点才画，见 plan。查影子时用的也是上次画的那个角度（Angelica 本来就这样），不会错位。
 */
final class Thrift extends ShadowRenderer {
    private static final long REST = 15_500_000L;
    private static final int DEPTH = 0x100;
    /** 一格高的东西，影子尖挪了这么多格才重画：十格高的是 0.02 格，不到影子虚边的一成。太阳高的时候够走七八刻，贴着地平线时每刻都不止。 */
    private static final float SLIDE = 0.002f;
    /** 除了走过一档，整张重画最快多久一次。树叶花草在影子里也随风摆，再慢，地上的树影就一顿一顿的。 */
    private static final long GAP = 90_000_000L;
    private static Field renderer, targets, source, interval, sky, relayed, searching, graph;
    private static Method angle;
    private static Thrift now;
    private static boolean everyFrame, eager;                                  // 只给测试用：每帧都画；地形和原来一样勤快地重画
    private static int whole;                                                  // 只给测试用：地形整张重画过几遍

    private Object pipeline;
    private ShadowRenderer real;
    private ShadowRenderTargets maps;
    private GlFramebuffer depth, spare;
    private float step;
    private long drawn;                         // 上次画完的时刻，0 是还没画过
    private int x, y, z;
    private boolean resting;
    private CelestialUniforms sun;              // 问它光从哪边来。是空的就不管地形，全照原来的
    private float east, south, nextEast, nextSouth;                            // 一格高的东西，影子往东、往南落多远：上次整张重画时的，和现在的
    private long full;                          // 上次整张重画的时刻
    private boolean leafy;                      // 树叶花草摆不摆
    private boolean held;                       // 有方块变了，还没画
    private boolean late;                       // 上次画的时候，要画哪些区块的新名单还没到

    /** 不会真的走到这里：对象是直接分配出来的，所有事都转交给原来那个。 */
    private Thrift() { super(null, null, null, null, null); }

    static void install() throws Exception {
        renderer = Fast.open(DeferredWorldRenderingPipeline.class, "shadowRenderer");
        targets = Fast.open(ShadowRenderer.class, "targets");
        interval = Fast.open(ShadowRenderer.class, "intervalSize");
        source = Fast.open(ShadowRenderTargets.class, "depthSourceFb");
        try {
            relayed = Fast.open(ShadowRenderer.class, "lastRelayNanos");
            searching = Fast.open(ShadowRenderer.class, "shadowSearchPending");
            graph = Fast.open(ShadowRenderer.class, "lastGraphShadowAngle");
            angle = ShadowRenderer.class.getDeclaredMethod("getShadowAngle");
            angle.setAccessible(true);
            sky = Fast.open(ShadowRenderer.class, "celestialUniforms");
        } catch (ReflectiveOperationException e) {
            LumenFix.LOG.warn("地形的影子照原来那样勤快地重画，不影响游戏", e);
        }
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
            now.held = false;
            now.full = System.nanoTime() - GAP;
            return;
        }
        final Field unsafe = Fast.open(Class.forName("sun.misc.Unsafe"), "theUnsafe");
        final Thrift t = (Thrift) unsafe.getType().getMethod("allocateInstance", Class.class).invoke(unsafe.get(null), Thrift.class);
        t.pipeline = pipeline;
        t.real = (ShadowRenderer) shadows;
        t.maps = (ShadowRenderTargets) targets.get(shadows);
        t.step = interval.getFloat(shadows);
        t.depth = (GlFramebuffer) source.get(t.maps);
        if (sky != null) t.sun = (CelestialUniforms) sky.get(shadows);
        t.full = System.nanoTime() - GAP;
        t.leafy = !"false".equals(Season.option("WAVING_PLANTS")) || !"false".equals(Season.option("WAVING_LEAVES"));
        if (t.step <= 0.0f) return;
        t.fewerCopies();
        renderer.set(pipeline, t);
        now = t;
    }

    /** 颜色图用不到：影子只写深度，存档时也不拷它。只写深度这一条只在 OpenGL 上做：Angelica 2.3 的 Vulkan 上这样做，后面画的水会整片不见。 */
    @SuppressWarnings("unchecked")
    private void fewerCopies() throws Exception {
        final List<GlFramebuffer> owned = (List<GlFramebuffer>) Fast.open(ShadowRenderTargets.class, "ownedFramebuffers").get(maps);
        if (BackendManager.RENDER_BACKEND.getName().startsWith("OpenGL")) for (GlFramebuffer f : owned) f.noDrawBuffers();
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
        final Field way = Fast.open(ShadowRenderTargets.class, "copyStrategy");
        way.set(maps, new Skip((DepthCopyStrategy) way.get(maps), spare));
        cache.set(maps, ids);
        Fast.open(ShadowRenderTargets.class, "terrainColorSrcFb").set(maps, from);
        Fast.open(ShadowRenderTargets.class, "terrainColorCacheFb").set(maps, to);
    }

    /** Angelica 2.3 起，影子图存档不再从画布拷，而是两张图直接对拷，空画布拦不住：会把整张图往一个点的图里拷，显卡每次都报错。来源是空画布的就在这里跳过。 */
    private static final class Skip implements DepthCopyStrategy {
        private final DepthCopyStrategy real;
        private final GlFramebuffer none;

        private Skip(DepthCopyStrategy real, GlFramebuffer none) {
            this.real = real;
            this.none = none;
        }

        @Override
        public boolean needsDestFramebuffer() { return real.needsDestFramebuffer(); }

        @Override
        public void copy(GlFramebuffer from, int fromTexture, GlFramebuffer to, int toTexture, int width, int height) {
            if (from != none) real.copy(from, fromTexture, to, toTexture, width, height);
        }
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
        final long t = System.nanoTime();
        try {
            final int hop = Math.abs(a - x) + Math.abs(b - y) + Math.abs(c - z);
            final boolean fresh = maps.isTerrainSnapshotValid() && hop <= 3;         // 不是刚进来、刚传送过来
            plan(hop != 0, fresh, t);
            real.renderShadows(levelRenderer, camera);
            note(fresh, t);
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException(e);
        }
        drawn = System.nanoTime();
        x = a;
        y = b;
        z = c;
    }

    /**
     * 这一次地形要不要整张重画。Angelica 有三种情况会重画：区块名单过时了、名单刚换成新的、离上次过了四分之一秒。
     * 光影包把影子范围设成“只看距离”，太阳往哪走名单都一样，所以不让太阳去碰名单；太阳走了多少才重画，改由这里定。四分之一秒那一条留着兜底。
     */
    private void plan(boolean moved, boolean fresh, long t) throws ReflectiveOperationException {
        if (sun == null || eager) return;
        final Vector4f light = sun.getShadowLightPositionInWorldSpace();
        final float up = Math.max(Math.abs(light.y), 0.02f * (float) Math.sqrt(light.x * light.x + light.y * light.y + light.z * light.z));
        nextEast = light.x / up;
        nextSouth = light.z / up;
        final boolean ready = t - full >= GAP;
        final RenderListManager list = Calm.shadows();
        if (list != null) {
            if (held && (moved || ready)) {
                held = false;
                list.setNeedsUpdate(true);
            } else if (fresh && !moved && !ready && list.isNeedsUpdate()) {      // 刚画完，方块又变了：记着，过一会儿一起画
                held = true;
                list.setNeedsUpdate(false);
            }
        }
        if (!Float.isNaN(graph.getFloat(real))) graph.setFloat(real, (Float) angle.invoke(null));
        if (moved || ready && (leafy || late || Math.abs(nextEast - east) + Math.abs(nextSouth - south) > SLIDE)) relayed.setLong(real, t - 1_000_000_000L);
    }

    /** 画完了，看看地形是不是真的整张重画了一遍。 */
    private void note(boolean fresh, long t) throws ReflectiveOperationException {
        if (!ShadowRenderer.SHADOW_TERRAIN_RELAID) return;
        whole++;
        if (sun == null || eager) return;
        full = t;
        east = nextEast;
        south = nextSouth;
        late = searching.getBoolean(real);                                       // 新名单下一次才用得上，Angelica 会为它马上再画一遍。走动、换个方块差得很少，隔 90 毫秒再补；刚传送过来的差得多，由着它马上补
        if (fresh) searching.setBoolean(real, false);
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

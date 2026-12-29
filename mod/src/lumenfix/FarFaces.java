package lumenfix;

import com.gtnewhorizon.gtnhlib.bytebuf.MemoryUtilities;
import com.gtnewhorizons.angelica.glsm.GLSMDraws;
import com.seibel.distanthorizons.api.enums.rendering.EDhApiTerrainRenderPass;
import com.seibel.distanthorizons.api.enums.rendering.EDhApiTerrainVertexFormat;
import com.seibel.distanthorizons.api.interfaces.render.renderDef.objects.IDhApiVertexBufferWrapper;
import com.seibel.distanthorizons.api.objects.util.IDhApiReadOnlyList;
import com.seibel.distanthorizons.common.render.openGl.glObject.buffer.GLVertexBuffer;
import com.seibel.distanthorizons.core.config.Config;
import com.seibel.distanthorizons.core.dataObjects.render.bufferBuilding.LodBufferContainer;
import com.seibel.distanthorizons.core.pos.DhSectionPos;
import com.seibel.distanthorizons.core.render.RenderParam;
import com.seibel.distanthorizons.core.wrapperInterfaces.world.IClientLevelWrapper;
import com.seibel.distanthorizons.lwjgl.ILWJGLService;
import net.coderbot.iris.Iris;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.WorldRenderingPipeline;
import net.coderbot.iris.shadows.ShadowRenderingState;
import net.minecraft.client.Minecraft;

import java.lang.ref.WeakReference;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CompletableFuture;

/**
 * 远景只画看得见的地方。远景模组把视野里的地整块整块地交给显卡，其中大半被近处的山和树挡着，剩下的又有一半背对着人。
 * 上传前把面按小格排好（Faces），画之前拿前几帧的深度图查一遍哪些小格被挡住了（FarMap），只送看得见的小格里朝着人的面。对所有光影包有效。
 */
public final class FarFaces {
    /** 挂在一块地上的记录。 */
    public interface Kept {
        Land lumenfix$land();
        void lumenfix$land(Land l);
    }

    /** 一块地：不透明的、植物、水各占着哪里，上一次看得见是第几帧。 */
    public static final class Land {
        private Faces[] solid;
        private final float[][] boxes = new float[3][];                         // 不透明、植物、水，写法见 Faces.box
        private final int[] seen = {-1000, -1000, -1000};
        private int x, y, z, wide;
        private short[] ground;                                                 // 地面有多高，见 Hills。交出去就不留着
        private String level;                                                   // 哪个维度的
    }

    /** 挑剩下的几块地。 */
    private static final class Few extends ArrayList<Object> implements IDhApiReadOnlyList<Object> { }

    private static final int LINGER = 10;                                    // 看不见了还多画这么多帧：抗锯齿让画面每帧挪一点，八帧一轮，一丝缝时有时无，不这样会闪
    private static final Few FEW = new Few();
    private static final Faces.Runs RUNS = new Faces.Runs();
    private static final ByteBuffer COUNTS = room(4), STARTS = room(8), ZEROS = room(4);
    private static final ThreadLocal<Land> LOOKED = new ThreadLocal<>();
    /** 正在画的缓冲。只在画面线程里用。 */
    public static GLVertexBuffer now;
    /** 检查用：0 照原样整块画，1 只挑朝向，2 再跳过看不见的。 */
    static volatile int level = 2;
    private static boolean picking, fresh, dead;                             // 这一遍在挑；这一帧的不透明远景画过了；出过错，不再管了
    private static int frame;
    private static FarMap.View view;
    private static FarMap map;
    private static WeakReference<Object> where = new WeakReference<>(null), with = new WeakReference<>(null);         // 上一次画的是哪个世界、哪份光影

    private FarFaces() { }

    static void install() throws Exception {
        Patches.check(find("common.render.openGl.terrain.GlDhTerrainShaderProgram"), "render", find("core.render.RenderParam"), find("api.enums.rendering.EDhApiTerrainRenderPass"), find("api.objects.util.IDhApiReadOnlyList"));
        Patches.check(DeferredWorldRenderingPipeline.class, "beginTranslucents");
    }
    /** 只找到，不初始化：这时候还没到用显卡的时候。 */
    private static Class<?> find(String name) throws ClassNotFoundException { return Class.forName("com.seibel.distanthorizons." + name, false, FarFaces.class.getClassLoader()); }

    private static ByteBuffer room(int each) { return ByteBuffer.allocateDirect(Faces.CELLS * 6 * each).order(ByteOrder.nativeOrder()); }

    /** 一块地要上传了，在远景模组自己的线程里。只认开着光影时的两种写法：一个顶点 16 或 24 个字节。 */
    public static void look(long pos, IClientLevelWrapper level, List<ByteBuffer> solid, List<ByteBuffer> water, List<ByteBuffer> plants, EDhApiTerrainVertexFormat format) {
        LOOKED.remove();
        final int size = format.bytesPerVertex * 4;
        if (dead || size != 64 && size != 96 || !format.name().startsWith("POS_META_COLOR_MATERIAL_NORMAL_TEXTURE")) return;
        final Land l = new Land();
        l.solid = new Faces[solid.size()];
        final int wide = DhSectionPos.getBlockWidth(pos);
        for (int i = 0; i < l.solid.length; i++) l.solid[i] = Faces.sort(solid.get(i), size, wide);
        l.boxes[0] = Faces.around(solid, size);
        l.wide = wide;
        l.level = level.getDhIdentifier();
        l.ground = Hills.measure(solid, size, wide);
        l.boxes[1] = Faces.around(plants, size);
        l.boxes[2] = Faces.around(water, size);
        LOOKED.set(l);
    }

    public static void keep(CompletableFuture<LodBufferContainer> done) {
        final Land l = LOOKED.get();
        LOOKED.remove();
        if (l == null || done == null) return;
        done.thenAccept(c -> {
            final IDhApiVertexBufferWrapper[] to = c.getVboOpaqueWrappers();
            l.x = c.minCornerBlockPos.x;
            l.y = c.minCornerBlockPos.y;
            l.z = c.minCornerBlockPos.z;
            for (int i = 0; i < Math.min(to.length, l.solid.length); i++) {
                l.solid[i].x = l.x;
                l.solid[i].y = l.y;
                l.solid[i].z = l.z;
                if (to[i] instanceof Faces.Kept) ((Faces.Kept) to[i]).lumenfix$faces(l.solid[i]);
            }
            ((Kept) c).lumenfix$land(l);
            Hills.put(l.level, l.x, l.y, l.z, l.wide, l.ground);
            l.ground = null;
        });
    }

    /** 要画一遍远景了，从 all 里挑出看得见的几块地。 */
    public static IDhApiReadOnlyList<?> pick(IDhApiReadOnlyList<?> all, RenderParam param, EDhApiTerrainRenderPass pass) {
        picking = false;
        if (dead || ShadowRenderingState.areShadowsCurrentlyBeingRendered()) return all;                       // 画影子图时是从太阳看过去的
        final WorldRenderingPipeline pipe = Iris.getPipelineManager().getPipelineNullable();
        if (pass == EDhApiTerrainRenderPass.OPAQUE && pipe instanceof DeferredWorldRenderingPipeline) Hills.send((DeferredWorldRenderingPipeline) pipe, param.clientLevelWrapper.getDhIdentifier(), param.exactCameraPosition.x, param.exactCameraPosition.z);
        try {
            if (level == 0 || all == null || !(pipe instanceof DeferredWorldRenderingPipeline) || !shaded((DeferredWorldRenderingPipeline) pipe) || bent()) { forget(); return all; }
            final Object world = Minecraft.func_71410_x().field_71441_e;
            if (where.get() != world || with.get() != pipe) {
                forget();
                where = new WeakReference<>(world);
                with = new WeakReference<>(pipe);
            }
            if (pass == EDhApiTerrainRenderPass.OPAQUE) {
                frame++;
                view = new FarMap.View(param.exactCameraPosition);
                fresh = view.good();
                map = fresh && level > 1 ? FarMap.fetch(map, view, frame) : null;
            }
            if (view == null || !view.good()) return all;
            FEW.clear();
            final int kind = pass == EDhApiTerrainRenderPass.OPAQUE ? 0 : pass == EDhApiTerrainRenderPass.OPAQUE_WITHOUT_SSAO ? 1 : 2;
            for (int i = 0, n = all.size(); i < n; i++) {
                final Object c = all.get(i);
                final Land l = c instanceof Kept ? ((Kept) c).lumenfix$land() : null;
                if (l == null || shows(l, kind)) FEW.add(c);
            }
            picking = true;
            return FEW;
        } catch (RuntimeException | LinkageError e) {                              // 出了错就整块画，不然远景模组会把自己停掉
            stop(e);
            return all;
        }
    }

    /** 这一帧不透明的都画完了，光影正要开始算光照。这时候缩小深度图最划算：后面紧跟着就是光影自己的计算着色器，显卡不用多停一次。 */
    public static void solid(DeferredWorldRenderingPipeline pipe) {
        if (fresh && !dead && level > 1 && with.get() == pipe) FarMap.shrink(pipe, view, frame);
        fresh = false;
    }

    private static boolean shaded(DeferredWorldRenderingPipeline p) { return p.getDHCompat().getInstance() != null && p.getDHCompat().getInstance().shouldOverride; }

    /** 换了世界、换了光影、关了又开：以前的深度图不能用了。 */
    private static void forget() {
        FarMap.forget();
        map = null;
        view = null;
        fresh = false;
    }

    /** 这一遍画完了。不留着远景的东西，退出世界时才放得掉。 */
    public static void done() {
        picking = false;
        FEW.clear();
        now = null;
    }

    /** 地球的弧度：远景模组能把远处的地弯下去，弯了就不能这样算。 */
    private static boolean bent() {
        final Integer bend = Config.Client.Advanced.Graphics.Experimental.earthCurveRatio.get();
        return bend != null && bend != 0;
    }

    private static void stop(Throwable e) {
        dead = true;
        picking = false;
        LumenFix.LOG.error("挑远景时出错，改回整块画", e);
    }

    private static boolean shows(Land l, int kind) {
        if (l.boxes[kind] == null) return false;
        if (level == 1) {
            if (kind == 0) for (Faces f : l.solid) f.show = -1;
            return true;
        }
        final boolean whole = sees(l, l.boxes[kind], 0, l.seen, kind);
        if (kind != 0) return whole;
        boolean any = false;
        for (Faces f : l.solid) {
            f.show = 0;
            for (int c = 0; whole && c < Faces.CELLS; c++) if (f.box[c * 6] <= f.box[c * 6 + 1] && sees(l, f.box, c * 6, f.seen, c)) f.show |= 1 << c;
            any |= f.show != 0;
        }
        return any;
    }

    private static boolean sees(Land l, float[] box, int o, int[] seen, int at) {
        final double ax = l.x + box[o] - 1.0, bx = l.x + box[o + 1] + 1.0, ay = l.y + box[o + 2] - 1.0, by = l.y + box[o + 3] + 1.0, az = l.z + box[o + 4] - 1.0, bz = l.z + box[o + 5] + 1.0;
        if (!view.inside(ax, ay, az, bx, by, bz)) return false;
        final int how = map == null ? FarMap.UNSURE : map.look(ax, ay, az, bx, by, bz);
        if (how == FarMap.HIDDEN) return frame - seen[at] < LINGER;
        if (how == FarMap.SEEN) seen[at] = frame;
        return true;
    }

    public static boolean draw(ILWJGLService gl, int mode, int type) {
        final Faces f = picking && now instanceof Faces.Kept ? ((Faces.Kept) now).lumenfix$faces() : null;
        if (f == null) return false;
        try {
            RUNS.n = 0;
            f.pick(view.ex - f.x, view.ey - f.y, view.ez - f.z, RUNS);
            final int n = RUNS.n, each = 6 * (type == 0x1405 ? 4 : 2);
            for (int i = 1; i < n; i++) {
                COUNTS.putInt((i - 1) * 4, (RUNS.to[i] - RUNS.from[i]) * 6);
                STARTS.putLong((i - 1) * 8, (long) RUNS.from[i] * each);
            }
            if (n > 0) gl.glDrawElements(mode, (RUNS.to[0] - RUNS.from[0]) * 6, type, RUNS.from[0] * each);           // 第一段照常画，Angelica 在里面备好状态；其余几段一起送
            if (n > 1) GLSMDraws.glMultiDrawElementsBaseVertex(mode, MemoryUtilities.memAddress(COUNTS), type, MemoryUtilities.memAddress(STARTS), n - 1, MemoryUtilities.memAddress(ZEROS));
            return true;
        } catch (RuntimeException | LinkageError e) {
            stop(e);
            return false;
        }
    }
}

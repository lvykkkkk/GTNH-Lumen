package lumenfix;

import com.google.common.collect.ImmutableSet;
import com.gtnewhorizons.angelica.glsm.GLSMBuffers;
import com.gtnewhorizons.angelica.glsm.GLSMPrograms;
import com.gtnewhorizons.angelica.glsm.RenderSystem;
import com.gtnewhorizons.angelica.rendering.RenderingState;
import com.seibel.distanthorizons.core.util.math.DhVec3d;
import net.coderbot.iris.compat.dh.DHCompat;
import net.coderbot.iris.gl.program.ComputeProgram;
import net.coderbot.iris.gl.program.ProgramBuilder;
import net.coderbot.iris.gl.sampler.SamplerLimits;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.rendertarget.RenderTargets;
import net.coderbot.iris.samplers.IrisSamplers;
import org.joml.Matrix4f;
import org.joml.Matrix4fc;

import java.lang.reflect.Field;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;

/**
 * 远景里哪些地方被挡住了。近处的山、树、房子常常盖住大半个远景，可是远景先画，那时还不知道会被盖住哪里，只好全画。
 * 这里每帧把画完的两张深度图缩成 16×16 像素一格，每格记下最远看得到多远，显卡写好了再拿回来给后面的帧用（晚两三帧，从不等显卡）。
 * 一个盒子比它盖住的每一格都远，就是整个看不见。这几帧里眼睛挪了多少、转了多少都算进去，拿不准的一律照画。
 */
final class FarMap {
    static final int SEEN = 0, HIDDEN = 1, UNSURE = 2;
    private static final int TILE = 16;
    private static final double EDGE = 0.25;                                 // 画面边上新露出来不到这么多格的，不算
    private static final String SOURCE = String.join("\n",
        "#version 430 core",
        "layout(local_size_x = 8, local_size_y = 8) in;",
        "layout(std430, binding = SPOT) writeonly buffer Answer { float answer[]; };",       // 先是每格最远看得到多远，再是 4×4 格并一格的，最后是这 4×4 格里最近的东西有多近
        "uniform sampler2D closeDepth, farDepth;",
        "uniform vec4 lens;",
        "uniform vec4 grid;",                                                              // 横竖几格；近处深度图上比这个数还小的是手里的东西，跟着眼睛走，不算；第几帧
        "shared uint farthest[4], nearest[4];",
        "float close(float d) { return lens.y / (d * 2.0 - 1.0 + lens.x); }",
        "float distant(float d) { return lens.w / (d * 2.0 - 1.0 + lens.z); }",
        "float most(vec4 v) { return max(max(v.x, v.y), max(v.z, v.w)); }",
        "float least(vec4 v) { return min(min(v.x, v.y), min(v.z, v.w)); }",
        "vec4 four(sampler2D t, vec2 at) { vec4 v = textureGather(t, at); return v + step(v, vec4(0.0)); }",        // 真的画过的地方不会是 0。读到 0 是贴图没绑上，当成空的，宁可多画
        "void main() {",
        "    uint i = gl_LocalInvocationIndex;",
        "    if (i < 4u) { farthest[i] = 0u; nearest[i] = 0x7F000000u; }",
        "    barrier();",
        "    ivec2 g = ivec2(gl_GlobalInvocationID.xy), whole = ivec2(grid.xy), wide = whole + 3 >> 2;",
        "    if (all(lessThan(g, whole))) {",
        "        vec2 size = vec2(textureSize(closeDepth, 0));",
        "        float a = 0.0, b = 0.0, c = 2.0, d = 2.0;",
        "        for (int k = 0; k < 64; k++) {",
        "            vec2 at = (vec2(g * 16) + vec2(k & 7, k >> 3) * 2.0 + 1.0) / size;",                 // 四个像素中间，一次取四个
        "            vec4 v = four(closeDepth, at), open = step(1.0, v);",
        "            a = max(a, most(v * (1.0 - open)));",
        "            c = min(c, least(v + 2.0 * step(v, vec4(grid.z)) + open));",
        "            if (open != vec4(0.0)) {",                                                         // 近处是空的才看得见远景
        "                vec4 f = four(farDepth, at);",
        "                b = max(b, most(f * open));",
        "                d = min(d, least(f + 2.0 * (1.0 - open)));",
        "            }",
        "        }",
        "        float z = a > 0.0 ? close(a) : 0.0, n = c < 1.0 ? close(c) : 1e9;",
        "        if (b >= 1.0) z = 1e9; else if (b > 0.0) z = max(z, distant(b));",
        "        if (d < 1.0) n = min(n, distant(d));",
        "        answer[g.y * whole.x + g.x] = z;",
        "        uint q = (gl_LocalInvocationID.y >> 2) * 2u + (gl_LocalInvocationID.x >> 2);",
        "        atomicMax(farthest[q], floatBitsToUint(z));",
        "        atomicMin(nearest[q], floatBitsToUint(n));",
        "    }",
        "    barrier();",
        "    ivec2 w = ivec2(gl_WorkGroupID.xy) * 2 + ivec2(i & 1u, i >> 1);",
        "    if (i < 4u && all(lessThan(w, wide))) {",
        "        int at = whole.x * whole.y + w.y * wide.x + w.x;",
        "        answer[at] = uintBitsToFloat(farthest[i]);",
        "        answer[at + wide.x * wide.y] = uintBitsToFloat(nearest[i]);",
        "    }",
        "    if (gl_GlobalInvocationID == uvec3(0u)) answer[whole.x * whole.y + 2 * wide.x * wide.y] = grid.w;",
        "}");

    /** 一帧是从哪里、往哪里看的。 */
    static final class View {
        final double x, y, z, ex, ey, ez;                                     // 画面的原点（远景的顶点从这里算起）；眼睛真正在哪（第三人称、走路晃动时不一样）
        final float[] m = new float[16];                                     // 从原点算起的坐标转到眼前
        final double px, py, ox, oy;                                         // 投影
        final float closeA, closeB, farA, farB;                              // 两张深度图各怎么换算成离眼睛多远
        private final double[] sides = new double[16];                       // 画面四条边，各是一个朝里的方向和一个数
        private final Matrix4f back;

        View(DhVec3d origin) {
            final Matrix4f view = RenderingState.INSTANCE.getModelViewMatrix(), close = RenderingState.INSTANCE.getProjectionMatrix();
            final Matrix4fc far = DHCompat.getProjection();
            x = origin.x;
            y = origin.y;
            z = origin.z;
            view.get(m);
            back = new Matrix4f(view).invert();
            ex = x + back.m30();
            ey = y + back.m31();
            ez = z + back.m32();
            px = close.m00();
            py = close.m11();
            ox = close.m20();
            oy = close.m21();
            closeA = close.m22();
            closeB = close.m32();
            farA = far.m22();
            farB = far.m32();
            for (int i = 0; i < 4; i++) {
                final int row = i >> 1;
                final double s = (i & 1) == 0 ? 1.0 : -1.0, p = row == 0 ? px : py, w = (row == 0 ? ox : oy) * s - 1.0;
                for (int k = 0; k < 4; k++) sides[i * 4 + k] = m[k * 4 + row] * p * s + m[k * 4 + 2] * w;
            }
        }

        /** 矩阵对不对。远景模组还没准备好时拿到的是空的。 */
        boolean good() { return px > 0.0 && py > 0.0 && closeB < 0.0F && farB < 0.0F && ex == ex; }

        /** 这个盒子有没有一点在画面里。只看四条边，不管远近。 */
        boolean inside(double ax, double ay, double az, double bx, double by, double bz) {
            final double cx = (ax + bx) * 0.5 - x, cy = (ay + by) * 0.5 - y, cz = (az + bz) * 0.5 - z, hx = (bx - ax) * 0.5, hy = (by - ay) * 0.5, hz = (bz - az) * 0.5;
            for (int i = 0; i < 16; i += 4)
                if (sides[i] * cx + sides[i + 1] * cy + sides[i + 2] * cz + sides[i + 3] + Math.abs(sides[i]) * hx + Math.abs(sides[i + 1]) * hy + Math.abs(sides[i + 2]) * hz < -0.5) return false;
            return true;
        }
    }

    /** 显卡往里写、这边读的一块内存。 */
    private static final class Slot {
        int buffer, room, frame, sizeX, sizeY;
        FloatBuffer data;
        long fence;
        View view;                                                           // null 是作废了
    }

    private static final int STORAGE = 0x90D2, READ = 0x1 | 0x40 | 0x80, KEEP = READ | 0x200;
    private static final Slot[] RING = {new Slot(), new Slot(), new Slot(), new Slot()};
    private static ComputeProgram program;
    private static boolean broken;
    private static Field targets, uses;
    private static int spot, units, lensAt, gridAt, closeDepth, farDepth, wrong;
    /** 检查用：现在用的这张图是几帧以前的。 */
    static int late;

    private final View old;
    private final int w, h, wideW, wideH, frame;
    private final double perX, perY, shift;                                  // 画面一半有几格；一格远的东西，眼睛挪一格，它在画面里最多挪几格
    private final float[] most, wide, close;                                 // 每格最远看得到多远；4×4 格并一格的；那 4×4 格里最近的东西有多近
    private double moved, left, right, down, up;                             // 眼睛挪了多少；画面这一边比那时多出来几格，那里有什么不知道

    private FarMap(Slot s, FarMap last) {
        old = s.view;
        frame = s.frame;
        w = s.sizeX + TILE - 1 >> 4;
        h = s.sizeY + TILE - 1 >> 4;
        wideW = w + 3 >> 2;
        wideH = h + 3 >> 2;
        perX = s.sizeX / 2.0 / TILE;
        perY = s.sizeY / 2.0 / TILE;
        shift = Math.max(Math.hypot(old.px, 1.0) * perX, Math.hypot(old.py, 1.0) * perY);
        final boolean same = last != null && last.w == w && last.h == h;        // 上一张用完了，地方接着用
        most = same ? last.most : new float[w * h];
        wide = same ? last.wide : new float[wideW * wideH];
        close = same ? last.close : new float[wideW * wideH];
        s.data.clear();
        s.data.get(most);
        s.data.get(wide);
        s.data.get(close);
    }

    /** 拿最新的一张来用，没有合适的就返回 null。last 是上一帧用的那张。 */
    static FarMap fetch(FarMap last, View now, int frame) {
        if (broken) return null;
        Slot best = null;
        for (Slot s : RING) {
            if (s.fence == 0L) continue;
            final int got = GLSMBuffers.glClientWaitSync(s.fence, 0, 0L);
            if (got != 0x911A && got != 0x911C) continue;
            GLSMBuffers.glDeleteSync(s.fence);
            s.fence = 0L;
            if (s.view == null || best != null && s.frame < best.frame) continue;
            if (s.data.get(s.room - 1) == mark(s.frame)) { best = s; wrong = 0; }              // 显卡最后写上帧号，对得上才算真的写好了
            else if (++wrong == 100) fail(new IllegalStateException("显卡没有把深度图写回来"));
        }
        final FarMap m = best != null ? new FarMap(best, last) : last;
        return m != null && m.aim(now, frame) ? m : null;
    }

    private static float mark(int frame) { return (frame & 0xFFFFF) + 1.0F; }

    /** 换了世界、换了光影、关了又开：还在路上的都作废。 */
    static void forget() { for (Slot s : RING) s.view = null; }

    /** 从那一帧到这一帧，眼睛挪了多少、转了多少。隔得太久、挪得太远就不能用了。 */
    private boolean aim(View now, int frame) {
        moved = Math.sqrt((now.ex - old.ex) * (now.ex - old.ex) + (now.ey - old.ey) * (now.ey - old.ey) + (now.ez - old.ez) * (now.ez - old.ez));
        late = frame - this.frame;
        if (late > 8 || !(moved < 4.0)) return false;
        if (moved > 0.02) {                                                  // 从贴着脸的东西里穿了过去（高草、藤蔓、飞着撞上树叶）：穿之前它盖满画面，穿过去眼前一下子打开，那张图就不能信了
            float n = 1e9F;
            int shut = 0;
            for (int i = 0; i < close.length; i++) {
                n = Math.min(n, close[i]);
                if (wide[i] < 0.2F) shut++;
            }
            if (moved > 0.6 * n || shut * 3 > close.length) return false;
        }
        double lx = 1e9, hx = -1e9, ly = 1e9, hy = -1e9;
        for (int k = 0; k < 4; k++) {                                         // 现在画面的四个角，在那一帧里落在哪
            final double u = (((k & 1) == 0 ? -1.0 : 1.0) + now.ox) / now.px, v = (((k & 2) == 0 ? -1.0 : 1.0) + now.oy) / now.py;
            final double dx = now.back.m00() * u + now.back.m10() * v - now.back.m20(), dy = now.back.m01() * u + now.back.m11() * v - now.back.m21(), dz = now.back.m02() * u + now.back.m12() * v - now.back.m22();
            final float[] m = old.m;
            final double depth = -(m[2] * dx + m[6] * dy + m[10] * dz);
            if (depth < 1e-3) return false;
            final double sx = across((m[0] * dx + m[4] * dy + m[8] * dz) / depth), sy = along((m[1] * dx + m[5] * dy + m[9] * dz) / depth);
            lx = Math.min(lx, sx);
            hx = Math.max(hx, sx);
            ly = Math.min(ly, sy);
            hy = Math.max(hy, sy);
        }
        left = -lx;
        right = hx - perX * 2.0;
        down = -ly;
        up = hy - perY * 2.0;
        return true;
    }

    private double across(double s) { return (old.px * s - old.ox + 1.0) * perX; }
    private double along(double t) { return (old.py * t - old.oy + 1.0) * perY; }

    /** 这个盒子看不看得见。 */
    int look(double ax, double ay, double az, double bx, double by, double bz) {
        final float[] m = old.m;
        final double x = ax - old.x, y = ay - old.y, z = az - old.z, dx = bx - ax, dy = by - ay, dz = bz - az;
        final double u0 = m[0] * x + m[4] * y + m[8] * z + m[12], v0 = m[1] * x + m[5] * y + m[9] * z + m[13], w0 = -(m[2] * x + m[6] * y + m[10] * z + m[14]);
        double ls = 1e9, hs = -1e9, lt = 1e9, ht = -1e9, near = 1e9;
        for (int k = 0; k < 8; k++) {
            double u = u0, v = v0, d = w0;
            if ((k & 1) != 0) { u += m[0] * dx; v += m[1] * dx; d -= m[2] * dx; }
            if ((k & 2) != 0) { u += m[4] * dy; v += m[5] * dy; d -= m[6] * dy; }
            if ((k & 4) != 0) { u += m[8] * dz; v += m[9] * dz; d -= m[10] * dz; }
            if (d < 1.0) return UNSURE;
            u /= d;
            v /= d;
            ls = Math.min(ls, u);
            hs = Math.max(hs, u);
            lt = Math.min(lt, v);
            ht = Math.max(ht, v);
            near = Math.min(near, d);
        }
        double lx = across(ls), hx = across(hs), ly = along(lt), hy = along(ht);
        final double sizeX = perX * 2.0, sizeY = perY * 2.0, own = EDGE - moved * shift / near;
        if (hx < 0.0 || lx > sizeX || hy < 0.0 || ly > sizeY || lx < 0.0 && left > own || hx > sizeX && right > own || ly < 0.0 && down > own || hy > sizeY && up > own) return UNSURE;
        double grow = 0.1;
        if (moved > 1e-4) {                                                  // 眼睛挪了，挡在前面的东西也跟着错开，离得越近错开越多：按盒子周围最近的东西算，往外多看几格
            float n = 1e9F;
            for (int cy = Math.max(0, (int) (ly - 8.0) >> 2), ey = Math.min(wideH - 1, (int) (hy + 8.0) >> 2); cy <= ey; cy++)
                for (int cx = Math.max(0, (int) (lx - 8.0) >> 2), ex = Math.min(wideW - 1, (int) (hx + 8.0) >> 2); cx <= ex; cx++) n = Math.min(n, close[cy * wideW + cx]);
            grow += moved * shift / Math.max(0.3, n);
        }
        lx -= grow;
        hx += grow;
        ly -= grow;
        hy += grow;
        if (grow > EDGE && (lx < 0.0 || hx > sizeX || ly < 0.0 || hy > sizeY)) return UNSURE;          // 贴着墙角侧身出来时，墙的边是从画面外面进来的
        final int x0 = (int) Math.max(0.0, lx), x1 = (int) Math.min(w - 1.0, hx), y0 = (int) Math.max(0.0, ly), y1 = (int) Math.min(h - 1.0, hy);
        final double far = near * 0.998 - 0.5;
        for (int cy = y0 >> 2; cy <= y1 >> 2; cy++) for (int cx = x0 >> 2; cx <= x1 >> 2; cx++) {
            if (wide[cy * wideW + cx] < far) continue;
            for (int ty = Math.max(y0, cy << 2), ey = Math.min(y1, (cy << 2) + 3); ty <= ey; ty++)
                for (int tx = Math.max(x0, cx << 2), ex = Math.min(x1, (cx << 2) + 3); tx <= ex; tx++) if (most[ty * w + tx] >= far) return SEEN;
        }
        return HIDDEN;
    }

    /** 这一帧不透明的都画完了，把深度图缩小，写进空着的一块。view 是这一帧怎么看的。 */
    static void shrink(DeferredWorldRenderingPipeline pipe, View view, int frame) {
        if (broken) return;
        final int before = GLSMPrograms.getActiveProgram();
        int other = -1;
        try {
            if (targets == null) {
                targets = Fast.open(DeferredWorldRenderingPipeline.class, "renderTargets");
                uses = Fast.open(DeferredWorldRenderingPipeline.class, "packSamplerUsage");
            }
            final RenderTargets t = (RenderTargets) targets.get(pipe);
            closeDepth = (uses.getInt(pipe) & IrisSamplers.USAGE_DEPTHTEX1) != 0 ? t.getDepthTextureNoTranslucents().getTextureId() : t.getDepthTexture();         // 光影用不到 depthtex1 的话，Angelica 不复制，那张是空的
            farDepth = pipe.getDHCompat().getDepthTex();
            if (program == null) build();
            Slot free = null;
            for (Slot s : RING) if (s.fence == 0L && (free == null || s.frame < free.frame)) free = s;
            if (free == null) return;                                         // 显卡慢了好几帧，这一帧先不记
            final int sizeX = t.getCurrentWidth(), sizeY = t.getCurrentHeight(), wide = sizeX + TILE - 1 >> 4, high = sizeY + TILE - 1 >> 4;
            allocate(free, wide * high + 2 * (wide + 3 >> 2) * (high + 3 >> 2) + 1);
            free.sizeX = sizeX;
            free.sizeY = sizeY;
            free.view = view;
            free.frame = frame;
            program.use();
            GLSMPrograms.glUniform4f(lensAt, view.closeA, view.closeB, view.farA, view.farB);
            GLSMPrograms.glUniform4f(gridAt, wide, high, (view.closeB / 0.12F - view.closeA) * 0.5F + 0.5F, mark(frame));
            other = RenderSystem.getIndexedBufferBinding(STORAGE, spot);
            RenderSystem.bindBufferBase(STORAGE, spot, free.buffer);
            RenderSystem.dispatchCompute(wide + 7 >> 3, high + 7 >> 3, 1);
            RenderSystem.memoryBarrier(0x4000);                              // 写进这边也看得见的内存
            free.fence = GLSMBuffers.glFenceSync(0x9117, 0);
        } catch (Exception | LinkageError e) {
            fail(e);
        } finally {
            if (other >= 0) RenderSystem.bindBufferBase(STORAGE, spot, other);
            if (program != null) for (int i = 0; i < 2; i++) RenderSystem.bindTextureToUnit(units + i, 0);          // 用完就解开：远景模组重建深度图时编号可能不变，Angelica 以为还绑着，下次就不绑了
            GLSMPrograms.glUseProgram(before);
        }
    }

    private static void fail(Throwable e) {
        broken = true;
        LumenFix.LOG.warn("看不出远景的哪些地方被挡住了，只挑朝着人的面", e);
    }

    private static void build() {
        if (!RenderSystem.supportsCompute() || !RenderSystem.supportsSSBO() || !RenderSystem.supportsBufferStorage()) throw new IllegalStateException("显卡或驱动太旧");
        spot = RenderSystem.getMaxSSBOBindings() - 1;                        // 用最后一个，不和光影包的撞上；贴图也用最后两个位置
        final ImmutableSet.Builder<Integer> taken = ImmutableSet.builder();
        units = SamplerLimits.get().getMaxTextureUnits() - 2;
        for (int i = 0; i < units; i++) taken.add(i);
        final ProgramBuilder b = ProgramBuilder.beginCompute("gtnhlumenfix_far", SOURCE.replace("SPOT", String.valueOf(spot)), taken.build());
        b.addDynamicSampler(() -> closeDepth, "closeDepth");
        b.addDynamicSampler(() -> farDepth, "farDepth");
        program = b.buildCompute();
        lensAt = GLSMPrograms.glGetUniformLocation(program.getProgramId(), "lens");
        gridAt = GLSMPrograms.glGetUniformLocation(program.getProgramId(), "grid");
    }

    private static void allocate(Slot s, int floats) {
        if (s.data != null && s.room == floats) return;
        if (s.buffer != 0) RenderSystem.deleteBuffers(s.buffer);
        s.data = null;
        s.buffer = RenderSystem.createBuffers();
        s.room = floats;
        RenderSystem.bindBuffer(STORAGE, s.buffer);
        RenderSystem.bufferStorage(STORAGE, floats * 4L, KEEP);
        final ByteBuffer b = GLSMBuffers.glMapBufferRange(STORAGE, 0L, floats * 4L, READ);
        RenderSystem.bindBuffer(STORAGE, 0);
        if (b == null) throw new IllegalStateException("显卡不给看这块内存");
        s.data = b.order(ByteOrder.nativeOrder()).asFloatBuffer();
    }
}

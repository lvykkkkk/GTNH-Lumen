package lumenfix;

import com.gtnewhorizons.angelica.glsm.RenderSystem;
import net.coderbot.iris.gl.image.GlImage;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.minecraft.client.Minecraft;
import net.minecraft.entity.Entity;
import org.lwjgl.opengl.GL11;

import java.lang.ref.WeakReference;
import java.lang.reflect.Field;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.IntBuffer;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

/**
 * 告诉光影四周的地面有多高，远处的山才挡得住太阳（光影里的 lib/ridge.glsl）。
 * 光影自己只看得见眼前的东西，还分不清山和树。远景模组手里有四周几千格的地形：它每做好一块地，这里就从那些面里把真正的地面量出来，树叶、木头、水都不算。
 * 量好的记在一张首尾相接的表里，一格管 16×16 格地，走远了自然换成别处的。每个维度各有一张：远景模组离开一个维度时不丢掉它的地，回来也不重做，所以这里也得留着。
 * 有变动时，把人周围 256×256 格那一块写进光影的 notes_img。
 */
final class Hills {
    private static final int COLUMNS = 64, WIDE = 1024, WINDOW = 256, LEFT = 768, TOP = 513, FLAG = 31, READY = 0x48494C4C, KEPT = 5;          // 写在 notes_img 的哪里、第几个数是记号，要和光影的 lib/ridge.glsl 一样
    private static final int LEAVES = 1, WOOD = 3, WATER = 12, AIR = 14, DOWN = 0, UP = 1, DEEP = 14;                               // 远景模组的材质编号，朝下、朝上的面；上下隔着多少格空气，才算浮在空中
    /** 每个维度的表，留最近去过的几个。表里高 16 位是高度，再 4 位是照多粗的地量的（0 最细），低 12 位认是世界里的哪一块。 */
    private static final Map<String, int[]> TABLES = new LinkedHashMap<String, int[]>(16, 0.75F, true) {
        @Override
        protected boolean removeEldestEntry(Map.Entry<String, int[]> e) { return size() > KEPT; }
    };
    private static WeakReference<Object> game = new WeakReference<>(null);      // 这些表是哪一次进存档、连服务器时记的
    private static volatile String here = "";                                // 人现在在哪个维度
    private static volatile boolean changed;
    private static IntBuffer window;
    private static volatile Field images;
    private static WeakReference<Object> sent = new WeakReference<>(null);
    private static int id, atX, atZ, wait;
    private static boolean told;                                             // 光影那边现在用的是不是这里的

    private Hills() { }

    static void install() throws Exception { images = Fast.open(DeferredWorldRenderingPipeline.class, "customImages"); }

    /** 出错就不再管了，光影会照自己攒的算。这里在远景模组的线程里，错不能漏出去，不然那块远景就没了。 */
    private static void stop(Throwable e) {
        images = null;
        LumenFix.LOG.error("量地面时出错，不再量了", e);
    }

    /** 量一块地。没接上、出过错的时候返回 null。 */
    static short[] measure(Iterable<ByteBuffer> solid, int size, int wide) {
        if (images == null) return null;
        try {
            return ground(solid, size, wide);
        } catch (RuntimeException e) {
            stop(e);
            return null;
        }
    }

    /** 每 16×16 格的地面有多高，从这块地的底算起，量不出来的是 -1。size 是一个面占几个字节，wide 是这块地有几个方块宽。 */
    private static short[] ground(Iterable<ByteBuffer> solid, int size, int wide) {
        final short[] ground = new short[COLUMNS * COLUMNS], cover = new short[COLUMNS * COLUMNS], low = new short[COLUMNS * COLUMNS];
        Arrays.fill(ground, (short) -1);
        Arrays.fill(cover, (short) -1);
        Arrays.fill(low, Short.MAX_VALUE);
        final int one = Math.max(1, wide / COLUMNS), step = size / 4;
        final int[] r = new int[4];
        boolean split = false;                                                      // 有没有哪一列，最高的地和最低的地差得很多
        for (ByteBuffer b : solid) for (int o = b.position(); o + size <= b.limit(); o += size) {
            final int what = b.get(o + 12);
            if (b.get(o + 13) != UP || what == WATER || what == AIR || size == 96 && (b.get(o + 19) & 1) != 0) continue;
            columns(b, o, step, one, r);
            final short y = height(b, o);
            final boolean tree = what == LEAVES || what == WOOD;
            for (int z = r[1]; z < r[3]; z++) for (int x = r[0]; x < r[2]; x++) {
                final int c = z * COLUMNS + x;
                if (tree) { if (cover[c] < y) cover[c] = y; continue; }
                if (ground[c] < y) ground[c] = y;
                if (low[c] > y) low[c] = y;
                split |= ground[c] - low[c] > DEEP;
            }
        }
        if (split) {                                                                // 浮在空中的平台、空岛：底下是空的，太阳照得过去，不能当成从地上一直顶到那么高的一座山，按底下的地面算。上面那一截比空档还厚的，是里面有大洞的山，照旧
            final short[] under = new short[COLUMNS * COLUMNS];
            Arrays.fill(under, Short.MAX_VALUE);
            for (ByteBuffer b : solid) for (int o = b.position(); o + size <= b.limit(); o += size) {
                final int what = b.get(o + 12);
                if (b.get(o + 13) != DOWN || what == LEAVES || what == WOOD || what == WATER || what == AIR || size == 96 && (b.get(o + 19) & 1) != 0) continue;
                columns(b, o, step, one, r);
                final short y = height(b, o);
                for (int z = r[1]; z < r[3]; z++) for (int x = r[0]; x < r[2]; x++) { final int c = z * COLUMNS + x; if (y > low[c] && y < under[c]) under[c] = y; }
            }
            for (int c = 0; c < under.length; c++) if (ground[c] - low[c] > DEEP && under[c] < ground[c] && under[c] - low[c] > Math.max(DEEP, ground[c] - under[c])) ground[c] = low[c];
        }
        final int n = Math.max(1, wide / 16), k = Math.max(1, COLUMNS / n);
        final short[] out = new short[n * n], some = new short[k * k];
        for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) {
            final int x0 = i * COLUMNS / n, z0 = j * COLUMNS / n;
            short h = pick(ground, x0, z0, k, some, 0.75);                               // 比四分之三的列都高：孤零零的塔、井都不影响
            if (h < 0 && (h = pick(cover, x0, z0, k, some, 0.10)) >= 0) h = (short) Math.max(0, h - 8);             // 林子密得一点也看不见地：最矮的树顶再往下扣一截
            out[j * n + i] = h;
        }
        return out;
    }

    /** 一个平着的面占哪几列：从哪一列、哪一行，到哪一列、哪一行为止。one 是一列有几个方块宽。 */
    private static void columns(ByteBuffer b, int o, int step, int one, int[] r) {
        int ax = 0xFFFF, az = 0xFFFF, ex = 0, ez = 0;
        for (int v = 0; v < 4; v++) {
            final int x = b.getShort(o + v * step) & 0xFFFF, z = b.getShort(o + v * step + 4) & 0xFFFF;
            ax = Math.min(ax, x);
            az = Math.min(az, z);
            ex = Math.max(ex, x);
            ez = Math.max(ez, z);
        }
        r[0] = ax / one;
        r[1] = az / one;
        r[2] = Math.min(COLUMNS, (ex + one - 1) / one);
        r[3] = Math.min(COLUMNS, (ez + one - 1) / one);
    }
    private static short height(ByteBuffer b, int o) { return (short) Math.min(b.getShort(o + 2) & 0xFFFF, Short.MAX_VALUE); }

    /** 从 (x0, z0) 起 k×k 列里量得出高度的，从矮到高排在 part 那里的那个。量得出的不到百分之二就返回 -1。 */
    private static short pick(short[] from, int x0, int z0, int k, short[] some, double part) {
        int n = 0;
        for (int z = z0; z < z0 + k; z++) for (int x = x0; x < x0 + k; x++) if (from[z * COLUMNS + x] >= 0) some[n++] = from[z * COLUMNS + x];
        if (n == 0 || n * 50 < k * k) return -1;
        Arrays.sort(some, 0, n);
        return some[(int) (n * part)];
    }

    private static int mark(int cx, int cz) { return (cx >> 10 & 63) << 6 | cz >> 10 & 63; }                            // 自己表里的记号
    private static int given(int cx, int cz) { return (cx >> 8 & 255) << 8 | cz >> 8 & 255; }                         // 写给光影的记号，和 ridge.csh 的 markOf 一样

    /** 一块地上传好了，记进表里。level 是哪个维度的，(x, y, z) 是它最小的角。在远景模组自己的线程里。 */
    static void put(String level, int x, int y, int z, int wide, short[] tile) {
        final Entity me = Minecraft.func_71410_x().field_71451_h;
        if (tile == null || level == null || me == null) return;
        final int[] t = tableOf(level);
        final boolean mine = level.equals(here);
        final int n = Math.max(1, wide / 16), rough = 31 - Integer.numberOfLeadingZeros(Math.max(1, wide / COLUMNS)), midX = (int) Math.floor(me.field_70165_t) >> 4, midZ = (int) Math.floor(me.field_70161_v) >> 4;
        boolean near = false;                                                       // 有没有改到光影用得着的那一块
        for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) {
            final int cx = (x >> 4) + i, cz = (z >> 4) + j, h = tile[j * n + i], far = mine ? Math.max(Math.abs(cx - midX), Math.abs(cz - midZ)) : 0;
            if (h < 0 || far > WIDE / 2 - 2) continue;
            final int at = (cz & WIDE - 1) * WIDE + (cx & WIDE - 1), was = t[at];
            if (was != 0 && (was & 0xFFF) == mark(cx, cz) && (was >> 12 & 15) < rough) continue;          // 同一个地方远景模组会做粗细好几份，先后不一定：细的量得准，不让粗的盖掉
            t[at] = Math.max(1, Math.min(65535, (y + h + 128) * 8)) << 16 | rough << 12 | mark(cx, cz);
            near |= mine && far <= WINDOW / 2;
        }
        if (near) changed = true;
    }

    /** 这个维度的表。退出存档、断开服务器以后，以前的全不要了。 */
    private static synchronized int[] tableOf(String level) {
        final Object now = Minecraft.func_71410_x().func_147114_u();                // 进一次存档、连一次服务器，就是新的一个；换维度时不变
        if (now != null && game.get() != now) {
            TABLES.clear();
            game = new WeakReference<>(now);
            changed = true;
        }
        int[] t = TABLES.get(level);
        if (t == null) TABLES.put(level, t = new int[WIDE * WIDE]);
        return t;
    }

    /** 每帧问一次：有变动，或者人走到了另一格，就把周围这一块写给光影，最多八帧写一次。出了错只停自己，不连累画远景。 */
    static void send(DeferredWorldRenderingPipeline pipe, String level, double x, double z) {
        try {
            if (images != null) write(pipe, level, x, z);
            else if (id != 0) {                                                     // 停用了：把记号擦掉，光影才知道要自己攒
                final int was = id;
                id = 0;
                flag(was, 0);
            }
        } catch (RuntimeException | LinkageError e) {
            stop(e);
        }
    }

    private static void flag(int image, int mark) {
        window.clear();
        window.put(mark).flip();
        store(image, FLAG, 0, 1);
    }
    /** 把 window 里的写进光影的图，一块 side 见方。 */
    private static void store(int image, int x, int y, int side) {
        for (int k = 0x0CF2; k <= 0x0CF4; k++) GL11.glPixelStorei(k, 0);                    // 别的模组改过没还原的话，会读到内存外面去
        GL11.glPixelStorei(0x0CF5, 4);
        RenderSystem.textureSubImage2D(image, GL11.GL_TEXTURE_2D, 0, x, y, side, side, 0x8D94, 0x1405, window);
    }

    private static void write(DeferredWorldRenderingPipeline pipe, String level, double x, double z) {
        if (pipe != sent.get() || !level.equals(here)) {
            here = level;
            sent = new WeakReference<>(pipe);
            id = find(pipe);
            wait = 0;
            changed = true;
            told = false;
        }
        if (id == 0 || --wait > 0) return;
        final int cx = (int) Math.floor(x) >> 4, cz = (int) Math.floor(z) >> 4;
        if (!changed && cx == atX && cz == atZ) return;
        changed = false;
        wait = 8;
        atX = cx;
        atZ = cz;
        final int[] t = tableOf(level);
        int known = 0;
        if (window == null) window = ByteBuffer.allocateDirect(WINDOW * WINDOW * 4).order(ByteOrder.nativeOrder()).asIntBuffer();
        window.clear();
        for (int j = 0; j < WINDOW; j++) for (int i = 0; i < WINDOW; i++) {
            final int wx = cx + (i - cx + WINDOW / 2 & WINDOW - 1) - WINDOW / 2, wz = cz + (j - cz + WINDOW / 2 & WINDOW - 1) - WINDOW / 2, v = t[(wz & WIDE - 1) * WIDE + (wx & WIDE - 1)];
            final boolean is = v != 0 && (v & 0xFFF) == mark(wx, wz);
            if (is) known++;
            window.put(is ? v & 0xFFFF0000 | given(wx, wz) : 0);
        }
        final boolean enough = known * 20 >= WINDOW * WINDOW;                       // 知道得太少（远景刚开始载），让光影先自己攒。原来给过的（换了存档）要先擦干净，不然上一个存档的山还在
        window.position(0).limit(WINDOW * WINDOW);
        if (enough || told) store(id, LEFT, TOP, WINDOW);
        if (enough != told) flag(id, enough ? READY : 0);
        told = enough;
    }

    /** 光影的 notes_img 在显卡里是第几张图。不是 GTNH-Lumen、图不够大，都是 0。 */
    private static int find(DeferredWorldRenderingPipeline pipe) {
        if (!Presets.ours()) return 0;
        try {
            for (Object i : (Set<?>) images.get(pipe)) {
                if (!((GlImage) i).getName().equals("notes_img")) continue;
                final int n = ((GlImage) i).getId();
                return RenderSystem.getTexLevelParameteri(n, 0, 0x1000) >= LEFT + WINDOW && RenderSystem.getTexLevelParameteri(n, 0, 0x1001) >= TOP + WINDOW ? n : 0;
            }
        } catch (ReflectiveOperationException | RuntimeException e) {
            stop(e);
        }
        return 0;
    }
}

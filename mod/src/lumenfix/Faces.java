package lumenfix;

import java.nio.ByteBuffer;
import java.util.Arrays;

/**
 * 远景模组（Distant Horizons）一个显卡缓冲里的面。一块地（64×64 列）的面本来混在一起，整块交给显卡，背对着人的、被山挡住的都要算完才丢掉。
 * 这里在上传之前把面就地排好：先分成 4×4 小格，格里按朝向（下、上、北、南、西、东，最后是植物的模型），朝下和朝上的再按高低。
 * 画的时候一格一格地挑：看不见的格子跳过，看得见的只取朝着人的几段。挑掉的本来就看不见，画面不变。
 */
public final class Faces {
    /** 挂在显卡缓冲上的记录。 */
    public interface Kept {
        Faces lumenfix$faces();
        void lumenfix$faces(Faces f);
    }

    /** 要画的几段。挨得近的并成一段：多开一段，比多画几十个面还费时间。 */
    static final class Runs {
        private static final int NEAR = 48;
        final int[] from = new int[CELLS * 6], to = new int[CELLS * 6];
        int n;

        void add(int a, int b) {
            if (b <= a) return;
            if (n > 0 && a - to[n - 1] <= NEAR) { to[n - 1] = b; return; }
            from[n] = a;
            to[n++] = b;
        }
    }

    static final int SIDE = 4, CELLS = SIDE * SIDE;
    private static final int GROUPS = 7;
    private static final double SPARE = 1.0;                                 // 面的位置有几分之一格的出入，宁可多画一格

    final int count;
    final float[] box = new float[CELLS * 6];                               // 每格的面占着哪里：东西、高低、南北的最小和最大，从这块地的角算起
    final int[] seen = new int[CELLS];                                      // 每格上一次看得见是第几帧
    int show = -1, x, y, z;                                                 // 这一帧画哪几格，一格一位；这块地的角在哪
    private final int[] start = new int[CELLS * GROUPS + 1];                // 每格每个朝向从第几个面开始
    private final int[] low = new int[CELLS * 2];                           // 每格朝下、朝上的面，最低的在哪一层
    private final int[][] steps = new int[CELLS * 2][];                     // 从那一层往上，每一层从第几个面开始

    private Faces(int count) {
        this.count = count;
        Arrays.fill(seen, -1000);
    }

    /** 把 b 里的面就地排好。size 是一个面（四个顶点）占几个字节，wide 是这块地有几个方块宽。 */
    static Faces sort(ByteBuffer b, int size, int wide) {
        final int from = b.position(), count = (b.limit() - from) / size, step = size / 4;
        final Faces f = new Faces(count);
        final int[] group = new int[count], layer = new int[count], a = new int[3], e = new int[3];
        for (int c = 0; c < CELLS * 6; c++) f.box[c] = (c & 1) == 0 ? Float.MAX_VALUE : -Float.MAX_VALUE;
        int top = 0;
        for (int i = 0; i < count; i++) {
            final int o = from + i * size;
            final boolean model = size == 96 && (b.get(o + 19) & 1) != 0;            // 植物的模型，位置可能是负的
            span(b, o, step, model, a, e);
            final int d = model ? 6 : Math.min(6, b.get(o + 13) & 255), c = cell(a[2] + e[2], wide) * SIDE + cell(a[0] + e[0], wide);
            f.start[(group[i] = c * GROUPS + d) + 1]++;
            top = Math.max(top, layer[i] = Math.max(0, Math.min(4095, d == 0 ? e[1] : d == 1 ? a[1] : 0)));
            for (int k = 0; k < 3; k++) {
                f.box[c * 6 + k * 2] = Math.min(f.box[c * 6 + k * 2], a[k]);
                f.box[c * 6 + k * 2 + 1] = Math.max(f.box[c * 6 + k * 2 + 1], e[k]);
            }
        }
        for (int g = 0; g < CELLS * GROUPS; g++) f.start[g + 1] += f.start[g];
        final int[] order = order(group, CELLS * GROUPS, order(layer, top + 1, null));
        for (int k = 0; k < CELLS * 2; k++) {
            final int g = (k >> 1) * GROUPS + (k & 1), s = f.start[g], n = f.start[g + 1];
            if (s == n) { f.steps[k] = new int[] {s}; continue; }
            final int[] t = f.steps[k] = new int[layer[order[n - 1]] - (f.low[k] = layer[order[s]]) + 2];
            int done = 0;
            for (int i = s; i < n; i++) for (final int p = layer[order[i]] - f.low[k]; done <= p; done++) t[done] = i;
            t[done] = n;
        }
        move(b, from, size, order);
        return f;
    }

    /** 所有的面占着哪里，写法和 box 一样。一个面也没有就返回 null。 */
    static float[] around(Iterable<ByteBuffer> all, int size) {
        final float[] r = {Float.MAX_VALUE, -Float.MAX_VALUE, Float.MAX_VALUE, -Float.MAX_VALUE, Float.MAX_VALUE, -Float.MAX_VALUE};
        final int[] a = new int[3], e = new int[3];
        for (ByteBuffer b : all) for (int o = b.position(); o + size <= b.limit(); o += size) {
            span(b, o, size / 4, size == 96 && (b.get(o + 19) & 1) != 0, a, e);
            for (int k = 0; k < 3; k++) {
                r[k * 2] = Math.min(r[k * 2], a[k]);
                r[k * 2 + 1] = Math.max(r[k * 2 + 1], e[k]);
            }
        }
        return r[0] > r[1] ? null : r;
    }

    private static int cell(int twice, int wide) { return Math.max(0, Math.min(SIDE - 1, twice * SIDE / (2 * wide))); }

    /** 一个面的四个顶点最小、最大到哪。每个顶点开头三个数是东西、高低、南北。 */
    private static void span(ByteBuffer b, int o, int step, boolean signed, int[] a, int[] e) {
        for (int k = 0; k < 3; k++) {
            int lo = Integer.MAX_VALUE, hi = Integer.MIN_VALUE;
            for (int v = 0; v < 4; v++) {
                final int p = signed ? b.getShort(o + v * step + k * 2) : b.getShort(o + v * step + k * 2) & 0xFFFF;
                lo = Math.min(lo, p);
                hi = Math.max(hi, p);
            }
            a[k] = lo;
            e[k] = hi;
        }
    }

    /** 按 key 从小到大排，一样大的保持 before 里的先后。返回第几个位置放原来的哪一个。 */
    private static int[] order(int[] key, int n, int[] before) {
        final int[] at = new int[n + 1], out = new int[key.length];
        for (int k : key) at[k + 1]++;
        for (int i = 0; i < n; i++) at[i + 1] += at[i];
        for (int i = 0; i < key.length; i++) {
            final int q = before == null ? i : before[i];
            out[at[key[q]]++] = q;
        }
        return out;
    }

    /** 就地换位置，不另外占内存：缓冲有两兆，十几个线程一起排。 */
    private static void move(ByteBuffer b, int from, int size, int[] order) {
        final long[] one = new long[size / 8];
        for (int s = 0; s < order.length; s++) {
            if (order[s] < 0 || order[s] == s) continue;
            for (int w = 0; w < one.length; w++) one[w] = b.getLong(from + s * size + w * 8);
            int to = s;
            for (int next = order[s]; next != s; next = order[to]) {
                for (int w = 0; w < one.length; w++) b.putLong(from + to * size + w * 8, b.getLong(from + next * size + w * 8));
                order[to] = -1;
                to = next;
            }
            for (int w = 0; w < one.length; w++) b.putLong(from + to * size + w * 8, one[w]);
            order[to] = -1;
        }
    }

    /** 不低于 h 的第一个面。 */
    private int from(int k, double h) {
        final int[] t = steps[k];
        return t[(int) Math.max(0.0, Math.min(t.length - 1.0, Math.ceil(h) - low[k]))];
    }

    /** 眼睛在 (ex, ey, ez)，从这块地的角算起。要画的几段加进 out。 */
    void pick(double ex, double ey, double ez, Runs out) {
        for (int c = 0; c < CELLS; c++) {
            final int g = c * GROUPS, o = c * 6;
            if ((show >> c & 1) == 0 || start[g] == start[g + GROUPS]) continue;
            out.add(from(c * 2, ey - SPARE), from(c * 2 + 1, ey + SPARE));                 // 朝下的后半截和朝上的前半截正好挨着
            if (ez < box[o + 5] + SPARE) out.add(start[g + 2], start[g + 3]);
            if (ez > box[o + 4] - SPARE) out.add(start[g + 3], start[g + 4]);
            if (ex < box[o + 1] + SPARE) out.add(start[g + 4], start[g + 5]);
            if (ex > box[o] - SPARE) out.add(start[g + 5], start[g + 6]);
            out.add(start[g + 6], start[g + 7]);
        }
    }
}

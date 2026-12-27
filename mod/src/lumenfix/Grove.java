package lumenfix;

import java.util.Arrays;

/**
 * 一个区块里，每片树叶长在哪棵树上。
 * 先找立在地上的木头，挨着的几根算一根树干；再从树干出发，顺着木头、树叶一格一格往外走，先走到的归谁就是谁的，枝杈再多也还是同一棵。
 * 往四周多看十二格，树冠伸过区块边界的，两边算出来的是同一根树干。没有树干的小灌木，连在一起的一丛算一棵。
 * 只读世界，什么都不改，在搭区块画面的线程里算。一个区块零点几毫秒。
 */
final class Grove {
    static final byte NOTHING = 0, LEAF = 1, WOOD = 2, GROUND = 3;

    /** 世界里有什么。top 是这一列最高的、挡光的方块有多高（树叶也算），没有就是负数。 */
    interface Land {
        int top(int x, int z);
        byte kind(int x, int y, int z);
    }

    private static final int EDGE = 12, SIDE = 16 + 2 * EDGE, LAYER = SIDE * SIDE, HIGH = 256, DEEP = 96;
    private static final int CLOSE = 5;                     // 木头连着、相距不到这么多格的两根，是一棵树的几条根
    private static final int BUSH = 600;                    // 没有树干、连在一起不超过这么多片的是灌木

    /** 算的时候用的草稿，每个线程一份，用完把动过的地方擦掉。 */
    private static final class Scratch {
        final byte[] kind = new byte[HIGH * LAYER];
        final int[] tree = new int[HIGH * LAYER];
        int[] cells = new int[1 << 14], line = new int[1 << 14], feet = new int[256];
        int[] same = new int[256], atX = new int[256], atZ = new int[256];
        int count, tail, trees;

        void add(int cell) {
            if (count == cells.length) {
                cells = Arrays.copyOf(cells, count * 2);
                line = Arrays.copyOf(line, count * 2);
            }
            cells[count++] = cell;
        }
        int newTree(int x, int z) {
            if (++trees == same.length) {
                same = Arrays.copyOf(same, trees * 2);
                atX = Arrays.copyOf(atX, trees * 2);
                atZ = Arrays.copyOf(atZ, trees * 2);
            }
            same[trees] = trees;
            atX[trees] = x;
            atZ[trees] = z;
            return trees;
        }
        int find(int t) {
            while (same[t] != t) t = same[t] = same[same[t]];
            return t;
        }
        /** 树干的位置取最靠西、再靠北的那一格：从哪边算都一样。 */
        void widen(int t, int x, int z) {
            if (x < atX[t] || x == atX[t] && z < atZ[t]) {
                atX[t] = x;
                atZ[t] = z;
            }
        }
    }
    private static final ThreadLocal<Scratch> SCRATCH = ThreadLocal.withInitial(Scratch::new);

    private final short[][] parts = new short[16][];
    /** 几片叶子、几片没找到归谁。检查用。 */
    final int leaves, lost;

    Grove(Land land, int chunkX, int chunkZ) {
        final Scratch s = SCRATCH.get();
        s.count = s.tail = s.trees = 0;
        int found = 0, missed = 0;
        try {
            final int feet = look(land, s, (chunkX << 4) - EDGE, (chunkZ << 4) - EDGE);
            if (hasLeaf(s)) {
                stand(s, feet);
                if (s.trees > 0) {
                    spread(s);
                    stray(s);
                }
                bushes(s);
                for (int i = 0; i < s.count; i++) {
                    final int c = s.cells[i], x = c % SIDE - EDGE, z = c / SIDE % SIDE - EDGE, y = c / LAYER;
                    if (s.kind[c] != LEAF || x < 0 || x > 15 || z < 0 || z > 15) continue;
                    found++;
                    if (s.tree[c] == 0) { missed++; continue; }
                    final int t = s.find(s.tree[c]);
                    if (parts[y >> 4] == null) parts[y >> 4] = new short[4096];
                    parts[y >> 4][(y & 15) << 8 | z << 4 | x] = (short) (s.atX[t] - EDGE - x + 32 << 6 | s.atZ[t] - EDGE - z + 32);
                }
            }
        } finally {
            for (int i = 0; i < s.count; i++) {
                s.kind[s.cells[i]] = NOTHING;
                s.tree[s.cells[i]] = 0;
            }
        }
        leaves = found;
        lost = missed;
    }

    /** 树干在这片叶子的哪边：东西差几格加 32、南北差几格加 32，各占六位。0 是不知道。 */
    int at(int x, int y, int z) {
        final short[] p = y < 0 || y > 255 ? null : parts[y >> 4];
        return p == null ? 0 : p[(y & 15) << 8 | z << 4 | x];
    }

    /** 从每一列的最高处往下看，看到地面为止，记下木头和树叶。返回有几根木头是立在地上的。 */
    private static int look(Land land, Scratch s, int x0, int z0) {
        int feet = 0;
        for (int z = 0; z < SIDE; z++) for (int x = 0; x < SIDE; x++) {
            final int top = Math.min(HIGH - 1, land.top(x0 + x, z0 + z)), stop = Math.max(0, top - DEEP);
            byte over = NOTHING;
            for (int y = top; y >= stop; y--) {
                final byte k = land.kind(x0 + x, y, z0 + z);
                if (k == GROUND) {
                    if (over == WOOD) {
                        if (feet == s.feet.length) s.feet = Arrays.copyOf(s.feet, feet * 2);
                        s.feet[feet++] = (y + 1) * LAYER + z * SIDE + x;
                    }
                    break;
                }
                if (k != NOTHING) {
                    final int c = y * LAYER + z * SIDE + x;
                    s.kind[c] = k;
                    s.add(c);
                }
                over = k;
            }
        }
        return feet;
    }

    private static boolean hasLeaf(Scratch s) {
        for (int i = 0; i < s.count; i++) {
            final int c = s.cells[i], x = c % SIDE, z = c / SIDE % SIDE;
            if (s.kind[c] == LEAF && x >= EDGE && x < EDGE + 16 && z >= EDGE && z < EDGE + 16) return true;
        }
        return false;
    }

    /** 挨在一起的几根木头是一根粗树干。 */
    private static void stand(Scratch s, int feet) {
        for (int i = 0; i < feet; i++) {
            final int from = s.feet[i];
            if (s.tree[from] != 0) continue;
            final int t = s.newTree(from % SIDE, from / SIDE % SIDE), start = s.tail;
            s.tree[from] = t;
            s.line[s.tail++] = from;
            for (int head = start; head < s.tail; head++) {
                final int c = s.line[head], x = c % SIDE, z = c / SIDE % SIDE;
                s.widen(t, x, z);
                for (int j = 0; j < feet; j++) {                       // 一个区块里没几根，挨个比就行
                    final int d = s.feet[j];
                    if (s.tree[d] != 0 || Math.abs(d % SIDE - x) > 1 || Math.abs(d / SIDE % SIDE - z) > 1 || Math.abs(d / LAYER - c / LAYER) > 3) continue;
                    s.tree[d] = t;
                    s.line[s.tail++] = d;
                }
            }
        }
    }

    /** 先顺着木头走完，再从木头走进树叶。所有树干一起往外走，每次一格。 */
    private static void spread(Scratch s) {
        for (int head = 0; head < s.tail; head++) step(s, s.line[head], true, true);
        for (int head = 0; head < s.tail; head++) step(s, s.line[head], s.kind[s.line[head]] == WOOD, false);
    }

    /** 从 c 往旁边走一格。round 是斜着也走，wood 是只走木头。 */
    private static void step(Scratch s, int c, boolean round, boolean wood) {
        final int x = c % SIDE, z = c / SIDE % SIDE, y = c / LAYER;
        final int t = s.tree[c];
        for (int dy = -1; dy <= 1; dy++) {
            if (y + dy < 0 || y + dy >= HIGH) continue;
            for (int dz = -1; dz <= 1; dz++) {
                if (z + dz < 0 || z + dz >= SIDE) continue;
                for (int dx = -1; dx <= 1; dx++) {
                    if (x + dx < 0 || x + dx >= SIDE || !round && Math.abs(dx) + Math.abs(dy) + Math.abs(dz) != 1) continue;
                    final int d = (y + dy) * LAYER + (z + dz) * SIDE + x + dx;
                    final byte k = s.kind[d];
                    if (k == NOTHING || wood && k != WOOD) continue;
                    if (s.tree[d] == 0) {
                        s.tree[d] = t;
                        s.line[s.tail++] = d;
                    } else if (wood) join(s, t, s.tree[d]);
                }
            }
        }
    }

    /** 两根树干在上面连着，又离得很近，是一棵树的几条根。 */
    private static void join(Scratch s, int a, int b) {
        a = s.find(a);
        b = s.find(b);
        if (a == b || Math.abs(s.atX[a] - s.atX[b]) > CLOSE || Math.abs(s.atZ[a] - s.atZ[b]) > CLOSE) return;
        s.same[b] = a;
        s.widen(a, s.atX[b], s.atZ[b]);
    }

    /** 只斜着挨上、或者隔着一格空的零散叶子，跟着最近的那棵走，不然树上会有孤零零的一片是别的颜色。隔着好几层空的不追，零碎的叶子铺一大片时会很慢。 */
    private static void stray(Scratch s) {
        boolean more = true;
        for (int round = 0; round < 6 && more; round++) {
            final int far = round < 3 ? 1 : 2;
            more = round < 3;
            for (int i = 0; i < s.count; i++) {
                final int c = s.cells[i], t = s.tree[c] == 0 ? near(s, c, far) : 0;
                if (t == 0) continue;
                more = true;
                s.tree[c] = t;
                int head = s.tail;
                for (s.line[s.tail++] = c; head < s.tail; head++) step(s, s.line[head], s.kind[s.line[head]] == WOOD, false);
            }
        }
    }

    /** 离 c 最近的、已经知道归谁的那一格归谁，far 格以内没有就是 0。 */
    private static int near(Scratch s, int c, int far) {
        final int x = c % SIDE, z = c / SIDE % SIDE, y = c / LAYER;
        int best = Integer.MAX_VALUE, t = 0;
        for (int dy = -far; dy <= far; dy++) for (int dz = -far; dz <= far; dz++) for (int dx = -far; dx <= far; dx++) {
            final int d = dx * dx + dy * dy + dz * dz;
            if (d >= best || x + dx < 0 || x + dx >= SIDE || z + dz < 0 || z + dz >= SIDE || y + dy < 0 || y + dy >= HIGH) continue;
            final int who = s.tree[c + dy * LAYER + dz * SIDE + dx];
            if (who != 0) { best = d; t = who; }
        }
        return t;
    }

    /** 剩下的叶子没有树干。一小丛的算灌木，一大片的（人种的树篱、爬满墙的藤）不管。 */
    private static void bushes(Scratch s) {
        for (int i = 0; i < s.count; i++) {
            final int from = s.cells[i];
            if (s.tree[from] != 0) continue;
            final int t = s.newTree(from % SIDE, from / SIDE % SIDE), start = s.tail;
            int lowX = SIDE, lowZ = SIDE, highX = 0, highZ = 0;
            s.tree[from] = t;
            s.line[s.tail++] = from;
            for (int head = start; head < s.tail; head++) {
                final int c = s.line[head], x = c % SIDE, z = c / SIDE % SIDE;
                s.widen(t, x, z);
                lowX = Math.min(lowX, x); highX = Math.max(highX, x); lowZ = Math.min(lowZ, z); highZ = Math.max(highZ, z);
                step(s, c, false, false);
            }
            if (s.tail - start > BUSH || highX - lowX > EDGE - 2 || highZ - lowZ > EDGE - 2) for (int j = start; j < s.tail; j++) s.tree[s.line[j]] = -1;
        }
        for (int i = 0; i < s.count; i++) if (s.tree[s.cells[i]] < 0) s.tree[s.cells[i]] = 0;
    }
}

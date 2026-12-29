package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.minecraft.block.Block;
import net.minecraft.block.material.Material;
import net.minecraft.client.Minecraft;
import net.minecraft.client.particle.EntityFX;
import net.minecraft.client.renderer.Tessellator;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.entity.Entity;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.tileentity.TileEntity;
import net.minecraft.world.IWorldAccess;
import net.minecraft.world.World;
import net.minecraft.world.chunk.Chunk;
import org.lwjgl.opengl.GL11;

import javax.imageio.ImageIO;
import java.io.InputStream;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.ConcurrentModificationException;
import java.util.HashMap;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 火、爆炸和冒烟的机器上面，一股股像素烟团。原版的烟只在人周围十六格以内冒，而且是几粒小黑点，远处的火上面什么都没有。
 * 着火的方块：搭区块画面时顺手记下来（seen，由 mixin/TreeNumber 叫）。机器和爆炸：听游戏在哪里放冒烟、爆炸的粒子，再看是谁放的（Burner）。
 * 烟有多大，看烧的是什么、一共几处：地狱岩上孤零零一处火只有几缕，烧着的大树才有又高又粗的一股（burning、scale）。
 * 每一团在哪、多大全由时间算出来，不用一团团地记。烟借一个粒子的位置画，和别的粒子走同一条路；
 * 照亮、随风吹斜、边上散开是光影的事（program/air）：横着的贴图坐标多出 8，就是烟团。
 */
public final class Smoke {
    private static final int FAR = 160, CEILING = 24, MOST = 2000, POINTS = 8;
    private static final Set<Long> FOUND = ConcurrentHashMap.newKeySet();            // 搭区块画面的线程放进来的，还没看过
    private static Smoke all;
    private static volatile boolean on;

    /** 一处火。free 是头顶上空着几格。 */
    private static final class Fire {
        final int x, y, z;
        int free = -1;
        float fuel;                                                                // 烧的是什么：木头 1，树叶、羊毛 0.7，没有柴（地狱岩）0.1
        Fire(int x, int y, int z) { this.x = x; this.y = y; this.z = z; }
    }
    /** 一处放冒烟粒子的地方：机器、锅炉、熔炉。 */
    private static final class Vent {
        final long id;                                                             // 烟按这个认，口挪了地方也还是原来那股
        final boolean shown;                                                       // 是方块偶尔自己放的，人走远就听不到了
        int cx, cy, cz;
        boolean found, learned;                                                    // 还没听到粒子，是看见机器在烧才记的；这种机器记下来了
        boolean burns, flame, large, alive;                                        // 肯定在烧，或者看见过火苗；看见过火苗；放的是大粒的烟；这会儿在冒
        double x, y, z;
        int sx, sy, sz, light;                                                     // 是哪个方块放的
        Block block;
        float rate, sum;                                                           // 一秒冒几粒；这半秒里冒了几粒
        int last, ticks;
        Vent(int cx, int cy, int cz, int now, boolean burns, boolean shown) { this.cx = cx; this.cy = cy; this.cz = cz; this.burns = burns; this.shown = shown; last = now - 1; sx = cx; sy = cy; sz = cz; id = key(cx, cy, cz); }
    }
    /** 一股烟。 */
    private static final class Plume {
        double x, y, z, phase;                                                     // phase 是冒到第几轮了
        final double[] off = {-9.0, -9.0, -9.0}, back = {-9.0, -9.0, -9.0};        // 最近三回停和重新冒，是在第几轮。中间那段没有烟：灭了以后从根部断开，剩下的升上去散掉
        int gap;
        boolean going = true;
        boolean want;                                                              // 这会儿该不该冒
        float much, big, room, shade, many;                                        // 露出来几成；多大一股（scale）；头顶有几格高可以升，不受限是 99；烟有多白；一共几团
        float thick = 1.0F, glow = 1.0F, lit = 1.0F;                               // 有多实，没有柴的火只有淡淡几缕；刚冒出来时映着多少火光；火还在不在，灭了光就没了
        int points, seed, sky, over;                                               // 这里照得到多少天光，0 到 240；升到上面以后照得到多少
        final float[] dx = new float[POINTS], dy = new float[POINTS], dz = new float[POINTS];                 // 从哪几处冒出来
        final float[] wall = {99.0F, 99.0F, 99.0F, 99.0F};                          // 屋里的烟，西、东、北、南各离墙几格
        boolean fresh = true;
    }

    /** 一次爆炸炸出来的烟。挨着接连炸的并成一团，越炸越大。 */
    private static final class Blast {
        static final int PUFFS = 130;
        final double x, y, z;
        final int seed, tick;
        boolean sure;                                                              // 肯定是真炸了
        int blocks, told;                                                          // 炸到几个方块；其中游戏报过来几个
        boolean more;                                                              // 又炸了，坑变大了
        float size;                                                                // 长到多大了
        double age;
        float[] reach, roof, sky, toReach, toRoof, toSky;                          // 每一团能飞出去几格，停下来的地方头顶空着几格（99 是没有东西挡），照得到多少天光
        Blast(double x, double y, double z, int blocks, int tick, boolean sure) { this.x = x; this.y = y; this.z = z; this.blocks = blocks; this.tick = tick; this.sure = sure; seed = (int) (x * 73.0 + z * 179.0) * 31 + tick; }
        float full() { return (float) Math.max(0.55, Math.min(4.5, Math.cbrt(blocks / 60.0))); }
        static double wide(double size) { return 1.2 + 2.6 * size; }
        /** 第 i 团往哪边飞，返回飞到多远（1 是最外面）。两串互不相干的小数，前多少个都铺得匀，团数变多时老的不挪地方。 */
        double way(int i, double[] to) {
            final double turn = i * 0.5698402910 % 1.0 * 6.2831853, uy = -0.15 + 1.15 * Math.pow((i * 0.7548776662 + 0.5) % 1.0, 0.62), flat = Math.sqrt(1.0 - uy * uy);                // 0.62 次方：顶上多放一些，不然中间缺一道口
            to[0] = Math.cos(turn) * flat;
            to[1] = uy;
            to[2] = Math.sin(turn) * flat;
            final double r = chance(seed + i, 6);
            return i % 4 == 0 ? 0.15 + 0.55 * r : 0.15 + 0.85 * Math.sqrt(r);        // 四团里有一团填在里头
        }
    }

    /** 蒸汽机车一路留下来的一团。 */
    private static final class Wisp {
        final double x, y, z, born;
        final int seed, sky, room;
        Wisp(double x, double y, double z, double born, int seed, int sky, int room) { this.x = x; this.y = y; this.z = z; this.born = born; this.seed = seed; this.sky = sky; this.room = room; }
    }

    private final Minecraft mc = Minecraft.func_71410_x();
    private final Map<Long, Fire> fires = new HashMap<>();
    private final List<Fire> order = new ArrayList<>();
    private final Map<Long, Vent> vents = new LinkedHashMap<>();                    // 按先来后到
    private final Map<Long, Integer> deaf = new HashMap<>();                        // 问过了不算烟的地方，到第几刻再问
    private final Burner burner = new Burner();
    private Vent recent;                                                           // 刚刚冒过一粒的
    private Blast counting;                                                        // 正在数炸到几个方块的那次，和是哪一刻
    private int counted;
    private final Map<Long, Plume> plumes = new HashMap<>();
    private final List<Plume> near = new ArrayList<>();                             // 从近到远
    private final List<Blast> blasts = new ArrayList<>();
    private final ArrayDeque<Wisp> trail = new ArrayDeque<>();
    private World world;
    private Ghost ghost;
    private DynamicTexture picture;
    private Thread main;
    private int now, turn, drawn, asked, loaded = Integer.MIN_VALUE, bang = Integer.MIN_VALUE;             // asked 是这一刻问了几回；bang 是上一声爆炸在第几刻
    private double bx, by, bz;
    private String pack;
    private double clock;
    private long last;
    private boolean broken;
    // 一帧里要画的团，每团 13 个数
    private final float[] puffs = new float[MOST * 13];
    private final long[] far = new long[MOST];
    private int count;

    private Smoke() { }

    static void install() throws Exception {
        all = new Smoke();
        FMLCommonHandler.instance().bus().register(all);
    }

    private static long key(int x, int y, int z) { return (x & 0x3FFFFFFL) << 38 | (z & 0x3FFFFFFL) << 12 | y & 0xFFFL; }

    /** 搭区块画面时，每个方块都会经过这里。在搭画面的线程里调用。 */
    public static void seen(Block block, int x, int y, int z) {
        if (on && block != null && block.func_149688_o() == Material.field_151581_o) FOUND.add(key(x, y, z));
    }

    // ---------- 找出哪里该冒烟 ----------

    @SubscribeEvent
    public void tick(TickEvent.ClientTickEvent event) {
        if (event.phase != TickEvent.Phase.END || broken) return;
        try {
            if (Iris.getShaderPackLoadId() != loaded || !Objects.equals(Iris.getCurrentPackName(), pack)) {
                loaded = Iris.getShaderPackLoadId();
                pack = Iris.getCurrentPackName();
                final String much = Season.option("SMOKE");
                final boolean want = much != null && !much.equals("0");
                final boolean anew = want && !on && mc.field_71441_e != null;
                on = want;
                if (anew) mc.field_71438_f.func_72712_a();                         // 关着的时候没记，区块重搭一遍才知道哪里着着火
            }
            final World w = mc.field_71441_e;
            final Entity me = mc.field_71451_h;
            if (w != world) enter(w);
            if (w == null || me == null || !on) { forget(); return; }
            if (mc.func_147113_T()) return;
            now++;
            asked = 0;
            main = Thread.currentThread();
            if (ghost == null || !(plumes.isEmpty() && blasts.isEmpty() && trail.isEmpty()) && now - drawn > 100) {                         // 换了世界，或者被别的模组清出去了
                drawn = now;
                if (ghost != null) ghost.func_70106_y();
                mc.field_71452_i.func_78873_a(ghost = new Ghost(w));
            }
            ghost.func_70107_b(me.field_70165_t, me.field_70163_u, me.field_70161_v);
            gather(w, me);
            blasts.removeIf(b -> !b.sure && b.told < 4);
            for (Blast b : blasts) settle(w, b);
            look(w, me);
            if (now % 200 == 0) deaf.values().removeIf(until -> until <= now);
            if (now % 10 == 0) {
                group(w);
                for (Plume p : plumes.values()) if (p.going != p.want) {
                    p.going = p.want;
                    if (!p.going) p.off[p.gap = (p.gap + 1) % 3] = p.phase;
                    p.back[p.gap] = p.going ? p.phase : Double.MAX_VALUE;
                }
                rank(me);
            }
            plumes.values().removeIf(p -> {
                if (p.going) p.much += (1.0F - p.much) * 0.035F;
                p.lit += ((p.going ? 1.0F : 0.0F) - p.lit) * 0.2F;
                return !p.going && p.phase - p.off[p.gap] > 1.0;
            });
        } catch (RuntimeException | LinkageError e) {
            stop(e);
        }
    }

    private void forget() {
        FOUND.clear();
        fires.clear();
        order.clear();
        near.clear();
        vents.clear();
        deaf.clear();
        plumes.clear();
        blasts.clear();
        trail.clear();
        recent = null;
        counting = null;
    }

    private void stop(Throwable e) {
        broken = true;
        on = false;
        forget();
        if (ghost != null) ghost.func_70106_y();
        if (world != null) world.func_72848_b(ear);
        world = null;
        ghost = null;
        LumenFix.LOG.error("画烟时出错，已停用", e);
    }

    private void enter(World w) {
        if (world != null) world.func_72848_b(ear);
        world = w;
        fires.clear();
        order.clear();
        near.clear();
        vents.clear();
        deaf.clear();
        plumes.clear();
        blasts.clear();
        trail.clear();
        recent = null;
        counting = null;
        ghost = null;
        if (w != null) w.func_72954_a(ear);
    }

    /** 新找到的收进来；老的轮着看，一秒看一遍：还着着没有，头顶空着几格。 */
    private void gather(World w, Entity me) {
        for (Iterator<Long> i = FOUND.iterator(); i.hasNext(); ) {
            final long k = i.next();
            i.remove();
            if (fires.containsKey(k) || order.size() >= 6000) continue;
            final Fire f = new Fire((int) (k >> 38), (int) (k & 0xFFFL), (int) (k << 26 >> 38));
            fires.put(k, f);
            order.add(f);
        }
        for (int n = order.size() / 20 + 1; n > 0 && !order.isEmpty(); n--) {
            turn = turn >= order.size() - 1 ? 0 : turn + 1;
            final Fire f = order.get(turn);
            final double dx = f.x - me.field_70165_t, dz = f.z - me.field_70161_v;
            if (dx * dx + dz * dz > 220.0 * 220.0 || !w.func_72899_e(f.x, f.y, f.z) || w.func_147439_a(f.x, f.y, f.z).func_149688_o() != Material.field_151581_o) {
                fires.remove(key(f.x, f.y, f.z));
                order.set(turn, order.get(order.size() - 1));
                order.remove(order.size() - 1);
            } else {
                f.free = free(w, f.x, f.y, f.z);
                f.fuel = burning(w, f.x, f.y, f.z);
            }
        }
    }

    /** 这处火烧的是什么。挨着木头才算真的在烧东西，烟大；地狱岩、永远不灭的火没有柴，只有几缕。 */
    private static float burning(World w, int x, int y, int z) {
        float most = 0.10F;
        for (int i = 0; i < 6; i++) {
            final Material m = w.func_147439_a(x + (i == 0 ? 1 : i == 1 ? -1 : 0), y + (i == 2 ? 1 : i == 3 ? -1 : 0), z + (i == 4 ? 1 : i == 5 ? -1 : 0)).func_149688_o();
            if (m == Material.field_151575_d) return 1.0F;
            if (m == Material.field_151584_j || m == Material.field_151580_n || m == Material.field_151582_l) most = 0.7F;
        }
        return most;
    }

    /** 一股烟有多大，看这一带一共烧着多少：一处没有柴的火 0.18，一处烧着木头的 0.25，十二处是 1，六十处以上 2.5。 */
    static float scale(float burning) { return Math.max(0.18F, Math.min(2.5F, (float) Math.pow(burning / 12.0, 0.55))); }

    /** 头顶空着几格，通到天上就是 99。碰到不透光的整块方块就到头，树叶、玻璃板、活板门不算。洞里、下界、很高的厂房，看不到顶也不算通天。 */
    private static int free(World w, int x, int y, int z) {
        for (int i = 1; i <= CEILING; i++) if (w.func_147439_a(x, y + i, z).func_149662_c()) return i - 1;
        return w.func_72976_f(x, z) - y > CEILING ? CEILING : 99;
    }

    /** 烟从多高的地方开始露在风里。四面三格以内都有墙，就是在烟囱、天井里，从最矮的那一边的口上冒出来。树荫底下不算。 */
    private static int mouth(World w, int x, int y, int z) {
        int rim = Integer.MAX_VALUE;
        for (int i = 0; i < 4; i++) {
            int high = 0;
            boolean wall = false;
            for (int d = 1; d <= 3; d++) {
                final int ax = x + (i < 2 ? (i * 2 - 1) * d : 0), az = z + (i < 2 ? 0 : (i * 2 - 5) * d);
                high = Math.max(high, w.func_72976_f(ax, az));
                wall |= w.func_147439_a(ax, y + 1, az).func_149662_c();
            }
            if (!wall) return y;
            rim = Math.min(rim, high);
        }
        return Math.min(rim, y + CEILING);
    }

    /** 半秒一次：挨着的火并成一股，机器各是一股。一股有多大，看周围十来格里一共烧着多少，整棵树、整片林子烧起来才有大烟。 */
    private void group(World w) {
        for (Plume p : plumes.values()) p.want = false;
        final Map<Long, List<Fire>> cells = new HashMap<>();
        final Map<Long, Float> heat = new HashMap<>();
        for (Fire f : order) {
            if (f.free < 0) continue;
            cells.computeIfAbsent(key(f.x >> 2, f.y >> 2, f.z >> 2), k -> new ArrayList<>()).add(f);
            heat.merge(key(f.x >> 3, f.y >> 3, f.z >> 3), f.fuel, Float::sum);
        }
        for (Map.Entry<Long, List<Fire>> e : cells.entrySet()) {
            final List<Fire> in = e.getValue();
            float here = 0.0F, around = 0.0F, fuel = 0.0F;
            int room = 0;
            for (Fire f : in) {
                here += f.fuel * (f.free >= 3 ? 1.0F : 0.3F);
                fuel += f.fuel / in.size();
                room = Math.max(room, f.free);
            }
            if (room < 2) continue;
            final Fire any = in.get(0);
            for (int i = 0; i < 27; i++) around += heat.getOrDefault(key((any.x >> 3) + i % 3 - 1, (any.y >> 3) + i / 3 % 3 - 1, (any.z >> 3) + i / 9 - 1), 0.0F);
            final Plume p = plumes.computeIfAbsent(e.getKey(), k -> new Plume());
            in.sort((a, b) -> Integer.compare(b.free, a.free));
            p.points = Math.min(POINTS, in.size());
            double x = 0.0, y = 0.0, z = 0.0;
            for (int i = 0; i < p.points; i++) { x += in.get(i).x + 0.5; y += in.get(i).y + 0.7; z += in.get(i).z + 0.5; }
            final float big = scale(around);
            p.thick = Math.min(1.0F, 0.30F + 0.75F * fuel);
            place(p, w, x / p.points, y / p.points, z / p.points, room, 0.40F, big, (float) Math.min(95.0, (4.0 * p.thick + 15.0 * Math.pow(here, 0.88)) / (0.6 + 0.4 * big)));
            for (int i = 0; i < p.points; i++) {
                p.dx[i] = (float) (in.get(i).x + 0.5 - p.x);
                p.dy[i] = Math.max(0.0F, (float) (in.get(i).y + 0.7 - p.y));
                p.dz[i] = (float) (in.get(i).z + 0.5 - p.z);
            }
        }
        for (Blast b : blasts) {                                                   // 烟团升走以后，坑里还要冒一阵
            if (b.age > 4.0 + 5.0 * b.size || b.reach == null) continue;
            final int x = (int) Math.floor(b.x), z = (int) Math.floor(b.z);
            int y = (int) Math.floor(b.y);
            final int low = y - 2 - (int) Blast.wide(b.size);
            while (y > low && !solid(w, b.x, y - 1, b.z)) y--;
            final int room = free(w, x, y, z);
            if (y == low || room < 2) continue;                                    // 半空中炸的、把地板炸穿了的，没有坑
            final Plume p = plumes.computeIfAbsent(key(x, (int) Math.floor(b.y), z) ^ 0x8000000000000L, k -> new Plume());
            p.points = 1;
            p.glow = (float) Math.max(0.0, 0.5 - b.age * 0.12);
            place(p, w, b.x, y + 0.3, b.z, room, 0.27F, Math.min(1.4F, 0.25F + 0.30F * b.size), Math.min(40.0F, 10.0F + 8.0F * b.size));
        }
        final List<Vent> live = new ArrayList<>();
        for (Iterator<Vent> i = vents.values().iterator(); i.hasNext(); ) {
            final Vent v = i.next();
            final int quiet = now - v.last;
            if (v.shown && w.func_72938_d(v.sx, v.sz).func_76621_g()) { v.alive = false; continue; }                  // 走远了，区块没了。记着，回来不用再凑近看一遍
            final int still = v.shown ? burner.still(w, v.sx, v.sy, v.sz, v.block, v.light) : quiet <= 40 ? 1 : 0;
            v.alive = still > 0 || still == -1 && quiet <= 200;
            if (still == -2 || !v.alive && !v.shown && quiet > 400) { i.remove(); continue; }
            v.rate = v.shown ? v.large ? 6.0F : 1.5F : v.rate + (v.sum * 2.0F - v.rate) * 0.2F;                  // 偶尔放的，放得多密只和人离多远有关，不能当真
            v.sum = 0.0F;
            if (v.shown && !v.learned && !v.found && v.alive && still > 0 && (v.burns || v.large)) {                   // 同一种机器在别处烧着，也该冒烟
                final TileEntity t = w.func_147438_o(v.sx, v.sy, v.sz);
                if (t != null) burner.learn(t);
                v.learned = true;
            }
            if ((v.burns || v.large) && v.ticks >= (v.shown ? 2 : 3)) live.add(v);                               // 这会儿停着的也留着当记号，一排炉子头一台熄了，整股烟不会换一股重来
        }
        final boolean[] in = new boolean[live.size()];
        for (int i = 0; i < in.length; i++) {                                      // 挨着的几处并成一股：一台机器常常几面都冒，一排熔炉合起来才像样
            if (in[i]) continue;
            final Vent v = live.get(i);
            final List<Vent> of = new ArrayList<>();
            double x = 0.0, y = 0.0, z = 0.0;
            float rate = 0.0F, most = 0.0F;
            int room = 0;
            boolean flame = false;
            for (int j = i; j < in.length; j++) {
                final Vent o = live.get(j);
                if (in[j] || Math.abs(o.x - v.x) > 2.6 || Math.abs(o.y - v.y) > 2.6 || Math.abs(o.z - v.z) > 2.6) continue;
                in[j] = true;
                if (!o.alive) continue;
                of.add(o);
                x += o.x * o.rate;
                y += o.y * o.rate;
                z += o.z * o.rate;
                rate += o.rate;
                flame |= o.flame;
                most = Math.max(most, o.rate);
                room = Math.max(room, free(w, o.cx, o.cy, o.cz));
            }
            if (room < 5 || rate <= 0.0F) continue;                                // 屋里的机器不管，不然满屋子是烟
            final Plume p = plumes.computeIfAbsent(v.id ^ 0x4000000000000L, k -> new Plume());
            place(p, w, x / rate, y / rate, z / rate, room, 0.21F, Math.min(0.75F, 0.18F + rate * 0.025F), Math.min(28.0F, 11.0F + rate));            // 熔炉细细一缕，要密一些才连得成；消声仓中等的一股
            p.glow = flame ? 0.3F : 0.0F;
            p.points = 0;
            for (Vent o : of) if (o.rate > most * 0.3F && p.points < POINTS) {
                p.dx[p.points] = (float) (o.x - p.x);
                p.dy[p.points] = Math.max(0.0F, (float) (o.y - p.y));
                p.dz[p.points++] = (float) (o.z - p.z);
            }
        }
    }

    /** 粒子要走到跟前才有，光靠听，从远处回来就看不到自己家在冒烟。所以还挨个看四周区块里的机器，两秒看一遍：会冒烟的那几种，正烧着就算一个口。
        不能用世界里那份“每刻更新”的名单，格雷的锅炉、焦炉在客户端不更新，不在里面。 */
    private void look(World w, Entity me) {
        final int side = 23, px = (int) Math.floor(me.field_70165_t) >> 4, pz = (int) Math.floor(me.field_70161_v) >> 4;
        final List<TileEntity> hot = new ArrayList<>();
        for (int i = now % 40; i < side * side; i += 40) {
            final Chunk c = w.func_72964_e(px + i % side - side / 2, pz + i / side - side / 2);
            if (c.func_76621_g()) continue;
            try {
                for (Object o : c.field_150816_i.values()) {
                    final TileEntity t = (TileEntity) o;
                    if (t != null && !t.func_145837_r() && burner.smoky(t)) hot.add(t);
                }
            } catch (ConcurrentModificationException ignored) { }                  // 搭区块画面的线程正往里添，两秒后再看
        }
        for (TileEntity t : hot) {
            final int x = t.field_145851_c, y = t.field_145848_d, z = t.field_145849_e;
            final Block b = w.func_147439_a(x, y, z);
            if (!burner.burning(w, x, y, z, b)) continue;
            boolean known = false;
            for (Vent v : vents.values()) known |= v.sx == x && v.sy == y && v.sz == z;
            if (known) continue;
            if (!spare()) return;
            final Vent v = new Vent(x, y + 1, z, now, true, true);
            if (vents.putIfAbsent(v.id, v) != null) continue;
            v.x = x + 0.5;
            v.y = y + 1.05;
            v.z = z + 0.5;
            v.sy = y;
            v.block = b;
            v.light = Burner.light(w, x, y, z, b);
            v.ticks = 2;
            v.found = v.flame = true;
        }
    }

    /** 团数有上限，先紧着近处的。 */
    private void rank(Entity me) {
        near.clear();
        near.addAll(plumes.values());
        near.sort((a, b) -> Double.compare(away(a, me), away(b, me)));
    }
    private static double away(Plume p, Entity me) {
        final double x = p.x - me.field_70165_t, y = p.y - me.field_70163_u, z = p.z - me.field_70161_v;
        return x * x + y * y + z * z;
    }

    private void place(Plume p, World w, double x, double y, double z, int room, float shade, float big, float many) {
        final int cx = (int) Math.floor(x), cy = (int) Math.floor(y), cz = (int) Math.floor(z);
        final double base = room >= 99 ? Math.max(y, mouth(w, cx, cy, cz)) : y;
        p.sky = w.func_72802_i(cx, (int) Math.floor(base) + 1, cz, 0) >> 16 & 0xFF;
        p.over = w.func_72802_i(cx, (int) Math.floor(base) + Math.max(1, Math.min(room, 2 + (int) (6.0F * big))), cz, 0) >> 16 & 0xFF;
        if (p.fresh) { p.x = x; p.y = base; p.z = z; p.room = room; p.seed = (int) (Double.doubleToLongBits(x * 31.7 + z * 17.3 + y) >>> 20) & 0xFFFF; p.fresh = false; }
        p.x += (x - p.x) * 0.3;
        p.y += (base - p.y) * 0.3;
        p.z += (z - p.z) * 0.3;
        p.room = room >= 99 ? 99.0F : p.room >= 99.0F ? room : p.room + (room - p.room) * 0.3F;
        p.shade = shade;
        p.want = true;
        p.big = p.big == 0.0F ? big : p.big + (big - p.big) * 0.12F;
        p.many = p.many == 0.0F ? many : p.many + (many - p.many) * 0.2F;
        for (int i = 0; i < 4; i++) {                                              // 屋里的烟不能从墙里穿出去
            int d = 1;
            while (room < 99 && d <= 8 && !w.func_147439_a(cx + (i == 0 ? -d : i == 1 ? d : 0), cy + 1, cz + (i == 2 ? -d : i == 3 ? d : 0)).func_149662_c()) d++;
            p.wall[i] = room >= 99 || d > 8 ? 99.0F : d - 0.5F;
        }
    }

    /** 游戏在哪里放了冒烟的粒子。离得再远也听得见：远处的粒子游戏自己不画，可是照样报出来。 */
    private void heard(String what, double x, double y, double z) {
        if ("hugeexplosion".equals(what) || "largeexplode".equals(what)) {          // 首领倒下、剪蘑菇牛也放这两种。真炸了的：刚响过一声，或者是管爆炸的代码放的，或者接着报出好几个炸到的方块
            blast(x, y, z, what.charAt(0) == 'h', now == bang && (x - bx) * (x - bx) + (y - by) * (y - by) + (z - bz) * (z - bz) < 16.0 || burner.explosion());
            return;
        }
        if (counting != null && counted == now) {                                  // 爆炸的同一刻，每个炸到的方块都会放一粒，数一数就知道炸得多大
            if ("explode".equals(what)) { counting.blocks++; counting.told++; counting.more = true; }
            return;
        }
        final boolean large = "largesmoke".equals(what), flame = "flame".equals(what);
        if (!large && !flame && !"smoke".equals(what)) return;
        final int cx = (int) Math.floor(x), cy = (int) Math.floor(y), cz = (int) Math.floor(z);
        final long k = key(cx, cy, cz);
        Vent v = vents.get(k);
        if (flame) {                                                               // 火苗和烟挨着放，可能刚好隔着格子的边
            if (v == null && recent != null && recent.last == now && Math.abs(recent.x - x) < 0.8 && Math.abs(recent.y - y) < 0.8 && Math.abs(recent.z - z) < 0.8) v = recent;
            if (v != null) v.burns = v.flame = true;
            return;
        }
        if (v == null) {
            if (deaf.getOrDefault(k, 0) > now || asked >= 6) return;
            final Material m = world.func_147439_a(cx, cy, cz).func_149688_o();
            if (m == Material.field_151581_o || m == Material.field_151594_q) return;                           // 火另外算；火把、红石灯这类到处都是，不冒
            asked++;
            final int who = burner.who();
            if (who == Burner.MOVING) { trail(x, y, z); return; }
            if (who == Burner.NOT || who == Burner.BEING) { deaf.put(k, now + (who == Burner.NOT ? 600 : 20)); return; }                  // 生物会走开，别把这儿的机器也耽误了
            if (!spare()) return;
            v = new Vent(cx, cy, cz, now, who == Burner.SURE, burner.shown);
            v.x = x;
            v.y = y;
            v.z = z;
            source(v);
            for (Vent o : vents.values()) if (o.found && o.sx == v.sx && o.sy == v.sy && o.sz == v.sz) {                 // 早就看见它在烧了，把口挪到真冒烟的地方
                vents.remove(key(o.cx, o.cy, o.cz));
                o.cx = cx;
                o.cy = cy;
                o.cz = cz;
                o.found = false;
                v = o;
                break;
            }
            vents.put(k, v);
        }
        if (now != v.last) {
            if (now - v.last > 100 && !v.shown) v.ticks = 0;
            v.ticks++;
            v.last = now;
        }
        recent = v;
        v.found = false;
        v.large |= large;
        v.sum += large ? 1.0F : 0.35F;
        v.x += (x - v.x) * 0.1;
        v.y += (y - v.y) * 0.1;
        v.z += (z - v.z) * 0.1;
    }

    /** 还记得下新的口吗。记满了就忘掉最早的一个没在冒的。 */
    private boolean spare() {
        if (vents.size() < 256) return true;
        for (Map.Entry<Long, Vent> e : vents.entrySet()) if (!e.getValue().alive) { vents.remove(e.getKey()); return true; }
        return false;
    }

    /** 粒子是哪个方块放的：它自己这一格有东西就是那个，不然是贴得最近的一面外面那个。存着数据的优先，贴着地面放的粒子不会认成地板。 */
    private void source(Vent v) {
        final double fx = v.x - v.cx, fy = v.y - v.cy, fz = v.z - v.cz;
        final double[] gap = {0.0, fx, 1.0 - fx, fy, 1.0 - fy, fz, 1.0 - fz};
        double best = 9.0;
        for (int i = 0; i < 7; i++) {
            final int x = v.cx + (i == 1 ? -1 : i == 2 ? 1 : 0), y = v.cy + (i == 3 ? -1 : i == 4 ? 1 : 0), z = v.cz + (i == 5 ? -1 : i == 6 ? 1 : 0);
            final Block b = world.func_147439_a(x, y, z);
            final double far = gap[i] + (world.func_147438_o(x, y, z) == null ? 2.0 : 0.0);
            if (far >= best || b.func_149688_o() == Material.field_151579_a) continue;
            best = far;
            v.sx = x;
            v.sy = y;
            v.sz = z;
            v.block = b;
        }
        if (v.block != null) v.light = Burner.light(world, v.sx, v.sy, v.sz, v.block);
    }

    /** 会跑的东西冒的烟，跑到哪儿留到哪儿。粒子隔几格才有一粒，中间补上几团，不然断成一颗颗珠子。 */
    private void trail(double x, double y, double z) {
        final int cx = (int) Math.floor(x), cy = (int) Math.floor(y), cz = (int) Math.floor(z), sky = world.func_72802_i(cx, cy + 3, cz, 0) >> 16 & 0xFF, room = free(world, cx, cy, cz), seed = (int) (x * 73.0 + z * 179.0) * 31 + now * 7;
        Wisp from = null;
        int back = 0;
        for (Iterator<Wisp> i = trail.descendingIterator(); i.hasNext() && from == null && back++ < 80; ) {               // 刚刚就在旁边冒过的，是同一辆车
            final Wisp s = i.next();
            if (clock - s.born > 0.9) continue;
            if ((s.x - x) * (s.x - x) + (s.y - y) * (s.y - y) + (s.z - z) * (s.z - z) < 36.0) from = s;
        }
        final double gap = from == null ? 0.0 : Math.sqrt((from.x - x) * (from.x - x) + (from.y - y) * (from.y - y) + (from.z - z) * (from.z - z));
        if (from != null && gap < 0.2 && clock - from.born < 0.3) return;            // 停着不动，不用攒那么多
        final int n = Math.max(1, (int) Math.ceil(gap / 0.55));
        for (int i = 1; i <= n; i++) {
            final double f = (double) i / n;
            if (trail.size() >= 320) trail.poll();
            trail.add(from == null ? new Wisp(x, y, z, clock, seed, sky, room) : new Wisp(from.x + (x - from.x) * f, from.y + (y - from.y) * f, from.z + (z - from.z) * f, from.born + (clock - from.born) * f, seed + i * 977, sky, room));
        }
    }

    /** 爆炸了：苦力怕、TNT、机器超压、锅炉、反应堆，都会放这两种粒子之一。大爆炸后面几刻还会接着放小的，不能当成又炸了一次。 */
    private void blast(double x, double y, double z, boolean huge, boolean sure) {
        final Material at = world.func_147439_a((int) Math.floor(x), (int) Math.floor(y), (int) Math.floor(z)).func_149688_o();
        if (at == Material.field_151586_h || at == Material.field_151587_i) return;                               // 水底下炸的没有烟
        for (Blast b : blasts) if (now - b.tick < 40 && (b.x - x) * (b.x - x) + (b.y - y) * (b.y - y) + (b.z - z) * (b.z - z) < 144.0) {
            if (!sure) return;
            b.sure = b.more = true;                                                // 接着又炸了一个，算在一起
            b.blocks += huge ? 30 : 4;
            counting = b;
            counted = now;
            return;
        }
        if (blasts.size() >= 12) blasts.remove(0);
        blasts.add(counting = new Blast(x, y, z, huge ? 30 : 4, now, sure));
        counted = now;
    }

    private static boolean solid(World w, double x, double y, double z) { return w.func_147439_a((int) Math.floor(x), (int) Math.floor(y), (int) Math.floor(z)).func_149662_c(); }

    /** 坑炸出来以后，量量每一团会碰到什么：不能穿墙，也不能从屋顶钻出去。过一会儿再量两次，顶上可能塌了。 */
    private void settle(World w, Blast b) {
        final int t = now - b.tick, first = b.told > 0 ? 1 : 4;                    // 游戏报过炸到哪些方块的，客户端当场就挖好了坑；没报的，要等服务器把坑发过来
        if (t == 3 && b.told == 0 && b.blocks == 30) {                             // 反应堆那种，只能量坑有多大
            double sum = 0.0;
            int hit = 0;
            for (int i = 0; i < 9; i++) {
                final double a = i * 0.785398, flat = i == 8 ? 0.0 : 0.8, down = i == 8 ? -1.0 : -0.6;
                double d = 0.5;
                while (d < 40.0 && !solid(w, b.x + Math.cos(a) * flat * d, b.y + down * d, b.z + Math.sin(a) * flat * d)) d += 0.5;
                if (d >= 40.0) continue;                                           // 半空中，底下没有东西
                hit++;
                sum += d;
            }
            if (hit > 5) b.blocks = Math.max(30, (int) (2.5 * Math.pow(sum / hit, 3.0)));
        }
        final float full = b.full();
        b.size += b.size == 0.0F ? full : (full - b.size) * 0.2F;
        if (t == first || t == 14 || t == 40 || b.more && t > first) {
            final double[] to = new double[3];
            b.more = false;
            b.toReach = new float[Blast.PUFFS];
            b.toRoof = new float[Blast.PUFFS];
            b.toSky = new float[Blast.PUFFS];
            for (int i = 0; i < Blast.PUFFS; i++) {
                final double far = b.way(i, to) * Blast.wide(full);
                double go = 0.0;
                while (go < far + 3.0 && !solid(w, b.x + to[0] * (go + 0.5), b.y + to[1] * (go + 0.5), b.z + to[2] * (go + 0.5))) go += 0.5;
                b.toReach[i] = go < far + 3.0 ? (float) Math.max(0.0, go - 0.3) : 99.0F;                // 多看三格：停在墙边上的也不能画得太大
                final double out = Math.min(far, go), y = b.y + to[1] * out;
                int up = 1;
                while (up <= 16 && !solid(w, b.x + to[0] * out, y + up, b.z + to[2] * out)) up++;
                b.toRoof[i] = up > 16 ? 99.0F : (float) (Math.floor(y) + up - y);
                b.toSky[i] = w.func_72802_i((int) Math.floor(b.x + to[0] * out), (int) Math.floor(y) + Math.min(up, 6) - 1, (int) Math.floor(b.z + to[2] * out), 0) >> 16 & 0xFF;
            }
            if (b.reach == null) { b.reach = b.toReach.clone(); b.roof = b.toRoof.clone(); b.sky = b.toSky.clone(); }
        }
        if (b.reach != null) for (int i = 0; i < Blast.PUFFS; i++) {
            if (b.toReach[i] < b.reach[i]) b.reach[i] = Math.min(b.reach[i], (float) Blast.wide(b.size));       // 从没有东西挡变成有，就从现在飞到的地方往回收，不从 99 慢慢降
            b.reach[i] += b.toReach[i] < b.reach[i] ? (b.toReach[i] - b.reach[i]) * 0.5F : Math.min(0.6F, (b.toReach[i] - b.reach[i]) * 0.15F);           // 挡着的东西没了，也一点点往外散
            b.roof[i] += b.toRoof[i] < b.roof[i] ? (b.toRoof[i] - b.roof[i]) * 0.25F : Math.min(1.0F, (b.toRoof[i] - b.roof[i]) * 0.15F);
            b.sky[i] += (b.toSky[i] - b.sky[i]) * 0.15F;
        }
    }

    // ---------- 画 ----------

    /** 0 到 1 之间的随机数，同样的输入总是同样的结果。 */
    private static float chance(int a, int b) {
        int h = a * 0x27D4EB2D ^ b * 0x165667B1;
        h = (h ^ h >>> 15) * 0x85EBCA6B;
        h = (h ^ h >>> 13) * 0xC2B2AE35;
        return ((h ^ h >>> 16) & 0xFFFFFF) / 16777216.0F;
    }

    private void draw(Tessellator t, float part, float rx, float rxz, float rz, float ryz, float rxy) {
        final Entity me = mc.field_71451_h;
        drawn = now;
        if (!on || broken || me == null || world == null || plumes.isEmpty() && blasts.isEmpty() && trail.isEmpty()) return;
        final long at = System.nanoTime();
        final double passed = mc.func_147113_T() ? 0.0 : Math.max(0.0, Math.min(0.1, (at - last) / 1e9));
        clock += passed;
        last = at;
        final double ex = me.field_70142_S + (me.field_70165_t - me.field_70142_S) * part, ey = me.field_70137_T + (me.field_70163_u - me.field_70137_T) * part, ez = me.field_70136_U + (me.field_70161_v - me.field_70136_U) * part;
        final double r = Math.toRadians(me.field_70177_z), q = Math.toRadians(me.field_70125_A), way = mc.field_71474_y.field_74320_O == 2 ? -1.0 : 1.0;           // 按两次 F5，是从前面往回看
        final double fx = -Math.sin(r) * Math.cos(q) * way, fy = -Math.sin(q) * way, fz = Math.cos(r) * Math.cos(q) * way;
        final float rain = world.func_72867_j(part);
        count = 0;
        for (Blast b : blasts) { b.age += passed; burst(b, b.x - ex, b.y - ey, b.z - ez, rain); }
        blasts.removeIf(b -> b.age > 15.0 * (0.7 + 0.3 * b.size) + 1.0);
        for (Wisp s : trail) wisp(s, s.x - ex, s.y - ey, s.z - ez, rain);
        while (!trail.isEmpty() && clock - trail.peek().born > 6.0) trail.poll();
        for (Plume p : near) { p.phase += passed / (4.5 + 4.5 * Math.pow(p.big, 0.7)); puff(p, p.x - ex, p.y - ey, p.z - ez, fx, fy, fz, rain); }
        if (count == 0) return;
        Arrays.sort(far, 0, count);
        final int was = GL11.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        final boolean blend = GL11.glIsEnabled(GL11.GL_BLEND), writes = GL11.glGetInteger(0x0B72) != 0;
        if (picture == null) picture = picture();
        GL11.glBindTexture(GL11.GL_TEXTURE_2D, picture.func_110552_b());
        GL11.glEnable(GL11.GL_BLEND);
        GL11.glBlendFunc(0x302, 0x303);
        GL11.glDepthMask(false);
        GL11.glAlphaFunc(0x204, 0.003921569F);
        t.func_78382_b();
        for (int n = count - 1; n >= 0; n--) {                                     // 远的先画
            final int i = (int) (far[n] & 0xFFFF) * 13;
            final float x = puffs[i], y = puffs[i + 1], z = puffs[i + 2], s = puffs[i + 3], u = puffs[i + 8], v = puffs[i + 9], a = u + (puffs[i + 10] > 0.5F ? 0.25F : 0.0F), b = u + (puffs[i + 10] > 0.5F ? 0.0F : 0.25F);
            t.func_78370_a((int) (puffs[i + 4] * 255.0F), (int) (puffs[i + 5] * 255.0F), (int) (puffs[i + 6] * 255.0F), (int) (puffs[i + 7] * 255.0F));
            t.func_78380_c((int) puffs[i + 12] << 16 | Math.min(32767, (int) (puffs[i + 11] * 256.0F)));                   // 本来放灯光的地方，放被风吹出去几格
            t.func_78374_a(x - rx * s - ryz * s, y - rxz * s, z - rz * s - rxy * s, b, v + 0.25F);
            t.func_78374_a(x - rx * s + ryz * s, y + rxz * s, z - rz * s + rxy * s, b, v);
            t.func_78374_a(x + rx * s + ryz * s, y + rxz * s, z + rz * s + rxy * s, a, v);
            t.func_78374_a(x + rx * s - ryz * s, y - rxz * s, z + rz * s - rxy * s, a, v + 0.25F);
        }
        t.func_78381_a();
        GL11.glDepthMask(writes);
        GL11.glAlphaFunc(0x204, 0.1F);
        if (!blend) GL11.glDisable(GL11.GL_BLEND);
        GL11.glBindTexture(GL11.GL_TEXTURE_2D, was);
    }

    /** 一股烟这一刻的每一团。团的先后按黄金分割错开，多几团少几团都匀，变多变少时也不跳。 */
    private void puff(Plume p, double x, double y, double z, double fx, double fy, double fz, float rain) {
        final double d = Math.sqrt(x * x + y * y + z * z), big = p.big, high = (2.5 + 10.5 * big) * (1.0 - 0.3 * rain), wide = high + 32.0;                 // 风能把烟吹出去二十来格
        if (p.much < 0.02F || d > FAR + 20.0 || x * fx + (y + high * 0.5) * fy + z * fz < -wide) return;
        final double life = 4.5 + 4.5 * Math.pow(big, 0.7), thin = d < 40.0 ? 1.0 : Math.max(0.4, 40.0 / d + 0.1), many = p.many * thin, grown = Math.min(0.42 + 0.62 * big, 0.30 + 0.74 * big) * Math.pow(thin, -0.35), loose = 0.5 + 0.6 * big;
        final double strong = p.thick * Math.min(1.0, 0.64 + 0.50 * big) * Math.min(1.0, p.much * 2.0) * Math.min(1.0, Math.max(0.0, (FAR + 20.0 - d) / 30.0)) * (1.0 - 0.35 * rain);
        for (int i = 0; i < many && count < MOST; i++) {
            final double ages = p.phase + i * 0.61803398875 + p.seed * 0.0137;
            final int round = (int) Math.floor(ages) * 131 + i + p.seed;
            final float a = (float) (ages - Math.floor(ages)), r1 = chance(round, 1), r2 = chance(round, 2), r3 = chance(round, 3);
            final double born = p.phase - a;
            if (born >= p.off[0] && born < p.back[0] || born >= p.off[1] && born < p.back[1] || born >= p.off[2] && born < p.back[2]) continue;
            final int from = p.points <= 1 ? 0 : (int) (r1 * p.points) % p.points;
            final double up = high * (1.0 - Math.pow(1.0 - a, 1.3)), spread = (0.15 + 0.75 * a) * loose, sway = (0.10 + 0.55 * a) * loose;
            final double size = Math.min((0.30 + 0.92 * Math.pow(a, 0.7)) * (0.75 + 0.5 * r1) * grown, 0.7 + 0.5 * Math.min(p.wall[0] + p.wall[1], p.wall[2] + p.wall[3]));              // 半边有几格
            double seen = Math.min(1.0, a * 8.0 + 0.10) * Math.pow(1.0 - a, 0.55) * strong * Math.min(1.0, many - i);
            if (p.room < 99.0F) seen *= Math.max(0.0, Math.min(1.0, (p.room - up - size) / 1.5));                   // 顶到天花板以前散掉
            put(x + between(p.wall[0], p.dx[from] * (1.0 - 0.5 * a) + (r2 - 0.5) * 2.0 * spread + Math.sin(clock * 0.55 + a * 5.0 + r3 * 6.28) * sway, p.wall[1], size), y + p.dy[from] * (1.0 - a) + up,
                z + between(p.wall[2], p.dz[from] * (1.0 - 0.5 * a) + (r3 - 0.5) * 2.0 * spread + Math.cos(clock * 0.47 + a * 4.3 + r2 * 6.28) * sway, p.wall[3], size), size, p.glow * p.lit * Math.max(0.0, 1.0 - a * 7.0), a, p.shade * (0.88 + 0.24 * r2), seen,
                round, p.room < 99.0F ? 0.0 : life * (0.95 + 0.9 * rain) * Math.pow(a, 1.35), p.sky + (int) ((p.over - p.sky) * Math.min(1.0, up / (2.0 + 6.0 * big))));              // 屋里没有风。从树荫、屋檐底下升上去，烟就亮了
        }
    }

    /** 两边的墙之间。边上可以没进墙里一点，看不出来，也不会从另一面露出去。 */
    private static double between(double low, double at, double high, double size) { return Math.max(size - 0.7 - low, Math.min(high + 0.7 - size, at)); }

    /** 一次爆炸的每一团：头半秒往四周炸开，又黑又浓，带着火光；然后慢慢升起来，被风吹散，十几秒散完。在屋里炸的，升到天花板底下就停住。 */
    private void burst(Blast b, double x, double y, double z, float rain) {
        final double t = b.age, size = b.size, wide = Blast.wide(size), open = 1.0 - Math.exp(-t * 2.6);
        if (x * x + y * y + z * z > (FAR + 20.0) * (FAR + 20.0)) return;
        final double[] to = new double[3];
        for (int i = 0, n = (int) Math.min(Blast.PUFFS, 26.0 + 36.0 * size); i < n && count < MOST; i++) {
            final float r1 = chance(b.seed + i, 5), r2 = chance(b.seed + i, 6), r3 = chance(b.seed + i, 7);
            final double life = (7.0 + 8.0 * r1) * (0.7 + 0.3 * size), a = t / life;
            if (a >= 1.0) continue;
            final double go = b.way(i, to), far = go * wide * open, reach = b.reach == null ? 0.8 : b.reach[i], roof = b.roof == null ? 16.0 : b.roof[i], out = Math.min(far, reach);
            // 挨着墙、在屋里的小一点，不从墙那边露出来；地方越宽放得越大
            final double half = Math.min((0.35 + 0.75 * open + 0.55 * a) * Math.pow(size, 0.7) * (0.7 + 0.6 * r3) * (1.0 + 0.25 * Math.max(0.0, to[1])), 1.0 + 0.6 * Math.min(Math.max(0.0, reach - far), Math.max(0.0, roof - 5.0) * 0.4));
            final double room = Math.max(0.1, roof - half + 0.6), up = room * (1.0 - Math.exp(-(0.9 + 1.3 * r3) * (1.30 - 0.60 * go * Math.hypot(to[0], to[2])) * Math.sqrt(size) * Math.pow(t, 0.85) / room));              // 升到天花板底下就停住。中间升得快，边上慢，顶上才是圆的
            final double sway = reach < far ? 0.1 : 0.5, wind = Math.max(0.0, Math.min(1.0, (roof - 16.0) / 50.0));                                    // 屋里没有风
            put(x + to[0] * out + Math.sin(clock * 0.4 + r1 * 6.28) * sway * a, y + to[1] * out + up, z + to[2] * out + Math.cos(clock * 0.37 + r2 * 6.28) * sway * a, half,
                Math.max(0.0, 1.0 - t * 1.5) * (0.4 + 0.6 * r2), a, 0.24 + 0.10 * r1, 0.95 * Math.min(1.0, t * 14.0 + 0.2) * Math.pow(1.0 - a, 0.7) * (1.0 - 0.3 * rain), b.seed + i, wind * life * (0.95 + 0.9 * rain) * Math.pow(a, 1.35), b.sky == null ? 0 : (int) b.sky[i]);
        }
    }

    /** 蒸汽机车留下的一团：原地升起来，六秒散完。 */
    private void wisp(Wisp s, double x, double y, double z, float rain) {
        final double a = (clock - s.born) / 6.0;
        if (a < 0.0 || a >= 1.0 || x * x + y * y + z * z > FAR * FAR) return;
        final float r1 = chance(s.seed, 1), r2 = chance(s.seed, 2), r3 = chance(s.seed, 3);
        final double up = 4.5 * (1.0 - Math.pow(1.0 - a, 1.3)), size = (0.42 + 0.85 * Math.pow(a, 0.7)) * (0.75 + 0.5 * r1);
        double seen = Math.min(1.0, a * 12.0 + 0.5) * Math.pow(1.0 - a, 0.6) * 0.8 * (1.0 - 0.35 * rain);
        if (s.room < 99) seen *= Math.max(0.0, Math.min(1.0, (s.room - up - size) / 1.5));
        put(x + (r2 - 0.5) * 1.2 * a, y + up, z + (r3 - 0.5) * 1.2 * a, size, 0.5 * Math.max(0.0, 1.0 - a * 9.0), a, 0.28 * (0.88 + 0.24 * r2), seen, s.seed, s.room < 99 ? 0.0 : 6.0 * (0.95 + 0.9 * rain) * Math.pow(a, 1.35), s.sky);
    }

    private void put(double x, double y, double z, double size, double heat, double age, double shade, double seen, int round, double drift, int sky) {
        if (seen < 0.01 || count >= MOST) return;
        final int o = count * 13, kind = (int) (chance(round, 4) * 16.0F) & 15;
        puffs[o] = (float) x;
        puffs[o + 1] = (float) y;
        puffs[o + 2] = (float) z;
        puffs[o + 3] = (float) size;
        puffs[o + 4] = (float) heat;
        puffs[o + 5] = (float) age;
        puffs[o + 6] = (float) shade;
        puffs[o + 7] = (float) seen;
        puffs[o + 8] = (kind & 3) * 0.25F + 8.0F;
        puffs[o + 9] = (kind >> 2) * 0.25F;
        puffs[o + 10] = chance(round, 3);
        puffs[o + 11] = (float) drift;
        puffs[o + 12] = sky;
        far[count] = (long) Float.floatToIntBits((float) (x * x + y * y + z * z)) << 32 | count;
        count++;
    }

    private static DynamicTexture picture() {
        try (InputStream in = Smoke.class.getResourceAsStream("/assets/gtnhlumenfix/smoke.png")) {
            return new DynamicTexture(ImageIO.read(in));
        } catch (Exception e) {
            throw new IllegalStateException("烟的贴图读不出来", e);
        }
    }

    /** 占着粒子系统里的一个位置，轮到它画的时候画全部的烟。 */
    private final class Ghost extends EntityFX {
        Ghost(World w) { super(w, 0.0, 0.0, 0.0); }
        @Override public int func_70537_b() { return 3; }                          // 第 3 类粒子自己绑贴图、自己画
        @Override public void func_70071_h_() { }
        @Override public int func_70070_b(float part) { return 0xF000F0; }
        @Override public void func_70539_a(Tessellator t, float part, float rx, float rxz, float rz, float ryz, float rxy) {
            try {
                draw(t, part, rx, rxz, rz, ryz, rxy);
            } catch (RuntimeException | LinkageError e) {
                stop(e);
            }
        }
    }

    /** 听粒子、爆炸声，和哪里的方块变了。 */
    private final IWorldAccess ear = new IWorldAccess() {
        @Override public void func_72708_a(String what, double x, double y, double z, double mx, double my, double mz) {
            if (!on || world == null || Thread.currentThread() != main) return;
            try {
                heard(what, x, y, z);
            } catch (RuntimeException | LinkageError e) {
                stop(e);
            }
        }
        @Override public void func_72704_a(String s, double x, double y, double z, float a, float b) {
            if (Thread.currentThread() == main && "random.explode".equals(s)) { bang = now; bx = x; by = y; bz = z; }
        }
        @Override public void func_82746_a(int a, int b, int c, int d, int e) { }
        @Override public void func_85102_a(EntityPlayer p, String s, double x, double y, double z, float a, float b) { }
        @Override public void func_147586_a(int x, int y, int z) {                // 有方块变了。是火灭了，烟马上断，不等一秒一轮
            if (!on || world == null || Thread.currentThread() != main) return;
            final Fire f = fires.get(key(x, y, z));
            if (f != null && world.func_147439_a(x, y, z).func_149688_o() != Material.field_151581_o) f.free = -1;
        }
        @Override public void func_72703_a(Entity e) { }
        @Override public void func_147587_b(int a, int b, int c, int d, int e) { }
        @Override public void func_147588_b(int x, int y, int z) { }
        @Override public void func_72709_b(Entity e) { }
        @Override public void func_147584_b() { }
        @Override public void func_72706_a(EntityPlayer p, int a, int b, int c, int d, int e) { }
        @Override public void func_147585_a(int a, int b, int c, int d, int e, int f) { }
        @Override public void func_72702_a(String s, int x, int y, int z) { }
    };
}

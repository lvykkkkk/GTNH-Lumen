package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.uniforms.SystemTimeUniforms;
import net.minecraft.block.Block;
import net.minecraft.block.material.Material;
import net.minecraft.client.Minecraft;
import net.minecraft.client.audio.ISound;
import net.minecraft.client.audio.PositionedSoundRecord;
import net.minecraft.client.particle.EntityFX;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.item.EntityBoat;
import net.minecraft.entity.item.EntityItem;
import net.minecraft.entity.monster.EntitySlime;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.util.AxisAlignedBB;
import net.minecraft.util.ResourceLocation;
import net.minecraft.world.World;
import net.minecraft.world.biome.BiomeGenBase;
import net.minecraftforge.client.event.sound.PlaySoundEvent17;
import net.minecraftforge.common.MinecraftForge;
import org.lwjgl.opengl.GL11;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.IntBuffer;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * 踩过、趟过的地方。周围的人和动物在哪、怎么走，光影看不到，这里记成一张图交给它：
 *   脚印：一格是十六分之一块，整张管人周围 64 格见方，绕着用；记着什么时候踩的、地面多高、踩得多深。
 *         脚底的形状从生物自己的模型上量（Feet），画在雪上还是沙子上、画成什么样，光影自己看着办；
 *   波纹：人、动物、船在水里动，东西掉进水里，一圈一圈的，最多记 24 圈；
 *   草给谁让路：离得最近的八个；
 * 地上积着雪时，脚步声换成踩雪的。
 * 只在自己的客户端里看，世界里什么都没改，服务器不用装。
 */
public final class Tracks {
    private static final int SIDE = 1024, FINE = 16, HALF = 32, LINE = 128;            // 图多宽、一格地分几小格、人往每边管几格、最底下一行用掉几个数
    private static final int BEINGS = 16, RINGS = 64, MOST_BEINGS = 8, MOST_RINGS = 24;  // 最底下一行里，生物、波纹从第几个数开始，各最多几个
    private static final int LIFE = 12000;                                            // 脚印留多久（刻）。下着雪、刮着沙尘时走得快五倍。和 tracks.glsl 里的一样
    private static final double DEEPEST = 3.0;                                        // 雪地上最深陷下去几小格，和光影里的一样。沙地浅三成
    private static final float RING_LIFE = 3.2F;                                      // 一圈波纹留几秒
    private static final ResourceLocation PLACE = new ResourceLocation("gtnhlumenfix:tracks"), CRUNCH = new ResourceLocation("step.snow");

    /** 一个人或一只动物上一次留下脚印、波纹是在哪。 */
    private static final class Walk {
        double px, py, pz, x, z, ringX, ringZ, down;                                    // down 是上一刻往下掉得多快
        float swing;
        boolean moved, wet, small;
        int air, still, seen, ringAt;
        Feet feet;
    }

    private final Minecraft mc = Minecraft.func_71410_x();
    private final Random dice = new Random();
    private final Map<Integer, Walk> walks = new HashMap<>();
    private final IntBuffer pipe = ByteBuffer.allocateDirect(SIDE * FINE * 4).order(ByteOrder.nativeOrder()).asIntBuffer();
    private final double[] ringX = new double[MOST_RINGS], ringZ = new double[MOST_RINGS];
    private final int[] ringY = new int[MOST_RINGS];
    private final float[] ringBorn = new float[MOST_RINGS], ringPower = new float[MOST_RINGS];
    private final List<EntityLivingBase> near = new ArrayList<>();
    private DynamicTexture map;
    private int[] data;
    private World world;
    private int now, clock, row, nextRing, midX, midZ, look;
    private boolean prints, sandy, wakes, parts, broken, blank = true;
    private float white;                                                              // 地上积了多少雪

    static void install() {
        final Tracks t = new Tracks();
        MinecraftForge.EVENT_BUS.register(t);
        FMLCommonHandler.instance().bus().register(t);
    }

    private static boolean chosen(String option) {
        final String s = Season.option(option);
        return s != null && !s.equals("0") && !s.equals("0.0");
    }

    @SubscribeEvent
    public void tick(TickEvent.ClientTickEvent event) {
        if (event.phase != TickEvent.Phase.END || broken) return;
        try {
            step();
        } catch (RuntimeException | LinkageError e) {                                  // 只是好看的东西，出了错就停掉，不能连累游戏
            broken = true;
            LumenFix.LOG.error("脚印和波纹出错，已停用", e);
        }
    }

    private void step() {
        final World w = mc.field_71441_e;
        final Entity eye = mc.field_71451_h;
        if (w == null) {                                                              // 回到主菜单就放手，不然旧世界一直占着内存
            world = null;
            walks.clear();
            near.clear();
            return;
        }
        if (eye == null || mc.func_147113_T()) return;
        if (--look < 0) {
            look = 20;
            final boolean ours = Presets.ours();
            prints = ours && chosen("FOOTPRINTS");
            sandy = "2".equals(Season.option("FOOTPRINTS"));
            wakes = ours && chosen("WAKE");
            parts = ours && chosen("STEP_ASIDE");
        }
        if (!prints && !wakes && !parts) {
            if (!blank) wipe();
            near.clear();
            walks.clear();
            world = null;
            return;
        }
        if (map == null) {
            map = new DynamicTexture(SIDE, SIDE + 1);
            mc.func_110434_K().func_110579_a(PLACE, map);
            data = map.func_110565_c();
        }
        final int x = (int) Math.floor(eye.field_70165_t), z = (int) Math.floor(eye.field_70161_v);
        now++;
        if (w != world) {
            world = w;
            walks.clear();
            white = 0.0F;
            wipe();
            midX = x;
            midZ = z;
        }
        final BiomeGenBase b = w.func_72807_a(x, z);
        final float rain = w.func_72867_j(1.0F), snow = rain * Season.snowy(b, b.func_150564_a(x, (int) eye.field_70163_u, z));
        white += (snow - white) * (float) (1.0 - Math.pow(0.5, 0.05 / (snow >= white ? 35.0 : 240.0)));       // 和 shaders.properties 里的 rain_white 一样快
        clock = clock + (snow > 0.2F || rain > 0.2F && !b.func_76738_d() ? 5 : 1) & 0xFFFF;

        final int was = GL11.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        try {
            GL11.glBindTexture(GL11.GL_TEXTURE_2D, map.func_110552_b());
            scroll(x, z);
            fade();
            near.clear();
            for (Object o : w.field_72996_f) {
                final Entity e = (Entity) o;
                final double dx = e.field_70165_t - eye.field_70165_t, dz = e.field_70161_v - eye.field_70161_v;
                if (Math.abs(dx) > HALF - 3 || Math.abs(dz) > HALF - 3 || Math.abs(e.field_70163_u - eye.field_70163_u) > 24.0 || e.field_70128_L || e.field_70145_X && !other(e)) continue;
                final boolean alive = e instanceof EntityLivingBase;
                if (alive && e.func_82150_aj() && e != eye || e.field_70130_N > 4.0F) continue;               // 隐身的不能靠脚印认出来
                Walk k = walks.get(e.func_145782_y());
                if (k == null) {
                    walks.put(e.func_145782_y(), k = new Walk());
                    k.px = k.x = k.ringX = e.field_70165_t;
                    k.pz = k.z = k.ringZ = e.field_70161_v;
                    k.wet = e.func_70090_H();
                    if (alive) k.swing = ((EntityLivingBase) e).field_70754_ba;
                }
                k.seen = now;
                if (prints && alive) walk((EntityLivingBase) e, k);
                else if (prints && e instanceof EntityItem) drop(e, k);
                if (wakes) wade(e, k, alive);
                if (parts && alive && e != eye && dx * dx + dz * dz < 24.0 * 24.0) near.add((EntityLivingBase) e);
            }
            if (now % 200 == 0) walks.values().removeIf(k -> now - k.seen > 100);
            if (near.size() > MOST_BEINGS) {
                near.sort((p, q) -> Double.compare(far(p, eye), far(q, eye)));
                near.subList(MOST_BEINGS, near.size()).clear();
            }
            report(x, z, 1.0F);
            blank = false;
        } finally {
            GL11.glBindTexture(GL11.GL_TEXTURE_2D, was);
        }
    }

    /** 联机时的别的玩家。游戏在自己的客户端里只照着服务器说的位置挪他们，不算碰撞：一直是“能穿墙”，也从来不算踩着地。 */
    private boolean other(Entity e) { return e instanceof EntityPlayer && e != mc.field_71439_g; }
    /** 踩在地上没有。别的玩家要自己看：脚底下紧挨着有没有东西托着。 */
    private boolean stands(EntityLivingBase e) {
        if (e.field_70122_E || !other(e)) return e.field_70122_E;
        final AxisAlignedBB b = e.field_70121_D;
        return !world.func_72945_a(e, AxisAlignedBB.func_72330_a(b.field_72340_a + 0.01, b.field_72338_b - 0.07, b.field_72339_c + 0.01, b.field_72336_d - 0.01, b.field_72338_b - 0.005, b.field_72334_f - 0.01)).isEmpty();
    }

    private static double far(Entity a, Entity b) {
        final double x = a.field_70165_t - b.field_70165_t, z = a.field_70161_v - b.field_70161_v;
        return x * x + z * z;
    }

    /** 每帧把生物的位置再报一遍：一刻只有二十分之一秒，草会一顿一顿的。 */
    @SubscribeEvent
    public void frame(TickEvent.RenderTickEvent event) {
        if (event.phase != TickEvent.Phase.START || near.isEmpty() || map == null || broken || world == null || mc.field_71441_e != world || mc.field_71451_h == null || mc.func_147113_T()) return;
        final int was = GL11.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        try {
            GL11.glBindTexture(GL11.GL_TEXTURE_2D, map.func_110552_b());
            report((int) Math.floor(mc.field_71451_h.field_70165_t), (int) Math.floor(mc.field_71451_h.field_70161_v), event.renderTickTime);
        } catch (RuntimeException | LinkageError e) {
            broken = true;
            LumenFix.LOG.error("脚印和波纹出错，已停用", e);
        } finally {
            GL11.glBindTexture(GL11.GL_TEXTURE_2D, was);
        }
    }

    // ---------- 脚印 ----------

    private void walk(EntityLivingBase e, Walk k) {
        final double x = e.field_70165_t, z = e.field_70161_v, y = e.field_70121_D.field_72338_b, fromX = k.px, fromZ = k.pz, fast = Math.hypot(x - fromX, z - fromZ);
        final float swing = e.field_70754_ba, was = k.swing;
        k.px = x;
        k.pz = z;
        k.swing = swing;
        if (!stands(e) || e.func_70090_H() || e.field_70154_o != null) {
            k.air++;
            k.down = k.air > 1 ? Math.max(0.0, k.py - y) : 0.0;
            k.py = y;
            return;
        }
        if (k.feet == null || k.small != e.func_70631_g_()) {
            k.small = e.func_70631_g_();
            k.feet = Feet.of(e);
        }
        final Feet f = k.feet;
        if (f.feet.length == 0) return;                                                   // 飘着的，踩不出印子
        final double heavy = e.field_70130_N * e.field_70130_N * e.field_70131_O, deep = (heavy < 0.15 ? 1.0 : heavy > 4.0 ? 1.7 : 1.2) * (e.func_70093_af() ? 0.65 : 1.0);       // 正中陷下去几小格。走路只有浅浅一层：鸡最浅，铁傀儡深一些；潜行时轻手轻脚
        final boolean landed = k.air > 3;
        final double fall = k.down * k.down * 6.25;                                       // 照落地的速度折算成从几格高掉下来的，飞着慢慢落下不算
        k.air = 0;
        k.down = 0.0;
        if (landed || !f.hops && k.moved && fast < 0.01 && ++k.still > 4) {               // 跳下来、站住了：每只脚都在地上
            final double hard = landed ? Math.min(deep + Math.min(0.35 + 0.6 * fall, 1.8) * Math.min(deep, 1.0), DEEPEST) : deep;                       // 跳下来、摔下来才踩得出深坑
            for (Feet.Foot p : f.feet) step(e, p, x, z, y, hard);
            if (landed) {
                kick(x, y, z, Math.toRadians(e.field_70761_aq), e.field_70130_N * 0.5, fall > 2.5 ? 18 : 10);
                if (fall > 0.8) spatter(x, y, z, e.field_70130_N * 0.5 * FINE, (int) Math.min(fall * 3.0, 14.0));
            }
            k.moved = false;
            k.still = 0;
            k.x = x;
            k.z = z;
            return;
        }
        if (f.hops || fast < 0.01 || fast > 2.0) return;                                  // 站着没动；或者是传送过来的
        k.still = 0;
        if (f.drags) {
            if (Math.hypot(x - k.x, z - k.z) * FINE < Math.max(1.0, Math.min(f.feet[0].h / 3.0, 3.0))) return;
            for (Feet.Foot p : f.feet) step(e, p, x, z, y, deep);
            k.moved = true;
            k.x = x;
            k.z = z;
            return;
        }
        if (swing <= was || swing - was > 3.0F) return;
        boolean first = true;
        for (Feet.Foot p : f.feet) {                                                     // 腿摆到正下方的那一刻，这只脚踩实了，就印在它底下
            final double turns = Math.floor((swing - p.beat) / p.cycle);
            if (turns <= Math.floor((was - p.beat) / p.cycle)) continue;
            final double when = (turns * p.cycle + p.beat - was) / (swing - was), px = fromX + (x - fromX) * when, pz = fromZ + (z - fromZ) * when;
            step(e, p, px, pz, y, fast > 0.25 ? deep * 1.35 : deep);
            k.moved = true;
            if (!first) continue;
            first = false;
            final double turn = Math.toRadians(e.field_70761_aq), fx = -Math.sin(turn), fz = Math.cos(turn);
            kick(px + (fx * p.front - fz * p.side) / FINE, y, pz + (fz * p.front + fx * p.side) / FINE, turn, 0.12 + 0.1 * e.field_70130_N, fast > 0.25 ? 6 : 3);
        }
    }

    /** 一只脚踩实了，正中陷下去 deep 小格。身子在 (x, z)，朝着身子那边。脚印横平竖直，和贴图的格子对齐。 */
    private void step(EntityLivingBase e, Feet.Foot p, double x, double z, double y, double deep) {
        final int[] b = box(e, p, x, z);
        final int to = b[4], w = b[2], h = b[3];
        for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
            final int right = to == 0 ? w - 1 - i : to == 1 ? h - 1 - j : to == 2 ? i : j, front = to == 0 ? j : to == 1 ? w - 1 - i : to == 2 ? h - 1 - j : i, cell = front * p.w + right;
            if (p.sole[cell]) dent(b[0] + i, b[1] + j, y, deep * share(p, cell, front, deep), p.core[cell], true);
        }
        send(b[0] & SIDE - 1, b[1] & SIDE - 1, w, h);
        collapse(b, y, deep);
    }
    /** 这只脚盖住哪几小格：左边、上边、横几格、竖几格、朝哪边（取最近的四个方向：0 朝南，1 朝西，2 朝北，3 朝东）。 */
    private static int[] box(EntityLivingBase e, Feet.Foot p, double x, double z) {
        final double turn = Math.toRadians(e.field_70761_aq), fx = -Math.sin(turn), fz = Math.cos(turn);
        final int to = Math.floorMod(Math.round(e.field_70761_aq / 90.0F), 4), w = (to & 1) == 1 ? p.h : p.w, h = (to & 1) == 1 ? p.w : p.h;
        return new int[]{(int) Math.round(x * FINE + fx * p.front - fz * p.side - w * 0.5), (int) Math.round(z * FINE + fz * p.front + fx * p.side - h * 0.5), w, h, to};
    }
    /** 脚底下哪里深哪里浅：正中踩得最实，边上浅，角上最浅，一级一级下去；踩得越重，边上也跟着越深。小脚没有正中，就前半只深、后半只浅。 */
    private static double share(Feet.Foot p, int cell, int front, double deep) {
        final double hard = Math.max(0.0, deep - 1.2);
        if (Math.min(p.w, p.h) < 3) return Math.min((p.h == 1 ? 0.70 : front * 2 >= p.h ? 0.80 : 0.55) + 0.15 * hard, 1.0);       // 小脚只有几格，太浅就看不见了
        switch (p.core[cell]) {
            case 0: return (p.w < 4 ? 0.48 : 0.30) + 0.20 * hard;
            case 1: return 0.56 + 0.15 * hard;
            case 2: return Math.min(0.85 + 0.05 * hard, 1.0);
            default: return 1.0;
        }
    }
    /** 脚外面也跟着陷下去一圈。走路时浅得几乎看不出，只是让边上化开，不是硬切的一道；跳下来、摔下来塌得多，很重的再往外零零星星塌一点。 */
    private void collapse(int[] b, double y, double deep) {
        if (Math.min(b[2], b[3]) < 2) return;
        final double near = deep > 1.9 ? 0.45 + Math.max(0.0, deep - 2.3) * 0.8 : 0.19 * deep;
        final int r = deep > 2.7 ? 2 : 1;
        for (int j = b[1] - r; j < b[1] + b[3] + r; j++) for (int i = b[0] - r; i < b[0] + b[2] + r; i++) {
            final int out = Math.max(b[0] - i, i - b[0] - b[2] + 1), down = Math.max(b[1] - j, j - b[1] - b[3] + 1), far = Math.max(out, down);
            if (far < 1) continue;
            final boolean corner = out == far && down == far;
            if (far == 2 && (corner || dice.nextInt(5) < 2)) continue;
            if (far == 1 && corner && deep < 2.7) continue;
            dent(i, j, y, far == 2 ? 0.35 : corner ? near * 0.5 : near, 0, false);
        }
        send(b[0] - r & SIDE - 1, b[1] - r & SIDE - 1, b[2] + 2 * r, b[3] + 2 * r);
    }

    /** 一小格陷下去 deep 小格。core 是它离脚印的边有多远，0 到 3，塌平时小的先塌。原来就是坑的，取深的那个；again 是同一处又踩了一脚，再深一点点，一条路走得多就踩成一条浅沟。
     *  透明度那 8 位：最高一位是有没有，中间五位是多深，最低两位是 core。 */
    private void dent(int x, int z, double y, double deep, int core, boolean again) {
        final int at = (z & SIDE - 1) * SIDE + (x & SIDE - 1), high = (int) Math.round(y * 2.0) & 255, old = data[at], ago = clock - (old >> 8) & 0xFFFF;
        int when = clock;
        if (old != 0 && (old & 255) == high && ago < (again ? LIFE / 3 : (int) (LIFE * (0.34 + 0.19 * (old >>> 24 & 3))))) {       // 外面那圈浅的，不盖掉旧脚印里还没塌平的深格子
            final double was = (old >>> 26 & 31) / 31.0 * DEEPEST;
            if (!again && was >= deep) return;
            deep = Math.max(deep, again ? Math.max(was, Math.min(was + 0.15, 1.8)) : 0.0);
            core = Math.max(core, old >>> 24 & 3);
            when -= 3;                                                                   // 本来就是坑，不用再从头压下去一遍
        }
        data[at] = (128 | (int) Math.round(Math.min(deep / DEEPEST, 1.0) * 31.0) << 2 | core) << 24 | (when & 0xFFFF) << 8 | high;
    }
    /** 从高处落下来，旁边溅出几个小坑。 */
    private void spatter(double x, double y, double z, double from, int much) {
        for (int i = 0; i < much; i++) {
            final double turn = dice.nextDouble() * Math.PI * 2.0, out = from + 1.5 + dice.nextDouble() * (3.0 + much * 0.4);
            final int px = (int) Math.floor(x * FINE + Math.cos(turn) * out), pz = (int) Math.floor(z * FINE + Math.sin(turn) * out);
            if (data[(pz & SIDE - 1) * SIDE + (px & SIDE - 1)] != 0) continue;
            dent(px, pz, y, 0.35 + 0.45 * dice.nextDouble(), dice.nextInt(3), false);
            send(px & SIDE - 1, pz & SIDE - 1, 1, 1);
        }
    }
    /** 东西掉在雪上，砸出一个小坑。 */
    private void drop(Entity e, Walk k) {
        final double y = e.field_70121_D.field_72338_b;
        if (!e.field_70122_E || e.func_70090_H()) {
            k.air++;
            return;
        }
        if (k.air > 2) {
            final int left = (int) Math.round(e.field_70165_t * FINE - 1.5), top = (int) Math.round(e.field_70161_v * FINE - 1.5);
            for (int j = 0; j < 3; j++) for (int i = 0; i < 3; i++) dent(left + i, top + j, y, i == 1 && j == 1 ? 1.1 : i == 1 || j == 1 ? 0.7 : 0.45, i == 1 && j == 1 ? 3 : i == 1 || j == 1 ? 1 : 0, false);
            send(left & SIDE - 1, top & SIDE - 1, 3, 3);
        }
        k.air = 0;
    }

    /** 踩在雪上溅起一点雪沫，踩在沙上带起几粒沙。用的是游戏自己的粒子，只有几小粒，视频设置里粒子选“最少”就没有。 */
    private void kick(double x, double y, double z, double to, double wide, int much) {
        final double fx = -Math.sin(to), fz = Math.cos(to);
        if (mc.field_71474_y.field_74362_aa > 1) return;
        final int bx = (int) Math.floor(x), bz = (int) Math.floor(z), low = (int) Math.floor(y - 0.06);
        final Block under = world.func_147439_a(bx, low, bz);
        final Material ground = under.func_149688_o(), on = world.func_147439_a(bx, (int) Math.floor(y + 0.02), bz).func_149688_o();
        final boolean snow = on == Material.field_151597_y || ground == Material.field_151597_y || ground == Material.field_151596_z || covered(bx, low + 1, bz);
        if (!snow && !(sandy && ground == Material.field_151595_p)) return;
        final String what = snow ? "blockdust_80_0" : "blockdust_" + Block.func_149682_b(under) + "_" + world.func_72805_g(bx, low, bz);
        for (int i = 0; i < much; i++) {
            final double turn = dice.nextDouble() * Math.PI * 2.0, cos = Math.cos(turn), sin = Math.sin(turn), out = 0.02 + 0.05 * dice.nextDouble();
            final EntityFX bit = mc.field_71438_f.func_72726_b(what, x + cos * wide, y + 0.12 + 0.05 * dice.nextDouble(), z + sin * wide, cos * out - fx * 0.03, 0.05 + 0.07 * dice.nextDouble(), sin * out - fz * 0.03);
            if (bit != null) bit.func_70538_b(0.96F, 0.96F, 0.96F);       // 游戏把方块碎屑压暗到六成，溅起来的雪就发灰了
        }
    }

    /** 光影在这里的地上画了雪没有：露天，又是会下雪的地方，刚下过一阵，或者正是深冬。 */
    private boolean covered(int x, int y, int z) {
        if (white < 0.40F && !Season.deep() || !world.func_72937_j(x, y, z)) return false;
        final BiomeGenBase b = world.func_72807_a(x, z);
        return Season.snowy(b, b.func_150564_a(x, y, z)) >= 0.5F;
    }

    /** 人走动时，新进来的一列、一行里还是 64 格外的旧脚印，先擦掉。 */
    private void scroll(int x, int z) {
        if (Math.abs(x - midX) >= HALF || Math.abs(z - midZ) >= HALF) wipe();
        else {
            for (; midX != x; midX += Integer.signum(x - midX)) clear((x > midX ? midX + HALF : midX - HALF - 1) & 63, true);
            for (; midZ != z; midZ += Integer.signum(z - midZ)) clear((z > midZ ? midZ + HALF : midZ - HALF - 1) & 63, false);
        }
        midX = x;
        midZ = z;
    }
    private void clear(int block, boolean column) {
        final int x = column ? block * FINE : 0, y = column ? 0 : block * FINE, w = column ? FINE : SIDE, h = column ? SIDE : FINE;
        boolean any = false;
        for (int j = y; j < y + h; j++) for (int i = j * SIDE + x, end = i + w; i < end; i++) if (data[i] != 0) {
            data[i] = 0;
            any = true;
        }
        if (any) send(x, y, w, h);
    }
    /** 太旧的擦掉，每刻看两行。不擦的话，时间那个数转一圈回来，旧脚印会又冒出来。 */
    private void fade() {
        for (int n = 0; n < 2; n++) {
            row = row + 1 & SIDE - 1;
            boolean any = false;
            for (int i = row * SIDE, end = i + SIDE; i < end; i++) if (data[i] != 0 && (clock - (data[i] >> 8) & 0xFFFF) > LIFE) {
                data[i] = 0;
                any = true;
            }
            if (any) send(0, row, SIDE, 1);
        }
    }
    private void wipe() {
        if (map == null) return;
        Arrays.fill(data, 0);
        Arrays.fill(ringPower, 0.0F);
        final int was = GL11.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        map.func_110564_a();
        GL11.glBindTexture(GL11.GL_TEXTURE_2D, was);
        blank = true;
    }

    // ---------- 水 ----------

    private boolean water(int x, int y, int z) { return world.func_147439_a(x, y, z).func_149688_o() == Material.field_151586_h; }

    private void wade(Entity e, Walk k, boolean alive) {
        final double x = e.field_70165_t, z = e.field_70161_v, low = e.field_70121_D.field_72338_b, high = e.field_70121_D.field_72337_e;
        final int bx = (int) Math.floor(x), bz = (int) Math.floor(z), from = (int) Math.floor(low - 0.3);
        int top = -1;
        for (int y = from; y <= from + 3 && top < 0; y++) if (water(bx, y, bz) && !water(bx, y + 1, bz)) top = y;
        final double level = top + 0.89;
        if (top < 0 || low > level + 0.15 || high < level - 0.35) {                      // 在水面上头，或者整个沉在水下
            k.wet = false;
            return;
        }
        final double size = Math.max(0.25, Math.min(e.field_70130_N, 1.6)), gone = Math.hypot(x - k.ringX, z - k.ringZ);
        final int since = now - k.ringAt;
        final double power;
        if (!k.wet) power = 0.35 + 0.45 * size;                                          // 掉进水里、走进水里的那一下
        else if (gone > 0.42 && since >= 3) power = Math.min(1.0, (0.28 + 2.0 * Math.min(gone / since, 0.4)) * (0.55 + 0.45 * size)) * (e instanceof EntityBoat ? 1.3 : 1.0);
        else if (since > (alive ? 26 : 44) && size > 0.24) power = alive ? 0.20 : 0.12;           // 浮着不动也轻轻晃
        else return;
        k.wet = true;
        k.ringX = x;
        k.ringZ = z;
        k.ringAt = now;
        nextRing = (nextRing + 1) % MOST_RINGS;
        ringX[nextRing] = x;
        ringZ[nextRing] = z;
        ringY[nextRing] = top;
        ringPower[nextRing] = (float) Math.min(1.0, power);
        ringBorn[nextRing] = SystemTimeUniforms.TIMER.getFrameTimeCounter();
    }

    // ---------- 交给光影 ----------

    /** 最底下那一行：第 0 个数是现在几点、有几圈波纹、几个生物；第 1 个是人的真坐标，光影拿它核对；后面是生物，再后面是波纹。 */
    private void report(int x, int z, float part) {
        final int at = SIDE * SIDE;
        int count = 0;
        for (EntityLivingBase e : near) {
            final int i = at + BEINGS + 2 * count++;
            data[i] = spot(e.field_70142_S + (e.field_70165_t - e.field_70142_S) * part, e.field_70136_U + (e.field_70161_v - e.field_70136_U) * part);
            final int y = (int) Math.floor((e.field_70121_D.field_72338_b + (e.field_70137_T - e.field_70163_u) * (1.0F - part)) * 256.0) & 0xFFFF;
            data[i + 1] = y << 16 | Math.min(255, Math.round(e.field_70130_N * 32.0F)) << 8 | 255;
        }
        int rings = 0;
        final float time = SystemTimeUniforms.TIMER.getFrameTimeCounter();
        for (int r = 0; r < MOST_RINGS; r++) {
            float age = time - ringBorn[r];
            if (age < -1800.0F) age += 3600.0F;                                          // 光影的钟每小时归零一次
            if (age > RING_LIFE) ringPower[r] = 0.0F;                                     // 散完了就忘掉，不然一小时后钟绕回来，它又冒出来一次
            if (ringPower[r] <= 0.0F || age < -1.0F) continue;
            final int i = at + RINGS + 2 * rings++, born = (int) (ringBorn[r] * 16.0F) & 0xFFFF;
            data[i] = spot(ringX[r], ringZ[r]);
            data[i + 1] = (ringY[r] & 255) << 24 | born << 8 | Math.round(ringPower[r] * 255.0F);
        }
        data[at] = count << 24 | clock << 8 | rings;
        data[at + 1] = 0xFF000000 | (x & 255) << 16 | (z & 255) << 8;
        pass(0, SIDE, LINE, 1);
    }
    /** 一个位置：东西、南北各 16 位，256 格一轮，准到 256 分之一格。 */
    private static int spot(double x, double z) { return (int) ((long) Math.floor(x * 256.0) & 0xFFFF) << 16 | (int) ((long) Math.floor(z * 256.0) & 0xFFFF); }

    /** 把脚印图上的一块传给显卡，跨过边的拆开。 */
    private void send(int x, int y, int w, int h) {
        if (x + w > SIDE) {
            send(x, y, SIDE - x, h);
            send(0, y, x + w - SIDE, h);
        } else if (y + h > SIDE) {
            send(x, y, w, SIDE - y);
            send(x, 0, w, y + h - SIDE);
        } else pass(x, y, w, h);
    }
    /** 太大的一段一段传。 */
    private void pass(int x, int y, int w, int h) {
        for (int k = 0x0CF2; k <= 0x0CF4; k++) GL11.glPixelStorei(k, 0);                    // 每行多长、跳过几行几列：别的模组改过没还原的话，会读到内存外面去
        GL11.glPixelStorei(0x0CF5, 4);
        for (int from = 0, rows = pipe.capacity() / w; from < h; from += rows) {
            final int n = Math.min(rows, h - from);
            pipe.clear();
            for (int j = 0; j < n; j++) pipe.put(data, (y + from + j) * SIDE + x, w);
            pipe.flip();
            GL11.glTexSubImage2D(GL11.GL_TEXTURE_2D, 0, x, y + from, w, n, 0x80E1, 0x8367, pipe);          // BGRA、UNSIGNED_INT_8_8_8_8_REV，和游戏自己传贴图一样
        }
    }

    // ---------- 声音 ----------

    /** 光影把地面画成了厚厚的雪，脚步声也换成踩雪的。只管露天的地方。 */
    @SubscribeEvent
    public void sound(PlaySoundEvent17 event) {
        final ISound s = event.result;
        if (s == null || !prints || broken || world == null || white < 0.55F || !event.name.startsWith("step.") || event.name.equals("step.snow")) return;
        final int x = (int) Math.floor(s.func_147649_g()), y = (int) Math.floor(s.func_147654_h() + 0.5F), z = (int) Math.floor(s.func_147651_i());
        final BiomeGenBase b = world.func_72807_a(x, z);
        if (!world.func_72937_j(x, y, z) || Season.snowy(b, b.func_150564_a(x, y, z)) < 0.5F) return;
        event.result = new PositionedSoundRecord(CRUNCH, s.func_147653_e(), s.func_147655_f(), s.func_147649_g(), s.func_147654_h(), s.func_147651_i());
    }
}

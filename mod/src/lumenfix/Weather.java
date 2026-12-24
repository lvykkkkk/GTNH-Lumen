package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.shaderpack.ShaderPack;
import net.coderbot.iris.shaderpack.option.ShaderPackOptions;
import net.minecraft.client.Minecraft;
import net.minecraft.client.audio.ISound;
import net.minecraft.client.audio.PositionedSoundRecord;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.entity.Entity;
import net.minecraft.server.integrated.IntegratedServer;
import net.minecraft.util.ResourceLocation;
import net.minecraft.world.World;
import net.minecraft.world.biome.BiomeGenBase;
import net.minecraft.world.storage.WorldInfo;
import net.minecraftforge.client.event.sound.PlaySoundEvent17;
import net.minecraftforge.common.MinecraftForge;

/**
 * 天气。云、雾、雨丝怎么变，光影自己就能算；这里只补它看不到的，和它管不着的：
 *   周围每一处下的是雨还是雪、还是不下，画成一张 64×64 的小图交给光影（光影自己只知道脚下这一格）；
 *   单机时提前三分钟知道要下雨，云先聚过来（连服务器时，服务器不会提前说）；
 *   雨声跟着雨的大小变；打雷先看见闪电，隔一会儿才听见，越远越闷。
 * 声音都是原版的。只改看到和听到的，不动真正的天气，所以服务器不用装。
 */
public final class Weather {
    private static final int SIDE = 64, CELL = 4, ROWS = 4;              // 小图多大、一格管几格地、每刻更新几行（整张不到一秒）
    private static final int EARLY = 3600, HOLD = 900, FORGET = 20 * 60 * 9;         // 提前多少刻聚云；下起来以后再撑多少刻，等光影自己的云跟上；雨停后多久不用再管（地上的雪化完了）
    private static final ResourceLocation PLACE = new ResourceLocation("gtnhlumenfix:weather_map");

    private final Minecraft mc = Minecraft.func_71410_x();
    private DynamicTexture map;
    private World world;
    private int row, idle = FORGET, held, lastTime = -1, frozen;
    private float lastRain, soon, own, gather;                                     // 快下了没有；光影自己平滑出来的那个数；雨云聚拢了多少

    static void install() {
        final Weather w = new Weather();
        MinecraftForge.EVENT_BUS.register(w);
        FMLCommonHandler.instance().bus().register(w);
    }

    /** 光影包里的“雨有多大”。这个版本的光影没有这一项就返回 null。 */
    private static String choice() {
        final ShaderPack pack = Presets.ours() ? Iris.getCurrentPack().orElse(null) : null;
        final ShaderPackOptions o = pack == null ? null : pack.getShaderPackOptions();
        return o == null || !o.getOptionSet().getStringOptions().containsKey("RAIN_SIZE") ? null : o.getOptionValues().getStringValueOrDefault("RAIN_SIZE");
    }

    @SubscribeEvent
    public void tick(TickEvent.ClientTickEvent event) {
        final World now = mc.field_71441_e;
        final Entity eye = mc.field_71451_h;
        if (event.phase != TickEvent.Phase.END) return;
        if (now == null) world = null;                  // 回到主菜单就放手，不然旧世界一直占着内存
        if (now == null || eye == null || mc.func_147113_T() || !Presets.ours()) return;               // 暂停时服务器也停着，攒好的云别散掉
        if (map == null) {
            map = new DynamicTexture(SIDE, SIDE + 1);
            mc.func_110434_K().func_110579_a(PLACE, map);
        }
        if (now != world) {                             // 换了世界，原来攒的都不算
            world = now;
            soon = own = gather = lastRain = 0.0F;
            idle = FORGET;
            lastTime = -1;
            java.util.Arrays.fill(map.func_110565_c(), 0xFF000000);
            map.func_110564_a();                        // 图上还是上一个世界的，先擦掉。不擦的话，新世界不下雨就一直不会重画
        }
        final float rain = now.func_72867_j(1.0F);
        if (rain - lastRain > 0.5F) {                   // 平常每刻只变 0.01。一下子跳上去，是刚进来、这里正在下雨
            soon = own = gather = rain;
            held = 0;
        }
        lastRain = rain;
        forecast(rain);
        own += (rain - own) * (float) (1.0 - Math.pow(0.5, 0.05 / (rain >= own ? 8.0 : 19.0)));      // 和 shaders.properties 里的 rain_gather 一样快
        gather = Math.max(own, soon);
        if (rain > 0.0F || soon > 0.0F) idle = 0;
        else if (idle >= FORGET) return;
        else idle++;

        final int[] to = map.func_110565_c();
        final int x = (int) Math.floor(eye.field_70165_t), z = (int) Math.floor(eye.field_70161_v);
        final int fromX = Math.floorDiv(x, CELL) - SIDE / 2, fromZ = Math.floorDiv(z, CELL) - SIDE / 2;
        for (int n = 0; n < ROWS; n++) {                // 图是绕着用的：哪一格固定管世界上的哪一片，人走动时只有边上的要重画
            row = (row + 1) % SIDE;
            final int cz = fromZ + Math.floorMod(row - fromZ, SIDE);
            for (int i = 0; i < SIDE; i++) to[row * SIDE + i] = 0xFF000000 | kind(now, (fromX + Math.floorMod(i - fromX, SIDE)) * CELL + CELL / 2, cz * CELL + CELL / 2);
        }
        to[SIDE * SIDE] = 0xFF000000 | Math.round(soon * 255.0F) << 16;
        to[SIDE * SIDE + 1] = 0xFF000000 | (x & 255) << 16 | (z & 255) << 8;                // 光影拿它核对坐标
        map.func_110564_a();
    }

    /** 这一处下雨是红，下雪是绿，不下是黑。和游戏自己决定画雨还是画雪的办法一样。 */
    private static int kind(World w, int x, int z) {
        final BiomeGenBase b = w.func_72807_a(x, z);
        if (!b.func_76738_d() && !b.func_76746_c()) return 0;
        final int y = w.func_72874_g(x, z), lit = w.func_72976_f(x, z);                    // 雨雪落到多高、天光照到多低。差得多，中间就隔着玻璃屋顶
        return (w.func_72959_q().func_76939_a(b.func_150564_a(x, y, z), y) >= 0.15F ? 0xFF0000 : 0x00FF00) | (y - lit > 2 ? Math.min(y, 255) : 0);
    }

    /** 单机时，服务器就在自己电脑里，看得到还有多久下雨。 */
    private void forecast(float rain) {
        float want = 0.0F;
        final IntegratedServer server = mc.func_71387_A() ? mc.func_71401_C() : null;
        final World real = server == null || world.field_73011_w.field_76574_g != 0 ? null : server.func_71218_a(0);       // 别的维度读到的也是主世界的时间，可那里多半不下雨
        if (real != null) {
            final WorldInfo info = real.func_72912_H();
            final int left = info.func_76083_p();
            frozen = left == lastTime ? frozen + 1 : 0;                                       // 有的存档关掉了天气变化，这个数就停着不动
            lastTime = left;
            if (!info.func_76059_o() && left > 0 && left < EARLY && frozen < 10) want = 1.0F - left / (float) EARLY;
        }
        held = rain <= 0.0F ? 0 : held + 1;
        if (rain > 0.0F && soon > 0.0F && held < HOLD) want = 1.0F;
        soon += Math.max(-0.005F, Math.min(0.01F, want - soon));
        if (soon < 0.004F && want == 0.0F) soon = 0.0F;
    }

    /** 这场雨有多大，0 到 1。和 shaders.properties 里的 rain_size 是同一个算式。 */
    private float size(String choice) {
        final float storm = world.field_73017_q * 0.9F;                                       // 打雷时一定是大雨
        if ("1".equals(choice)) return Math.max(0.08F, storm);
        if ("2".equals(choice)) return Math.max(0.5F, storm);
        if ("3".equals(choice)) return 1.0F;
        final double t = world.func_72820_D() % 48000000L;
        final float s = (float) (0.5 + 0.475 * Math.sin(t / 5100.0) + 0.332 * Math.sin(t / 2300.0 + 1.7) + 0.238 * Math.sin(t / 11900.0 + 0.6));
        return Math.max(Math.max(0.0F, Math.min(1.0F, s)), storm);
    }

    private static float smooth(float from, float to, float x) {
        final float t = Math.max(0.0F, Math.min(1.0F, (x - from) / (to - from)));
        return t * t * (3.0F - 2.0F * t);
    }

    /** 已经改过的声音，再次播放时不用再改。 */
    private static class Heard extends PositionedSoundRecord {
        Heard(ResourceLocation what, float volume, float pitch, float x, float y, float z) { super(what, volume, pitch, x, y, z); }
    }

    @SubscribeEvent
    public void sound(PlaySoundEvent17 event) {
        final ISound s = event.result;
        if (s == null || s instanceof Heard || world == null || !event.name.startsWith("ambient.weather.")) return;
        final String choice = choice();
        final Entity eye = mc.field_71451_h;
        if (choice == null || eye == null) return;
        if (event.name.equals("ambient.weather.rain")) {
            if (lastRain <= 0.0F) return;                                                      // 没在下雨：别的模组自己放的
            final float size = size(choice), shown = smooth(0.35F, 0.90F, gather);            // 云还没盖过来时，雨看不见也听不见
            event.result = shown < 0.03F ? null : new Heard(s.func_147650_b(), s.func_147653_e() * shown * (0.35F + 1.25F * size), s.func_147655_f() * (1.12F - 0.24F * size), s.func_147649_g(), s.func_147654_h(), s.func_147651_i());
        } else if (event.name.equals("ambient.weather.thunder") && s.func_147653_e() >= 100.0F) {          // 真的雷是 10000；音量小的是机器、别的模组放的
            final double dx = s.func_147649_g() - eye.field_70165_t, dy = s.func_147654_h() - eye.field_70163_u, dz = s.func_147651_i() - eye.field_70161_v, far = Math.sqrt(dx * dx + dy * dy + dz * dz), near = 30.0 / Math.max(far, 30.0);
            final int late = (int) Math.min(80.0, far * 0.15);                                 // 真的声音每刻走 17 格，这里放慢到三分之一，才觉得出先后
            final Heard later = new Heard(s.func_147650_b(), 1.0F - 0.65F * smooth(30.0F, 260.0F, (float) far), s.func_147655_f() * (1.0F - 0.26F * smooth(20.0F, 220.0F, (float) far)),
                (float) (eye.field_70165_t + dx * near), (float) (eye.field_70163_u + dy * near), (float) (eye.field_70161_v + dz * near)) {
                @Override public ISound.AttenuationType func_147656_j() { return ISound.AttenuationType.NONE; }             // 不按距离变小：上面已经算过远近，等声音到的时候人可能走开了
            };
            event.result = late < 2 ? later : null;
            if (late >= 2) mc.func_147118_V().func_147681_a(later, late);
        }
    }
}

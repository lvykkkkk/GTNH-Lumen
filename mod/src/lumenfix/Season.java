package lumenfix;

import com.gtnewhorizons.angelica.config.AngelicaConfig;
import com.gtnewhorizons.angelica.render.WeatherColumns;
import net.coderbot.iris.Iris;
import net.coderbot.iris.shaderpack.ShaderPack;
import net.coderbot.iris.shaderpack.option.ShaderPackOptions;
import net.coderbot.iris.uniforms.WorldTimeUniforms;
import net.minecraft.client.Minecraft;
import net.minecraft.world.World;
import net.minecraft.world.biome.BiomeGenBase;
import net.minecraftforge.common.BiomeDictionary;

import java.util.IdentityHashMap;
import java.util.Map;

/**
 * 一年过到哪了，按二十四节气算，第 0 天是立春。太阳（Sun）、雨雪（Weather）、节气提醒（Terms）都来问它。
 * 和光影包 shaders.properties 里“季节和节气”那一段是同一套算式，改一处就要改两处。
 * 只给画面和声音用：世界时间、真正的天气、刷怪、睡觉、庄稼都不动，所以服务器不用装，选得一样的人看到的也一样。
 */
public final class Season {
    static final int OVERWORLD = 0;
    private static final double[] LATITUDE = {5.0, 35.0, 55.0, 68.0};            // 光影里“住得离赤道多远”的四档，北纬几度
    private static final double[] WIDE = {0.0, 0.125, 0.1667, 0.229};              // 离小寒多远（一年算 1）的那天，平原上的雨正好变成雪
    private static final Map<BiomeGenBase, Boolean> WARM = new IdentityHashMap<>();

    private static boolean calendar, columns;                                      // 光影的日历、雨雪的帘子，接上了没有
    private static int loaded = Integer.MIN_VALUE, version;                         // 哪一次加载光影时读的设置；设置变过几回
    private static int kind, days = 365, place;                                    // 光影里“季节”“一年有多长”“离赤道多远”选的
    private static boolean south, sun, snow, notice;
    private static String all = "", pack;
    private static float drop;                                                     // 现在比平常冷多少，按游戏的气温算

    private Season() { }

    static void installCalendar() throws Exception {
        Patches.check(WorldTimeUniforms.class, "getWorldDay");
        calendar = true;
    }

    static void installColumns() throws Exception {
        Patches.check(WeatherColumns.class, "temperatureAtSlot", int.class, int.class);
        columns = true;
    }

    /** 光影包里某个选项现在是什么，开关是 true 或 false。没有这个选项，或者用的是别的光影，就返回 null。 */
    static String option(String name) {
        final ShaderPack pack = Presets.ours() ? Iris.getCurrentPack().orElse(null) : null;
        final ShaderPackOptions o = pack == null ? null : pack.getShaderPackOptions();
        if (o == null) return null;
        if (o.getOptionSet().isBooleanOption(name)) return String.valueOf(o.getOptionValues().getBooleanValueOrDefault(name));
        return o.getOptionSet().getStringOptions().containsKey(name) ? o.getOptionValues().getStringValueOrDefault(name) : null;
    }

    private static int number(String name, int other) {
        final String s = option(name);
        try {
            return s == null ? other : Integer.parseInt(s);
        } catch (NumberFormatException e) {
            return other;
        }
    }

    /** 光影重新加载过、换过、关掉了，就把菜单里选的重读一遍。always 是不管怎样都读。一帧里问很多次，所以先比两个数。 */
    static void read(boolean always) {
        final int id = Iris.getShaderPackLoadId();
        final String name = Iris.getCurrentPackName();
        if (id == loaded && name == pack && !always) return;
        loaded = id;
        pack = name;
        kind = number("SEASON", 0);
        days = Math.max(1, number("SEASON_DAYS", 365));
        place = Math.max(0, Math.min(LATITUDE.length - 1, number("LATITUDE", 1)));
        south = number("HEMISPHERE", 0) == 1;
        sun = kind != 0 && "true".equals(option("SUN_SEASON"));
        snow = kind != 0 && "true".equals(option("SEASON_SNOW"));
        notice = kind == 5 && "true".equals(option("TERM_NOTICE"));
        final String now = kind + " " + days + " " + place + " " + south + " " + sun + " " + snow + " " + notice;
        if (now.equals(all)) return;
        all = now;
        version++;
    }

    /** 设置变过几回。拿来判断先前算好的还能不能用。 */
    static int version() { return version; }
    /** 太阳要不要跟着节气走。 */
    static boolean sunny() { read(false); return sun; }
    /** 换节气要不要说一声。 */
    static boolean telling() { read(false); return notice; }
    /** 光影里是不是开着冬天：地上有薄雪，晴天也要知道哪里积得住。 */
    static boolean winter() { read(false); return kind == 4 || kind == 5; }
    /** 冬天的雨帘已经由游戏直接画成雪了，光影不用再换。关掉了 Angelica 自己那套画雨的办法时不算：那时走的是原版的，补丁管不着。 */
    static boolean curtains() { return columns && AngelicaConfig.enableInstancedWeather; }

    /** 今天是哪一天：左上角显示的那个。没能接上光影的日历时，就照光影没装模组时的办法算（存档一共开了多少天，再按月相挪到最近的那天），两边至少对得上。 */
    static long day(World w) {
        final long today = w.func_72820_D() / 24000L, open = w.func_82737_E() / 24000L;
        return follows() ? today : open + Math.floorMod(today - open + 4L, 8L) - 4L;
    }
    private static boolean follows() { return calendar && !AngelicaConfig.useTotalWorldTime; }

    /** 给光影的日历用（mixin/DayNumber）：该报哪一天，-1 是不用管。Angelica 报的是存档一共开了多少天，睡过觉、改过时间就和日历对不上，还会在半当中跳一天。 */
    public static int calendar() {
        final World w = Minecraft.func_71410_x().field_71441_e;
        return w == null || !follows() || !Presets.ours() ? -1 : (int) (w.func_72820_D() / 24000L);
    }

    /** 一年过到哪了，0 到 1：0 是立春，每过二十四分之一是下一个节气。part 是这一刻过了几成。南半球差半年。 */
    static double year(World w, float part) {
        if (kind >= 1 && kind <= 4) return kind * 0.25 - 0.125;                       // 春分、夏至、秋分、冬至
        final double y = (Math.floorMod(day(w), (long) days) * 24000.0 + Math.floorMod(w.func_72820_D(), 24000L) + part) / (days * 24000.0);
        return (south ? y + 0.5 : y) % 1.0;
    }

    /** 太阳直射到北纬几度（弧度）。按住的那个半球算：夏天是正的。 */
    static double lean(double year) { return Math.toRadians(23.44) * Math.sin(2.0 * Math.PI * (year - 0.125)); }
    static double latitude() { return Math.toRadians(LATITUDE[place]); }
    static boolean south() { return south; }
    /** 住在赤道附近，一年到头差不多。 */
    static boolean tropics() { return place == 0; }

    /** 这一天是哪个节气，0 是立春。换节气的那一刻落在哪天，那天从早上起就算新的；一年很短、一天要过几个节气的，算早上那个。 */
    static int term(long day) {
        final double from = Math.floorMod(day, (long) days) * 24.0 / days;
        return ((int) Math.floor(from + Math.min(24.0 / days - 1e-6, 0.999999)) + (south ? 12 : 0)) % 24;
    }

    /** 比平常冷多少。和 shaders.properties 里的 season_drop 一样。 */
    static float cold(double year) {
        if (place == 0) return 0.0F;                                                // 赤道附近没有冬天
        final double far = Math.abs((year + 0.583333) % 1.0 - 0.5), x = Math.max(0.0, Math.min(1.0, (WIDE[place] - far) / 0.0712 + 0.82));
        return (float) (0.71 * x * x * (3.0 - 2.0 * x));
    }

    /** 每刻算一次现在有多冷。 */
    static void tick(World w) {
        read(false);
        drop = snow && w.field_73011_w.field_76574_g == OVERWORLD ? cold(year(w, 0.0F)) : 0.0F;
    }
    private static float chill() { read(false); return snow ? drop : 0.0F; }
    /** 是不是深冬：露天的地上盖着薄雪。 */
    static boolean deep() { return chill() > 0.35F; }

    /** 沙漠、丛林这些热的地方，冬天也不下雪。 */
    private static boolean warm(BiomeGenBase b) {
        Boolean is = WARM.get(b);
        if (is == null) WARM.put(b, is = BiomeDictionary.isBiomeRegistered(b)                      // 没登记过的不能去问：一问，Forge 就会替它登记
            && (BiomeDictionary.isBiomeOfType(b, BiomeDictionary.Type.HOT) || BiomeDictionary.isBiomeOfType(b, BiomeDictionary.Type.JUNGLE)
            || BiomeDictionary.isBiomeOfType(b, BiomeDictionary.Type.SAVANNA) || BiomeDictionary.isBiomeOfType(b, BiomeDictionary.Type.MESA)));
        return is;
    }

    /** 这个地方下雨时，有几成该是雪，0 到 1。warmth 是游戏算出来的气温，低于 0.15 的本来就下雪。刚好在零度上下的那几天，雨和雪混着下。 */
    static float snowy(BiomeGenBase b, float warmth) {
        if (warmth < 0.15F) return 1.0F;
        final float chill = chill();
        return chill <= 0.0F || warm(b) ? 0.0F : Math.max(0.0F, Math.min(1.0F, (0.19F - warmth + chill) / 0.08F));
    }

    /** 给雨雪的帘子用（mixin/SnowColumns）：这一帘该当成多冷。该下雪的就说是 0，游戏自己会换成雪花、不溅水花、也没有雨声。hash 是这一格的编号，雨雪混着下时靠它分。 */
    public static float column(int x, int z, int hash, float warmth) {
        final World w = Minecraft.func_71410_x().field_71441_e;
        if (w == null || w.field_73011_w.field_76574_g != OVERWORLD || warmth < 0.15F || chill() <= 0.0F) return warmth;
        return (hash * 0x9E3779B9 >>> 24) / 256.0F < snowy(w.func_72807_a(x, z), warmth) ? 0.0F : warmth;
    }
}

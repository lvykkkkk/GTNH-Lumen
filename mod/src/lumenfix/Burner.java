package lumenfix;

import net.minecraft.block.Block;
import net.minecraft.block.BlockFurnace;
import net.minecraft.entity.Entity;
import net.minecraft.tileentity.TileEntity;
import net.minecraft.world.IBlockAccess;
import net.minecraft.world.World;

import java.lang.reflect.Field;
import java.lang.reflect.Member;
import java.lang.reflect.Method;
import java.util.HashMap;
import java.util.Map;
import java.util.regex.Pattern;

/**
 * 一粒冒烟的粒子是谁放的，那东西还烧不烧。
 * 整合包里会放这种粒子的有两百多种，大多不是真在冒烟：刷怪笼、酿造台、灯笼、灰烬地，粉碎机扬起来的粉，烈焰人、凋灵，岩浆溅出来的火星。
 * 粒子本身不说是谁放的，只能顺着调用往回找，头一个碰到的方块、机器或者生物就是。
 */
final class Burner {
    static final int NOT = 0, BLOCK = 1, SURE = 2, MOVING = 3, BEING = 4;            // 不算；方块或机器，还要看有没有火苗；肯定在烧；会跑的（蒸汽机车）；生物、粒子
    private static final int GO_ON = 5;
    /** 火把一类又有烟又有火苗，可是不成股；粉碎机、筛分机扬的是粉。 */
    private static final Pattern NEVER = Pattern.compile("(?i)torch|lantern|candle|chandelier|spawner|portal|blockguide|builderguide|sponge|flower|plant|bopgrass|macerat|sifter|crusher|sundial|weathercontroller|flamejet|ghasttrap|blockliquid|obsidianspecial|bellows");
    /** 只放烟、不放火苗，可确实在烧油、烧煤的。 */
    private static final Pattern ALWAYS = Pattern.compile("Muffler|Diesel|Stirling|Combustion|EngineBase");
    private static final Pattern CARTS = Pattern.compile("LocomotiveSteam|TunnelBore|ModuleCoalBase|MinecartFurnace");
    /** 不用等听到粒子，看见它在烧就知道会冒烟的机器。别的种类听到过一次也会记下来（learn）。 */
    private static final Pattern LISTED = Pattern.compile("(?:^|\\.)(?:TileEntityFurnace|MTEBoiler(?:Bronze|Steel|Lava)|MTECokeOven|MTEBrickedBlastFurnace|MTEDieselGenerator|generator\\.tileentity\\.TileEntityGenerator|TileEntityStirlingGenerator|TileCombustionGenerator|TileAlchemyFurnace|TileEntityBlastFurnace|TileEntitySmoker|TileVibrationChamber|adventurebackpack\\.block\\.TileCampfire)$");
    private static final String[] ASK = {"isActive", "getActive", "isBurning", "isRunning"}, LOOK = {"isOn", "isBurning", "burning", "isActive", "active"};

    private final Map<String, Integer> known = new HashMap<>();
    private final Map<Class<?>, Member> working = new HashMap<>();                 // 怎么问它转没转：一个方法或者一个变量；问不出来的记空
    private final Map<Class<?>, Method> holds = new HashMap<>();                    // 格雷的方块都是同一个类，里面装的是什么机器要另外问；别的记空
    private final Map<Class<?>, Boolean> smoky = new HashMap<>();
    /** 刚才那一粒，是方块偶尔自己放的吗。这种只在人周围十六格以内才有。 */
    boolean shown;

    /** 在听到粒子的那一刻问。一次几十微秒，问过的地方要记住，别每粒都问。 */
    int who() {
        final StackTraceElement[] t = new Throwable().getStackTrace();
        int i = 0;
        while (i < t.length && !"func_72869_a".equals(t[i].getMethodName())) i++;      // World.spawnParticle
        for (int n = i + 1; n < t.length && n < i + 16; n++) {
            final int kind = known.computeIfAbsent(t[n].getClassName(), Burner::kind);
            if (kind == GO_ON) continue;
            shown = false;
            for (int m = n; m < t.length && m < n + 10 && !shown; m++) shown = "func_149734_b".equals(t[m].getMethodName()) || "func_73029_E".equals(t[m].getMethodName());          // Block.randomDisplayTick
            return kind;
        }
        return NOT;
    }

    /** 刚才那一粒，是不是管爆炸的代码放的。有的模组自己写了一套爆炸，响声由服务器另外发，听不到。 */
    boolean explosion() {
        final StackTraceElement[] t = new Throwable().getStackTrace();
        int i = 0;
        while (i < t.length && !"func_72869_a".equals(t[i].getMethodName())) i++;
        for (int n = i + 1; n < t.length && n < i + 6; n++) if (t[n].getClassName().contains("Explosion")) return true;
        return false;
    }

    private static int kind(String name) {
        final String s = name.substring(name.lastIndexOf('.') + 1);
        if (NEVER.matcher(s).find()) return NOT;
        if (CARTS.matcher(s).find()) return MOVING;
        if (ALWAYS.matcher(s).find()) return SURE;
        final Class<?> c;
        try {
            c = Class.forName(name, false, Burner.class.getClassLoader());
        } catch (ClassNotFoundException | LinkageError e) {
            return GO_ON;
        }
        if (Entity.class.isAssignableFrom(c)) return BEING;
        if (BlockFurnace.class.isAssignableFrom(c)) return SURE;                    // 有的熔炉不放火苗
        if (Block.class.isAssignableFrom(c) || TileEntity.class.isAssignableFrom(c)) return BLOCK;
        for (Class<?> k = c; k != null; k = k.getSuperclass()) if (k.getName().endsWith("MetaTileEntity")) return BLOCK;             // 格雷的机器
        return name.startsWith("net.minecraft.") && !name.equals("net.minecraft.world.World") ? NOT : GO_ON;             // 发射器开火、服务器发来的
    }

    /** 那个方块还在烧吗：1 在，0 停了，-1 看不出来，-2 方块不在了。人走远了听不到粒子，靠这个知道锅炉还冒不冒。 */
    int still(World w, int x, int y, int z, Block block, int light) {
        if (block == null) return -1;
        final Block b = w.func_147439_a(x, y, z);
        if (block instanceof BlockFurnace) return b == block ? 1 : b instanceof BlockFurnace ? 0 : -2;               // 点着的和熄了的是两种方块
        if (b != block) return -2;
        final TileEntity t = w.func_147438_o(x, y, z);
        if (t != null) {
            if (!working.containsKey(t.getClass())) working.put(t.getClass(), ask(t.getClass()));
            final Member m = working.get(t.getClass());
            if (m != null) try { return (m instanceof Method ? (Boolean) ((Method) m).invoke(t) : ((Field) m).getBoolean(t)) ? 1 : 0; } catch (ReflectiveOperationException e) { working.put(t.getClass(), null); }
        }
        return light <= 0 ? -1 : light(w, x, y, z, block) == light ? 1 : 0;
    }

    /** 这是哪一种机器。 */
    private Class<?> type(TileEntity t) {
        final Class<?> c = t.getClass();
        if (!holds.containsKey(c)) {
            Method m = null;
            if (!c.getName().contains("Pipe")) try { m = c.getMethod("getMetaTileEntity"); } catch (NoSuchMethodException | LinkageError ignored) { }
            holds.put(c, m);
        }
        final Method m = holds.get(c);
        if (m == null) return c;
        try {
            final Object in = m.invoke(t);
            return in == null ? c : in.getClass();
        } catch (ReflectiveOperationException e) {
            holds.put(c, null);
            return c;
        }
    }

    /** 是不是烧起来会冒烟的那种机器。 */
    boolean smoky(TileEntity t) {
        return smoky.computeIfAbsent(type(t), c -> {
            for (Class<?> k = c; k != null; k = k.getSuperclass()) if (LISTED.matcher(k.getName()).find()) return true;
            return false;
        });
    }

    void learn(TileEntity t) { smoky.put(type(t), true); }

    /** 这会儿肯定在烧。问不出来的（营火），发着光就算。 */
    boolean burning(World w, int x, int y, int z, Block block) {
        final int light = light(w, x, y, z, block);
        return block instanceof BlockFurnace ? light > 0 : still(w, x, y, z, block, light) == 1;
    }

    static int light(World w, int x, int y, int z, Block block) { return block.getLightValue((IBlockAccess) (Object) w, x, y, z); }

    private static Member ask(Class<?> c) {
        for (String n : ASK) try {
            final Method m = c.getMethod(n);
            if (m.getReturnType() == boolean.class) return m;
        } catch (NoSuchMethodException | LinkageError ignored) { }
        for (String n : LOOK) try {
            final Field f = c.getField(n);
            if (f.getType() == boolean.class) return f;
        } catch (NoSuchFieldException | LinkageError ignored) { }
        return null;
    }
}

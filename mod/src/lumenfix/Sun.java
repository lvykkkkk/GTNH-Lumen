package lumenfix;

import com.gtnewhorizons.angelica.compat.toremove.MatrixStack;
import com.gtnewhorizons.angelica.rendering.RenderingState;
import net.coderbot.iris.pipeline.ShadowRenderer;
import net.coderbot.iris.shadow.ShadowMatrices;
import net.coderbot.iris.uniforms.CapturedRenderingState;
import net.coderbot.iris.uniforms.CelestialUniforms;
import net.minecraft.client.Minecraft;
import net.minecraft.world.World;
import org.joml.Vector4f;

import java.util.Arrays;

/**
 * 太阳跟着节气走：夏天天亮得早、黑得晚、正午高，冬天反过来。
 *
 * 游戏的太阳一年到头走同一条路。这里照真的来：时角还是游戏的，加上今天太阳直射到北纬几度、住在北纬几度，算出它在哪边，换掉光影拿到的那几个数
 * （mixin 里的 SunPlace、SunShadow、SunTurn）。只换给光影看的，世界时间、刷怪、睡觉、太阳能、服务器都不知道。
 *   太阳、月亮的位置：直接给方向。月亮照游戏的老规矩，在太阳正对面。
 *   sunAngle：0 日出、0.25 正午、0.5 日落、0.75 半夜，意思不变，只是白天夜里不一样长了。光影里分早晚、起雾都看它。
 *   影子图：Angelica 要的是“走过的角度”和“转轴歪多少”两个数，任意一个方向都能换算过去。
 */
public final class Sun {
    private static final double BRIEF = 0.06;
    private static final int KEEP = 64;
    private static final float[] ANGLES = new float[KEEP], TURNS = new float[KEEP];            // 最近算过的两个数，一对一对记着
    private static boolean ready, inside;
    private static World world;
    private static long time;
    private static float part, phase, heldAngle = Float.NaN, heldTurn;
    private static int version, last;
    private static double x, y, z;                                                         // 太阳在哪边：东、上、南

    private Sun() { }

    static void install() throws Exception {
        Patches.check(CelestialUniforms.class, "getSunAngle");
        Patches.check(CelestialUniforms.class, "getCelestialPosition", float.class);
        Patches.check(CelestialUniforms.class, "getCelestialPositionInWorldSpace", float.class);
        Patches.check(ShadowRenderer.class, "getShadowAngle");
        Patches.check(ShadowMatrices.class, "createBaselineModelViewMatrix", MatrixStack.class, float.class, float.class);
        ready = true;                                                                      // 少接上一处都不动手：太阳和影子对不上，比不变还难看
    }

    /** 太阳在哪边，{东, 上, 南}。hour 是时角，正午 0、往西为正；lean 是太阳直射的纬度，high 是人住的纬度，都是弧度，按北半球算。 */
    static double[] place(double hour, double lean, double high) {
        return new double[]{-Math.cos(lean) * Math.sin(hour), Math.sin(high) * Math.sin(lean) + Math.cos(high) * Math.cos(lean) * Math.cos(hour), Math.sin(high) * Math.cos(lean) * Math.cos(hour) - Math.cos(high) * Math.sin(lean)};
    }

    /** 日落时的时角。整天不落是 π，整天不升是 0。 */
    static double sunset(double lean, double high) { return Math.acos(Math.max(-1.0, Math.min(1.0, -Math.tan(high) * Math.tan(lean)))); }

    /**
     * 这一天走到哪了：0 日出，0.25 正午，0.5 日落，0.75 半夜。白天、夜里各自匀着走。
     * 整天不落、整天不升的日子，也当有一小会儿黑夜或白天（二十来秒），早晚的雾才是慢慢换过去的。那时太阳、月亮都贴着地平线，照不亮地面，看不出来。
     */
    static double phase(double hour, double lean, double high) {
        final double set = Math.max(BRIEF, Math.min(Math.PI - BRIEF, sunset(lean, high))), h = Math.IEEEremainder(hour, 2.0 * Math.PI);           // -π 到 π
        if (Math.abs(h) <= set) return 0.25 + 0.25 * h / set;
        return 0.5 + 0.5 * ((h > 0.0 ? h : h + 2.0 * Math.PI) - set) / (2.0 * Math.PI - 2.0 * set);
    }

    /** 把现在的太阳算好。不用管的时候（没开、不在主世界、用的是别的光影）返回 false。一帧里问很多次，只算一次。 */
    private static boolean update() {
        if (!ready || !Season.sunny()) return false;
        final World w = Minecraft.func_71410_x().field_71441_e;
        if (w == null || w.field_73011_w.field_76574_g != Season.OVERWORLD) {
            world = null;
            return false;
        }
        final long t = w.func_72820_D();
        final float p = CapturedRenderingState.INSTANCE.getTickDelta();
        if (w == world && t == time && p == part && version == Season.version()) return true;
        if (version != Season.version() || w != world) {                                     // 设置改过、换了世界，记着的影子角度都作废
            Arrays.fill(ANGLES, Float.NaN);
            heldAngle = Float.NaN;
        }
        world = w;
        time = t;
        part = p;
        version = Season.version();
        final double hour = w.func_72826_c(p) * 2.0 * Math.PI, lean = Season.lean(Season.year(w, p)), high = Season.latitude();
        final double[] at = place(hour, lean, high);
        x = at[0];
        y = at[1];
        z = Season.south() ? -at[2] : at[2];                                                 // 南半球：太阳从北边过去
        phase = (float) phase(hour, lean, high);
        return true;
    }

    /** 现在的 sunAngle。不用管时是 NaN。 */
    public static float phase() { return update() ? phase : Float.NaN; }

    /** 太阳的方向乘上 far（月亮是负的）。view 是要不要转到镜头的坐标里。不用管时是 null。 */
    public static Vector4f place(float far, boolean view) {
        if (!update()) return null;
        final Vector4f v = new Vector4f((float) (x * far), (float) (y * far), (float) (z * far), 0.0F);
        return view ? RenderingState.INSTANCE.getModelViewMatrix().transform(v) : v;
    }

    /** 从 {东, 上, 南} 的方向照下来的光，换算成影子图要的两个数：走过的角度（0 到 0.5），转轴歪多少度（-90 到 90）。 */
    static float[] turns(double east, double up, double south) {
        return new float[]{(float) (Math.asin(Math.max(-1.0, Math.min(1.0, -east))) / (2.0 * Math.PI) + 0.25), (float) Math.toDegrees(Math.atan2(-south, Math.max(up, 0.0)))};
    }

    /** 影子图现在该用的角度。不用管时是 NaN。太阳落下去以后照亮地面的是月亮，在正对面。 */
    public static float shadowAngle() {
        if (!update()) return Float.NaN;
        final double s = y >= 0.0 ? 1.0 : -1.0;
        final float[] t = turns(s * x, s * y, s * z);
        last = last + 1 & KEEP - 1;
        ANGLES[last] = t[0];
        TURNS[last] = t[1];
        return t[0];
    }

    /**
     * 和 angle 配成一对的转轴。Angelica 隔四分之一秒才把地形的影子重画一遍，中间一直用那一刻的角度；转轴也得用那一刻的，不然影子会来回抖。
     * 同一个角度就一直用同一个转轴；只有差得太多（时间被命令改过，角度又正好一样）才换。
     */
    private static float turnOf(float angle, float given) {
        if (!update()) return given;
        if (angle == heldAngle && !(ANGLES[last] == angle && Math.abs(TURNS[last] - heldTurn) > 0.5F)) return heldTurn;
        for (int i = 0; i < KEEP; i++) {
            final int k = last - i & KEEP - 1;
            if (ANGLES[k] != angle) continue;
            heldAngle = angle;
            return heldTurn = TURNS[k];
        }
        return given;
    }

    /** 影子图的镜头照着新的转轴摆。摆好了返回 true，原来的就不用再摆。 */
    public static boolean turn(MatrixStack to, float angle, float given) {
        if (inside) return false;
        final float mine = turnOf(angle, given);
        if (mine == given) return false;
        inside = true;
        try {
            ShadowMatrices.createBaselineModelViewMatrix(to, angle, mine);
        } finally {
            inside = false;
        }
        return true;
    }
}

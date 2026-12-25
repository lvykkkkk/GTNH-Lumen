package lumenfix;

import net.minecraft.client.Minecraft;
import net.minecraft.client.model.ModelBase;
import net.minecraft.client.model.ModelBiped;
import net.minecraft.client.model.ModelBox;
import net.minecraft.client.model.ModelRenderer;
import net.minecraft.client.model.PositionTextureVertex;
import net.minecraft.client.model.TexturedQuad;
import net.minecraft.client.renderer.entity.Render;
import net.minecraft.client.renderer.entity.RenderManager;
import net.minecraft.client.renderer.entity.RendererLivingEntity;
import net.minecraft.entity.Entity;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.entity.monster.EntitySlime;
import net.minecraft.util.ResourceLocation;
import net.minecraft.util.Vec3;
import org.lwjgl.opengl.GL11;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.InputStream;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Collections;
import java.util.HashMap;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 一种生物的脚长什么样、走路时哪只脚什么时候踩实，全从它自己的模型上量：玩家是两只 4×4 的方脚，牛是四只，鸡是三个趾头，蜘蛛是八个脚尖。
 * 哪个模组的生物都行，不用一种一种登记。每种量一次就记住；不是用游戏那套模型画的，量不出来，按身子大小估几只方脚。
 */
final class Feet {
    /** 一只脚。长度的单位都是小格，一格方块 16 小格。 */
    static final class Foot {
        double side, front;                    // 脚底正中离身子正中多远：往右、往前
        double beat = -1.0, cycle;              // 腿摆一个来回，游戏里那个计数走多少；走到哪儿这只脚正好踩实。腿不动的，beat 是 -1
        int w, h;                              // 脚底横几小格、竖几小格
        boolean[] sole;                        // 哪几小格是实的：从左到右、从后到前
        int[] core;                            // 每一小格离边有多远：0 是角上，1 是边上，2、3 在里面。塌平时从外往里
    }

    /** 角上的先塌，中间的最后。 */
    private static Foot finish(Foot f) {
        f.core = new int[f.sole.length];
        for (int j = 0; j < f.h; j++) for (int i = 0; i < f.w; i++) {
            int open = 0, ring = Math.min(Math.min(i, f.w - 1 - i), Math.min(j, f.h - 1 - j));
            for (int k = 0; k < 4; k++) {
                final int x = i + (k == 0 ? 1 : k == 1 ? -1 : 0), y = j + (k == 2 ? 1 : k == 3 ? -1 : 0);
                if (x < 0 || y < 0 || x >= f.w || y >= f.h || !f.sole[y * f.w + x]) open++;
            }
            f.core[j * f.w + i] = open > 1 ? 0 : open > 0 ? 1 : ring < 2 && Math.min(f.w, f.h) > 5 ? 2 : 3;
        }
        return f;
    }

    private static final double ROUND = 2.0 * Math.PI / 0.6662, FLOOR = 1.5;                   // 原版的腿都是这个快慢；离地多高以内算踩着地
    private static final Map<String, Feet> KNOWN = new HashMap<>();
    private static final FloatBuffer MATRIX = ByteBuffer.allocateDirect(64).order(ByteOrder.nativeOrder()).asFloatBuffer();

    final Foot[] feet;
    /** 蹦着走的（史莱姆）：落地时才印；没有腿、贴着地走的（蠹虫、雪傀儡）：一路拖过去。 */
    final boolean hops, drags;

    private Feet(List<Foot> feet, boolean hops, boolean drags) {
        this.feet = feet.toArray(new Foot[0]);
        this.hops = hops;
        this.drags = drags;
    }

    static Feet of(EntityLivingBase e) {
        final String key = e.getClass().getName() + (e.func_70631_g_() ? "|小" : "|") + Math.round(e.field_70130_N * 16.0F);
        Feet f = KNOWN.get(key);
        if (f != null) return f;
        try {
            f = measure(e);
        } catch (Throwable t) {                                                          // 别的模组的模型什么样都有，量不出来就估一个
            LumenFix.LOG.debug("量不出脚的样子：" + key, t);
        }
        if (f == null) f = guess(e);
        KNOWN.put(key, f);
        return f;
    }

    // ---------- 从模型上量 ----------

    /** 模型里的一节：从根上到它经过哪几节，它踩着地的是哪几个点。 */
    private static final class Leg {
        final List<ModelRenderer> path;
        final List<double[]> points = new ArrayList<>();
        double low = 1e9;
        double[] tip;                                                                   // 最低的那个点，在它自己的坐标里
        Leg(List<ModelRenderer> path) { this.path = path; }
    }

    private static Feet measure(EntityLivingBase e) throws Exception {
        if (e instanceof EntitySlime) return new Feet(Collections.singletonList(block(0.0, 0.0, (int) Math.round(e.field_70130_N / 0.6 * 8.0), 0)), true, false);
        final Render render = RenderManager.field_78727_a.func_78713_a(e);
        if (!(render instanceof RendererLivingEntity)) return null;
        final Field main = RendererLivingEntity.class.getDeclaredField("field_77045_g");
        main.setAccessible(true);
        final ModelBase model = (ModelBase) main.get(render);
        if (model == null || model.field_78092_r == null || model.field_78092_r.isEmpty()) return null;

        final boolean riding = model.field_78093_q, small = model.field_78091_s, sneaking = model instanceof ModelBiped && ((ModelBiped) model).field_78117_n;
        model.field_78093_q = false;
        model.field_78091_s = e.func_70631_g_();
        if (model instanceof ModelBiped) ((ModelBiped) model).field_78117_n = false;
        try {
            final double[] body = body(render, e);
            pose(model, e, 0.0F, 0.0F);
            final Skin skin = new Skin(render, e);
            final Set<Object> kids = Collections.newSetFromMap(new IdentityHashMap<>()), done = Collections.newSetFromMap(new IdentityHashMap<>());
            for (Object r : model.field_78092_r) if (((ModelRenderer) r).field_78805_m != null) kids.addAll(((ModelRenderer) r).field_78805_m);
            final Set<Object> used = used(model);
            final List<Leg> legs = new ArrayList<>();
            for (Object r : model.field_78092_r) {
                if (kids.contains(r) || !done.add(r) || !used.isEmpty() && !used.contains(r)) continue;
                collect(Collections.singletonList((ModelRenderer) r), legs);
            }
            for (Leg l : legs) reach(l, body, null, 0.0);
            legs.removeIf(l -> l.tip == null);
            double ground = 1e9;
            for (Leg l : legs) ground = Math.min(ground, l.low);
            if (ground > 3.0) return new Feet(Collections.<Foot>emptyList(), false, false);          // 飘着的，踩不出印子
            ground = Math.max(ground, 0.0);
            final List<Foot> feet = new ArrayList<>();
            final List<Leg> of = new ArrayList<>();
            for (Leg l : legs) {
                if (l.low > ground + FLOOR) continue;
                reach(l, body, skin, Math.max(l.low, ground) + 0.8);
                if (l.points.isEmpty()) reach(l, body, null, Math.max(l.low, ground) + 0.8);
                final Foot f = sole(l.points);
                if (f == null) continue;
                boolean same = false;                                                    // 一条腿拆成好几节各画各的（马），只算一只脚
                for (int i = 0; i < feet.size() && !same; i++) {
                    final Foot g = feet.get(i);
                    if (Math.abs(f.side - g.side) * 2.0 > Math.min(f.w, g.w) || Math.abs(f.front - g.front) * 2.0 > Math.min(f.h, g.h)) continue;
                    same = true;
                    if (f.w * f.h > g.w * g.h) {
                        feet.set(i, f);
                        of.set(i, l);
                    }
                }
                if (!same) {
                    feet.add(f);
                    of.add(l);
                }
            }
            if (feet.isEmpty()) return null;
            swing(model, e, body, feet, of);
            final List<Foot> walking = new ArrayList<>();
            for (Foot f : feet) if (f.beat >= 0.0) walking.add(f);
            if (!walking.isEmpty()) return new Feet(walking, false, false);
            for (Foot f : feet) for (Foot g : feet)                                       // 腿没有动画的：左右一对一对的也算脚，斜对着的一起落
                if (f != g && f.w == g.w && f.h == g.h && f.side > f.w * 0.5 - 0.7 && Math.abs(f.side + g.side) < 0.6 && Math.abs(f.front - g.front) < 0.6 && f.beat < 0.0 && g.beat < 0.0) {
                    f.beat = ROUND * (f.front < -1.0 ? 0.75 : 0.25);
                    g.beat = ROUND - f.beat;
                    f.cycle = g.cycle = ROUND;
                    walking.add(f);
                    walking.add(g);
                }
            if (!walking.isEmpty()) return new Feet(walking, false, false);
            Foot belly = feet.get(0);                                                   // 贴着地走的，只留最宽的那一截，一路拖过去
            for (Foot f : feet) if (solid(f) > solid(belly)) belly = f;
            return new Feet(Collections.singletonList(belly), false, true);
        } finally {
            model.field_78093_q = riding;
            model.field_78091_s = small;
            if (model instanceof ModelBiped) ((ModelBiped) model).field_78117_n = sneaking;
        }
    }

    /** 模型还在用的零件：从它的字段里找得到的。换掉的旧零件还留在总表里（骷髅留着一副人的粗腿），画的时候用不上。 */
    private static Set<Object> used(ModelBase model) throws IllegalAccessException {
        final Set<Object> found = Collections.newSetFromMap(new IdentityHashMap<>());
        final int[] left = {4000};                                                        // 有的模型里挂着很大的表，翻够了就算了
        for (Class<?> c = model.getClass(); c != null && c != ModelBase.class; c = c.getSuperclass()) for (Field f : c.getDeclaredFields()) {
            if (f.getType().isPrimitive() || Modifier.isStatic(f.getModifiers())) continue;
            f.setAccessible(true);
            gather(f.get(model), found, left, 0);
        }
        return found;
    }
    private static void gather(Object o, Set<Object> found, int[] left, int deep) {
        if (o instanceof ModelRenderer) found.add(o);
        if (deep > 2) return;
        final Iterable<?> inside = o instanceof Object[] ? Arrays.asList((Object[]) o) : o instanceof Collection ? (Collection<?>) o : o instanceof Map ? ((Map<?, ?>) o).values() : Collections.emptyList();
        for (Object i : inside) {
            if (--left[0] < 0) return;
            gather(i, found, left, deep + 1);
        }
    }

    private static void pose(ModelBase model, EntityLivingBase e, float swing, float amount) {
        model.func_78086_a(e, swing, amount, 0.0F);
        model.func_78087_a(swing, amount, 0.0F, 0.0F, 0.0F, 0.0625F, e);
    }

    /** 从模型的坐标到“往右、往上、往前几小格”：渲染器给每种生物定的大小，再加上小动物缩一半。 */
    private static double[] body(Render render, EntityLivingBase e) throws Exception {
        final int mode = GL11.glGetInteger(0x0BA0), picture = GL11.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        final float[] g = new float[16];
        GL11.glMatrixMode(0x1700);
        GL11.glPushMatrix();
        try {
            GL11.glLoadIdentity();
            Method size = null;
            for (Class<?> c = render.getClass(); c != null && size == null; c = c.getSuperclass()) for (Method m : c.getDeclaredMethods())
                if (m.getName().equals("func_77041_b") && m.getParameterTypes().length == 2 && m.getParameterTypes()[0] == EntityLivingBase.class) size = m;
            size.setAccessible(true);
            size.invoke(render, e, 1.0F);
            MATRIX.clear();
            GL11.glGetFloat(0x0BA6, MATRIX);
            MATRIX.rewind();
            MATRIX.get(g);
        } finally {                                                                      // 别的模组的代码什么都可能动，用过的都放回去
            GL11.glMatrixMode(0x1700);
            GL11.glPopMatrix();
            GL11.glMatrixMode(mode);
            GL11.glBindTexture(GL11.GL_TEXTURE_2D, picture);
        }
        final double large = Math.abs(g[0] * (g[5] * g[10] - g[6] * g[9]) - g[4] * (g[1] * g[10] - g[2] * g[9]) + g[8] * (g[1] * g[6] - g[2] * g[5]));
        if (!(large > 1e-4 && large < 1e6)) throw new IllegalStateException("大小不对 " + large);
        final double c = e.func_70631_g_() && large > 0.3 ? 0.5 : 1.0;                       // 小动物的模型自己缩一半；渲染器已经缩过的（小村民）不用再缩
        final double[] m = new double[12];
        for (int row = 0; row < 3; row++) {
            for (int k = 0; k < 3; k++) m[row * 4 + k] = -g[k * 4 + row] * c;
            m[row * 4 + 3] = -(g[4 + row] * (24.0 * (1.0 - c) - 24.125) + g[12 + row] * 16.0);
        }
        return m;
    }

    private static double[] times(double[] a, double[] b) {
        final double[] m = new double[12];
        for (int i = 0; i < 3; i++) for (int j = 0; j < 4; j++)
            m[i * 4 + j] = a[i * 4] * b[j] + a[i * 4 + 1] * b[4 + j] + a[i * 4 + 2] * b[8 + j] + (j == 3 ? a[i * 4 + 3] : 0.0);
        return m;
    }
    private static double[] at(double[] m, double x, double y, double z) {
        return new double[]{m[0] * x + m[1] * y + m[2] * z + m[3], m[4] * x + m[5] * y + m[6] * z + m[7], m[8] * x + m[9] * y + m[10] * z + m[11]};
    }
    /** 这一节的转动和位置，和 ModelRenderer 画的时候一样。 */
    private static double[] joint(ModelRenderer r) {
        final double cx = Math.cos(r.field_78795_f), sx = Math.sin(r.field_78795_f), cy = Math.cos(r.field_78796_g), sy = Math.sin(r.field_78796_g), cz = Math.cos(r.field_78808_h), sz = Math.sin(r.field_78808_h);
        return new double[]{
            cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx, r.field_78800_c + r.field_82906_o * 16.0,
            sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx, r.field_78797_d + r.field_82908_p * 16.0,
            -sy, cy * sx, cy * cx, r.field_78798_e + r.field_82907_q * 16.0};
    }
    private static double[] chain(double[] body, List<ModelRenderer> path) {
        double[] m = body;
        for (ModelRenderer r : path) m = times(m, joint(r));
        return m;
    }

    /** 一节一节往下走，看得见的都收进来：腿有的直接挂在根上，有的挂在身子下面。 */
    private static void collect(List<ModelRenderer> path, List<Leg> legs) {
        final ModelRenderer r = path.get(path.size() - 1);
        if (!r.field_78806_j || r.field_78807_k || path.size() > 12 || legs.size() > 400) return;
        legs.add(new Leg(path));
        if (r.field_78805_m != null) for (Object kid : r.field_78805_m) {
            final List<ModelRenderer> next = new ArrayList<>(path);
            next.add((ModelRenderer) kid);
            collect(next, legs);
        }
    }

    /** level 是 0 时只找最低点；不是 0 的，把低于它的地方全记下来，贴图上镂空的不算。 */
    private static void reach(Leg leg, double[] body, Skin skin, double level) throws Exception {
        final ModelRenderer r = leg.path.get(leg.path.size() - 1);
        final double[] m = chain(body, leg.path);
        if (r.field_78804_l != null) for (Object box : r.field_78804_l) {
            final TexturedQuad[] sides = quads((ModelBox) box);
            double mx = 0.0, my = 0.0, mz = 0.0;
            for (TexturedQuad q : sides) for (PositionTextureVertex v : q.field_78239_a) {
                final Vec3 p = v.field_78243_a;
                mx += p.field_72450_a / 24.0;
                my += p.field_72448_b / 24.0;
                mz += p.field_72449_c / 24.0;
                if (level == 0.0) {
                    final double up = at(m, p.field_72450_a, p.field_72448_b, p.field_72449_c)[1];
                    if (up < leg.low) {
                        leg.low = up;
                        leg.tip = new double[]{p.field_72450_a, p.field_72448_b, p.field_72449_c};
                    }
                }
            }
            if (level == 0.0) continue;
            final double[] middle = at(m, mx, my, mz);
            for (TexturedQuad q : sides) {
                final PositionTextureVertex[] v = q.field_78239_a;
                final double[][] c = new double[4][];
                double low = 1e9;
                for (int i = 0; i < 4; i++) {
                    c[i] = at(m, v[i].field_78243_a.field_72450_a, v[i].field_78243_a.field_72448_b, v[i].field_78243_a.field_72449_c);
                    low = Math.min(low, c[i][1]);
                }
                if (low > level) continue;
                final int nu = steps(c[0], c[1]), nv = steps(c[0], c[3]);
                for (int i = 0; i < nu; i++) for (int j = 0; j < nv; j++) {
                    final double a = (i + 0.5) / nu, b = (j + 0.5) / nv, w0 = (1 - a) * (1 - b), w1 = a * (1 - b), w2 = a * b, w3 = (1 - a) * b;
                    final double up = c[0][1] * w0 + c[1][1] * w1 + c[2][1] * w2 + c[3][1] * w3;
                    if (up > level) continue;
                    if (skin != null && !skin.solid(v[0].field_78241_b * w0 + v[1].field_78241_b * w1 + v[2].field_78241_b * w2 + v[3].field_78241_b * w3, v[0].field_78242_c * w0 + v[1].field_78242_c * w1 + v[2].field_78242_c * w2 + v[3].field_78242_c * w3)) continue;
                    final double s = c[0][0] * w0 + c[1][0] * w1 + c[2][0] * w2 + c[3][0] * w3, f = c[0][2] * w0 + c[1][2] * w1 + c[2][2] * w2 + c[3][2] * w3;
                    leg.points.add(new double[]{s + (middle[0] - s) * 0.01, f + (middle[2] - f) * 0.01});
                    if (leg.points.size() > 60000) return;
                }
            }
        }
    }
    private static int steps(double[] a, double[] b) { return Math.max(1, Math.min(160, (int) Math.ceil(Math.sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]) + (a[2] - b[2]) * (a[2] - b[2])) * 3.0))); }

    private static Field quadList;
    private static TexturedQuad[] quads(ModelBox box) throws Exception {
        if (quadList == null) {
            quadList = ModelBox.class.getDeclaredField("field_78254_i");
            quadList.setAccessible(true);
        }
        return (TexturedQuad[]) quadList.get(box);
    }

    /** 踩着地的那些点，归到一小格一小格里。脚底不是整数格的取整：玩家的脚缩小以后是 3.75，还是印成 4。 */
    private static Foot sole(List<double[]> points) {
        if (points.isEmpty()) return null;
        double left = 1e9, right = -1e9, back = 1e9, tip = -1e9;
        for (double[] p : points) {
            left = Math.min(left, p[0]);
            right = Math.max(right, p[0]);
            back = Math.min(back, p[1]);
            tip = Math.max(tip, p[1]);
        }
        final Foot f = new Foot();
        f.w = (int) Math.max(1, Math.min(64, Math.round(right - left)));
        f.h = (int) Math.max(1, Math.min(64, Math.round(tip - back)));
        f.side = (left + right) * 0.5;
        f.front = (back + tip) * 0.5;
        f.sole = new boolean[f.w * f.h];
        for (double[] p : points) f.sole[Math.min(f.h - 1, (int) ((p[1] - back) / Math.max(tip - back, 1e-6) * f.h)) * f.w + Math.min(f.w - 1, (int) ((p[0] - left) / Math.max(right - left, 1e-6) * f.w))] = true;
        return finish(f);
    }

    private static int solid(Foot f) {
        int n = 0;
        for (boolean b : f.sole) if (b) n++;
        return n;
    }

    /** 让模型原地走几圈，看每只脚什么时候正好竖直踩在地上：那时候它在身子底下往后蹬。 */
    private static void swing(ModelBase model, EntityLivingBase e, double[] body, List<Foot> feet, List<Leg> legs) {
        final int n = feet.size();
        final double[] rest = new double[n], was = new double[n], first = new double[n], most = new double[n];
        for (int i = 0; i < n; i++) rest[i] = front(body, legs.get(i));
        for (int k = 0; k <= 200; k++) {
            pose(model, e, k * 0.2F, 1.0F);
            for (int i = 0; i < n; i++) {
                final Foot f = feet.get(i);
                final double d = front(body, legs.get(i)) - rest[i];
                most[i] = Math.max(most[i], Math.abs(d));
                if (k > 0 && was[i] > 0.0 && d <= 0.0) {
                    final double when = (k - d / (d - was[i])) * 0.2;
                    if (f.beat < 0.0) f.beat = first[i] = when;
                    else if (f.cycle == 0.0) f.cycle = when - first[i];
                }
                was[i] = d;
            }
        }
        for (int i = 0; i < n; i++) {
            final Foot f = feet.get(i);
            if (most[i] < 0.4 || f.beat >= 0.0 && f.cycle != 0.0 && f.cycle < 1.5) f.beat = -1.0;
            else if (f.beat >= 0.0 && f.cycle == 0.0) f.cycle = ROUND;
        }
        pose(model, e, 0.0F, 0.0F);
    }
    private static double front(double[] body, Leg l) { return at(chain(body, l.path), l.tip[0], l.tip[1], l.tip[2])[2]; }

    /** 生物自己的贴图，只看脚底哪里是镂空的。 */
    private static final class Skin {
        private BufferedImage image;
        Skin(Render render, EntityLivingBase e) {
            try {
                Method which = null;
                for (Class<?> c = render.getClass(); c != null && which == null; c = c.getSuperclass()) for (Method m : c.getDeclaredMethods())
                    if (m.getName().equals("func_110775_a") && m.getParameterTypes().length == 1 && m.getParameterTypes()[0] == Entity.class) which = m;
                which.setAccessible(true);
                final ResourceLocation at = (ResourceLocation) which.invoke(render, e);
                try (InputStream in = Minecraft.func_71410_x().func_110442_L().func_110536_a(at).func_110527_b()) {
                    image = ImageIO.read(in);
                }
            } catch (Exception | LinkageError ignored) {                                  // 玩家的皮肤是下载来的，读不到就当是实心的
            }
        }
        boolean solid(double u, double v) {
            if (image == null || !image.getColorModel().hasAlpha()) return true;
            final int w = image.getWidth(), h = image.getHeight();
            return (image.getRGB(Math.max(0, Math.min(w - 1, (int) (u * w))), Math.max(0, Math.min(h - 1, (int) (v * h)))) >>> 24) > 25;
        }
    }

    // ---------- 量不出来的 ----------

    private static Foot block(double side, double front, int size, double beat) {
        final Foot f = new Foot();
        f.side = side;
        f.front = front;
        f.w = f.h = Math.max(1, Math.min(64, size));
        f.sole = new boolean[f.w * f.h];
        Arrays.fill(f.sole, true);
        f.beat = beat;
        f.cycle = ROUND;
        return finish(f);
    }
    private static Feet guess(EntityLivingBase e) {
        final double wide = e.field_70130_N * 16.0, tall = e.field_70131_O * 16.0;
        final List<Foot> f = new ArrayList<>();
        if (tall > wide * 1.9) {
            final int size = (int) Math.round(wide * 0.40);
            f.add(block(wide * 0.20, 0.0, size, ROUND * 0.25));
            f.add(block(-wide * 0.20, 0.0, size, ROUND * 0.75));
        } else {
            final int size = (int) Math.round(wide * 0.27);
            for (int i = 0; i < 4; i++) f.add(block(wide * (i % 2 == 0 ? 0.27 : -0.27), wide * (i < 2 ? 0.40 : -0.40), size, ROUND * (i == 0 || i == 3 ? 0.25 : 0.75)));
        }
        return new Feet(f, false, false);
    }
}

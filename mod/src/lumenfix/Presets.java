package lumenfix;

import cpw.mods.fml.client.registry.ClientRegistry;
import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.InputEvent;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gui.NavigationController;
import net.coderbot.iris.gui.screen.ShaderPackScreen;
import net.coderbot.iris.shaderpack.ShaderPack;
import net.coderbot.iris.shaderpack.option.MergedStringOption;
import net.coderbot.iris.shaderpack.option.values.OptionValues;
import net.minecraft.client.Minecraft;
import net.minecraft.client.audio.PositionedSoundRecord;
import net.minecraft.client.gui.Gui;
import net.minecraft.client.gui.GuiScreen;
import net.minecraft.client.renderer.texture.DynamicTexture;
import net.minecraft.client.settings.KeyBinding;
import net.minecraft.entity.EntityLivingBase;
import net.minecraft.util.ResourceLocation;
import net.minecraftforge.client.event.GuiScreenEvent;
import net.minecraftforge.common.MinecraftForge;
import org.lwjgl.input.Mouse;
import org.lwjgl.opengl.GL11;

import javax.imageio.ImageIO;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.lang.reflect.Field;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 光影设置里的“预设”页，换成带图的：左边点一张，右边的游戏画面马上跟着变，拖动右边可以转头看天。
 * 也可以在“控制”里给它设一个快捷键。没有这个模组时，那一页是三个普通的选项，能选的一样多。有哪些预设、叫什么，打包时从光影包的 tools/options.py 生成。
 */
final class Presets extends GuiScreen {
    private static final String PAGE = "PRESETS";

    private static final class Item { String value, zh, en, note, image; }
    private static final class Group { String key, zh, en; final List<Item> items = new ArrayList<>(); }

    private static final List<Group> ALL = new ArrayList<>();
    private static final Map<String, ResourceLocation> IMAGES = new HashMap<>();
    private static final KeyBinding KEY = new KeyBinding("key.gtnhlumenfix.presets", 0, "key.categories.gtnhlumenfix");
    private static Field navigation;
    private static int tab;

    private final GuiScreen back;
    private final List<Group> groups = new ArrayList<>();
    private boolean chinese;
    private int wide, cols, picW, picH, cell, top, rows, scroll, lastX, lastY;
    private boolean turning;
    private String error;

    private Presets(GuiScreen back) { this.back = back; }

    static void install() throws Exception {
        navigation = ShaderPackScreen.class.getDeclaredField("navigation");
        navigation.setAccessible(true);
        try (BufferedReader in = new BufferedReader(new InputStreamReader(open("presets.tsv"), StandardCharsets.UTF_8))) {
            for (String line; (line = in.readLine()) != null; ) {
                final String[] a = line.split("\t", -1);
                if (a.length == 3) {
                    final Group g = new Group();
                    g.key = a[0]; g.zh = a[1]; g.en = a[2];
                    ALL.add(g);
                } else if (a.length == 5) {
                    final Item i = new Item();
                    i.value = a[0]; i.zh = a[1]; i.en = a[2]; i.note = a[3]; i.image = a[4];
                    ALL.get(ALL.size() - 1).items.add(i);
                }
            }
        }
        ClientRegistry.registerKeyBinding(KEY);
        MinecraftForge.EVENT_BUS.register(new Watch());
        FMLCommonHandler.instance().bus().register(new Keys());
    }

    private static InputStream open(String name) {
        final InputStream in = Presets.class.getResourceAsStream("/assets/gtnhlumenfix/presets/" + name);
        if (in == null) throw new IllegalStateException("包里没有 " + name);
        return in;
    }

    static boolean ours() { return Iris.getCurrentPackName() != null && Iris.getCurrentPackName().startsWith("GTNH-Lumen"); }

    public static final class Keys {
        @SubscribeEvent
        public void key(InputEvent.KeyInputEvent event) {
            if (!KEY.func_151468_f() || !ours()) return;
            final Presets p = new Presets(null);
            if (p.collect()) Minecraft.func_71410_x().func_147108_a(p);
        }
    }

    /** 在光影设置里点进“预设”，就换成这个界面。 */
    public static final class Watch {
        @SubscribeEvent
        public void draw(GuiScreenEvent.DrawScreenEvent.Pre event) {
            if (!(event.gui instanceof ShaderPackScreen)) return;
            try {
                final NavigationController n = (NavigationController) navigation.get(event.gui);
                if (n == null || !PAGE.equals(n.getCurrentScreen()) || !ours()) return;
                final Presets p = new Presets(event.gui);
                if (!p.collect()) return;
                n.back();
                Minecraft.func_71410_x().func_147108_a(p);
            } catch (Throwable t) {
                LumenFix.LOG.warn("打不开带图的预设页，用普通的", t);
                MinecraftForge.EVENT_BUS.unregister(this);
            }
        }
    }

    /** 只列出这个版本的光影包里真有的。 */
    private boolean collect() {
        final ShaderPack pack = Iris.getCurrentPack().orElse(null);
        if (pack == null) return false;
        final Map<String, MergedStringOption> have = pack.getShaderPackOptions().getOptionSet().getStringOptions();
        for (Group g : ALL) {
            final MergedStringOption o = have.get(g.key);
            if (o == null) continue;
            final Group mine = new Group();
            mine.key = g.key; mine.zh = g.zh; mine.en = g.en;
            for (Item i : g.items) if (o.getOption().getAllowedValues().contains(i.value) || o.getOption().getDefaultValue().equals(i.value)) mine.items.add(i);
            if (!mine.items.isEmpty()) groups.add(mine);
        }
        return !groups.isEmpty();
    }

    private String now(String key) {
        final ShaderPack pack = Iris.getCurrentPack().orElse(null);
        if (pack == null) return "";
        final OptionValues v = pack.getShaderPackOptions().getOptionValues();
        return v.getStringValueOrDefault(key);
    }

    private void choose(String key, String value) {
        field_146297_k.func_147118_V().func_147682_a(PositionedSoundRecord.func_147674_a(new ResourceLocation("gui.button.press"), 1.0F));
        if (value.equals(now(key))) return;
        Iris.getShaderPackOptionQueue().put(key, value);
        try {
            Iris.reload();
            error = null;
        } catch (Exception e) {
            LumenFix.LOG.warn("换预设时光影没有重新加载成功", e);
            error = chinese ? "切换失败，请查看日志中的 GTNH Lumen Fix 条目" : "Could not switch, see GTNH Lumen Fix in the log";
        }
    }

    private Group group() { return groups.get(Math.min(tab, groups.size() - 1)); }
    private String name(Item i) { return chinese ? i.zh : i.en; }

    @Override
    public void func_73866_w_() {
        chinese = field_146297_k.func_135016_M().func_135041_c().func_135034_a().startsWith("zh");
        wide = Math.min(field_146294_l, Math.max(190, Math.min(field_146294_l * 46 / 100, 400)));
        cols = Math.max(2, (wide - 14) / 90);
        picW = (wide - 14 - (cols - 1) * 6) / cols;
        picH = picW * 9 / 16;
        cell = picH + 16;
        top = 42;
        rows = Math.max(1, (field_146295_m - top - 46) / cell);
        limit();
    }

    private void limit() { scroll = Math.max(0, Math.min(scroll, (group().items.size() + cols - 1) / cols - rows)); }

    private int tabAt(int x, int y) { return y >= 22 && y < 37 && x >= 6 && x < wide - 6 ? (x - 6) * groups.size() / (wide - 12) : -1; }
    private Item itemAt(int x, int y) {
        if (x < 6 || y < top || y >= top + rows * cell) return null;
        final int c = (x - 6) / (picW + 6), i = ((y - top) / cell + scroll) * cols + c;
        return c < cols && (x - 6) % (picW + 6) < picW && (y - top) % cell < cell - 3 && i < group().items.size() ? group().items.get(i) : null;
    }
    private int buttonAt(int x, int y) { final int b = field_146295_m - 20, half = wide / 2; return y < b || y >= b + 16 || x < 6 || x >= wide - 6 ? -1 : x < half - 2 ? 0 : x >= half + 2 ? 1 : -1; }

    /** 有一张图坏了也不能让游戏崩掉，那一格留空。 */
    private boolean bind(Item i) {
        ResourceLocation r = IMAGES.get(i.image);
        if (r == null) {
            if (IMAGES.containsKey(i.image)) return false;
            try (InputStream in = open(i.image)) {
                r = field_146297_k.func_110434_K().func_110578_a("gtnhlumenfix/" + i.image.replace('.', '_'), new DynamicTexture(ImageIO.read(in)));
            } catch (Exception e) {
                LumenFix.LOG.warn("预设的图读不出来：" + i.image, e);
            }
            IMAGES.put(i.image, r);
            if (r == null) return false;
        }
        field_146297_k.func_110434_K().func_110577_a(r);
        return true;
    }

    private void middle(String s, int x, int w, int y, int color) {
        final int wide = field_146289_q.func_78256_a(s);
        if (wide <= w) {
            field_146289_q.func_78261_a(s, x + (w - wide) / 2, y, color);
            return;
        }
        final float k = Math.max(w / (float) wide, 0.6F);                       // 放不下就缩小一点，不截字
        GL11.glPushMatrix();
        GL11.glTranslatef(x, y + 4.0F * (1.0F - k), 0.0F);
        GL11.glScalef(k, k, 1.0F);
        field_146289_q.func_78261_a(field_146289_q.func_78269_a(s, (int) (w / k) + 1), 0, 0, color);
        GL11.glPopMatrix();
    }

    @Override
    public void func_73863_a(int mx, int my, float part) {
        if (field_146297_k.field_71441_e == null) func_146276_q_();
        Gui.func_73734_a(0, 0, wide, field_146295_m, 0xF2101216);
        Gui.func_73734_a(wide, 0, wide + 1, field_146295_m, 0x60FFFFFF);
        middle(chinese ? "预设" : "Presets", 6, wide - 12, 8, 0xFFFFFF);
        for (int i = 0; i < groups.size(); i++) {
            final int x = 6 + i * (wide - 12) / groups.size(), w = (wide - 12) / groups.size() - 3;
            final boolean mine = groups.get(i) == group();
            Gui.func_73734_a(x, 22, x + w, 37, mine ? 0xFF3C6E9E : tabAt(mx, my) == i ? 0xFF3A3F48 : 0xFF23262C);
            middle(chinese ? groups.get(i).zh : groups.get(i).en, x, w, 26, mine ? 0xFFFFFF : 0xB8C0CC);
        }
        final List<Item> items = group().items;
        final String now = now(group().key);
        final Item over = itemAt(mx, my);
        Item told = over;
        for (int k = scroll * cols; k < Math.min(items.size(), (scroll + rows) * cols); k++) {
            final Item i = items.get(k);
            final int x = 6 + k % cols * (picW + 6), y = top + (k / cols - scroll) * cell;
            final boolean mine = i.value.equals(now);
            if (mine || i == over) Gui.func_73734_a(x - 2, y - 2, x + picW + 2, y + picH + 2, mine ? 0xFFFFC83D : 0xFFB8C0CC);
            GL11.glColor4f(1.0F, 1.0F, 1.0F, 1.0F);
            GL11.glEnable(GL11.GL_TEXTURE_2D);
            if (bind(i)) Gui.func_146110_a(x, y, 0.0F, 0.0F, picW, picH, picW, picH);
            else Gui.func_73734_a(x, y, x + picW, y + picH, 0xFF2C3038);
            middle(name(i), x, picW, y + picH + 4, mine ? 0xFFC83D : 0xFFFFFF);
        }
        for (Item i : items) if (told == null && i.value.equals(now)) told = i;
        final int all = (items.size() + cols - 1) / cols;
        if (all > rows) {                                               // 滚动条
            final int h = rows * cell - 3, bar = Math.max(10, h * rows / all), y = top + (h - bar) * scroll / (all - rows);
            Gui.func_73734_a(wide - 4, top, wide - 2, top + h, 0x40FFFFFF);
            Gui.func_73734_a(wide - 4, y, wide - 2, y + bar, 0xFFB8C0CC);
        }
        final int b = field_146295_m - 20, half = wide / 2, at = buttonAt(mx, my);
        final String words = error != null ? error : told != null && chinese ? told.note : "";
        int line = 0;
        for (Object o : field_146289_q.func_78271_c(words, wide - 12)) if (line < 2) field_146289_q.func_78261_a((String) o, 6, b - 23 + 10 * line++, error != null ? 0xFF7070 : 0xB8C0CC);
        Gui.func_73734_a(6, b, half - 2, b + 16, at == 0 ? 0xFF4A505C : 0xFF2C3038);
        Gui.func_73734_a(half + 2, b, wide - 6, b + 16, at == 1 ? 0xFF4A505C : 0xFF2C3038);
        middle(chinese ? "恢复本页默认值" : "Reset this tab", 6, half - 8, b + 4, 0xFFFFFF);
        middle(chinese ? "完成" : "Done", half + 2, half - 8, b + 4, 0xFFFFFF);
        if (field_146297_k.field_71441_e != null) middle(chinese ? "拖动此区域可调整视角" : "Drag here to look around", wide + 8, field_146294_l - wide - 16, 8, 0xFFFFFF);
        super.func_73863_a(mx, my, part);
    }

    @Override
    protected void func_73864_a(int x, int y, int button) {
        lastX = x; lastY = y;
        turning = x > wide;
        if (button != 0) return;
        final int t = tabAt(x, y), b = buttonAt(x, y);
        final Item i = itemAt(x, y);
        if (t >= 0) { tab = t; scroll = 0; }
        else if (b == 0) choose(group().key, group().items.get(0).value);
        else if (b == 1) close();
        else if (i != null) choose(group().key, i.value);
    }

    /** 拖动右边：转头。 */
    @Override
    protected void func_146273_a(int x, int y, int button, long time) {
        final EntityLivingBase me = field_146297_k.field_71451_h;
        if (turning && me != null && field_146297_k.field_71441_e != null) {
            final float turn = (lastX - x) * 0.35F, tilt = (lastY - y) * 0.35F;
            me.field_70177_z += turn; me.field_70126_B += turn;
            final float to = Math.max(-90.0F, Math.min(90.0F, me.field_70125_A + tilt));
            me.field_70127_C += to - me.field_70125_A; me.field_70125_A = to;
        }
        lastX = x; lastY = y;
    }

    @Override
    public void func_146274_d() {
        super.func_146274_d();
        final int turn = Mouse.getEventDWheel();
        if (turn != 0) { scroll -= Integer.signum(turn); limit(); }
    }

    @Override
    protected void func_73869_a(char c, int key) { if (key == 1) close(); }

    private void close() {
        field_146297_k.func_147108_a(back);
        if (back instanceof ShaderPackScreen) ((ShaderPackScreen) back).refreshForChangedPack();
    }
}

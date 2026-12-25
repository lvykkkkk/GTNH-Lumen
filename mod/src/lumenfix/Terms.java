package lumenfix;

import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.FontRenderer;
import net.minecraft.world.World;
import net.minecraftforge.client.event.RenderGameOverlayEvent;
import net.minecraftforge.common.MinecraftForge;
import org.lwjgl.opengl.GL11;

/** 节气到了提醒一声：换节气的那天早上，和刚进世界的时候，屏幕上方出现一小行字，几秒就没。只画字，不挡鼠标；按 F1 藏起界面时不画。 */
public final class Terms {
    private static final String[] CHINESE = {
        "立春 · 天开始变长了", "雨水 · 雪少了，雨多了", "惊蛰 · 虫子醒了", "春分 · 白天和黑夜一样长", "清明 · 草绿了，花开了", "谷雨 · 雨水足，正好种庄稼",
        "立夏 · 天热起来了", "小满 · 麦子快熟了", "芒种 · 忙着收，也忙着种", "夏至 · 白天最长的时候", "小暑 · 热得冒汗了", "大暑 · 一年里最热的时候",
        "立秋 · 早晚开始凉快了", "处暑 · 暑气快散了", "白露 · 草叶上挂着露水", "秋分 · 白天和黑夜又一样长了", "寒露 · 露水凉了，树叶红了", "霜降 · 夜里要下霜了",
        "立冬 · 天冷了，该囤柴了", "小雪 · 说不定要下雪了", "大雪 · 雪越下越厚了", "冬至 · 夜晚最长的时候", "小寒 · 冷得伸不出手", "大寒 · 最冷的几天，快到春天了"};
    private static final String[] ENGLISH = {
        "Start of Spring", "Rain Water", "Awakening of Insects", "Spring Equinox", "Clear and Bright", "Grain Rain", "Start of Summer", "Grain Buds", "Grain in Ear", "Summer Solstice", "Minor Heat", "Major Heat",
        "Start of Autumn", "End of Heat", "White Dew", "Autumn Equinox", "Cold Dew", "Frost's Descent", "Start of Winter", "Minor Snow", "Major Snow", "Winter Solstice", "Minor Cold", "Major Cold"};
    private static final int WAIT = 60, RISE = 16, STAY = 90, FALL = 30;                // 进世界后先等多少刻；出现、停留、消失各多少刻
    private static final long MORNING = 6000L;

    private final Minecraft mc = Minecraft.func_71410_x();
    private int calm, told = -1, version, age;
    private long day;
    private String words;

    static void install() {
        final Terms t = new Terms();
        FMLCommonHandler.instance().bus().register(t);
        MinecraftForge.EVENT_BUS.register(t);
    }

    @SubscribeEvent
    public void tick(TickEvent.ClientTickEvent event) {
        if (event.phase != TickEvent.Phase.END) return;
        final World w = mc.field_71441_e;
        if (w == null || !Season.telling() || version != Season.version()) {               // 回到主菜单、改过季节的设置，都当成重新进来，再说一次现在是什么节气
            calm = 0;
            told = -1;
            words = null;
            version = Season.version();
            return;
        }
        if (mc.field_71462_r != null) return;                                          // 开着箱子、菜单时看不见，等关了再说
        if (words != null && ++age > RISE + STAY + FALL) words = null;
        if (w.field_73011_w.field_76574_g != Season.OVERWORLD || calm < WAIT && ++calm < WAIT) return;
        final long today = Season.day(w);
        if (told >= 0 && today == day) return;
        final int term = Season.term(today);
        if (told < 0 || term != told && Math.floorMod(w.func_72820_D(), 24000L) < MORNING) {
            final boolean chinese = mc.func_135016_M().func_135041_c().func_135034_a().startsWith("zh");
            words = (chinese ? CHINESE : ENGLISH)[term];
            if (chinese && Season.tropics()) words = words.substring(0, 2);                 // 赤道附近没有冷暖可说，只报名字
            age = 0;
        }
        told = term;
        day = today;
    }

    @SubscribeEvent
    public void draw(RenderGameOverlayEvent.Post event) {
        if (words == null || event.type != RenderGameOverlayEvent.ElementType.ALL || mc.field_71474_y.field_74319_N) return;
        final float t = age + event.partialTicks, much = Math.min(Math.min(t / RISE, (RISE + STAY + FALL - t) / FALL), 1.0F);
        final int solid = (int) (much * much * (3.0F - 2.0F * much) * 255.0F);
        if (solid < 26) return;                                                       // 再淡就画不出来了；小于 4 的，游戏会当成完全不透明
        final FontRenderer font = mc.field_71466_p;
        GL11.glEnable(GL11.GL_BLEND);
        GL11.glBlendFunc(0x302, 0x303);
        GL11.glColor4f(1.0F, 1.0F, 1.0F, 1.0F);
        font.func_78261_a(words, (event.resolution.func_78326_a() - font.func_78256_a(words)) / 2, event.resolution.func_78328_b() * 6 / 25, solid << 24 | 0xF4EFE0);
        GL11.glColor4f(1.0F, 1.0F, 1.0F, 1.0F);                                       // 画完字，颜色和透明度还留着，不还原的话后面画的东西会跟着变淡
        GL11.glDisable(GL11.GL_BLEND);
    }
}

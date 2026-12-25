package lumenfix;

import com.gtnewhorizons.angelica.glsm.GLSMQueries;
import com.gtnewhorizons.angelica.glsm.GLSMTextures;
import cpw.mods.fml.common.FMLCommonHandler;
import cpw.mods.fml.common.eventhandler.SubscribeEvent;
import cpw.mods.fml.common.gameevent.TickEvent;
import net.coderbot.iris.texture.pbr.PBRAtlasTexture;
import net.coderbot.iris.texture.pbr.PBRSpriteHolder;
import net.coderbot.iris.texture.pbr.PBRTextureHolder;
import net.coderbot.iris.texture.pbr.PBRTextureManager;
import net.coderbot.iris.texture.pbr.TextureAtlasSpriteExtension;
import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.texture.AbstractTexture;
import net.minecraft.client.renderer.texture.TextureAtlasSprite;
import net.minecraft.client.renderer.texture.TextureMap;
import org.lwjgl.opengl.GL11;

import java.lang.invoke.MethodHandle;
import java.lang.invoke.MethodHandles;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.Map;
import java.util.Set;

/**
 * 用 PBR 材质包时，同一张贴图登记了两次的，两份都要有材质。
 *
 * Angelica 按图片的文件名记每张材质图。可是同一张图常被登记两次：原版叫 dirt，别的模组又登记了 minecraft:dirt；凿子模组的方块写 chisel:，
 * 楼梯写 Chisel:。后一份把前一份顶掉，前一份就没有凹凸和反光。GTNH 里这样的有一百四十多组，包括原版的泥土。
 * 每张方块自己都还记着该用哪张材质图，所以整张材质大图建好以后，把没传上去的补传一遍就行。哪个光影包、哪个材质包都一样。
 */
public final class Twins {
    private static MethodHandle sprites, upload;
    private int changes = -1;
    private AbstractTexture bumps, shine;                   // 已经补过的两张大图

    static void install() throws Exception {
        final Field all = PBRAtlasTexture.class.getDeclaredField("sprites");
        all.setAccessible(true);
        sprites = MethodHandles.lookup().unreflectGetter(all);
        final Method one = PBRAtlasTexture.class.getDeclaredMethod("uploadSprite", TextureAtlasSprite.class);
        one.setAccessible(true);
        upload = MethodHandles.lookup().unreflect(one);
        FMLCommonHandler.instance().bus().register(new Twins());
    }

    @SubscribeEvent
    public void frame(TickEvent.RenderTickEvent event) {
        if (event.phase != TickEvent.Phase.START || changes == PBRTextureManager.INSTANCE.holderChanges()) return;
        changes = PBRTextureManager.INSTANCE.holderChanges();
        final TextureMap map = Minecraft.func_71410_x().func_147117_R();
        final PBRTextureHolder holder = PBRTextureManager.INSTANCE.getHolder(map.func_110552_b());
        final AbstractTexture n = holder.getNormalTexture(), s = holder.getSpecularTexture();
        if (n != bumps && fill(map, n, false)) bumps = n;
        if (s != shine && fill(map, s, true)) shine = s;
    }

    private static boolean fill(TextureMap map, AbstractTexture texture, boolean second) {
        if (!(texture instanceof PBRAtlasTexture)) return true;                     // 没有材质包，用的是一个点的默认图
        final int before = GLSMQueries.glGetInteger(GL11.GL_TEXTURE_BINDING_2D);
        int n = 0;
        try {
            final Set<Object> there = Collections.newSetFromMap(new IdentityHashMap<>());
            there.addAll(((Map<?, ?>) sprites.invoke((PBRAtlasTexture) texture)).values());
            GLSMTextures.glBindTexture(GL11.GL_TEXTURE_2D, texture.func_110552_b());
            for (Object base : map.field_94252_e.values()) {
                final PBRSpriteHolder own = ((TextureAtlasSpriteExtension) base).getPBRHolder();
                final TextureAtlasSprite sprite = own == null ? null : second ? own.getSpecularSprite() : own.getNormalSprite();
                if (sprite == null || !there.add(sprite)) continue;
                upload.invoke((PBRAtlasTexture) texture, sprite);
                n++;
            }
        } catch (Throwable t) {
            LumenFix.LOG.warn("重复登记的贴图没有补上材质，不影响游戏", t);
        } finally {
            GLSMTextures.glBindTexture(GL11.GL_TEXTURE_2D, before);
        }
        if (n > 0) LumenFix.LOG.info("给重复登记的贴图补上" + (second ? "反光图 " : "凹凸图 ") + n + " 张");
        return true;
    }
}

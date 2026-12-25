package net.minecraftforge.client.event;
/** 和 GuiScreenEvent 一样，库里的参数是混淆后的名字。 */
public class RenderGameOverlayEvent {
    public final float partialTicks = 0; public final net.minecraft.client.gui.ScaledResolution resolution = null; public final ElementType type = null;
    public enum ElementType { ALL }
    public static class Post extends RenderGameOverlayEvent { }
}

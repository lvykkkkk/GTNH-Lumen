package net.minecraftforge.client.event;
/** Forge 的库里，游戏本体的类用的是混淆后的名字，编译时对不上，所以这个也要顶替。 */
public class GuiScreenEvent {
    public net.minecraft.client.gui.GuiScreen gui;
    public static class DrawScreenEvent extends GuiScreenEvent { public static class Pre extends DrawScreenEvent { } }
}

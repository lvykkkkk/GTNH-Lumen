package net.minecraft.world;
import net.minecraft.entity.Entity;
import net.minecraft.entity.player.EntityPlayer;
public interface IWorldAccess {
    void func_72704_a(String s, double x, double y, double z, float a, float b); void func_82746_a(int a, int b, int c, int d, int e); void func_72708_a(String s, double x, double y, double z, double mx, double my, double mz);
    void func_85102_a(EntityPlayer p, String s, double x, double y, double z, float a, float b); void func_147586_a(int x, int y, int z); void func_72703_a(Entity e); void func_147587_b(int a, int b, int c, int d, int e); void func_147588_b(int x, int y, int z);
    void func_72709_b(Entity e); void func_147584_b(); void func_72706_a(EntityPlayer p, int a, int b, int c, int d, int e); void func_147585_a(int a, int b, int c, int d, int e, int f); void func_72702_a(String s, int x, int y, int z);
}

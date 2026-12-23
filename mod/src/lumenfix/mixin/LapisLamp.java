package lumenfix.mixin;

import net.minecraft.client.Minecraft;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Pseudo;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/**
 * 青金石灯在“你是什么颜色”这个问题里顺手开了混合。Distant Horizons 是在后台线程里问的，
 * 那里不能碰显卡，一碰整个游戏就直接消失，连崩溃报告都没有。后台来问时直接回答白色，和它原来的答案一样。
 */
@Pseudo
@Mixin(targets = "lumien.randomthings.Blocks.BlockLapisLamp", remap = false)
public abstract class LapisLamp {
    @Inject(method = "func_149741_i(I)I", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private void lumenfix$justWhite(int meta, CallbackInfoReturnable<Integer> answer) {
        if (!Minecraft.func_71410_x().func_152345_ab()) answer.setReturnValue(0xFFFFFF);
    }
}

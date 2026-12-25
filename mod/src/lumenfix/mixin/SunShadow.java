package lumenfix.mixin;

import lumenfix.Hooked;
import lumenfix.Sun;
import net.coderbot.iris.pipeline.ShadowRenderer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** 影子图从哪边照下来：走过的角度跟着节气的太阳，见 Sun.shadowAngle。转轴在 SunTurn 里换。 */
@Mixin(value = ShadowRenderer.class, remap = false)
public abstract class SunShadow implements Hooked {
    @Inject(method = "getShadowAngle", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private static void lumenfix$angle(CallbackInfoReturnable<Float> answer) {
        final float angle = Sun.shadowAngle();
        if (!Float.isNaN(angle)) answer.setReturnValue(angle);
    }
}

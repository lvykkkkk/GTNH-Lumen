package lumenfix.mixin;

import com.gtnewhorizons.angelica.compat.toremove.MatrixStack;
import lumenfix.Hooked;
import lumenfix.Sun;
import net.coderbot.iris.shadow.ShadowMatrices;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** 画影子图、查影子图都从这一处摆镜头：转轴歪多少，跟着节气的太阳，见 Sun.turn。 */
@Mixin(value = ShadowMatrices.class, remap = false)
public abstract class SunTurn implements Hooked {
    @Inject(method = "createBaselineModelViewMatrix", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private static void lumenfix$turn(MatrixStack to, float angle, float turn, CallbackInfo done) {
        if (Sun.turn(to, angle, turn)) done.cancel();
    }
}

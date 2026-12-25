package lumenfix.mixin;

import lumenfix.Hooked;
import lumenfix.Sun;
import net.coderbot.iris.uniforms.CelestialUniforms;
import org.joml.Vector4f;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** 光影问太阳、月亮在哪，现在是白天还是夜里：跟着节气回答，见 Sun。 */
@Mixin(value = CelestialUniforms.class, remap = false)
public abstract class SunPlace implements Hooked {
    @Inject(method = "getSunAngle", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private static void lumenfix$phase(CallbackInfoReturnable<Float> answer) {
        final float phase = Sun.phase();
        if (!Float.isNaN(phase)) answer.setReturnValue(phase);
    }

    @Inject(method = "getCelestialPosition", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private void lumenfix$seen(float far, CallbackInfoReturnable<Vector4f> answer) {
        final Vector4f at = Sun.place(far, true);
        if (at != null) answer.setReturnValue(at);
    }

    @Inject(method = "getCelestialPositionInWorldSpace", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private void lumenfix$real(float far, CallbackInfoReturnable<Vector4f> answer) {
        final Vector4f at = Sun.place(far, false);
        if (at != null) answer.setReturnValue(at);
    }
}

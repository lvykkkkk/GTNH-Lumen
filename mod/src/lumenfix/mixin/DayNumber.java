package lumenfix.mixin;

import lumenfix.Hooked;
import lumenfix.Season;
import net.coderbot.iris.uniforms.WorldTimeUniforms;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** 光影拿到的 worldDay 换成日历上的那一天，见 Season.calendar。 */
@Mixin(value = WorldTimeUniforms.class, remap = false)
public abstract class DayNumber implements Hooked {
    @Inject(method = "getWorldDay", at = @At("HEAD"), cancellable = true, remap = false, require = 0)
    private static void lumenfix$day(CallbackInfoReturnable<Integer> answer) {
        final int day = Season.calendar();
        if (day >= 0) answer.setReturnValue(day);
    }
}

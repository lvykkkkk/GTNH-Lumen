package lumenfix.mixin;

import com.gtnewhorizons.angelica.render.WeatherColumns;
import lumenfix.Hooked;
import lumenfix.Season;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Angelica 画雨雪时问一格有多冷，冬天报低一些，它就把雨帘换成雪花，也不溅水花、不放雨声，见 Season.column。 */
@Mixin(value = WeatherColumns.class, remap = false)
public abstract class SnowColumns implements Hooked {
    @Shadow(remap = false) private int[] keyX;
    @Shadow(remap = false) private int[] keyZ;
    @Shadow(remap = false) public abstract int hashAtSlot(int slot);
    @Shadow(remap = false) public abstract int slotAt(int x, int z);

    @Inject(method = "temperatureAtSlot", at = @At("RETURN"), cancellable = true, remap = false, require = 0)
    private void lumenfix$slot(int slot, int y, CallbackInfoReturnable<Float> answer) { answer.setReturnValue(Season.column(this.keyX[slot], this.keyZ[slot], this.hashAtSlot(slot), answer.getReturnValueF())); }

    @Inject(method = "temperatureAt", at = @At("RETURN"), cancellable = true, remap = false, require = 0)
    private void lumenfix$place(int x, int z, int y, CallbackInfoReturnable<Float> answer) { final int slot = this.slotAt(x, z); if (slot >= 0) answer.setReturnValue(Season.column(x, z, this.hashAtSlot(slot), answer.getReturnValueF())); }
}

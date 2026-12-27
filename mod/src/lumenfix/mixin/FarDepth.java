package lumenfix.mixin;

import lumenfix.FarFaces;
import lumenfix.Hooked;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** 不透明的都画完、光影要算光照之前，记下远景哪些地方被挡住了，见 FarMap。 */
@Mixin(value = DeferredWorldRenderingPipeline.class, remap = false)
public abstract class FarDepth implements Hooked {
    @Inject(method = "beginTranslucents", at = @At(value = "INVOKE", target = "Lnet/coderbot/iris/postprocess/CompositeRenderer;renderAll()V"), remap = false, require = 0)
    private void lumenfix$solid(CallbackInfo info) { FarFaces.solid((DeferredWorldRenderingPipeline) (Object) this); }
}

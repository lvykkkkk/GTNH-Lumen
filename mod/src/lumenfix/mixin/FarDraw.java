package lumenfix.mixin;

import com.seibel.distanthorizons.api.enums.rendering.EDhApiTerrainRenderPass;
import com.seibel.distanthorizons.api.objects.util.IDhApiReadOnlyList;
import com.seibel.distanthorizons.common.render.openGl.glObject.buffer.GLVertexBuffer;
import com.seibel.distanthorizons.common.render.openGl.terrain.GlDhTerrainShaderProgram;
import com.seibel.distanthorizons.core.render.RenderParam;
import com.seibel.distanthorizons.lwjgl.ILWJGLService;
import lumenfix.FarFaces;
import lumenfix.Hooked;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.ModifyVariable;
import org.spongepowered.asm.mixin.injection.Redirect;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** 画远景时先挑出看得见的几块地，每块再只画看得见、朝着人的几段，见 FarFaces。 */
@Mixin(value = GlDhTerrainShaderProgram.class, remap = false)
public abstract class FarDraw implements Hooked {
    @ModifyVariable(method = "render", at = @At("HEAD"), argsOnly = true, remap = false, require = 0)
    private IDhApiReadOnlyList<?> lumenfix$pick(IDhApiReadOnlyList<?> all, RenderParam now, EDhApiTerrainRenderPass pass, IDhApiReadOnlyList<?> same) {
        return FarFaces.pick(all, now, pass);
    }

    @Inject(method = "render", at = @At("RETURN"), remap = false, require = 0)
    private void lumenfix$done(RenderParam now, EDhApiTerrainRenderPass pass, IDhApiReadOnlyList<?> all, CallbackInfo info) { FarFaces.done(); }

    @Redirect(method = "render", at = @At(value = "INVOKE", target = "Lcom/seibel/distanthorizons/common/render/openGl/glObject/buffer/GLVertexBuffer;bind()V"), remap = false, require = 0)
    private void lumenfix$which(GLVertexBuffer b) {
        FarFaces.now = b;
        b.bind();
    }

    @Redirect(method = "render", at = @At(value = "INVOKE", target = "Lcom/seibel/distanthorizons/lwjgl/ILWJGLService;glDrawElements(IIII)V"), remap = false, require = 0)
    private void lumenfix$draw(ILWJGLService gl, int mode, int count, int type, int from) {
        if (!FarFaces.draw(gl, mode, type)) gl.glDrawElements(mode, count, type, from);
    }
}

package lumenfix.mixin;

import com.seibel.distanthorizons.api.enums.rendering.EDhApiTerrainVertexFormat;
import com.seibel.distanthorizons.core.dataObjects.render.bufferBuilding.LodBufferContainer;
import com.seibel.distanthorizons.core.wrapperInterfaces.world.IClientLevelWrapper;
import lumenfix.FarFaces;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Unique;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.concurrent.CompletableFuture;

/** 远景的一块地要上传到显卡了：趁数据还在，把面排好、记下占着哪里，传完挂到这块地上，见 FarFaces。 */
@Mixin(value = LodBufferContainer.class, remap = false)
public abstract class FarSection implements FarFaces.Kept {
    @Unique private volatile FarFaces.Land lumenfix$kept;
    @Override public FarFaces.Land lumenfix$land() { return lumenfix$kept; }
    @Override public void lumenfix$land(FarFaces.Land l) { lumenfix$kept = l; }

    @Inject(method = "tryMakeAndUploadBuffersAsync", at = @At("HEAD"), remap = false, require = 0)
    private static void lumenfix$look(long pos, IClientLevelWrapper level, ArrayList<ByteBuffer> opaque, ArrayList<ByteBuffer> clear, ArrayList<ByteBuffer> plain, EDhApiTerrainVertexFormat format, CallbackInfoReturnable<CompletableFuture<LodBufferContainer>> answer) {
        FarFaces.look(pos, level, opaque, clear, plain, format);
    }

    @Inject(method = "tryMakeAndUploadBuffersAsync", at = @At("RETURN"), remap = false, require = 0)
    private static void lumenfix$keep(long pos, IClientLevelWrapper level, ArrayList<ByteBuffer> opaque, ArrayList<ByteBuffer> clear, ArrayList<ByteBuffer> plain, EDhApiTerrainVertexFormat format, CallbackInfoReturnable<CompletableFuture<LodBufferContainer>> answer) {
        FarFaces.keep(answer.getReturnValue());
    }
}

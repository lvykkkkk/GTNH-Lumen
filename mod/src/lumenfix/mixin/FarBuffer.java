package lumenfix.mixin;

import com.seibel.distanthorizons.common.render.openGl.glObject.buffer.GLVertexBuffer;
import lumenfix.Faces;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Unique;

/** 远景模组的一块显卡缓冲，多带一份“哪些面朝哪边”，见 Faces。 */
@Mixin(value = GLVertexBuffer.class, remap = false)
public abstract class FarBuffer implements Faces.Kept {
    @Unique private volatile Faces lumenfix$kept;
    @Override public Faces lumenfix$faces() { return lumenfix$kept; }
    @Override public void lumenfix$faces(Faces f) { lumenfix$kept = f; }
}

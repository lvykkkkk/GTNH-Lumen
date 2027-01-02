package lumenfix.mixin;

import com.gtnewhorizons.angelica.rendering.celeritas.AngelicaChunkBuilderMeshingTask;
import com.gtnewhorizons.angelica.rendering.celeritas.iris.BlockRenderContext;
import com.gtnewhorizons.angelica.rendering.celeritas.iris.ContextAwareChunkVertexEncoder;
import lumenfix.Hooked;
import lumenfix.Smoke;
import lumenfix.Trees;
import net.minecraft.block.Block;
import net.minecraft.world.IBlockAccess;
import org.embeddedt.embeddium.impl.render.chunk.compile.ChunkBuildBuffers;
import org.embeddedt.embeddium.impl.render.chunk.terrain.material.Material;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** 和 TreeNumber 一样，给 Angelica 2.3 以后用：它的 prepareEncode 末尾多了一个亮度。用哪一个由 Patches 定。 */
@Mixin(value = AngelicaChunkBuilderMeshingTask.class, remap = false)
public abstract class TreeNumberLit implements Hooked {
    @Inject(method = "prepareEncode", at = @At("RETURN"), remap = false, require = 0)
    private static void lumenfix$tree(Block block, int metadata, int x, int y, int z, IBlockAccess blocks, ChunkBuildBuffers buffers, BlockRenderContext context, Material material, int other, byte light, CallbackInfoReturnable<ContextAwareChunkVertexEncoder> answer) {
        Smoke.seen(block, x, y, z);
        if (answer.getReturnValue() != null) context.blockId = Trees.number(context.blockId, x, y, z);
    }
}

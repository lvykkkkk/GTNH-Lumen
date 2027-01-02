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

/** 搭区块画面时，每个方块在光影里是几号由这里定下来。是树叶就把树干在哪编进号里，见 Trees；是火就记下来，上面要冒烟，见 Smoke。Angelica 2.3 起用 TreeNumberLit。 */
@Mixin(value = AngelicaChunkBuilderMeshingTask.class, remap = false)
public abstract class TreeNumber implements Hooked {
    @Inject(method = "prepareEncode", at = @At("RETURN"), remap = false, require = 0)
    private static void lumenfix$tree(Block block, int metadata, int x, int y, int z, IBlockAccess blocks, ChunkBuildBuffers buffers, BlockRenderContext context, Material material, int other, CallbackInfoReturnable<ContextAwareChunkVertexEncoder> answer) {
        Smoke.seen(block, x, y, z);
        if (answer.getReturnValue() != null) context.blockId = Trees.number(context.blockId, x, y, z);
    }
}

package lumenfix;

import com.gtnewhorizons.angelica.glsm.hooks.GLSMHooks;
import net.coderbot.iris.Iris;
import net.coderbot.iris.gl.blending.DepthColorStorage;
import net.coderbot.iris.gl.program.Program;
import net.coderbot.iris.pipeline.DeferredWorldRenderingPipeline;
import net.coderbot.iris.pipeline.WorldRenderingPhase;
import net.coderbot.iris.pipeline.WorldRenderingPipeline;
import net.coderbot.iris.uniforms.SystemTimeUniforms;

import java.lang.invoke.MethodHandle;
import java.lang.invoke.MethodHandles;
import java.lang.reflect.Field;

/**
 * 换程序的事件里，最先跑的监听器放开，最后跑的锁上。
 * 锁 = 把管线的 isMainBound 设成 false，它就不会在这期间重新挑选光影包的程序。只在画生物、方块实体的阶段锁。
 */
final class Guard {
    private static MethodHandle get, set;
    private static DeferredWorldRenderingPipeline held;
    private static int since;                       // 哪一帧锁的

    private Guard() { }

    static void install() throws Exception {
        final Field main = DeferredWorldRenderingPipeline.class.getDeclaredField("isMainBound");
        main.setAccessible(true);
        get = MethodHandles.lookup().unreflectGetter(main);
        set = MethodHandles.lookup().unreflectSetter(main);
        GLSMHooks.PROGRAM_CHANGE.addListener((byte) 127, event -> {
            if (held != null && !event.postBind) release();
        });
        GLSMHooks.PROGRAM_CHANGE.addListener((byte) -128, event -> {
            if (event.postBind && event.newProgram != 0 && held == null && !Program.isManagedBind(event.newProgram) && !DepthColorStorage.isOwnedProgram(event.newProgram)) hold();
        });
    }

    private static void hold() {
        final WorldRenderingPipeline now = Iris.getPipelineManager().getPipelineNullable();
        if (!(now instanceof DeferredWorldRenderingPipeline)) return;
        final DeferredWorldRenderingPipeline pipeline = (DeferredWorldRenderingPipeline) now;
        if (!pipeline.isRenderingLevelGeometry()) return;
        if (pipeline.getActivePassProgram() != null) return;             // 模组画完把原来的程序还回来了，管线已经接手，不能再锁
        final WorldRenderingPhase phase = pipeline.getPhase();
        if (phase != WorldRenderingPhase.ENTITIES && phase != WorldRenderingPhase.BLOCK_ENTITIES) return;
        try {
            if (!(boolean) get.invokeExact(pipeline)) return;
            set.invokeExact(pipeline, false);
            held = pipeline;
            since = SystemTimeUniforms.COUNTER.getAsInt();
            Later.foreign(true);
        } catch (Throwable t) {
            throw new IllegalStateException(t);
        }
    }

    private static void release() {
        Later.foreign(false);
        try {
            if (since == SystemTimeUniforms.COUNTER.getAsInt()) set.invokeExact(held, true);        // 隔了一帧的话，管线开头已经自己放开，不能再动
        } catch (Throwable t) {
            throw new IllegalStateException(t);
        } finally {
            held = null;
        }
    }
}

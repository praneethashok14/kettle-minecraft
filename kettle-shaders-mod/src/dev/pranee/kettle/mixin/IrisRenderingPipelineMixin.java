package dev.pranee.kettle.mixin;

import com.llamalad7.mixinextras.injector.v2.WrapWithCondition;
import com.mojang.renderpearl.api.commands.CommandEncoder;
import com.mojang.renderpearl.api.textures.GpuTexture;
import dev.pranee.kettle.ShadowCache;
import java.util.List;
import java.util.Set;
import net.irisshaders.iris.gl.buffer.ShaderStorageBufferHolder;
import net.irisshaders.iris.pipeline.IrisRenderingPipeline;
import net.irisshaders.iris.pipeline.programs.ComputeProgram;
import net.irisshaders.iris.shadows.ShadowCompositeRenderer;
import net.irisshaders.iris.shadows.ShadowRenderCallbacks;
import net.irisshaders.iris.shadows.ShadowRenderTargets;
import net.irisshaders.iris.shadows.ShadowRenderer;
import net.irisshaders.iris.targets.CustomImage;
import net.minecraft.client.Minecraft;
import net.minecraft.world.level.Level;
import org.joml.Vector4f;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.Unique;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(value = IrisRenderingPipeline.class, remap = false)
public abstract class IrisRenderingPipelineMixin {
    @Shadow @Final private ShadowRenderer shadowRenderer;
    @Shadow @Final private ShadowRenderTargets shadowRenderTargets;
    @Shadow @Final private ShadowCompositeRenderer shadowCompositeRenderer;
    @Shadow @Final private ComputeProgram[] shadowComputes;
    @Shadow @Final private Set<CustomImage> customImages;
    @Shadow private ShaderStorageBufferHolder shaderStorageBufferHolder;

    @Inject(method = "beginLevelRendering", at = @At("HEAD"))
    private void kettle$beginFrame(CallbackInfo ci) {
        boolean mustClear = this.shadowRenderTargets == null || this.shadowRenderTargets.isFullClearRequired();
        ShadowCache.beginFrame(this, this.kettle$findProblem(), mustClear);
    }

    /** Packs that compute things during the shadow pass need it every frame. */
    @Unique
    private String kettle$findProblem() {
        if (this.shadowRenderer == null) {
            return "the pack draws no shadows here";
        }
        if (!this.customImages.isEmpty() || this.shaderStorageBufferHolder != null) {
            return "the pack stores its own data between frames";
        }
        if (!((ShadowCompositeRendererAccessor) this.shadowCompositeRenderer).kettle$getPasses().isEmpty()) {
            return "the pack processes its shadow map";
        }
        for (ComputeProgram program : this.shadowComputes) {
            if (program != null) {
                return "the pack runs compute shaders for shadows";
            }
        }
        if (!ShadowRenderCallbacks.isEmpty()) {
            return "another mod draws its own shadows";
        }
        if (Minecraft.getInstance().level.dimension() == Level.END) {
            return "End flashes move the light";
        }
        return null;
    }

    @WrapWithCondition(method = "beginLevelRendering", at = @At(value = "INVOKE",
        target = "Lcom/mojang/renderpearl/api/commands/CommandEncoder;clearDepthTexture(Lcom/mojang/renderpearl/api/textures/GpuTexture;D)V"))
    private boolean kettle$keepShadowDepth(CommandEncoder encoder, GpuTexture texture, double depth) {
        return !ShadowCache.isReusing();
    }

    // Call 0 is for packs with shadows turned off, 1 clears the shadow colours, 2 clears the main image.
    @WrapWithCondition(method = "beginLevelRendering", at = @At(value = "INVOKE", ordinal = 1,
        target = "Lnet/irisshaders/iris/targets/ClearPass;executeAll(Ljava/util/List;Lorg/joml/Vector4f;)V"))
    private boolean kettle$keepShadowColor(List<?> passes, Vector4f color) {
        return !ShadowCache.isReusing();
    }
}

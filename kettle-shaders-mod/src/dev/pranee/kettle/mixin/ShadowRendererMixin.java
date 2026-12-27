package dev.pranee.kettle.mixin;

import com.mojang.blaze3d.vertex.PoseStack;
import dev.pranee.kettle.ShadowCache;
import net.irisshaders.iris.mixin.LevelRendererAccessor;
import net.irisshaders.iris.pipeline.IrisRenderingPipeline;
import net.irisshaders.iris.shadows.ShadowRenderer;
import net.minecraft.client.Camera;
import net.minecraft.client.renderer.state.level.CameraRenderState;
import org.joml.Matrix4f;
import org.joml.Matrix4fc;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.ModifyArg;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(value = ShadowRenderer.class, remap = false)
public abstract class ShadowRendererMixin {
    @Shadow @Final private IrisRenderingPipeline pipeline;

    @Inject(method = "renderShadows", at = @At("HEAD"), cancellable = true)
    private void kettle$skipDraw(LevelRendererAccessor levelRenderer, Camera camera, CameraRenderState state, CallbackInfo ci) {
        if (ShadowCache.isReusing()) {
            ci.cancel();
        }
    }

    @Inject(method = "renderShadows", at = @At("TAIL"))
    private void kettle$remember(LevelRendererAccessor levelRenderer, Camera camera, CameraRenderState state, CallbackInfo ci) {
        ShadowCache.onDrawn(this.pipeline);
    }

    @Inject(method = "createShadowModelView", at = @At("RETURN"))
    private static void kettle$alignMatrix(float sunPathRotation, float intervalSize, float near, float far,
                                           CallbackInfoReturnable<PoseStack> cir) {
        if (ShadowCache.isReusing()) {
            ShadowCache.alignModelView(cir.getReturnValue().last().pose());
        }
    }

    @ModifyArg(method = "createShadowFrustum", index = 0, at = @At(value = "INVOKE",
        target = "Lnet/irisshaders/iris/shadows/frustum/advanced/AdvancedShadowCullingFrustum;<init>(Lorg/joml/Matrix4fc;Lorg/joml/Matrix4fc;Lorg/joml/Vector3f;Lnet/irisshaders/iris/shadows/frustum/BoxCuller;)V"))
    private Matrix4fc kettle$widenView(Matrix4fc projectionView) {
        return ShadowCache.widenView(new Matrix4f(projectionView));
    }
}

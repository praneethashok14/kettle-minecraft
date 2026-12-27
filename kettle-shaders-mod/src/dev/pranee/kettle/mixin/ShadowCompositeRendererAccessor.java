package dev.pranee.kettle.mixin;

import com.google.common.collect.ImmutableList;
import net.irisshaders.iris.shadows.ShadowCompositeRenderer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.gen.Accessor;

@Mixin(value = ShadowCompositeRenderer.class, remap = false)
public interface ShadowCompositeRendererAccessor {
    @Accessor("passes")
    ImmutableList<?> kettle$getPasses();
}

package dev.pranee.kettle;

import net.caffeinemc.mods.sodium.api.config.ConfigEntryPoint;
import net.caffeinemc.mods.sodium.api.config.option.OptionImpact;
import net.caffeinemc.mods.sodium.api.config.structure.ConfigBuilder;
import net.minecraft.network.chat.Component;
import net.minecraft.resources.Identifier;

/** Adds a "Kettle Shaders" page to Sodium's video settings. */
public final class KettleOptions implements ConfigEntryPoint {
    @Override
    public void registerConfigLate(ConfigBuilder builder) {
        builder.registerOwnModOptions()
            .setName("Kettle Shaders")
            .addPage(builder.createOptionPage()
                .setName(Component.literal("Shadows"))
                .addOptionGroup(builder.createOptionGroup()
                    .addOption(builder.createBooleanOption(id("enabled"))
                        .setName(Component.literal("Re-use Shadows"))
                        .setTooltip(Component.literal("Keeps the shadow map for a few frames instead of redrawing it every frame. "
                            + "Turn it off to compare your FPS."))
                        .setImpact(OptionImpact.HIGH)
                        .setDefaultValue(true)
                        .setBinding(v -> KettleConfig.enabled = v, () -> KettleConfig.enabled)
                        .setStorageHandler(KettleConfig::save))
                    .addOption(builder.createIntegerOption(id("shadow_interval"))
                        .setName(Component.literal("Redraw Shadows Every"))
                        .setTooltip(Component.literal("Higher is faster, but shadows of moving things look choppier. "
                            + "Block shadows stay in place either way."))
                        .setImpact(OptionImpact.HIGH)
                        .setDefaultValue(KettleConfig.DEFAULT_INTERVAL)
                        .setRange(KettleConfig.MIN_INTERVAL, KettleConfig.MAX_INTERVAL, 1)
                        .setValueFormatter(v -> Component.literal(v + " frames"))
                        .setBinding(v -> KettleConfig.shadowInterval = v, () -> KettleConfig.shadowInterval)
                        .setStorageHandler(KettleConfig::save))));
    }

    private static Identifier id(String path) {
        return Identifier.fromNamespaceAndPath("kettleshaders", path);
    }
}

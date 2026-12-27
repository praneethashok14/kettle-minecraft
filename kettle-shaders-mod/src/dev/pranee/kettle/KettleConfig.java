package dev.pranee.kettle;

import java.io.IOException;
import java.io.Reader;
import java.io.Writer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;
import net.fabricmc.loader.api.FabricLoader;

public final class KettleConfig {
    public static final int DEFAULT_INTERVAL = 3;
    public static final int MIN_INTERVAL = 2;
    public static final int MAX_INTERVAL = 6;

    private static final Path FILE = FabricLoader.getInstance().getConfigDir().resolve("kettleshaders.properties");

    public static boolean enabled = true;
    /** The shadow map is redrawn at least once every this many frames. */
    public static int shadowInterval = DEFAULT_INTERVAL;

    static {
        load();
    }

    private KettleConfig() {
    }

    private static void load() {
        if (!Files.exists(FILE)) {
            return;
        }
        Properties p = new Properties();
        try (Reader in = Files.newBufferedReader(FILE)) {
            p.load(in);
            enabled = Boolean.parseBoolean(p.getProperty("enabled", "true"));
            int interval = Integer.parseInt(p.getProperty("shadowInterval", String.valueOf(DEFAULT_INTERVAL)).trim());
            shadowInterval = Math.clamp(interval, MIN_INTERVAL, MAX_INTERVAL);
        } catch (IOException | IllegalArgumentException e) {
            ShadowCache.LOGGER.warn("Could not read {}, using defaults", FILE, e);
        }
    }

    public static void save() {
        Properties p = new Properties();
        p.setProperty("enabled", String.valueOf(enabled));
        p.setProperty("shadowInterval", String.valueOf(shadowInterval));
        try (Writer out = Files.newBufferedWriter(FILE)) {
            p.store(out, "Kettle Shaders");
        } catch (IOException e) {
            ShadowCache.LOGGER.warn("Could not save {}", FILE, e);
        }
    }
}

package dev.pranee.kettle;

import net.irisshaders.iris.shadows.ShadowRenderer;
import net.irisshaders.iris.uniforms.CameraUniforms;
import net.irisshaders.iris.uniforms.CapturedRenderingState;
import net.irisshaders.iris.uniforms.CelestialUniforms;
import net.minecraft.client.Minecraft;
import org.joml.Matrix4f;
import org.joml.Matrix4fc;
import org.joml.Quaternionf;
import org.joml.Vector3d;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Decides, once per frame, whether the shadow map from an earlier frame can be used again.
 *
 * <p>A shadow map is a picture of the world taken from the sun. If the sun and the blocks have not moved, the old picture
 * is still right; only the camera has moved, and that is undone by shifting the shadow matrix by the camera's movement.
 */
public final class ShadowCache {
    public static final Logger LOGGER = LoggerFactory.getLogger("Kettle Shaders");

    /** Redraw once the camera has turned this far, because Iris only draws shadows that can fall inside the view. */
    private static final float MAX_TURN_DEGREES = 8.0F;
    /** How much wider than the view shadows are drawn. Must exceed MAX_TURN_DEGREES to leave room for view bobbing. */
    private static final float VIEW_MARGIN_DEGREES = 10.0F;
    private static final double MAX_MOVE_BLOCKS = 1.0;
    private static final float MAX_SUN_DEGREES = 0.25F;
    private static final long MAX_AGE_NANOS = 150_000_000L;

    private static boolean reusing;
    /** Whether shadows may be re-used at all this frame, so the pass being drawn needs the wider view. */
    private static boolean cacheable;

    private static Object owner;
    private static int framesSinceDraw;
    private static long drawnAt;
    private static float drawnSunAngle;
    private static float drawnScaleX;
    private static float drawnScaleY;
    private static final Vector3d drawnCamera = new Vector3d();
    private static final Quaternionf drawnRotation = new Quaternionf();
    private static final Matrix4f drawnModelView = new Matrix4f();

    private static Object loggedPipeline;
    /** Set after an unexpected error, so that the mod switches itself off instead of crashing the game. */
    private static boolean failed;

    private ShadowCache() {
    }

    /** @param problem why this pack cannot use the cache, or null if it can */
    public static void beginFrame(Object pipeline, String problem, boolean mustClear) {
        if (loggedPipeline != pipeline) {
            loggedPipeline = pipeline;
            LOGGER.info(problem == null ? "Re-using shadows for this shader pack" : "Not re-using shadows: {}", problem);
        }
        cacheable = KettleConfig.enabled && problem == null && !failed;
        framesSinceDraw++;
        try {
            reusing = cacheable && !mustClear && owner == pipeline && isStillGood();
        } catch (RuntimeException | LinkageError e) {
            fail(e);
        }
    }

    private static void fail(Throwable e) {
        LOGGER.error("Switching Kettle Shaders off until the game restarts", e);
        failed = true;
        cacheable = false;
        reusing = false;
        owner = null;
    }

    public static boolean isReusing() {
        return reusing;
    }

    private static boolean isStillGood() {
        if (framesSinceDraw >= KettleConfig.shadowInterval || System.nanoTime() - drawnAt > MAX_AGE_NANOS) {
            return false;
        }
        if (CameraUniforms.getUnshiftedCameraPosition().distance(drawnCamera) > MAX_MOVE_BLOCKS) {
            return false;
        }
        float sunTurn = Math.abs(sunAngle() - drawnSunAngle);
        if (Math.min(sunTurn, 360.0F - sunTurn) > MAX_SUN_DEGREES) {
            return false;
        }
        // A smaller scale means a wider field of view than the shadows were drawn for.
        Matrix4fc projection = CapturedRenderingState.INSTANCE.getGbufferProjection();
        if (Math.abs(projection.m00()) < drawnScaleX * 0.99F || Math.abs(projection.m11()) < drawnScaleY * 0.99F) {
            return false;
        }
        // Written out because LabyMod ships an older JOML in which Quaternionf.dot has a different signature.
        Quaternionf now = cameraRotation();
        float dot = now.x * drawnRotation.x + now.y * drawnRotation.y + now.z * drawnRotation.z + now.w * drawnRotation.w;
        float cos = Math.min(1.0F, Math.abs(dot));
        return Math.toDegrees(2.0 * Math.acos(cos)) <= MAX_TURN_DEGREES;
    }

    /** Called after Iris has drawn a fresh shadow map. */
    public static void onDrawn(Object pipeline) {
        if (!cacheable) {
            owner = null;
            return;
        }
        try {
            owner = pipeline;
            framesSinceDraw = 0;
            drawnAt = System.nanoTime();
            drawnSunAngle = sunAngle();
            drawnCamera.set(CameraUniforms.getUnshiftedCameraPosition());
            drawnRotation.set(cameraRotation());
            drawnModelView.set(ShadowRenderer.MODELVIEW);
            Matrix4fc projection = CapturedRenderingState.INSTANCE.getGbufferProjection();
            drawnScaleX = Math.abs(projection.m00());
            drawnScaleY = Math.abs(projection.m11());
        } catch (RuntimeException | LinkageError e) {
            fail(e);
        }
    }

    /** Replaces a freshly computed shadow matrix with one that lines up with the map being re-used. */
    public static void alignModelView(Matrix4f pose) {
        try {
            Vector3d moved = CameraUniforms.getUnshiftedCameraPosition().sub(drawnCamera);
            pose.set(drawnModelView).translate((float) moved.x, (float) moved.y, (float) moved.z);
        } catch (RuntimeException | LinkageError e) {
            fail(e);
        }
    }

    /** Widens the view that Iris picks shadow casters for, so that turning a little does not reveal missing shadows. */
    public static Matrix4f widenView(Matrix4f projectionView) {
        if (!cacheable) {
            return projectionView;
        }
        try {
            Matrix4fc projection = CapturedRenderingState.INSTANCE.getGbufferProjection();
            return new Matrix4f()
                .scaling(marginScale(projection.m00()), marginScale(projection.m11()), 1.0F)
                .mul(projectionView);
        } catch (RuntimeException | LinkageError e) {
            fail(e);
            return projectionView;
        }
    }

    private static float marginScale(float projectionScale) {
        double halfView = Math.atan(1.0 / Math.abs(projectionScale));
        double wider = Math.min(halfView + Math.toRadians(VIEW_MARGIN_DEGREES), Math.toRadians(85.0));
        return (float) Math.min(1.0, Math.tan(halfView) / Math.tan(wider));
    }

    private static float sunAngle() {
        return ShadowRenderer.getSunAngle(CelestialUniforms.isDay());
    }

    private static Quaternionf cameraRotation() {
        return Minecraft.getInstance().gameRenderer.mainCamera().rotation();
    }
}

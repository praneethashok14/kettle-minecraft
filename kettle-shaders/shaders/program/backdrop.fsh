// Fills the screen with the Nether or End sky before anything is drawn. The Overworld draws its own sky.
#include "/lib/common.glsl"

uniform sampler2D noisetex;
uniform vec3 sunPosition, upPosition, fogColor, cameraPosition;
uniform float rainStrength, blindness, darknessFactor, frameTimeCounter;

varying vec3 dir;
#if defined END && defined BLACK_HOLE
varying vec3 hole;
#endif

#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
#include "/lib/stars.glsl"
#if defined END && defined BLACK_HOLE
#include "/lib/blackhole.glsl"
#endif

void main() {
    Palette pal = getPalette();
    vec3 d = normalize(dir);
    #if defined END && defined BLACK_HOLE
        vec3 color = endSky(d, normalize(hole), pal.zenith, pal.horizon, frameTimeCounter);
    #else
        vec3 color = skyGradient(d, vec3(0.0, 1.0, 0.0), vec3(0.0, 1.0, 0.0), pal.zenith, pal.horizon, vec3(0.0));

        #ifdef END
            // A faint violet nebula and a few stars.
            vec2 p = d.xz / (abs(d.y) + 0.35);
            float cloud = smoothNoise(p * 0.012) * 0.6 + smoothNoise(p * 0.031 + 0.4) * 0.4;
            color += vec3(0.050, 0.018, 0.085) * smoothstep(0.42, 0.85, cloud) * smoothstep(-0.05, 0.45, d.y);
            color += starLayer(p * 22.0, 0.90, 0.12, frameTimeCounter) * 0.6 * smoothstep(0.02, 0.30, d.y);
        #elif defined NETHER && defined BLINKING_STARS
            // Embers that blink like stars, where no rock is in the way.
            vec3 ember = starLayer(d.xz / (abs(d.y) + 0.35) * 13.0, 0.82, 0.15, frameTimeCounter);
            color += vec3(1.60, 0.62, 0.18) * luma(ember) * 0.7;
        #endif
    #endif

    color *= 1.0 - max(blindness, darknessFactor);

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = vec4(color, 1.0);
}

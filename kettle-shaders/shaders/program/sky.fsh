#include "/lib/common.glsl"

uniform sampler2D noisetex;
uniform vec3 sunPosition, upPosition, cameraPosition, fogColor;
uniform mat4 gbufferModelViewInverse;
uniform ivec2 eyeBrightnessSmooth;
uniform float rainStrength, frameTimeCounter, blindness, darknessFactor;
uniform int renderStage, isEyeInWater;

varying vec3 view;
varying vec4 tint;
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;
varying float day;
varying vec3 place;  // on the turning sky, so that it stays the same for each star

#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"
#include "/lib/stars.glsl"

void main() {
    #if defined NETHER || (defined END && defined BLACK_HOLE)
        discard;  // prepare has already painted the whole sky. Sky mods can draw the Overworld's sky disc here too, which would cover it.
    #endif
    vec4 color;
    if (renderStage == MC_RENDER_STAGE_STARS) {
        // Stars lie far apart and are tiny, so a quick wave over the sky gives each one a phase of its own.
        vec3 w = normalize(place);
        float phase = (1.7 * sin(w.x * 23.0 + 3.0 * w.y) + 1.9 * sin(w.y * 27.0 + 4.0 * w.z) + 1.3 * sin(w.z * 31.0 + 5.0 * w.x));
        color = vec4(vec3(0.85, 0.92, 1.0) * tint.a * 0.9, tint.a) * (1.0 - rainStrength) * twinkle(phase, 1100.0, frameTimeCounter);
    } else if (renderStage == MC_RENDER_STAGE_SUNSET) {
        discard;
    } else {
        vec3 dir = normalize(mat3(gbufferModelViewInverse) * view);
        vec3 sun = normalize(mat3(gbufferModelViewInverse) * sunPosition);
        color = vec4(skyGradient(dir, vec3(0.0, 1.0, 0.0), sun, zenithColor, horizonColor, glowColor), 1.0);
        #ifdef OVERWORLD
            #ifdef CLOUDS_SOFT
                vec4 cloud = skyClouds(dir, sun, sunColor, ambientColor, horizonColor, glowColor, frameTimeCounter);
                color.rgb = mix(color.rgb, cloud.rgb, cloud.a);
            #endif
            color.rgb *= mix(clamp(float(eyeBrightnessSmooth.y) / 120.0, 0.0, 1.0), 1.0, 0.08);
        #endif
        if (isEyeInWater == 1) {
            vec3 c = toLinear(fogColor);
            color.rgb = mix(c, vec3(0.05, 0.42, 0.50) * (luma(c) * 2.2 + 0.03), 0.65) * 0.75;  // same as in fog.glsl
        }
        if (isEyeInWater == 2) color.rgb = vec3(1.10, 0.26, 0.03);
        if (isEyeInWater == 3) color.rgb = vec3(0.55, 0.66, 0.78);
        color.rgb *= 1.0 - max(blindness, darknessFactor);
    }

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = safeColor(color);
}

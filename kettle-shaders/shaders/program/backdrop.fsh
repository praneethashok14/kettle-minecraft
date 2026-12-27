// Fills the screen with the Nether or End sky before anything is drawn. The Overworld draws its own sky.
#include "/lib/common.glsl"

uniform sampler2D noisetex;
uniform vec3 sunPosition, upPosition, fogColor, cameraPosition;
uniform float rainStrength, blindness, darknessFactor;

varying vec3 dir;

#include "/lib/sky.glsl"
#include "/lib/clouds.glsl"

void main() {
    Palette pal = getPalette();
    vec3 d = normalize(dir);
    vec3 color = skyGradient(d, vec3(0.0, 1.0, 0.0), vec3(0.0, 1.0, 0.0), pal.zenith, pal.horizon, vec3(0.0));

    #ifdef END
        // A faint violet nebula and a few stars.
        vec2 p = d.xz / (abs(d.y) + 0.35);
        float cloud = smoothNoise(p * 0.012) * 0.6 + smoothNoise(p * 0.031 + 0.4) * 0.4;
        color += vec3(0.050, 0.018, 0.085) * smoothstep(0.42, 0.85, cloud) * smoothstep(-0.05, 0.45, d.y);
        float star = texture2D(noisetex, floor(p * 90.0) / 256.0).x;
        color += vec3(0.55, 0.50, 0.70) * step(0.9965, star) * smoothstep(0.02, 0.30, d.y);
    #endif

    color *= 1.0 - max(blindness, darknessFactor);

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = vec4(color, 1.0);
}

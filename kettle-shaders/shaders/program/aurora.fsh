// The aurora, drawn small and soft. contact_blend adds it to the sky.
#include "/lib/common.glsl"

uniform sampler2D noisetex;
uniform vec3 cameraPosition;
uniform mat4 gbufferProjectionInverse, gbufferModelViewInverse;
uniform float rainStrength, frameTimeCounter;

varying vec2 uv;
varying float night;

#include "/lib/clouds.glsl"
#include "/lib/aurora.glsl"

void main() {
    vec3 light = vec3(0.0);
    if (night > 0.002) {
        vec4 v = gbufferProjectionInverse * vec4(uv * 2.0 - 1.0, 1.0, 1.0);
        vec3 dir = normalize(mat3(gbufferModelViewInverse) * (v.xyz / v.w));
        float jitter = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
        light = aurora(dir, frameTimeCounter, AURORA_STEPS, 0.5 + 0.8 * (jitter - 0.5)) * night;
    }

    /* RENDERTARGETS: 3 */
    gl_FragData[0] = safeColor(vec4(light, 1.0));
}

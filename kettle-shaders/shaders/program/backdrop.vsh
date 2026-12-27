#include "/lib/common.glsl"

uniform mat4 gbufferProjectionInverse, gbufferModelViewInverse;

varying vec3 dir;
#if defined END && defined BLACK_HOLE
uniform vec3 sunPosition, upPosition, fogColor;
uniform float rainStrength, frameTimeCounter;
varying vec3 hole;
#include "/lib/sky.glsl"
#endif

void main() {
    gl_Position = ftransform();
    vec4 v = gbufferProjectionInverse * vec4(gl_Position.xy, 1.0, 1.0);
    dir = mat3(gbufferModelViewInverse) * (v.xyz / v.w);
    #if defined END && defined BLACK_HOLE
        hole = holeDirection(frameTimeCounter);
    #endif
}

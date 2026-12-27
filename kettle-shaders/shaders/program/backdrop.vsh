#include "/lib/common.glsl"

uniform mat4 gbufferProjectionInverse, gbufferModelViewInverse;

varying vec3 dir;

void main() {
    gl_Position = ftransform();
    vec4 v = gbufferProjectionInverse * vec4(gl_Position.xy, 1.0, 1.0);
    dir = mat3(gbufferModelViewInverse) * (v.xyz / v.w);
}

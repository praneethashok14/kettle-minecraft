#include "/lib/common.glsl"

uniform mat4 shadowModelViewInverse;
uniform vec3 cameraPosition;
uniform float rainStrength, frameTimeCounter;

attribute vec4 mc_Entity;
attribute vec4 mc_midTexCoord;

varying vec2 uv;

#include "/lib/shadow.glsl"
#include "/lib/wave.glsl"

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;

    #if defined WAVING_PLANTS || defined WAVING_LEAVES
        float skyLight = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).y * 1.0667 - 0.0333, 0.0, 1.0);
        vec3 world = (shadowModelViewInverse * view).xyz + cameraPosition;
        bool isTop = gl_MultiTexCoord0.y < mc_midTexCoord.y;
        view.xyz += blockSway(world, floor(mc_Entity.x + 0.5), isTop, skyLight, frameTimeCounter) * mat3(shadowModelViewInverse);
    #endif

    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xyz = warpShadow(gl_Position.xyz);
}

#include "/lib/common.glsl"

uniform vec3 sunPosition, upPosition;
uniform float rainStrength;

varying vec2 uv;
varying float night;

float smoothNoise(vec2 p) { return 0.0; }  // aurora.glsl asks for it; only the fragment shader uses it
#include "/lib/aurora.glsl"

void main() {
    uv = gl_MultiTexCoord0.xy;
    gl_Position = ftransform();
    night = auroraNight(dot(normalize(sunPosition), normalize(upPosition)), rainStrength);
}

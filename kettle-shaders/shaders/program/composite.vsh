#include "/lib/common.glsl"

uniform vec3 sunPosition, upPosition, fogColor;
uniform float rainStrength;

varying vec2 uv;
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;
varying float night;

#include "/lib/sky.glsl"

float smoothNoise(vec2 p) { return 0.0; }  // aurora.glsl asks for it; only the fragment shader uses it
#include "/lib/aurora.glsl"

void main() {
    uv = gl_MultiTexCoord0.xy;
    gl_Position = ftransform();

    Palette pal = getPalette();
    sunColor = pal.sun;
    ambientColor = pal.ambient;
    zenithColor = pal.zenith;
    horizonColor = pal.horizon;
    glowColor = pal.glow;
    night = auroraNight(dot(normalize(sunPosition), normalize(upPosition)), rainStrength);
}

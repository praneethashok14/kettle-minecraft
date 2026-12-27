#include "/lib/common.glsl"

uniform vec3 sunPosition, upPosition, fogColor;
uniform float rainStrength;

varying vec3 view;
varying vec4 tint;
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;
varying float day;
varying vec3 place;

#include "/lib/sky.glsl"

void main() {
    view = (gl_ModelViewMatrix * gl_Vertex).xyz;
    tint = gl_Color;
    place = gl_Vertex.xyz;
    gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);

    Palette pal = getPalette();
    sunColor = pal.sun;
    ambientColor = pal.ambient;
    zenithColor = pal.zenith;
    horizonColor = pal.horizon;
    glowColor = pal.glow;
    day = pal.day;
}

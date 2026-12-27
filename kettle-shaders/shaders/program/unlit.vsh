// Things that glow by themselves or are plain colour: lines, beams, glowing eyes, enchantment glint.
varying vec2 uv;
varying vec4 tint;
varying float dist;

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    dist = length((gl_ModelViewMatrix * gl_Vertex).xyz);
    gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);
}

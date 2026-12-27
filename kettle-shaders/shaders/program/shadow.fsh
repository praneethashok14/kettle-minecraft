#include "/lib/common.glsl"

uniform sampler2D gtexture;

varying vec2 uv;

void main() {
    vec4 color = texture2D(gtexture, uv);
    if (color.a < 0.1) discard;
    gl_FragData[0] = color;
}

#include "/lib/common.glsl"

uniform sampler2D gtexture;
uniform float far, blindness, darknessFactor;

varying vec2 uv;
varying vec4 tint;
varying float dist;

void main() {
    #ifdef END_SKYBOX
        if (tint.r < 0.4) discard;  // prepare has already painted the End sky; keep only the End flash
    #endif
    vec4 color = tint;
    #ifdef TEXTURED
        color *= texture2D(gtexture, uv);
    #endif
    #ifdef PLAIN_BLEND
        color.a = mix(1.0 - sq(1.0 - color.a), color.a, luma(color.rgb));  // dark see-through lines look too faint when blended in linear light
    #endif
    color.rgb = toLinear(color.rgb) * GAIN;
    #ifdef FADE
        color.a *= 1.0 - smoothstep(0.6, 1.0, dist / far);
        color.a *= mix(1.0, exp(-dist * 0.45), max(blindness, darknessFactor));
    #endif

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = safeColor(color);
}

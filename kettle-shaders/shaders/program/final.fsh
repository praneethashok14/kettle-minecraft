#include "/lib/common.glsl"

uniform sampler2D colortex0;
uniform float viewWidth, viewHeight, aspectRatio;

varying vec2 uv;

/*
const int colortex0Format = R11F_G11F_B10F;
const int colortex1Format = RGB10_A2;
const int colortex2Format = R8;
const int colortex3Format = R11F_G11F_B10F;
const int colortex4Format = R32F;
const int colortex5Format = R32F;
const bool colortex5Clear = false;
const bool colortex4Clear = true;
const vec4 colortex4ClearColor = vec4(2.0, 2.0, 2.0, 2.0);
const bool colortex3Clear = false;
const bool colortex2Clear = false;
const bool colortex1Clear = true;
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);
*/

#ifdef BLOOM
const bool colortex0MipmapEnabled = true;

// Reads a small copy of the picture. Four offset taps hide its square pixels.
vec3 glowAt(float lod) {
    vec2 o = exp2(lod) * 0.5 / vec2(viewWidth, viewHeight);
    return 0.25 * (texture2DLod(colortex0, uv + o, lod).rgb + texture2DLod(colortex0, uv - o, lod).rgb
                 + texture2DLod(colortex0, uv + vec2(o.x, -o.y), lod).rgb + texture2DLod(colortex0, uv + vec2(-o.x, o.y), lod).rgb);
}
#endif

void main() {
    vec3 color = texture2D(colortex0, uv).rgb;

    #ifdef BLOOM
        vec3 bloom = glowAt(3.0) * 0.45 + glowAt(4.6) * 0.35 + glowAt(6.0) * 0.20;
        color += max(bloom - 0.35, 0.0) * 0.32 * BLOOM_STRENGTH;
        color = mix(color, bloom, 0.035 * BLOOM_STRENGTH);
    #endif

    color *= 1.04 * BRIGHTNESS;

    // Film-like curve: keeps colour in the highlights instead of clipping to white.
    color = color * (1.0 + color * 0.10) / (0.72 + color);
    color = sqrt(color);

    // Optional warm look: honey in the highlights, a little teal in the shadows.
    float l = luma(color);
    color = mix(vec3(l), color, SATURATION);
    color *= mix(vec3(1.0), mix(vec3(0.95, 1.0, 1.045), vec3(1.045, 1.0, 0.92), smoothstep(0.08, 0.70, l)), WARMTH);
    color = mix(color, color * color * (3.0 - 2.0 * color), 0.30);

    #ifdef VIGNETTE
        vec2 v = uv - 0.5;
        color *= 1.0 - dot(v, v) * 0.42;
    #endif

    // Break up banding in the sky.
    color += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;

    gl_FragColor = vec4(color, 1.0);
}

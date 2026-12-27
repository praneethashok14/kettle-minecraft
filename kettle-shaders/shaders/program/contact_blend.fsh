// Finishes the solid world and the sky before water is drawn: contact shading and aurora.
// Smooths the half-size contact shading without crossing edges, then darkens the picture with it.
#include "/lib/common.glsl"

uniform sampler2D colortex0, colortex2;
uniform float viewWidth, viewHeight, near, far;
#if defined AURORA && defined OVERWORLD
uniform sampler2D colortex3;
uniform int isEyeInWater;
uniform ivec2 eyeBrightnessSmooth;
uniform float blindness, darknessFactor;
#endif

varying vec2 uv;

#include "/lib/depth.glsl"

float distanceAt(vec2 p) {
    float d = min(solidDepth(p), 1.0) * 2.0 - 1.0;
    return 2.0 * near * far * 4.0 / (far * 4.0 + near - d * (far * 4.0 - near));
}

void main() {
    vec3 color = texture2D(colortex0, uv).rgb;
    float depth = solidDepth(uv);
    #ifdef CONTACT_SHADING
    if (depth < 1.0 && depth > 0.56) {
        float here = distanceAt(uv);
        vec2 px = 2.0 / vec2(viewWidth, viewHeight);
        float sum = 0.0, total = 0.0;
        // Four bilinear taps cover the 4x4 pattern of the pass before.
        for (int i = 0; i < 4; i++) {
            vec2 p = uv + (vec2(i == 0 || i == 3 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0)) * px;
            float w = exp(-abs(distanceAt(p) - here) * 5.0 / (0.6 + here * 0.12)) + 0.0001;
            sum += texture2D(colortex2, p).x * w;
            total += w;
        }
        float open = sum / total;
        open = mix(1.0, open, min(DEPTH, 1.0));
        open = pow(open, max(DEPTH, 1.0));
        // Lamps and sunlit white stay bright.
        open = mix(open, 1.0, smoothstep(1.2, 3.0, luma(color)));
        color *= open;
    }
    #endif

    #if defined AURORA && defined OVERWORLD
        if (depth >= 2.0 && isEyeInWater == 0) {
            // Added on top, so stars and the galaxy keep shining through. The moon and bright clouds hide it a little.
            vec2 o = 3.0 / vec2(viewWidth, viewHeight);
            vec3 light = 0.25 * (texture2D(colortex3, uv + o).rgb + texture2D(colortex3, uv - o).rgb
                               + texture2D(colortex3, uv + vec2(o.x, -o.y)).rgb + texture2D(colortex3, uv + vec2(-o.x, o.y)).rgb);
            light *= clamp(float(eyeBrightnessSmooth.y) / 120.0, 0.0, 1.0) * (1.0 - max(blindness, darknessFactor));
            color += light / (1.0 + 4.0 * luma(color));
        }
    #endif

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = safeColor(vec4(color, 1.0));
}

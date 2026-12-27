// Shades a surface. Everything is forward rendered, so this runs once per visible pixel.

#ifdef SHADOWS_ON
uniform sampler2DShadow shadowtex0;

float sampleShadow(vec3 clip) {
    vec3 p = warpShadow(clip);
    p = p * 0.5 + 0.5;
    #if SHADOW_SOFTNESS == 0
        return shadow2D(shadowtex0, p).x;
    #else
        const float px = 1.0 / float(shadowMapResolution);
        #if SHADOW_SOFTNESS == 1
            // Two samples on a diagonal that flips every other pixel. The hardware blends 2x2 texels in each.
            float s = mod(gl_FragCoord.x + gl_FragCoord.y, 2.0) < 1.0 ? 1.0 : -1.0;
            vec2 o = vec2(px, px * s) * 0.7;
            return 0.5 * (shadow2D(shadowtex0, vec3(p.xy + o, p.z)).x + shadow2D(shadowtex0, vec3(p.xy - o, p.z)).x);
        #else
            float r = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 1.5708;
            vec2 o = vec2(cos(r), sin(r)) * px * 1.6;
            vec2 q = vec2(-o.y, o.x) * 0.6;
            return 0.25 * (shadow2D(shadowtex0, vec3(p.xy + o, p.z)).x + shadow2D(shadowtex0, vec3(p.xy - o, p.z)).x
                         + shadow2D(shadowtex0, vec3(p.xy + q, p.z)).x + shadow2D(shadowtex0, vec3(p.xy - q, p.z)).x);
        #endif
    #endif
}
#endif

// light.x is block light and light.y is sky light, both 0 to 1.
vec3 getLighting(vec2 light, float ao, float diffuse, vec3 shadowClip, float shadowFade, vec3 sunColor, vec3 ambientColor) {
    ao = pow(max(ao, 0.0), 1.0 + 0.9 * DEPTH);  // deeper corners
    float sky = light.y * light.y;
    float torch = light.x * light.x;
    torch = torch * (0.42 + 0.58 * torch) + 0.55 * torch * torch * torch * torch;

    float sun = diffuse;
    #ifdef SHADOWS_ON
        // Far away there is no shadow map, so sky light stands in for it.
        float far_ = smoothstep(0.88, 0.96, light.y);
        if (sun > 0.001 && shadowFade < 1.0) {
            sun *= mix(sampleShadow(shadowClip), far_, shadowFade);
        } else {
            sun *= far_;
        }
    #elif defined OVERWORLD
        sun *= smoothstep(0.80, 0.97, light.y);
    #endif

    vec3 result = sunColor * sun;
    #ifdef OVERWORLD
        result += ambientColor * ao * sky;
    #else
        result += ambientColor * ao;
    #endif
    result += vec3(1.75, 0.86, 0.36) * torch * mix(ao, 1.0, 0.4);
    result += vec3(0.0085, 0.0090, 0.0115) * (1.0 + 2.5 * screenBrightness) * ao;
    result += nightVision * vec3(0.32, 0.34, 0.36) * ao;
    return result;
}

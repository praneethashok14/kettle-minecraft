// Fades the world into the sky. Steam is a thin mist that settles in low places, thickest at dawn, dusk and in rain.
// Needs: far, fogColor, isEyeInWater, blindness, darknessFactor, cameraPosition, eyeBrightnessSmooth.

// The biome's own water fog, pulled towards teal.
vec3 underwaterColor() {
    vec3 c = toLinear(fogColor);
    return mix(c, vec3(0.05, 0.42, 0.50) * (luma(c) * 2.2 + 0.03), 0.65) * 0.75;
}

vec3 applyFog(vec3 color, vec3 toPixel, vec3 skyColor, float steamAmount, float hazeOpen) {
    float dist = length(toPixel);

    if (isEyeInWater == 1) {
        vec3 deep = underwaterColor();
        color = mix(deep, color * vec3(0.42, 0.74, 0.80), exp(-dist * 0.05));
    } else if (isEyeInWater >= 2) {
        vec3 thick = isEyeInWater == 2 ? vec3(1.10, 0.26, 0.03) : vec3(0.55, 0.66, 0.78);
        color = mix(thick, color, exp(-dist * 0.9));
    } else {
        #ifdef NETHER
            float edge = dist / min(far, 160.0);
            color = mix(color, skyColor, 1.0 - exp(-2.6 * edge * edge));
        #else
            #ifdef OVERWORLD
                // Mist whose density halves every few blocks above sea level, added up along the view ray.
                float y0 = cameraPosition.y - 63.0;
                float dy = toPixel.y;
                float a = exp(-max(y0, -8.0) * 0.055);
                float b = exp(-max(y0 + dy, -8.0) * 0.055);
                float density = abs(dy) > 0.5 ? abs(a - b) / (abs(dy) * 0.055) : a;
                #ifdef DISTANT_HORIZONS
                    float through = min(dist, 200.0 + max(dist - 200.0, 0.0) * 0.15);  // or far land would drown in it
                #else
                    float through = dist;
                #endif
                float mist = 1.0 - exp(-through * density * steamAmount);
                color = mix(color, skyColor, clamp(mist, 0.0, 0.9));
                // Air between you and far hills: colours fade first, then turn to sky.
                float haze = (1.0 - exp(-max(dist - 14.0, 0.0) * 0.0032 * HAZE)) * hazeOpen;
                color = mix(color, vec3(luma(color)), haze * 0.35);
                #ifdef DISTANT_HORIZONS
                    // Spread over the whole view, so that near hills, far hills and the horizon stay apart.
                    float share = dist / float(dhRenderDistance);
                    float deepHaze = (1.0 - exp(-2.2 * share * share)) * min(HAZE, 1.4) * hazeOpen;
                    color = mix(color, skyColor, haze * 0.15 + deepHaze * 0.36);
                #else
                    color = mix(color, skyColor, haze * 0.52);
                #endif
            #endif
            #ifdef DISTANT_HORIZONS
                float last = max(far, float(dhRenderDistance));
            #else
                float last = far;
            #endif
            float edge = clamp(length(toPixel.xz) / last, 0.0, 1.0);
            edge *= edge;
            edge *= edge;
            color = mix(color, skyColor, edge * edge);
        #endif
    }

    float dark = max(blindness, darknessFactor);
    return color * mix(1.0, exp(-dist * 0.45), dark);
}

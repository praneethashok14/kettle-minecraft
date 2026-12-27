// The sea. Waves are a sum of sharp-crested sines, each one pushed along by the last, so they never look like a grid.
// Returns the slope in xy and the height, 0 to 1, in z.
vec3 seaWaves(vec2 p, float time) {
    #ifdef WATER_WAVES
        float freq = 0.55, weight = 1.0, speed = 1.15, angle = 0.6;
        vec3 sum = vec3(0.0);
        float total = 0.0;
        for (int i = 0; i < WAVE_DETAIL; i++) {
            vec2 dir = vec2(cos(angle), sin(angle));
            float x = dot(dir, p) * freq + time * speed;
            float wave = exp(sin(x) - 1.0);
            float slope = wave * cos(x);
            sum += vec3(dir * slope * freq, wave) * weight;
            p -= dir * slope * weight * 0.30;
            total += weight;
            weight *= 0.80;
            freq *= 1.24;
            speed *= 1.09;
            angle += 2.399;
        }
        return vec3(sum.xy * 0.21 * WAVE_HEIGHT, sum.z) / total;
    #else
        return vec3(0.0, 0.0, 0.4);
    #endif
}

// Mirrors reflections at grazing angles, clear when looking straight down.
float waterFresnel(float facing) {
    float f = 1.0 - facing;
    float f2 = f * f;
    return 0.02 + 0.98 * f2 * f2 * f;
}

// Northern lights: curtains of light above the clouds. dir is a normalised world-space direction.
// Needs: smoothNoise from clouds.glsl.

// 1 on a clear night, 0 by day. sunHeight is the sine of the sun's height.
float auroraNight(float sunHeight, float rain) {
    return smoothstep(0.10, 0.26, -sunHeight) * (1.0 - 0.85 * rain);
}

vec3 aurora(vec3 dir, float time, int steps, float jitter) {
    if (dir.y < 0.03) return vec3(0.0);
    float drift = time * 0.00016;
    vec3 sum = vec3(0.0);
    for (int i = 0; i < steps; i++) {
        float t = (float(i) + jitter) / float(steps);
        t *= t * 0.6 + 0.4;                          // more steps near the sharp lower edge
        vec2 p = dir.xz / (dir.y + 0.12) * (1.0 + t * 0.75);
        // Slow noise bends the curtains; where it crosses its middle value there is one.
        vec2 q = p * 0.0062 + vec2(drift, 0.31);
        float bend = smoothNoise(q);
        float fold = smoothNoise(q * 2.7 + vec2(-drift * 1.7, 0.12));
        float line = abs(bend * 0.72 + fold * 0.28 - 0.5);
        float curtain = exp(-line * 26.0);
        // Fine upright rays, and gaps where there is no aurora at all.
        float rays = smoothNoise(p * 0.085 + vec2(drift * 9.0, bend * 0.05));
        curtain *= 0.35 + 1.30 * rays * rays;
        curtain *= smoothstep(0.30, 0.62, smoothNoise(p * 0.0030 + vec2(0.7, drift * 0.8)));
        float glow = smoothstep(0.0, 0.05, t) * exp(-t * 3.6);
        vec3 tone = mix(vec3(0.10, 1.00, 0.46), vec3(0.16, 0.55, 0.85), smoothstep(0.10, 0.42, t));
        tone = mix(tone, vec3(0.62, 0.20, 0.78), smoothstep(0.35, 0.85, t));
        sum += tone * curtain * glow * (0.4 + 1.2 * t);
    }
    return sum / float(steps) * 2.5 * AURORA_STRENGTH * smoothstep(0.03, 0.28, dir.y);
}

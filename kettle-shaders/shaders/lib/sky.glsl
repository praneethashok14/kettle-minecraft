// The light and sky colours for the current time of day.
// Needs: sunPosition, upPosition, rainStrength, and fogColor outside the Overworld.

#ifdef END
// Where the black hole in the End is. It circles the sky at the speed of the sun, but never sets: its height goes from 16 to 50 degrees.
// time is frameTimeCounter, which starts over every hour, so the number of rounds per hour has to be whole.
vec3 holeDirection(float time) {
    float a = time * (TAU * BLACK_HOLE_ROUNDS / 3600.0);
    vec3 ring = vec3(-cos(a), 0.0, sin(a)) * 0.8387 + vec3(0.0, 0.5446, 0.0);
    return vec3(ring.x, 0.9563 * ring.y + 0.2924 * ring.z, 0.9563 * ring.z - 0.2924 * ring.y);  // tips the circle by 17 degrees
}
#endif

struct Palette {
    vec3 sun;      // direct light from the sun or moon
    vec3 ambient;  // light from the open sky
    vec3 zenith;
    vec3 horizon;
    vec3 glow;     // extra colour around the sun
    float day;     // 0 at night, 1 by day
    float low;     // 1 while the sun is near the horizon
};

Palette getPalette() {
    Palette p;
    #ifdef OVERWORLD
        float height = dot(normalize(sunPosition), normalize(upPosition));
        p.day = smoothstep(-0.10, 0.16, height);
        p.low = smoothstep(-0.22, 0.0, height) * (1.0 - smoothstep(0.06, 0.42, height));

        // The light comes from the sun until it sets, then from the moon. It fades out in between.
        float up = smoothstep(0.0, 0.10, abs(height));
        vec3 copper = vec3(2.40, 1.05, 0.42);
        vec3 honey = vec3(2.20, 2.02, 1.72);
        vec3 moon = vec3(0.075, 0.115, 0.21);
        p.sun = (height > 0.0 ? mix(copper, honey, smoothstep(0.03, 0.42, height)) : moon) * up;

        p.ambient = mix(vec3(0.028, 0.042, 0.085), vec3(0.42, 0.54, 0.74), p.day);
        p.ambient = mix(p.ambient, vec3(0.40, 0.34, 0.44) * (0.35 + 0.65 * p.day), p.low * 0.75);

        p.zenith = mix(vec3(0.006, 0.011, 0.030), vec3(0.070, 0.235, 0.62), p.day);
        p.zenith = mix(p.zenith, vec3(0.10, 0.14, 0.33) * (0.25 + 0.75 * p.day), p.low * 0.8);
        p.horizon = mix(vec3(0.022, 0.034, 0.066), vec3(0.47, 0.64, 0.82), p.day);
        p.horizon = mix(p.horizon, vec3(0.84, 0.50, 0.34) * (0.15 + 0.85 * p.day), p.low * 0.85);
        p.glow = vec3(1.45, 0.50, 0.13) * p.low * smoothstep(-0.20, 0.04, height)
               + vec3(0.34, 0.27, 0.16) * p.day * (1.0 - p.low);

        float grey = luma(p.horizon) * 0.62;
        p.zenith = mix(p.zenith, vec3(0.80, 0.90, 1.02) * grey * 0.72, rainStrength * 0.92);
        p.horizon = mix(p.horizon, vec3(0.94, 0.97, 1.0) * grey, rainStrength * 0.92);
        p.ambient = mix(p.ambient, vec3(luma(p.ambient)) * 0.85, rainStrength * 0.7);
        p.sun *= 1.0 - rainStrength * 0.88;
        p.glow *= 1.0 - rainStrength * 0.95;
    #elif defined NETHER
        vec3 fog = toLinear(fogColor);
        p.sun = vec3(0.0);
        p.ambient = vec3(0.30, 0.205, 0.165) + fog * 0.5;
        p.zenith = fog * 0.60 + vec3(0.012, 0.006, 0.004);
        p.horizon = p.zenith;
        p.glow = vec3(0.0);
        p.day = 0.0;
        p.low = 0.0;
    #else
        #ifdef BLACK_HOLE
            p.sun = vec3(0.50, 0.31, 0.74);  // shines from the ring around the black hole, see lit.vsh
            p.ambient = vec3(0.140, 0.100, 0.235);
            p.zenith = vec3(0.052, 0.030, 0.145);
            p.horizon = vec3(0.215, 0.105, 0.405);
        #else
            p.sun = vec3(0.26, 0.20, 0.36);
            p.ambient = vec3(0.13, 0.115, 0.175);
            p.zenith = vec3(0.010, 0.007, 0.018);
            p.horizon = vec3(0.034, 0.022, 0.052);
        #endif
        p.glow = vec3(0.0);
        p.day = 0.0;
        p.low = 0.0;
    #endif
    return p;
}

// Both directions are normalised and in the same space.
vec3 skyGradient(vec3 dir, vec3 up, vec3 sun, vec3 zenith, vec3 horizon, vec3 glow) {
    #ifdef NETHER
        return zenith;
    #else
        float h = max(dot(dir, up), 0.0);
        float band = 1.0 - h;
        band *= band;
        vec3 sky = mix(zenith, horizon, band * band * 0.75 + band * 0.25);
        #ifdef OVERWORLD
            float s = max(dot(dir, sun), 0.0);
            float s2 = s * s;
            sky += glow * (s2 * s2 * s2 * (0.35 + 0.65 * band) + 0.22 * s2 * band * band);
        #endif
        return sky;
    #endif
}

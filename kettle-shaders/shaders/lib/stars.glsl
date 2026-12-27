// Stars painted on the sky, and how they blink.

// phase differs from star to star. times is how often it blinks in an hour: a whole number, because the clock starts over then.
float twinkle(float phase, float times, float time) {
    #ifdef BLINKING_STARS
        float wave = 0.5 + 0.5 * sin(TAU * (fract(time * times / 3600.0) + phase));
        return 0.12 + 1.20 * wave * wave;
    #else
        return 1.0;
    #endif
}

// At most one star per cell, at a random spot in it.
vec3 starLayer(vec2 cell, float share, float size, float time) {
    vec2 id = floor(cell);
    vec4 rnd = texture2DLod(noisetex, (id + 0.5) / 256.0, 0.0);
    if (rnd.x < share) return vec3(0.0);
    float far_ = length(cell - id - 0.25 - 0.5 * rnd.yz) / (size * (0.6 + 0.8 * fract(rnd.x * 37.0)));
    float shine = max(1.0 - far_, 0.0);
    vec3 tone = mix(vec3(0.72, 0.80, 1.30), vec3(1.25, 0.85, 0.95), fract(rnd.z * 29.0));
    return tone * shine * shine * (0.5 + 3.0 * sq(fract(rnd.y * 53.0))) * twinkle(rnd.z * 7.0, floor(700.0 + 900.0 * fract(rnd.y * 17.0)), time);
}

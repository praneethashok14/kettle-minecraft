// Clouds painted on the sky. dir is a normalised world-space direction.
float smoothNoise(vec2 p) {
    p = p * 256.0 - 0.5;
    vec2 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return texture2D(noisetex, (i + f + 0.5) / 256.0).x;
}

vec4 skyClouds(vec3 dir, vec3 sunWorld, vec3 sunColor, vec3 ambientColor, vec3 horizonColor, vec3 glowColor, float time) {
    if (dir.y < 0.015) return vec4(0.0);
    vec2 p = dir.xz / (dir.y + 0.10) * 0.0085 + cameraPosition.xz * 0.00001;
    vec2 wind = vec2(time * 0.00012, time * 0.00005);
    p += wind;
    float n = smoothNoise(p) * 0.50;
    n += smoothNoise(p * 2.3 + wind) * 0.26;
    n += smoothNoise(p * 5.1 + wind * 2.0) * 0.14;
    n += smoothNoise(p * 11.7 + wind * 4.0) * 0.10;
    float cover = mix(0.50, 0.26, rainStrength);
    float a = smoothstep(cover, cover + 0.24, n);
    float thick = smoothstep(cover + 0.06, cover + 0.36, n);

    float toSun = max(dot(dir, sunWorld), 0.0);
    vec3 lit = ambientColor * 0.95 + sunColor * 0.32 + glowColor * toSun * toSun * 0.5;
    vec3 shade = ambientColor * 0.62 + horizonColor * 0.20 + sunColor * 0.05;
    return vec4(mix(lit, shade, thick * 0.75), a * smoothstep(0.015, 0.22, dir.y) * 0.88);
}

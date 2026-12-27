// The black hole in the End and the violet sky it drags along. Drawn from scratch: no textures, only the noise map.
// Every direction is first wound around the hole and bent towards it, and only then looked up in the sky behind.
// That one step makes the swirl, the arcs and the smeared stars. The clock starts over once an hour, so everything
// that moves makes a whole number of rounds in that time.

// How many rounds an hour something makes at the chosen animation speed.
#define ROUNDS(n) floor((n) * BLACK_HOLE_ANIMATION + 0.5)

// Nebula and stars along one direction, before anything bends it.
vec3 endBackground(vec3 d, vec3 zenith, vec3 horizon, float time) {
    float h = max(d.y, 0.0);
    vec3 color = mix(horizon, zenith, smoothstep(0.0, 0.62, h));

    // Curtains of light that stand on the horizon. Noise on a circle has no seam.
    vec2 c = d.xz / max(length(d.xz), 0.05);
    float slow = time / 3600.0;
    vec2 lean = c * (1.0 + h * 0.35);
    float a = smoothNoise(lean * 0.0155 + vec2(slow * ROUNDS(3.0), 0.2));
    float b = smoothNoise(lean * 0.0190 + vec2(0.6, slow * ROUNDS(4.0)));
    #if BLACK_HOLE_DETAIL >= 1
        a = a * 0.70 + 0.30 * smoothNoise(lean * 0.047 + vec2(0.3, slow * ROUNDS(6.0)));
        b = b * 0.70 + 0.30 * smoothNoise(lean * 0.053 + vec2(slow * ROUNDS(7.0), 0.8));
    #endif
    #if BLACK_HOLE_DETAIL >= 2
        a = a * 0.86 + 0.14 * smoothNoise(lean * 0.140 + 0.55);
    #endif
    float tall = exp(-h * (3.6 - 2.4 * a)) * smoothstep(-0.30, 0.05, d.y) * smoothstep(0.97, 0.60, h);  // straight up they would all meet in one point
    color *= 1.0 - 0.42 * smoothstep(0.55, 0.25, a) * smoothstep(-0.1, 0.1, d.y) * smoothstep(0.97, 0.60, h);
    color += vec3(0.340, 0.110, 0.560) * smoothstep(0.42, 0.78, a) * tall;
    color += vec3(0.060, 0.090, 0.520) * smoothstep(0.46, 0.80, b) * tall;
    color += vec3(0.300, 0.050, 0.110) * smoothstep(0.50, 0.24, b) * smoothstep(0.35, 0.60, a) * tall;

    vec2 p = d.xz / (abs(d.y) + 0.35);
    float open = smoothstep(-0.10, 0.12, d.y);
    color += starLayer(p * 21.0, 0.84, 0.13, time) * open;
    #if BLACK_HOLE_DETAIL >= 1
        color += starLayer(p * 40.0 + 19.0, 0.86, 0.15, time) * 0.40 * open;
    #endif
    return color;
}

// Sparks that spiral in and go out at the edge. Each one has a lane of its own.
float fallingLight(float angle, float depth, float lanes, float seed, float time) {
    float lane = (angle + depth * 0.30) * lanes;
    float id = mod(floor(lane), lanes);
    vec4 rnd = texture2DLod(noisetex, (vec2(id, seed) + 0.5) / 256.0, 0.0);
    float rounds = ROUNDS(240.0 + 260.0 * rnd.x);                      // at normal speed it falls in 7 to 15 seconds
    float fall = fract(time * rounds / 3600.0 + rnd.y);
    float head = 1.30 * (1.0 - fall * fall);                           // faster the closer it gets
    float behind = depth - head;
    float across = abs(fract(lane) - 0.5) * 2.0;
    float trail = smoothstep(-0.012, 0.004, behind) * exp(-max(behind, 0.0) * (48.0 - 30.0 * fall));
    return trail * sq(max(1.0 - across * (1.2 + rnd.z) * (0.9 + 0.9 * exp(depth)), 0.0)) * smoothstep(0.0, 0.25, fall);
}

vec3 endSky(vec3 d, vec3 hole, vec3 zenith, vec3 horizon, float time) {
    float along = dot(d, hole);
    vec3 side = d - hole * along;
    float off = length(side);
    float angle = atan(off, along);
    float radius = 0.30 * BLACK_HOLE_SIZE;
    float r = angle / radius;
    float pixel = max(fwidth(r), 0.0005);
    side /= max(off, 0.00001);

    vec3 color = vec3(0.0);
    if (r > 1.0 - pixel) {
        float reach = max(r - 1.0, 0.0);
        float ease = 0.5 + 0.5 * along;  // 0 on the far side of the sky, where everything has to be straight again
        float bent = angle - 1.9 * radius * radius / max(angle, radius) * ease;
        float wind = 2.3 * exp(-reach * 0.62) * ease;
        vec3 other = cross(hole, side);
        color = endBackground(hole * cos(bent) + (side * cos(wind) + other * sin(wind)) * sin(bent), zenith, horizon, time);

        // Gas around the hole: smooth, with darker ripples that sink in.
        vec3 u = normalize(vec3(-hole.z, 0.0, hole.x));
        vec2 c = vec2(dot(side, u), dot(side, cross(u, hole)));
        float depth = log(max(r, 1.0));
        float sink = time / 3600.0;
        float turn = depth * 1.9 + sink * TAU * ROUNDS(24.0);
        vec2 s = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn));
        float broad = smoothNoise(vec2(depth * 0.030 + sink * ROUNDS(7.0) + s.x * 0.0045, s.y * 0.0045 + 0.21));
        float ripple = smoothNoise(vec2(depth * 0.115 + sink * ROUNDS(27.0) + s.x * 0.0050, s.y * 0.0050 + 0.63));
        #if BLACK_HOLE_DETAIL >= 1
            ripple = mix(ripple, smoothNoise(vec2(depth * 0.310 + sink * ROUNDS(73.0) + s.x * 0.0060, s.y * 0.0060 + 0.45)), 0.42 * exp(-reach * 1.6));
        #endif
        #if BLACK_HOLE_DETAIL >= 2
            ripple = mix(ripple, smoothNoise(vec2(depth * 0.900 + sink * ROUNDS(211.0) + s.x * 0.0070, s.y * 0.0070 + 0.09)), 0.26 * exp(-reach * 3.5));
        #endif
        float near = exp(-reach * 1.5);
        float gas = exp(-reach * 0.70) * (0.72 + 0.28 * broad);
        vec3 tone = mix(vec3(0.20, 0.13, 0.42), vec3(0.46, 0.26, 0.74), broad) * (0.34 + 1.00 * smoothstep(0.20, 0.72, ripple));
        color = mix(color, tone, clamp(gas, 0.0, 0.90));

        // Light on its way in.
        if (depth < 1.35) {
            float around = atan(c.y, c.x) / TAU + sink * ROUNDS(12.0);
            float light = fallingLight(around, depth, 19.0, 7.0, time);
            #if BLACK_HOLE_DETAIL >= 1
                light += fallingLight(around, depth, 37.0, 31.0, time) * 0.7;
            #endif
            color += vec3(1.35, 1.10, 1.50) * light * (0.45 + 1.4 * near) * smoothstep(1.35, 1.05, depth);
        }

        // The edge: one thin, very bright line and the glow around it.
        color += vec3(0.80, 0.50, 1.10) * exp(-reach * 6.5) * 0.85;
        color += vec3(1.40, 1.10, 1.50) * exp(-reach * 34.0) * 3.6;
    }
    return mix(vec3(0.0015, 0.001, 0.002), color, smoothstep(1.0 - pixel, 1.0 + pixel, r));
}

// Contact shading: finds corners and gaps in the depth picture, where less light gets in. Runs at half size.
#include "/lib/common.glsl"

uniform mat4 gbufferProjection, gbufferProjectionInverse;
uniform float viewWidth, viewHeight;

varying vec2 uv;

#include "/lib/depth.glsl"

const float REACH = 1.1;  // in blocks
const float RANGE = 56.0; // fades out before this distance

float depthAt(vec2 p) { return min(solidDepth(p), 1.0); }

vec3 viewPosition(vec2 p) {
    // Half-size pixels sit between full-size ones, so move to the middle of the pixel that is really read.
    vec2 size = vec2(viewWidth, viewHeight);
    p = (floor(p * size + 0.01) + 0.5) / size;
    vec4 v = gbufferProjectionInverse * vec4(vec3(p, depthAt(p)) * 2.0 - 1.0, 1.0);
    return v.xyz / v.w;
}

// The neighbour that is nearer in depth lies on the same surface, so edges do not bend the normal.
vec3 slope(vec3 centre, vec2 step_) {
    vec3 a = viewPosition(uv + step_) - centre;
    vec3 b = centre - viewPosition(uv - step_);
    return abs(a.z) < abs(b.z) ? a : b;
}

void main() {
    float open = 1.0;
    float depth = depthAt(uv);
    if (depth < 1.0 && depth > 0.56) {  // neither sky nor hand
        vec3 centre = viewPosition(uv);
        float dist = -centre.z;
        if (dist < RANGE) {
            vec2 px = 1.0 / vec2(viewWidth, viewHeight);
            vec3 normal = normalize(cross(slope(centre, vec2(px.x, 0.0)), slope(centre, vec2(0.0, px.y))));
            vec2 radius = min(0.5 * REACH / dist * vec2(gbufferProjection[0][0], gbufferProjection[1][1]), vec2(0.16));
            vec2 cell = mod(gl_FragCoord.xy, 4.0);
            float turn = fract((cell.x + 4.0 * floor(mod(cell.y * 2.5 + cell.x * 0.5, 4.0))) * 0.0625 + 0.03);
            float sum = 0.0;
            for (int i = 0; i < 8; i++) {
                float r = (float(i) + 0.35 + 0.5 * turn) * 0.125;
                float angle = (float(i) * 0.38197 + turn) * 6.28319;
                vec3 v = viewPosition(uv + vec2(cos(angle), sin(angle)) * r * radius) - centre;
                float d2 = dot(v, v);
                float up = dot(v, normal) - 0.012 - 0.0022 * dist;
                sum += max(up, 0.0) / sqrt(d2 + 0.0004) * clamp(1.0 - d2 / (REACH * REACH * 1.6), 0.0, 1.0);
            }
            open = 1.0 - 0.82 * (1.0 - exp(-sum * 0.95));  // never fully black
            open = mix(open, 1.0, smoothstep(RANGE * 0.5, RANGE, dist));
        }
    }

    /* RENDERTARGETS: 2 */
    gl_FragData[0] = vec4(open, 0.0, 0.0, 1.0);
}

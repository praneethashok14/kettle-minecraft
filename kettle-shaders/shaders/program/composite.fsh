// Reflections on water: first the sky and clouds, then whatever part of the world is on screen.
#include "/lib/common.glsl"

uniform sampler2D colortex0, colortex1, noisetex;
uniform mat4 gbufferProjection, gbufferProjectionInverse, gbufferModelView, gbufferModelViewInverse;
uniform vec3 sunPosition, cameraPosition;
uniform float rainStrength, frameTimeCounter, far;

varying vec2 uv;
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;
varying float night;

#include "/lib/sky.glsl"
#include "/lib/water.glsl"
#include "/lib/clouds.glsl"
#include "/lib/aurora.glsl"
#include "/lib/depth.glsl"
#include "/lib/distant.glsl"
#ifdef OWN_DEPTH
uniform sampler2D colortex5;
#else
uniform sampler2D depthtex0;
#ifdef DISTANT_HORIZONS
uniform sampler2D dhDepthTex0;
#endif
#endif
#ifdef DISTANT_HORIZONS
uniform int dhRenderDistance;
#endif

vec3 viewPosition(vec2 p, float depth) {
    vec4 v = gbufferProjectionInverse * vec4(vec3(p, depth) * 2.0 - 1.0, 1.0);
    return v.xyz / v.w;
}

// View-space z of the solid world at this point of the screen.
float solidZ(vec2 p, float depth) {
    #ifdef DISTANT_HORIZONS
        if (depth >= 1.0) {
            return depth >= 2.0 ? -1.0e6 : distantPosition(p, depth - 1.0).z;
        }
    #endif
    return viewPosition(p, depth).z;
}

vec3 toScreen(vec3 view) {
    vec4 c = gbufferProjection * vec4(view, 1.0);
    return c.xyz / c.w * 0.5 + 0.5;
}

// Walks along the reflected ray until it goes behind something. Returns the screen position, and in z how sure it is.
vec3 traceScreen(vec3 start, vec3 ray) {
    float jitter = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    float stride = 0.4 + length(start) * 0.035;
    float t = stride * (0.3 + 0.7 * jitter);
    float last = 0.0;
    for (int i = 0; i < REFLECTION_STEPS; i++) {
        vec3 p = start + ray * t;
        if (p.z > -0.05) break;
        vec3 s = toScreen(p);
        if (s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0) break;
        #ifndef DISTANT_HORIZONS
            if (s.z >= 1.0) break;
        #endif
        float depth = solidDepth(s.xy);
        #ifdef DISTANT_HORIZONS
            float gap = solidZ(s.xy, depth) - p.z;
            if (gap > 0.0) {
        #else
            if (depth < s.z) {  // the ray never gets as far as 1.0
                float gap = viewPosition(s.xy, depth).z - p.z;
        #endif
            if (gap < stride * 2.0 + 0.5) {
                // Narrow the hit down between this step and the last one.
                float a = last, b = t;
                for (int j = 0; j < 4; j++) {
                    float m = 0.5 * (a + b);
                    s = toScreen(start + ray * m);
                    #ifdef DISTANT_HORIZONS
                        if (solidZ(s.xy, solidDepth(s.xy)) > start.z + ray.z * m) b = m; else a = m;
                    #else
                        if (solidDepth(s.xy) < s.z) b = m; else a = m;
                    #endif
                }
                vec2 edge = smoothstep(vec2(0.0), vec2(0.10, 0.06), s.xy) * smoothstep(vec2(0.0), vec2(0.10, 0.06), 1.0 - s.xy);
                return vec3(s.xy, edge.x * edge.y);
            }
        }
        last = t;
        stride *= 1.32;
        t += stride;
    }
    return vec3(0.0);
}

void main() {
    vec3 color = texture2D(colortex0, uv).rgb;
    vec4 info = texture2D(colortex1, uv);

    if (info.a > 0.5) {
        #ifdef OWN_DEPTH
            float depth = texture2D(colortex5, uv).x;
        #else
            float depth = texture2D(depthtex0, uv).x;
            #ifdef DISTANT_HORIZONS
                if (depth >= 1.0) depth = 1.0 + texture2D(dhDepthTex0, uv).x;
            #endif
        #endif
        vec3 pos = viewPosition(uv, depth);
        #ifdef DISTANT_HORIZONS
            if (depth >= 1.0) pos = distantPosition(uv, depth - 1.0);
        #endif
        float dist = length(pos);
        vec3 viewDir = pos / dist;
        vec2 slope = (info.xy - 0.5) * 0.8;
        vec3 n = vec3(slope.x, sqrt(max(1.0 - dot(slope, slope), 0.0)), slope.y);
        vec3 dir = mat3(gbufferModelViewInverse) * viewDir;

        float fresnel = waterFresnel(clamp(-dot(n, dir), 0.0, 1.0));
        vec3 r = reflect(dir, n);
        r.y = abs(r.y) + 0.004;
        r = normalize(r);

        vec3 sun = normalize(mat3(gbufferModelViewInverse) * sunPosition);
        vec3 mirror = skyGradient(r, vec3(0.0, 1.0, 0.0), sun, zenithColor, horizonColor, glowColor);
        #ifdef CLOUDS_SOFT
            vec4 cloud = skyClouds(r, sun, sunColor, ambientColor, horizonColor, glowColor, frameTimeCounter);
            mirror = mix(mirror, cloud.rgb, cloud.a);
        #endif
        #ifdef AURORA
            if (night > 0.002) mirror += aurora(r, frameTimeCounter, 6, 0.5) * night;
        #endif
        mirror *= info.z;

        if (fresnel > 0.03) {
            vec3 hit = traceScreen(pos, mat3(gbufferModelView) * r);
            if (hit.z > 0.0) mirror = mix(mirror, texture2D(colortex0, hit.xy).rgb, hit.z);
        }

        // Far water is already faded into the sky.
        #ifdef DISTANT_HORIZONS
            float edge = clamp(dist / max(far, float(dhRenderDistance)), 0.0, 1.0);
        #else
            float edge = clamp(dist / far, 0.0, 1.0);
        #endif
        edge *= edge;
        color = mix(color, mirror, fresnel * (1.0 - edge * edge));
    }

    /* RENDERTARGETS: 0 */
    gl_FragData[0] = safeColor(vec4(color, 1.0));
}

#include "/lib/common.glsl"

#ifndef DISTANT
uniform sampler2D gtexture;
#endif
uniform sampler2D noisetex;
uniform vec3 fogColor, sunPosition, upPosition, cameraPosition;
uniform mat4 gbufferModelViewInverse;
uniform vec4 entityColor;
uniform ivec2 eyeBrightnessSmooth;
uniform float far, rainStrength, blindness, darknessFactor, nightVision, screenBrightness, frameTimeCounter;
uniform int isEyeInWater, heldBlockLightValue, heldBlockLightValue2;
#ifdef DISTANT_HORIZONS
uniform int dhRenderDistance;
#endif

varying vec2 uv;
varying vec2 light;
varying vec4 tint;
varying vec3 toPixel;
varying vec4 shadowPos;
varying vec4 surface;
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;

#ifdef WATER
uniform mat4 gbufferProjectionInverse;
uniform float viewWidth, viewHeight;
varying float isWater;
varying vec3 faceNormal;
#endif

#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#ifdef WATER
#include "/lib/depth.glsl"
#include "/lib/distant.glsl"
#include "/lib/water.glsl"
#endif

#ifdef WATER
// How far away the solid ground behind this pixel is.
float groundDistance() {
    vec2 p = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
    float depth = solidDepth(p);
    #ifdef DISTANT_HORIZONS
        if (depth >= 1.0) return length(distantPosition(p, depth - 1.0));
    #endif
    depth = min(depth, 1.0);
    vec4 ground = gbufferProjectionInverse * vec4(vec3(p, depth) * 2.0 - 1.0, 1.0);
    return length(ground.xyz / ground.w);
}
#endif

// What lib/depth.glsl reads back.
#ifdef DISTANT
#define DEPTH_HERE (1.0 + gl_FragCoord.z)
#else
#define DEPTH_HERE gl_FragCoord.z
#endif

void main() {
    #ifdef DISTANT
        // The game's own chunks are drawn over this land later, so none of it is cut away here: chunks still loading would leave holes.
        #ifdef WATER
            // Where the game has ground of its own, it also draws the water.
            if (solidDepth(gl_FragCoord.xy / vec2(viewWidth, viewHeight)) < 1.0) discard;
            // The same goes for glass. A second copy would show through clear or connected glass textures.
            if (isWater < 0.5 && max(length(toPixel.xz), abs(toPixel.y)) < far - 16.0) discard;
        #endif
        vec4 albedo = tint;
        float ao = 1.0;
        #ifdef DISTANT_HORIZONS_TEXTURES
            // The tile holds how much lighter or darker each texel is than the block's flat colour.
            if (dh_hasTexture()) {
                vec4 tile = dh_sampleTexture();
                albedo.rgb = mix(albedo.rgb, clamp(albedo.rgb * tile.rgb * 2.0, 0.0, 1.0), tile.a);
                if (albedo.a < 0.998) albedo.a = tile.a;
            }
        #endif
    #else
    vec4 albedo = texture2D(gtexture, uv);
    #ifdef TERRAIN
        albedo.rgb *= tint.rgb;
        float ao = tint.a;  // see separateAo in shaders.properties
    #else
        albedo *= tint;
        float ao = 1.0;
    #endif
    #endif
    #ifdef ENTITY
        albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
    #endif
    #ifdef WEATHER
        albedo.rgb = mix(albedo.rgb, vec3(0.80, 0.86, 0.92), 0.6);
        albedo.a *= 0.40;
    #endif

    vec3 color = toLinear(albedo.rgb);

    vec2 l = light;
    #if defined HAND_LIGHT && !defined DISTANT
        float held = float(max(heldBlockLightValue, heldBlockLightValue2));
        l.x = max(l.x, clamp((held - length(toPixel) * 1.1) / 15.0, 0.0, 1.0) * 0.92);
    #endif

    vec3 lighting = getLighting(l, ao, surface.x, shadowPos.xyz, shadowPos.w, sunColor, ambientColor);

    #if defined TERRAIN || defined DISTANT
        // Glowing blocks: only their bright texels glow.
        float glow = surface.y * smoothstep(0.12, 0.75, luma(albedo.rgb));
        lighting += glow * 2.4;
    #endif

    vec3 up = vec3(0.0, 1.0, 0.0);
    vec3 dir = normalize(toPixel);
    vec3 sun = normalize(mat3(gbufferModelViewInverse) * sunPosition);

    #ifdef WATER
        vec4 waterInfo = vec4(0.0);
        if (isWater > 0.5) {
            float dist = length(toPixel);
            bool top = abs(faceNormal.y) > 0.5;
            vec3 wave = vec3(0.0, 0.0, 0.4);
            if (top) {
                #ifdef DISTANT
                    // Too far to see single waves: two scrolling layers of noise are enough.
                    vec2 sea = (toPixel.xz + cameraPosition.xz) * 0.0045;
                    wave.xy = (texture2D(noisetex, sea + frameTimeCounter * 0.0016).xy + texture2D(noisetex, sea * 1.7 - frameTimeCounter * 0.0013).yx - 1.0) * 0.22 * WAVE_HEIGHT;
                #else
                    wave = seaWaves(toPixel.xz + cameraPosition.xz, frameTimeCounter);
                #endif
                wave.xy /= 1.0 + dist * 0.016;  // distant ripples are smaller than a pixel
            }
            vec3 n = top ? normalize(vec3(-wave.x, 1.0, -wave.y)) : faceNormal;
            float open = l.y * l.y;

            if (isEyeInWater == 0) {
                // How much water the eye looks through decides how much of the ground shows.
                float thickness = max(groundDistance() - dist, 0.0);
                float murk = 1.0 - exp(-thickness * 0.24);

                // Light scattered back by the water: green-blue where it is shallow, dark blue where it is deep.
                vec3 biome = toLinear(tint.rgb);
                vec3 shallow = mix(vec3(0.045, 0.200, 0.215), biome, 0.25);
                vec3 deep = mix(vec3(0.010, 0.048, 0.080), biome * 0.35, 0.25);
                vec3 body = mix(shallow, deep, murk) * (0.80 + 0.45 * wave.z);
                vec3 waterLight = sunColor * 0.42 * surface.w * smoothstep(0.80, 0.97, l.y) + ambientColor * open
                                + vec3(1.75, 0.86, 0.36) * l.x * l.x * 0.5 + vec3(0.010);
                color = body * waterLight * 1.3;
                albedo.a = 0.44 + 0.54 * murk;

                #if defined FOAM && !defined DISTANT
                    if (top) {
                        float shore = 1.0 - smoothstep(0.0, 0.55 + 0.35 * wave.z, thickness * abs(dir.y));
                        float bubbles = texture2D(noisetex, (toPixel.xz + cameraPosition.xz) * 0.021 + wave.xy * 0.05 + frameTimeCounter * 0.0012).y;
                        shore *= smoothstep(0.30, 0.75, bubbles + shore * 0.35) * 0.55;
                        color = mix(color, lighting * 0.75, shore);
                        albedo.a = max(albedo.a, shore);
                    }
                #endif

                float fresnel = waterFresnel(clamp(-dot(n, dir), 0.0, 1.0));
                #if !defined OVERWORLD || !defined WATER_REFLECTIONS
                    // Without the reflection pass, water still mirrors the plain sky.
                    vec3 r = reflect(dir, n);
                    r.y = abs(r.y);
                    vec3 mirror = skyGradient(r, up, sun, zenithColor, horizonColor, glowColor) * open;
                    color = mix(color, mirror, fresnel);
                    albedo.a = mix(albedo.a, 1.0, fresnel);
                #else
                    if (top) waterInfo = vec4(n.xz / 0.8 + 0.5, open, 1.0);
                #endif

                #ifdef OVERWORLD
                    // Sun or moon glitter.
                    vec3 lightDir = sun.y > 0.0 ? sun : -sun;
                    float glint = pow(max(dot(reflect(dir, n), lightDir), 0.0), 420.0);
                    if (glint > 0.003) {
                        #ifdef SHADOWS_ON
                            if (shadowPos.w < 1.0) glint *= mix(sampleShadow(shadowPos.xyz), 1.0, shadowPos.w);
                        #endif
                        glint *= open * (0.10 + 0.90 * fresnel) * (1.0 - rainStrength);
                        color += sunColor * glint * 14.0;
                        albedo.a = max(albedo.a, min(glint * 2.0, 1.0));
                    }
                #endif
            } else {
                // The surface from below: a bright window straight up, dark towards the sides.
                float window = smoothstep(0.45, 0.80, abs(dot(n, dir)));
                color = mix(vec3(0.02, 0.10, 0.13), vec3(0.35, 0.62, 0.70), window) * (ambientColor * open + sunColor * 0.25 * open + 0.01);
                albedo.a = mix(0.92, 0.35, window);
            }
        } else {
            color *= lighting;
        }
    #else
        color *= lighting;
    #endif

    vec3 sky = skyGradient(dir, up, sun, zenithColor, horizonColor, glowColor);
    #ifdef OVERWORLD
        // Underground, distant fog should not glow like the sky.
        sky *= mix(clamp(float(eyeBrightnessSmooth.y) / 120.0, 0.0, 1.0), 1.0, 0.08);
    #endif
    float cave = clamp(float(eyeBrightnessSmooth.y) / 160.0, 0.0, 1.0);
    color = applyFog(color, toPixel, sky, STEAM * surface.z * cave, cave);

    #if defined WATER && defined WATER_REFLECTIONS
        #ifdef OWN_DEPTH
            /* RENDERTARGETS: 0,1,5 */
            gl_FragData[0] = safeColor(vec4(color, albedo.a));
            gl_FragData[1] = waterInfo;
            gl_FragData[2] = vec4(DEPTH_HERE, 0.0, 0.0, 1.0);
        #else
            /* RENDERTARGETS: 0,1 */
            gl_FragData[0] = safeColor(vec4(color, albedo.a));
            gl_FragData[1] = waterInfo;
        #endif
    #elif defined OWN_DEPTH && !defined WATER && !defined PARTICLE
        /* RENDERTARGETS: 0,4 */
        gl_FragData[0] = safeColor(vec4(color, albedo.a));
        gl_FragData[1] = vec4(DEPTH_HERE, 0.0, 0.0, 1.0);
    #else
        /* RENDERTARGETS: 0 */
        gl_FragData[0] = safeColor(vec4(color, albedo.a));
    #endif
}

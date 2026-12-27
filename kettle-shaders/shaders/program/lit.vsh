#include "/lib/common.glsl"

uniform mat4 gbufferModelViewInverse, shadowModelView, shadowProjection;
uniform vec3 cameraPosition, sunPosition, upPosition, shadowLightPosition, fogColor;
uniform float rainStrength, frameTimeCounter;

#ifndef DISTANT
attribute vec4 mc_Entity;
attribute vec4 mc_midTexCoord;
#endif

varying vec2 uv;
varying vec2 light;
varying vec4 tint;
varying vec3 toPixel;    // from the camera, along world axes
varying vec4 shadowPos;  // w fades shadows out in the distance
varying vec4 surface;    // x sun diffuse, y emission, z steam, w sun height
varying vec3 sunColor, ambientColor, zenithColor, horizonColor, glowColor;

#ifdef WATER
varying float isWater;
varying vec3 faceNormal;
#endif

#include "/lib/sky.glsl"
#include "/lib/wave.glsl"

float steamAmount(Palette p) { return 0.0012 + 0.0075 * p.low + 0.0022 * (1.0 - p.day) + 0.009 * rainStrength; }

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    light = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0667 - 0.0333, 0.0, 1.0);
    tint = gl_Color;

    vec3 normal = normalize(gl_NormalMatrix * gl_Normal);
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    toPixel = mat3(gbufferModelViewInverse) * view.xyz + gbufferModelViewInverse[3].xyz;

    float foliage = 0.0;
    float emission = 0.0;
    #ifdef TERRAIN
        float id = floor(mc_Entity.x + 0.5);
        #if defined WAVING_PLANTS || defined WAVING_LEAVES
            bool isTop = gl_MultiTexCoord0.y < mc_midTexCoord.y;
            vec3 sway = blockSway(toPixel + cameraPosition, id, isTop, light.y, frameTimeCounter);
            toPixel += sway;
            view.xyz += (sway * mat3(gbufferModelViewInverse));
        #endif
        if (id >= 10001.0 && id <= 10004.0) foliage = id == 10004.0 ? 0.55 : 1.0;
        if (id == 10010.0) emission = 1.0;
        if (id == 10011.0) emission = 0.45;
    #endif
    #ifdef DISTANT
        if (dhMaterialId == DH_BLOCK_LEAVES) foliage = 0.55;
        if (dhMaterialId == DH_BLOCK_LAVA) emission = 1.0;
        if (dhMaterialId == DH_BLOCK_ILLUMINATED) emission = 0.45;
    #endif
    #ifdef WATER
        #ifdef DISTANT
            isWater = dhMaterialId == DH_BLOCK_WATER ? 1.0 : 0.0;
        #else
            isWater = floor(mc_Entity.x + 0.5) == 10020.0 ? 1.0 : 0.0;
        #endif
        faceNormal = mat3(gbufferModelViewInverse) * normal;
        #if defined WATER_WAVES && !defined DISTANT
            // A slow swell moves the surface itself. Corners that rest on a block stay put.
            vec3 world = toPixel + cameraPosition;
            if (isWater > 0.5 && fract(world.y + 0.01) > 0.05) {
                float swell = sin(world.x * 0.45 + world.z * 0.25 + frameTimeCounter * 1.1) + sin(world.z * 0.6 - world.x * 0.2 + frameTimeCounter * 0.8);
                float lift = (swell * 0.5 - 0.6) * 0.055 * WAVE_HEIGHT * smoothstep(0.5, 1.0, light.y);
                toPixel.y += lift;
                view.xyz += vec3(0.0, lift, 0.0) * mat3(gbufferModelViewInverse);
            }
        #endif
    #endif
    #ifdef HAND
        gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);
    #else
        gl_Position = gl_ProjectionMatrix * view;
    #endif

    Palette pal = getPalette();
    sunColor = pal.sun;
    ambientColor = pal.ambient;
    zenithColor = pal.zenith;
    horizonColor = pal.horizon;
    glowColor = pal.glow;

    #if defined END && defined BLACK_HOLE
        vec3 lightDir = holeDirection(frameTimeCounter) * mat3(gbufferModelViewInverse);
    #else
        vec3 lightDir = normalize(shadowLightPosition);
    #endif
    float facing = max(dot(normal, lightDir), 0.0);
    #ifdef PARTICLE
        facing = 0.6;
    #endif
    // Plants let light through, so they are lit the same from every side.
    float diffuse = mix(facing, 0.62, foliage);

    // Light from above is brighter than light from below.
    float upness = dot(normal, normalize(upPosition));
    float side = 0.80 + 0.20 * upness;
    #ifdef OVERWORLD
        // The sky is brighter on the sun's side, so the sides of a block differ even in the shade.
        side *= 1.0 + DEPTH * (0.16 * dot(normal, normalize(sunPosition)) * (1.0 - abs(upness)) - 0.10 * (1.0 - upness));
        ambientColor *= 1.0 - 0.10 * DEPTH;
        sunColor *= 1.0 + 0.07 * DEPTH;
    #endif
    ambientColor *= mix(side, 0.95, foliage);

    surface = vec4(diffuse, emission, steamAmount(pal), clamp(dot(lightDir, normalize(upPosition)) * 1.4, 0.0, 1.0));

    shadowPos = vec4(0.0, 0.0, 0.0, 1.0);
    #ifdef SHADOWS_ON
        float dist = length(toPixel);
        vec3 p = toPixel;
        // Push the lookup off the surface, more where shadow texels are bigger.
        p += (mat3(gbufferModelViewInverse) * normal) * (0.035 + dist * 0.0035 * (1024.0 / float(shadowMapResolution)) * (shadowDistance / 64.0));
        vec4 s = shadowProjection * (shadowModelView * vec4(p, 1.0));
        shadowPos.xyz = s.xyz;
        #ifndef WAVING_PLANTS
            shadowPos.z -= 0.0002;
        #else
            shadowPos.z -= 0.0002 + 0.0012 * foliage;
        #endif
        shadowPos.w = smoothstep(0.78, 0.96, dist / shadowDistance);
    #endif
}

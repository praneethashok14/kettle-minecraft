// Spends more of the shadow map on what is close to the player.
const float SHADOW_WARP = 0.86;

float shadowWarp(vec2 p) { return length(p) * SHADOW_WARP + (1.0 - SHADOW_WARP); }

vec3 warpShadow(vec3 clip) {
    return vec3(clip.xy / shadowWarp(clip.xy), clip.z * 0.25);
}

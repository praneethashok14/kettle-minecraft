// Plants sway in slow gusts. World-space offsets.
vec3 swayOffset(vec3 world, float amount, float time) {
    float gust = 0.55 + 0.45 * sin(dot(world.xz, vec2(0.11, 0.07)) + time * 0.55);
    float a = sin(time * 1.9 + world.x * 0.9 + world.z * 0.6);
    float b = sin(time * 2.7 + world.z * 1.3 - world.x * 0.4 + world.y);
    return vec3(a * 0.65 + b * 0.35, b * 0.18, b * 0.6 - a * 0.25) * amount * gust * (1.0 + rainStrength * 0.8);
}

// id: the block group from block.properties. isTop: whether this is an upper corner of the block's texture.
vec3 blockSway(vec3 world, float id, bool isTop, float skyLight, float time) {
    float open = smoothstep(0.35, 0.95, skyLight);
    #ifdef WAVING_PLANTS
        if (id == 10001.0 && isTop) return swayOffset(world, 0.11 * open, time);
        if (id == 10002.0 && isTop) return swayOffset(floor(world + 0.001), 0.07 * open, time);
        if (id == 10003.0) return swayOffset(floor(world + 0.001), (isTop ? 0.15 : 0.07) * open, time);
    #endif
    #ifdef WAVING_LEAVES
        if (id == 10004.0) return swayOffset(world, 0.045 * open, time);
    #endif
    return vec3(0.0);
}

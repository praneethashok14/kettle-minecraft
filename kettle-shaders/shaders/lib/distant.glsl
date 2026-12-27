// Distant Horizons draws land beyond the game's own chunks with its own depth texture and projection.
// These helpers give one view-space position, whichever of the two a pixel belongs to.
#ifdef DISTANT_HORIZONS
uniform mat4 dhProjectionInverse;

vec3 distantPosition(vec2 p, float depth) {
    vec4 v = dhProjectionInverse * vec4(vec3(p, depth) * 2.0 - 1.0, 1.0);
    return v.xyz / v.w;
}
#endif

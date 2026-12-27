// How far away things are. Below 1.0 it is the game's own depth. From 1.0 up it is Distant Horizons' depth plus one, and 2.0 is sky.
// On some graphics drivers the depth textures read as zero everywhere, so by default the pack draws this picture itself (OWN_DEPTH).
#ifdef OWN_DEPTH
uniform sampler2D colortex4;
float solidDepth(vec2 p) { return texture2DLod(colortex4, p, 0.0).x; }
#else
uniform sampler2D depthtex1;
#ifdef DISTANT_HORIZONS
uniform sampler2D dhDepthTex1;
#endif
float solidDepth(vec2 p) {
    float d = texture2DLod(depthtex1, p, 0.0).x;
    #ifdef DISTANT_HORIZONS
        if (d >= 1.0) return 1.0 + texture2DLod(dhDepthTex1, p, 0.0).x;
    #endif
    return d < 1.0 ? d : 2.0;
}
#endif

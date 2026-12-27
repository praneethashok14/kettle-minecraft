#include "/lib/settings.glsl"

const float TAU = 6.2831853;

float sq(float x) { return x * x; }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// One broken pixel would spread through the bloom as a black square, so every program writes through this.
vec4 safeColor(vec4 c) {
    if (any(isnan(c))) return vec4(0.0);
    return clamp(c, vec4(0.0), vec4(64.0, 64.0, 64.0, 1.0));
}

// Colours are kept in a cheap gamma 2.0 "linear" space and turned back in final.
vec3 toLinear(vec3 c) { return c * c; }

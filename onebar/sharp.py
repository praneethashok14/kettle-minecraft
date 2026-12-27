"""Shader part shared by OneInventory and OneBar (keep both copies the same).
Minecraft shrinks GUI textures by picking single pixels, which leaves jagged corners and uneven lines whenever a
texture is larger than its place on the screen. These shaders average every texture pixel that a screen pixel covers.
Textures drawn at their own size or larger (vanilla's pixel art) are left exactly as they were."""
FUNC = '''
// Area average of the texels under this pixel, kept inside the quad so that atlas neighbours can't bleed in.
vec4 sharpSample(sampler2D tex, vec2 uv, vec2 corner, vec4 plain) {
    vec2 size = vec2(textureSize(tex, 0));
    vec2 fw = fwidth(uv) * size;
    vec2 cw = fwidth(corner);
    if (max(fw.x, fw.y) <= 1.01 || any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return plain;
    fw = clamp(fw, vec2(1.0), vec2(10.0));
    vec2 p = uv * size;
    vec2 lo = p - fw * 0.5, hi = p + fw * 0.5;
    if (min(cw.x, cw.y) > 0.0) {
        vec2 span = fwidth(uv) * size / cw;  // size of the quad in texels
        vec2 a = p - corner * span, b = a + span;
        vec2 a2 = p - (1.0 - corner) * span, b2 = a2 + span;  // for a quad that is drawn mirrored
        vec2 dir = sign((dFdx(uv) + dFdy(uv)) * (dFdx(corner) + dFdy(corner)));
        vec2 qlo = mix(a2, a, step(0.0, dir)), qhi = mix(b2, b, step(0.0, dir));
        vec2 l = max(lo, qlo), h = min(hi, qhi);
        if (all(greaterThan(h - l, vec2(0.05)))) { lo = l; hi = h; }
    }
    lo = clamp(lo, vec2(0.0), size); hi = clamp(hi, vec2(0.0), size);
    ivec2 i0 = ivec2(floor(lo + 0.002)), i1 = min(ivec2(ceil(hi - 0.002)), i0 + 12);
    vec4 sum = vec4(0.0);
    float area = 0.0;
    for (int y = i0.y; y < i1.y; y++) {
        float wy = min(hi.y, float(y + 1)) - max(lo.y, float(y));
        for (int x = i0.x; x < i1.x; x++) {
            float w = wy * (min(hi.x, float(x + 1)) - max(lo.x, float(x)));
            vec4 t = texelFetch(tex, ivec2(x, y), 0);
            sum += vec4(t.rgb * t.a, t.a) * w;
            area += w;
        }
    }
    if (area <= 0.0) return plain;
    if (sum.a <= 0.0) return vec4(0.0);
    return vec4(sum.rgb / sum.a, sum.a / area);
}
'''
CORNER = '    int v = gl_VertexIndex & 3;\n    corner = vec2(v >> 1, (v == 1 || v == 2) ? 1.0 : 0.0);\n'
DIR = 'assets/minecraft/shaders/core/'
def one(s, a, b):
    assert s.count(a) == 1, a
    return s.replace(a, b)
def gui(jar):
    "position_tex_color: every GUI texture"
    v, f = (jar.read(DIR + 'position_tex_color.' + e).decode() for e in ('vsh', 'fsh'))
    v = one(v, 'out vec4 vertexColor;\n', 'out vec4 vertexColor;\nlayout(location = 2) out vec2 corner;\n')
    v = one(v, '    texCoord0 = UV0;\n', '    texCoord0 = UV0;\n' + CORNER)
    f = one(f, 'in vec4 vertexColor;\n', 'in vec4 vertexColor;\nlayout(location = 2) in vec2 corner;\n')
    f = one(f, 'void main() {', FUNC + '\nvoid main() {')
    f = one(f, 'texture(Sampler0, texCoord0) *', 'sharpSample(Sampler0, texCoord0, corner, texture(Sampler0, texCoord0)) *')
    return {DIR + 'position_tex_color.vsh': v, DIR + 'position_tex_color.fsh': f}
def text(jar):
    "text: flat GUI text only; text in the world keeps vanilla's sampling"
    v, f = (jar.read(DIR + 'text.' + e).decode() for e in ('vsh', 'fsh'))
    v = one(v, 'out vec2 texCoord0;\n', 'out vec2 texCoord0;\n#ifndef AFFECTED_BY_FOG_AND_LIGHT\nlayout(location = 4) out vec2 corner;\n#endif\n')
    v = one(v, '    texCoord0 = UV0;\n', '    texCoord0 = UV0;\n#ifndef AFFECTED_BY_FOG_AND_LIGHT\n' + CORNER + '#endif\n')
    f = one(f, 'in vec2 texCoord0;\n', 'in vec2 texCoord0;\n#ifndef AFFECTED_BY_FOG_AND_LIGHT\nlayout(location = 4) in vec2 corner;\n#endif\n')
    f = one(f, 'void main() {', '#ifndef AFFECTED_BY_FOG_AND_LIGHT' + FUNC.replace('sum += vec4(t.rgb * t.a, t.a) * w;', '''
            #ifdef IS_GRAYSCALE
            t = t.rrrr;
            #endif
            sum += vec4(t.rgb * t.a, t.a) * w;''') + '#endif\n\nvoid main() {')
    f = one(f, '    vec4 color = texColor *', '    #ifndef AFFECTED_BY_FOG_AND_LIGHT\n    texColor = sharpSample(Sampler0, texCoord0, corner, texColor);\n    #endif\n\n    vec4 color = texColor *')
    return {DIR + 'text.vsh': v, DIR + 'text.fsh': f}
# Tells ImmediatelyFast that the text shader copes with its larger font sheet (it reads the real size)
IFAST = {'compatible_features': ['font_atlas_resizing']}

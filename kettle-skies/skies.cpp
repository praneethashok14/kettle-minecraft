// Kettle Skies: renders the sky textures. Everything is generated here, no photos or other packs.
// Usage: skies <face size> <out dir>      Writes raw 8-bit files that build.py turns into the pack.
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <string>
#include <vector>
#include <thread>
#include <atomic>
#include <functional>
#include <algorithm>
using namespace std;
struct V { float x, y, z; };
static V operator+(V a, V b) { return {a.x+b.x, a.y+b.y, a.z+b.z}; }
static V operator-(V a, V b) { return {a.x-b.x, a.y-b.y, a.z-b.z}; }
static V operator*(V a, float s) { return {a.x*s, a.y*s, a.z*s}; }
static V operator*(V a, V b) { return {a.x*b.x, a.y*b.y, a.z*b.z}; }
static float dot(V a, V b) { return a.x*b.x + a.y*b.y + a.z*b.z; }
static V norm(V a) { return a * (1.f / sqrtf(dot(a, a))); }
static float clamp01(float x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
static float smooth(float a, float b, float x) { x = clamp01((x-a)/(b-a)); return x*x*(3-2*x); }
static float mix(float a, float b, float t) { return a + (b-a)*t; }
static V mix(V a, V b, float t) { return a + (b-a)*t; }
static V rgb(int r, int g, int b) { return {r/255.f, g/255.f, b/255.f}; }
static V rotY(V v, float deg) { float a = deg*float(M_PI)/180, c = cosf(a), s = sinf(a); return {v.x*c + v.z*s, v.y, -v.x*s + v.z*c}; }

static void parallel(int n, function<void(int)> f) {
    atomic<int> next{0}; vector<thread> ts;
    for (unsigned t = 0; t < max(1u, thread::hardware_concurrency()); t++)
        ts.emplace_back([&] { for (int i; (i = next++) < n;) f(i); });
    for (auto &t : ts) t.join();
}

// ---------- noise ----------
static uint32_t hash3(int x, int y, int z, uint32_t seed) {
    uint32_t h = seed ^ (x*374761393u) ^ (y*668265263u) ^ (z*2147483647u + z*1274126177u);
    h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16; h *= 2246822519u; return h ^ (h >> 13);
}
static int wrap(int a, int n) { a %= n; return a < 0 ? a + n : a; }
static float grad(uint32_t h, float x, float y, float z) {
    static const float g[12][3] = {{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1}};
    const float *v = g[h % 12]; return v[0]*x + v[1]*y + v[2]*z;
}
// Perlin noise that repeats every `per` cells, about -1..1
static float perlin(V p, int per, uint32_t seed) {
    int X = floorf(p.x), Y = floorf(p.y), Z = floorf(p.z);
    float x = p.x-X, y = p.y-Y, z = p.z-Z;
    auto q = [](float t) { return t*t*t*(t*(t*6-15)+10); };
    float u = q(x), v = q(y), w = q(z), r[2][2][2];
    for (int i = 0; i < 2; i++) for (int j = 0; j < 2; j++) for (int k = 0; k < 2; k++)
        r[i][j][k] = grad(hash3(wrap(X+i,per), wrap(Y+j,per), wrap(Z+k,per), seed), x-i, y-j, z-k);
    return mix(mix(mix(r[0][0][0],r[1][0][0],u), mix(r[0][1][0],r[1][1][0],u), v),
               mix(mix(r[0][0][1],r[1][0][1],u), mix(r[0][1][1],r[1][1][1],u), v), w);
}
// 1 at cell points, 0 far away
static float worley(V p, int per, uint32_t seed) {
    int X = floorf(p.x), Y = floorf(p.y), Z = floorf(p.z); float best = 9;
    for (int i = -1; i < 2; i++) for (int j = -1; j < 2; j++) for (int k = -1; k < 2; k++) {
        uint32_t h = hash3(wrap(X+i,per), wrap(Y+j,per), wrap(Z+k,per), seed);
        V d = V{X+i+(h&1023)/1023.f, Y+j+((h>>10)&1023)/1023.f, Z+k+((h>>20)&1023)/1023.f} - p;
        best = min(best, dot(d, d));
    }
    return clamp01(1 - sqrtf(best));
}
static float fbm(V p, int oct, int per, uint32_t seed) {
    float s = 0, a = .5f; for (int i = 0; i < oct; i++) { s += a*perlin(p, per, seed+i); p = p*2; per *= 2; a *= .5f; } return s;
}
struct Volume {
    int n; vector<float> d;
    Volume(int n, function<float(V)> f) : n(n), d(size_t(n)*n*n) {
        parallel(n, [&](int z) { for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) d[(size_t(z)*n+y)*n+x] = f({x/float(n), y/float(n), z/float(n)}); });
    }
    float at(V p) const {   // p in tiles
        float x = (p.x-floorf(p.x))*n, y = (p.y-floorf(p.y))*n, z = (p.z-floorf(p.z))*n;
        int X = int(x), Y = int(y), Z = int(z); x -= X; y -= Y; z -= Z; X %= n; Y %= n; Z %= n;
        int X1 = (X+1)%n, Y1 = (Y+1)%n, Z1 = (Z+1)%n;
        auto g = [&](int a, int b, int c) { return d[(size_t(c)*n+b)*n+a]; };
        return mix(mix(mix(g(X,Y,Z),g(X1,Y,Z),x), mix(g(X,Y1,Z),g(X1,Y1,Z),x), y),
                   mix(mix(g(X,Y,Z1),g(X1,Y,Z1),x), mix(g(X,Y1,Z1),g(X1,Y1,Z1),x), y), z);
    }
};

// ---------- clouds (km) ----------
const float BASE = 1.2f, TOP = 3.7f, EARTH = 1800;   // a small earth so the layer dips behind the horizon
static Volume *shapeV, *detailV;
static float coverage(float x, float z) {
    float c = fbm({x*.16f+3.7f, .5f, z*.16f+9.1f}, 3, 4096, 77);
    return clamp01(.43f + c*1.30f);
}
static float height(V p) { return p.y + (p.x*p.x + p.z*p.z) / (2*EARTH); }
static float density(V p, bool fine) {
    float h = (height(p) - BASE) / (TOP - BASE);
    if (h <= 0 || h >= 1) return 0;
    float cov = coverage(p.x, p.z);
    if (cov < .12f) return 0;
    float tall = mix(.17f, 1.f, smooth(.42f, .92f, cov));      // low puffs next to towers
    float profile = smooth(0, .055f, h) * (1 - smooth(tall*.42f, tall, h));
    float s = shapeV->at(p * (1/7.3f));
    float d = s*profile - (1 - cov)*.78f - .06f;
    if (d <= 0) return 0;
    if (fine) {
        float e = detailV->at(p*(1/1.25f))*.62f + detailV->at({p.x/.33f+.3f, p.y/.33f, p.z/.33f})*.28f + detailV->at({p.x/.09f, p.y/.09f+.4f, p.z/.09f})*.10f;
        d -= (1-e) * .30f * (1 - smooth(.0f, .42f, d));
    } else d -= .09f * (1 - smooth(.0f, .42f, d));
    return d <= 0 ? 0 : min(1.f, d*3.4f);
}

struct Light { V dir, sun, top, bottom, haze, highLit, highDark; };
static float hg(float c, float g) { return (1-g*g) / powf(1+g*g-2*g*c, 1.5f); }

struct Px { V c; float a; };
// Four times of day are lit in one march, since the cloud shapes are the same
static void march(V d, const vector<Light> &L, vector<Px> &out) {
    int n = L.size(); vector<V> col(n, V{0,0,0}); float T = 1; float far = 0, farW = 0;
    out.assign(n, {{0,0,0},0});
    if (d.y > -.01f) {
        auto dist = [&](float h) {  // solve y + r^2/2E = h along the ray
            float k = (d.x*d.x + d.z*d.z) / (2*EARTH);
            return k < 1e-7f ? h/d.y : (-d.y + sqrtf(d.y*d.y + 4*k*h)) / (2*k);
        };
        float t0 = dist(BASE), t1 = min(dist(TOP), t0 + 30.f);
        const float limit = 60;
        if (t0 < limit) {
            float fineStep = max(.022f, t0*.0065f), t = t0; vector<float> phase(n);
            for (int i = 0; i < n; i++) { float c = dot(d, L[i].dir); phase[i] = .55f*hg(c,.62f)*.42f + .45f*hg(c,-.12f) + .28f; }
            while (t < t1 && T > .01f) {
                V p = d*t; float dens = density(p, true);
                if (dens <= 0) { t += fineStep*(density(p, false) > 0 ? 1 : 1.7f); continue; }
                float h = clamp01((height(p) - BASE) / (TOP - BASE));
                float a = 1 - expf(-dens*11.f*fineStep);
                for (int i = 0; i < n; i++) {
                    float od = 0, s = .05f, u = 0;
                    for (int k = 0; k < 7; k++) { u += s; od += density(p + L[i].dir*(u - s*.5f), k < 2)*s; s *= 1.75f; }
                    od *= 11.f;
                    // several softer bounces keep the shaded side gentle instead of black
                    float lit = .58f*expf(-od) + .30f*expf(-od*.28f) + .12f*expf(-od*.07f);
                    V amb = mix(L[i].bottom, L[i].top, smooth(0, .42f, h));
                    col[i] = col[i] + (L[i].sun*(lit*phase[i]) + amb*(.60f + .40f*(1-dens))) * (a*T);
                }
                far += t*a*T; farW += a*T; T *= 1 - a; t += fineStep;
            }
        }
    }
    float A = 1 - T, mean = farW > 0 ? far/farW : 0;
    float haze = 1 - expf(-powf(mean/17.f, 1.35f));       // farther clouds sink into the haze step by step
    for (int i = 0; i < n; i++) {
        V c = A > 0 ? col[i]*(1/A) : L[i].haze;
        V soft = {1-expf(-1.55f*c.x), 1-expf(-1.55f*c.y), 1-expf(-1.55f*c.z)};
        soft = mix(soft, L[i].haze, haze*.95f);
        float a = A * (1 - smooth(20.f, 56.f, mean)) * smooth(.0f, .10f, d.y);
        out[i] = {soft, a};
    }
}

// ---------- high thin cloud, a separate layer that drifts slower than the big clouds ----------
static float highDensity(V q) {
    V w = {fbm({q.x*.07f, 2, q.z*.07f}, 3, 4096, 5), 0, fbm({q.x*.07f+40, 2, q.z*.07f}, 3, 4096, 6)};
    float band = smooth(-.12f, .24f, fbm({q.x*.035f+8, 3, q.z*.05f}, 3, 4096, 9));
    float streak = smooth(-.20f, .40f, fbm({q.x*.045f + w.x*1.5f, 1, q.z*.17f + w.z*1.7f}, 6, 4096, 11));
    float field = smooth(-.06f, .20f, fbm({q.x*.045f+21, 5, q.z*.045f+3}, 3, 4096, 15));       // patches of small puffs
    float puff = smooth(-.10f, .24f, fbm({q.x*.36f + w.x*2.2f, 6, q.z*.52f + w.z*2.2f}, 4, 4096, 17));
    return clamp01(.52f*band*streak + .66f*field*puff);
}
static void high(V d, const vector<Light> &L, vector<Px> &out) {
    int n = L.size(); out.assign(n, {{0,0,0},0}); float a = 0; V q{0,0,0};
    if (d.y > .02f) { float t = 7.5f/(d.y + .05f); q = rotY({d.x*t, 0, d.z*t}, 33); a = highDensity(q); }
    for (int i = 0; i < n; i++) {
        V s = rotY({L[i].dir.x, 0, L[i].dir.z}, 33); float edge = 0;
        if (a > .004f) edge = a - highDensity(q + s*.55f);                 // lit on the side that faces the sun
        V c = mix(L[i].highDark, L[i].highLit, clamp01(.62f + edge*1.5f - a*.25f));
        c = mix(c, L[i].haze, 1 - smooth(.03f, .34f, d.y));
        out[i] = {c, a * smooth(.03f, .26f, d.y) * (L[i].sun.y < 1 ? .38f : .80f)};
    }
}

// ---------- clear sky ----------
static V ramp(float e, V hor, V low, V mid, V zen) {
    e = max(e, 0.f);
    V c = mix(hor, low, smooth(0, .16f, e)); c = mix(c, mid, smooth(.06f, .5f, e)); return mix(c, zen, smooth(.3f, 1.f, e));
}
static V skyDay(V d) { return ramp(d.y, rgb(199,219,240), rgb(163,199,236), rgb(103,157,221), rgb(62,115,193)); }
static V skyNight(V d) { return ramp(d.y, rgb(30,40,68), rgb(22,31,58), rgb(13,19,41), rgb(7,10,25)); }
static V skyLow(V d, V sun, bool dawn) {   // sun on the horizon
    float c = dot(norm({d.x, 0, d.z}), sun)*.5f + .5f, near = powf(c, 2.2f);
    if (fabsf(d.y) > .999f) near = .3f;
    near = mix(near, .3f, smooth(.55f, 1.f, d.y));
    V a = dawn ? ramp(d.y, rgb(255,205,158), rgb(251,190,166), rgb(164,164,204), rgb(82,114,178))
               : ramp(d.y, rgb(255,187,120), rgb(249,166,128), rgb(168,137,172), rgb(70,84,146));
    V b = dawn ? ramp(d.y, rgb(176,178,208), rgb(200,182,204), rgb(130,150,200), rgb(82,114,178))
               : ramp(d.y, rgb(140,130,168), rgb(181,144,170), rgb(112,112,166), rgb(70,84,146));
    V o = mix(b, a, near);
    float g = max(0.f, dot(d, norm({sun.x, .06f, sun.z})));
    return mix(o, dawn ? rgb(255,233,200) : rgb(255,220,160), .55f*powf(g, 14) + .25f*powf(g, 90));
}

// ---------- aurora: tall thin curtains, lengths in units of 100 km ----------
// drift = false: arcs that always hang in the north. drift = true: loose curtains all around, on a layer that turns.
static V aurora(V d, bool drift) {
    if (d.y < .035f) return {0,0,0};
    const float LOW = 1, HIGH = 3.6f; V sum{0,0,0};
    float reach = (HIGH - LOW)/d.y; int steps = min(520, int(60 + reach*18)); float dt = reach/steps;
    for (int i = 0; i < steps; i++) {
        V p = d*(LOW/d.y + (i + .5f)*dt); float r = sqrtf(p.x*p.x + p.z*p.z);
        if (r > 14) break;
        float h = (p.y - LOW)/(HIGH - LOW), id = drift ? 200 : 100;
        V w = {fbm({p.x*.75f+id, 1, p.z*.75f}, 3, 4096, 71), 0, fbm({p.x*.75f, 1, p.z*.75f+id}, 3, 4096, 72)};
        float x = p.x + w.x*1.1f, z = p.z + w.z*1.1f, sheet = 0, along;
        if (drift) {
            float n = fbm({x*.23f+3, 2, z*.23f+id}, 2, 4096, 73);
            float gaps = smooth(-.06f, .20f, fbm({p.x*.21f+17, 3, p.z*.21f+id}, 2, 4096, 74));
            sheet = expf(-powf(n/.016f, 2)) * gaps * smooth(1.1f, 2.4f, r) * (1 - smooth(6.f, 12.f, r)); along = x + z;
        } else {
            float bend = .10f*p.x*p.x*.35f;
            const float where[3] = {2.1f, 3.5f, 5.6f}, power[3] = {1.f, .75f, .55f};
            for (int k = 0; k < 3; k++) {
                float q = z + where[k] - bend + .8f*fbm({p.x*.33f + k*9.f, 4, 0}, 2, 4096, 75);
                float lit = smooth(-.30f, .22f, fbm({p.x*.42f + k*13.f, 5, k*3.f}, 2, 4096, 76));
                sheet += power[k] * expf(-q*q/(.075f*.075f)) * lit * (1 - smooth(3.5f, 8.f, fabsf(p.x)));
            }
            along = x;
        }
        if (sheet < .002f) continue;
        float rays = .35f + 1.0f*smooth(-.30f, .42f, fbm({along*3.4f, 6, w.z*4.f}, 4, 4096, 77));   // vertical streaks
        float tall = .20f + .26f*smooth(-.3f, .3f, fbm({along*1.3f, 7, id}, 2, 4096, 78));
        float up = smooth(0, .045f, h) * expf(-h/tall);
        V c = mix(rgb(70,255,150), rgb(60,205,215), smooth(.08f, .38f, h));
        c = mix(c, rgb(150,95,235), smooth(.26f, .72f, h));
        sum = sum + c * (sheet*rays*up*dt);
    }
    sum = sum * ((drift ? 5.4f : 7.0f) * smooth(.035f, .16f, d.y));
    return {1-expf(-sum.x), 1-expf(-sum.y), 1-expf(-sum.z)};
}

// ---------- cube layout used by OptiFine / Skyboxify, in world directions (x east, y up, z south) ----------
static V faceDir(int f, float u, float v) {   // u right, v down, 0..1. Order: down, up, south, west, north, east
    float a = u*2-1, b = v*2-1;
    switch (f) {
        case 0: return norm({a, -1, b});
        case 1: return norm({a, 1, -b});
        case 2: return norm({-a, -b, 1});
        case 3: return norm({-1, -b, -a});
        case 4: return norm({a, -b, -1});
        default: return norm({1, -b, a});
    }
}
static void save(const string &path, const vector<uint8_t> &d) { FILE *f = fopen(path.c_str(), "wb"); fwrite(d.data(), 1, d.size(), f); fclose(f); }
static uint8_t q8(float v, uint32_t &r, float amp = 1) {  // triangular dither, hides colour banding
    auto rnd = [&] { r ^= r << 13; r ^= r >> 17; r ^= r << 5; return (r & 0xffff) / 65535.f; };
    return uint8_t(min(255.f, max(0.f, floorf(v*255 + .5f + (rnd() - rnd())*.5f*amp + 0))));
}
static void sheet(const string &path, int S, int ch, function<void(V, float*)> f) {
    vector<uint8_t> o(size_t(S)*S*6*ch);
    parallel(S*2, [&](int y) { uint32_t r = 2463534242u ^ (y*7919u + 13); float px[4];
        for (int x = 0; x < S*3; x++) { f(faceDir(y/S*3 + x/S, (x%S+.5f)/S, (y%S+.5f)/S), px);
            for (int c = 0; c < ch; c++) o[(size_t(y)*S*3+x)*ch+c] = q8(px[c], r, c == 3 ? 0 : 1); } });
    save(path, o);
}

int main(int argc, char **argv) {
    int S = atoi(argv[1]); string dir = string(argv[2]) + "/";
    // clear skies: half size is plenty for smooth colour
    const V W = {-1,0,0}, E = {1,0,0};
    auto col = [](V c, float *p) { p[0] = c.x; p[1] = c.y; p[2] = c.z; };
    sheet(dir+"day_sky", S/2, 3, [&](V d, float *p) { col(skyDay(d), p); });
    sheet(dir+"night_sky", S/2, 3, [&](V d, float *p) { col(skyNight(d), p); });
    sheet(dir+"sunset_sky", S/2, 3, [&](V d, float *p) { col(skyLow(d, W, false), p); });
    sheet(dir+"sunrise_sky", S/2, 3, [&](V d, float *p) { col(skyLow(d, E, true), p); });
    sheet(dir+"rain", S/2, 3, [&](V d, float *p) {        // multiplied over the grey rain sky
        float t = 1.6f/(max(d.y, 0.f) + .16f); V q = {d.x*t, 0, d.z*t};
        V w = {fbm({q.x*.5f, 7, q.z*.5f}, 4, 4096, 31), 0, fbm({q.x*.5f+9, 7, q.z*.5f}, 4, 4096, 32)};
        float n = fbm({q.x*.55f+w.x*.9f, 4, q.z*.55f+w.z*.9f}, 5, 4096, 33);
        float v = 1 - (.15f + .42f*smooth(-.45f, .45f, n)*1.f) * smooth(-.02f, .4f, d.y) * .8f;
        col({v*.985f, v*.99f, v}, p); });

    // The galaxy's band leans 50 degrees and turns about the vertical, so its brightest part is always 50 degrees up
    const float lean = 50*float(M_PI)/180;
    const V pole = {sinf(lean)*.6f, cosf(lean), sinf(lean)*.8f}, core = norm(V{0,1,0} - pole*pole.y);
    auto galaxy = [&](V d, float &c) {      // glowing band with dark dust lanes, brighter towards the core
        V w = {fbm(d*3.1f, 4, 4096, 61), fbm(d*3.1f+V{9,0,0}, 4, 4096, 62), fbm(d*3.1f+V{0,9,0}, 4, 4096, 63)};
        c = dot(d, core)*.5f + .5f;
        float lat = dot(d, pole) + w.x*.16f, wide = .13f + .09f*c*c;
        float glow = expf(-lat*lat/(wide*wide)) * (.55f + .75f*smooth(-.35f, .35f, fbm(d*5.f + w*1.3f, 6, 4096, 65)));
        float lane = expf(-powf((lat + .02f + w.y*.10f)/.045f, 2)) * smooth(-.18f, .16f, fbm(d*4.f + w*2.f, 5, 4096, 66));
        return glow * (.42f + .58f*c*c) * (1 - .78f*lane);
    };
    sheet(dir+"milkyway", S, 3, [&](V d, float *p) { float c, g = galaxy(d, c);
        col(mix(rgb(74,92,142), rgb(142,124,136), smooth(.45f, 1.f, c)*g) * (g*.95f), p); });
    // two fainter copies in front of the clouds, one for the dark and one for daylight
    auto front = [&](const char *name, V a, V b, float strength) {
        sheet(dir+name, S*3/4, 4, [&, a, b, strength](V d, float *p) { float c, g = galaxy(d, c);
            col(mix(a, b, smooth(.45f, 1.f, c)*min(g, 1.f)), p); p[3] = clamp01(g*strength); });
    };
    front("galaxy_night", rgb(104,124,184), rgb(168,146,172), .34f);
    front("galaxy_day", rgb(212,208,252), rgb(250,222,246), .44f);
    sheet(dir+"aurora_north", S*3/4, 3, [&](V d, float *p) { col(aurora(d, false)*.80f, p); });
    sheet(dir+"aurora_drift", S*3/4, 3, [&](V d, float *p) { col(aurora(d, true)*.62f, p); });
    if (argc > 3) return 0;     // any third argument: only the clear skies, rain, galaxy and aurora

    shapeV = new Volume(128, [](V p) {
        float n = clamp01(.5f + .9f*fbm(p*5, 4, 5, 1));
        float w = .62f*worley(p*6, 6, 21) + .26f*worley(p*13, 13, 22) + .12f*worley(p*27, 27, 23);
        return clamp01(n*.55f + w*.75f);
    });
    detailV = new Volume(64, [](V p) { return clamp01((.55f*worley(p*4, 4, 41) + .30f*worley(p*9, 9, 42) + .15f*worley(p*18, 18, 43))*1.35f); });

    // The cloud layers turn once a day about the vertical, so each light is stored as seen in the turned frame
    vector<Light> L = {
        {norm({.62f, .62f, .48f}),              {2.10f,2.14f,2.20f}, {.56f,.71f,.95f}, {.23f,.30f,.44f}, rgb(196,217,240), rgb(246,250,255), rgb(196,212,234)},
        {rotY(norm({-1.f, .13f, 0}), -90),      {2.55f,1.30f,.64f},  {.30f,.29f,.50f}, {.24f,.18f,.29f}, rgb(238,170,142), rgb(255,196,160), rgb(176,128,160)},
        {rotY(norm({ 1.f, .13f, 0}), -270),     {2.40f,1.50f,1.00f}, {.36f,.40f,.62f}, {.28f,.26f,.39f}, rgb(240,196,178), rgb(255,222,200), rgb(178,164,196)},
        {norm({.35f, .62f, -.6f}),              {.215f,.250f,.350f}, {.034f,.047f,.092f}, {.016f,.022f,.046f}, rgb(28,37,64), rgb(62,74,108), rgb(30,38,66)}};
    const char *names[4] = {"day_clouds", "sunset_clouds", "sunrise_clouds", "night_clouds"};
    vector<vector<uint8_t>> o(4, vector<uint8_t>(size_t(S)*S*24));
    parallel(S*2, [&](int y) { uint32_t r = 88172645u ^ (y*104729u); vector<Px> a;
        for (int x = 0; x < S*3; x++) { march(faceDir(y/S*3 + x/S, (x%S+.5f)/S, (y%S+.5f)/S), L, a);
            for (int i = 0; i < 4; i++) { uint8_t *p = &o[i][(size_t(y)*S*3+x)*4];
                p[0] = q8(a[i].c.x, r); p[1] = q8(a[i].c.y, r); p[2] = q8(a[i].c.z, r); p[3] = q8(a[i].a, r, .5f); } } });
    for (int i = 0; i < 4; i++) save(dir+names[i], o[i]);

    int H = S*3/4;
    const char *hn[4] = {"day_high", "sunset_high", "sunrise_high", "night_high"};
    // this layer turns at half speed, so its light is stored for half the angle
    L[1].dir = rotY(norm({-1.f, .13f, 0}), -45); L[2].dir = rotY(norm({1.f, .13f, 0}), -135);
    for (auto &v : o) v.assign(size_t(H)*H*24, 0);
    parallel(H*2, [&](int y) { uint32_t r = 521288629u ^ (y*104729u); vector<Px> a;
        for (int x = 0; x < H*3; x++) { high(faceDir(y/H*3 + x/H, (x%H+.5f)/H, (y%H+.5f)/H), L, a);
            for (int i = 0; i < 4; i++) { uint8_t *p = &o[i][(size_t(y)*H*3+x)*4];
                p[0] = q8(a[i].c.x, r); p[1] = q8(a[i].c.y, r); p[2] = q8(a[i].c.z, r); p[3] = q8(a[i].a, r, .5f); } } });
    for (int i = 0; i < 4; i++) save(dir+hn[i], o[i]);
}

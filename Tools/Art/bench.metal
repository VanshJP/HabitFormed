#include <metal_stdlib>
using namespace metal;
// The four instruments in one panel under one light: 0 wheel, 1 key, 2 week, 3 scale, 4 bar. Every one is cut from
// the same half-unit square. What light falls on a part (lit) and what it mirrors (shine) are kept apart from
// the panel round it (base), so the app can colour it and print on it live in between.
struct U { uint w, h, frame, scene, count, look; float ppu, lift, rest; };
struct Hit { float t; int id; };
// One of everything: the gap round a part, the edge of a part, the lip of an opening, its corner.
constant float GAP = .034, EDGE = .055, LIP = .03, CORNER = .13;
// Whatever stands out of the panel stands out by this much. What turns drops back into it at its ends.
constant float OUT = .26, DRUM = 1.05;
// Only the scale is read, not pressed or gripped, so its tape turns behind a window, with a needle standing off it.
constant float TAPE = 2.3, SUNK = .05, NEEDLE = .036;
// Seen from a little below, as a phone is held, so what stands out shows its side.
constant float EYE = -4;
// A wide key with a step's name on it: how tall it is, and the lamp near its end.
constant float BAR = .72, LAMP = .062;

static uint pcg(thread uint &s) { s = s * 747796405u + 2891336453u; uint w = ((s >> ((s >> 28) + 4)) ^ s) * 277803737u; return (w >> 22) ^ w; }
static float rnd(thread uint &s) { return float(pcg(s)) * 2.3283064365386963e-10; }
static float rr2(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
static float edge2(float2 q, float e) { q += e; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - e; }

static float span(constant U &u) { return u.scene == 0 ? min(1.2 * float(u.count), 3.5) : u.scene == 1 ? 1.5 : 3.5; }
static float rise(constant U &u) { return u.scene == 4 ? BAR : u.scene < 2 ? 1.5 : 1.0; }
static float slot(float2 p, constant U &u) {
  if (u.scene == 1) return length(p) - .75;
  return rr2(p, float2(span(u), rise(u)) / 2, CORNER);
}
static float panel(float3 p, constant U &u) { return edge2(float2(-slot(p.xy, u), p.z), LIP); }

// A key: a prism with a shallow bowl in the top of it, where a finger goes.
static float cap(float3 p, float d, float top, float Rs, float dish) {
  float body = edge2(float2(d, abs(p.z - (top - 1.0)) - 1.0), EDGE);
  if (dish <= 0) return body;
  float s = length(p - float3(0, 0, top + Rs - dish)) - Rs, k = .02, h = clamp(.5 - .5 * (s + body) / k, 0.0, 1.0);
  return mix(body, -s, h) + k * h * (1 - h);
}
static float object(float3 p, constant U &u) {
  if (u.scene == 0) {
    float pitch = span(u) / float(u.count), x0 = -pitch * (float(u.count) - 1) * .5, k = clamp(round((p.x - x0) / pitch), 0.0, float(u.count) - 1);
    return edge2(float2(length(float2(p.y, p.z - OUT + DRUM)) - DRUM, abs(p.x - x0 - pitch * k) - (pitch - GAP) * .5), EDGE);
  }
  if (u.scene == 1) return cap(p, length(p.xy) - .75 + GAP, u.lift, 2.7, .10);
  if (u.scene == 2) {
    float k = clamp(round(p.x / .5), -3.0, 3.0); p.x -= k * .5;
    return cap(p, rr2(p.xy, float2(.25 - GAP / 2, .5 - GAP), .075), k == 0 ? u.lift : u.rest, 1.5, k == 0 && u.lift > .2 ? .06 : .04);
  }
  if (u.scene == 4) {
    // Hollowed along its length, so it can be made longer or taller.
    float top = u.lift, R = 2.6, dish = .03, m = .02;
    float body = edge2(float2(rr2(p.xy, float2(span(u) / 2 - GAP, BAR / 2 - GAP), .105), abs(p.z - (top - 1.0)) - 1.0), EDGE);
    float s = length(float2(p.y, p.z - top - R + dish)) - R, h = clamp(.5 - .5 * (s + body) / m, 0.0, 1.0);
    body = mix(body, -s, h) + m * h * (1 - h);
    // The lamp's glass stands just proud of a small round hole.
    float2 q = p.xy - float2(span(u) / 2 - .34, 0); float r = length(q), z = top - dish;
    return min(max(body, -max(r - LAMP - .014, z - .07 - p.z)), max(length(float3(q, p.z - z + .055)) - .087, r - LAMP));
  }
  float tape = max(length(float2(p.x, p.z + SUNK + TAPE)) - TAPE, abs(p.y) - .8);
  // It hangs from the top and stops short of the numbers.
  float3 q = abs(p - float3(0, .4, -.024)) - float3(NEEDLE / 2, .4, .012) + .012;
  return min(tape, length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - .012);
}
// The axle behind the drums, so nothing shows between them but dark.
static float part(float3 p, constant U &u) {
  return u.scene == 0 ? max(length(float2(p.y, p.z - OUT + DRUM)) - DRUM * .7, abs(p.x) - span(u) / 2 - .3) : 9;
}
static float map(float3 p, constant U &u, thread int &id) { float a = panel(p, u), b = object(p, u), c = part(p, u), d = a; id = 0; if (b < d) { d = b; id = 1; } if (c < d) { d = c; id = 2; } return d; }
static float map1(float3 p, constant U &u) { int i; return map(p, u, i); }
static float3 normal(float3 p, constant U &u) {
  float2 e = float2(.0006, 0);
  return normalize(float3(map1(p + e.xyy, u) - map1(p - e.xyy, u), map1(p + e.yxy, u) - map1(p - e.yxy, u), map1(p + e.yyx, u) - map1(p - e.yyx, u)));
}
static Hit march(float3 o, float3 d, constant U &u) {
  float t = 0;
  for (int i = 0; i < 240; i++) { float3 p = o + d * t; int id; float s = map(p, u, id); if (s < .00035) return {t, id}; t += s * .88; if (t > 14 || (p.z > 1.6 && d.z > 0) || p.z < -3) break; }
  return {-1, -1};
}
static float box(float2 q, float2 c, float2 b, float s) { float2 d = abs(q - c) - b; return smoothstep(s, -s, max(d.x, d.y)); }
// A studio: a big soft box above and left, a fill, a thin strip below, a dim room.
static float3 studio(float3 d, constant U &u) {
  if (d.z <= 0.0) return float3(.004);
  float night = u.look == 1; float2 q = d.xy / max(d.z, .02);
  return mix(.33, .20, night) * (.75 + .35 * d.y) * float3(.96, .98, 1.0)
    + box(q, float2(-.55, 1.75), float2(1.2, .55), .12) * mix(5.6, 5.0, night) * float3(1.0, .985, .96)
    + box(q, float2(3.0, .4), float2(.5, 1.8), .5) * .7 * float3(.85, .92, 1.0)
    + box(q, float2(.2, -2.6), float2(2.2, .16), .10) * .5
    + night * box(q, float2(0, 1.2), float2(3.0, .10), .05) * 5.0 * float3(1.0, .99, .97);
}
static float3 cosine(float3 n, thread uint &s) { float a = 6.2831853 * rnd(s), z = 2 * rnd(s) - 1, r = sqrt(max(0.0, 1 - z * z)); return normalize(n + float3(r * cos(a), r * sin(a), z) * .999); }
static float3 ggx(float3 v, float3 n, float a, thread uint &s) {
  float r1 = rnd(s), r2 = rnd(s), p = 6.2831853 * r1, ct = sqrt((1 - r2) / (1 + (a * a - 1) * r2)), st = sqrt(max(0.0, 1 - ct * ct));
  float3 up = abs(n.z) < .9 ? float3(0, 0, 1) : float3(1, 0, 0), t = normalize(cross(up, n)), b = cross(n, t), h = normalize(t * st * cos(p) + b * st * sin(p) + n * ct);
  return reflect(-v, h);
}
kernel void trace(texture2d<float, access::read_write> base [[texture(0)]], texture2d<float, access::read_write> lit [[texture(1)]],
                  texture2d<float, access::read_write> shine [[texture(2)]], constant U &u [[buffer(0)]], uint2 g [[thread_position_in_grid]]) {
  uint s = (g.x * 1973u + g.y * 9277u + u.frame * 26699u) | 1u; for (int i = 0; i < 3; i++) pcg(s);
  // Everything is the one material. Parts are traced blank and coloured live.
  float night = u.look == 1;
  float3 white = mix(float3(.80, .80, .785), float3(.055, .055, .058), night);
  float3 sum = 0, sumLit = 0, sumShine = 0; float cover = 0; const int N = 8;
  for (int j = 0; j < N; j++) {
    float2 px = (float2(g) + float2(rnd(s), rnd(s)) - float2(u.w, u.h) * .5) / u.ppu; px.y = -px.y;
    float3 eye = float3(0, EYE, 15), o = eye, d = normalize(float3(px, 0) - eye), T = 1, L = 0; o += d * ((1.2 - o.z) / d.z); int kind = 0;
    for (int b = 0; b < 6; b++) {
      Hit h = march(o, d, u); if (h.t < 0) { L += T * min(studio(d, u), float3(b == 0 ? 1.0 : 12.0)); break; }
      float3 p = o + d * h.t, n = normal(p, u), v = -d, alb = white; if (dot(n, v) < 0) n = -n;
      float rough = .55, f0 = .04;
      if (h.id == 1) rough = .27;
      if (h.id == 2) { alb = float3(.012); rough = .7; f0 = .02; }
      if (b == 0 && h.id == 1) { kind = 1; cover += 1; }
      float fr = f0 + (1 - f0) * pow(1 - max(dot(n, v), 0.0), 5.0), pr = clamp(fr, .05, .9);
      if (rnd(s) < pr) { T *= fr / pr; if (b == 0 && kind == 1) kind = 2; d = ggx(v, n, rough * rough, s); if (dot(d, n) <= 0) break; }
      else { T *= (b == 0 && kind == 1 ? float3(1) : alb) * (1 - fr) / (1 - pr); d = cosine(n, s); }
      o = p + n * .0015; if (b > 2) { float q = max(T.x, max(T.y, T.z)); if (rnd(s) > q) break; T /= q; }
    }
    L = min(L, float3(14)); if (kind == 0) sum += L; else if (kind == 1) sumLit += L; else sumShine += L;
  }
  bool first = u.frame == 0;
  base.write((first ? float4(0) : base.read(g)) + float4(sum, float(N) - cover) / N, g);
  lit.write((first ? float4(0) : lit.read(g)) + float4(sumLit, cover) / N, g);
  shine.write((first ? float4(0) : shine.read(g)) + float4(sumShine, cover) / N, g);
}

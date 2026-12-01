//
//  BrightTideLightV5.metal
//  Widgets
//
//  Created by Dom Montalto on 23/11/2026.
//

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

inline float tideHash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

inline float tideNoise(float2 p) {
    float2 i = floor(p), f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(tideHash(i), tideHash(i + float2(1, 0)), u.x),
               mix(tideHash(i + float2(0, 1)), tideHash(i + float2(1, 1)), u.x), u.y);
}

inline float tideFbm(float2 p) {
    float v = 0.0, a = 0.55;
    for (int i = 0; i < 3; i++) {
        v += a * tideNoise(p);
        p = p * 1.97 + float2(17.1, 9.2);
        a *= 0.48;
    }
    return v / 0.9;
}

inline float tideRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// The tide of light rising off the bottom of the screen, with a plume over the knob point.
[[ stitchable ]] half4 brightTideGlow(float2 pos, half4 color, float2 size, float t, float flow,
                                      float rise, float2 knob, float pull, float part, float visHalf, float strength,
                                      float pools, float motes, float tilt,
                                      half4 cDeep, half4 cIndigo, half4 cCobalt, half4 cCyan, half4 cLavender, half4 cRim) {
    if (strength <= 0.001) { return half4(0.0); }
    float W = size.x, H = size.y;
    float yb = H - pos.y;
    if (tilt > 0.0005) {
        float f = H * 1.35, cyb = H * 0.5;
        float den = f * cos(tilt) - (yb - cyb) * sin(tilt);
        if (den <= 1.0) { return half4(0.0); }
        float h = yb * f / den;
        float xs = W * 0.5 + (pos.x - W * 0.5) * (f + h * sin(tilt)) / f;
        pos = float2(xs, H - h);
        yb = h;
    }
    float top = max(rise * H, 1.0);
    if (yb > top * 2.0 + 140.0) { return half4(0.0); }

    float edgeN = tideFbm(float2(pos.x / W * 2.1 + flow * 0.07, flow * 0.11));
    float hTop = top * (0.74 + 0.5 * edgeN);
    float body = exp(-yb / (hTop * 0.55)) * (1.0 - smoothstep(hTop * 0.85, hTop * 1.7, yb));

    float kb = H - knob.y;
    float dxk = pos.x - knob.x;
    float wcol = 44.0 + 0.32 * max(kb - yb, 0.0);
    float plume = exp(-dxk * dxk / (wcol * wcol)) * smoothstep(kb + 40.0, kb - 90.0, yb) * pull;
    float2 dk = pos - knob;
    float halo = exp(-dot(dk, dk) / (100.0 * 100.0)) * (0.3 + 0.7 * pull);

    float2 q = float2(pos.x / W * 1.3, yb / W * 1.0);
    float n1 = tideFbm(q * 1.2 + float2(flow * 0.05, -flow * 0.12));
    float n2 = tideFbm(q * 1.9 + float2(-flow * 0.06, -flow * 0.16) + n1);
    float n3 = tideFbm(q * 0.8 + float2(flow * 0.03, flow * 0.02) + n2 * 0.8);

    float I = (body + plume * 0.8 + halo * 0.65) * (0.6 + 0.62 * n2);

    half3 col = mix(cIndigo.rgb, cCobalt.rgb, half(smoothstep(0.30, 0.72, n1)));
    col = mix(col, cCyan.rgb, half(smoothstep(0.56, 0.86, n2) * 0.75));
    col = mix(col, cLavender.rgb, half(smoothstep(0.54, 0.84, n3) * 0.6));
    col = mix(col, cDeep.rgb, half((1.0 - smoothstep(0.15, 0.40, n3)) * 0.3));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float cx = W * (0.5 + 0.38 * sin(flow * (0.11 + 0.035 * fi) + fi * 2.3));
        float cy = hTop * (0.25 + 0.2 * fi) + 30.0 * sin(flow * 0.16 + fi * 1.3);
        float2 d = float2(pos.x - cx, yb - cy);
        float rr = W * (0.28 + 0.06 * fi);
        float g = exp(-dot(d, d) / (rr * rr)) * pools;
        half3 bc = i == 0 ? cCyan.rgb : (i == 1 ? cLavender.rgb : cCobalt.rgb);
        col = mix(col, min(bc * 1.2h, half3(1.0)), half(g * 0.6));
    }
    col = mix(col, cRim.rgb, half(min(1.0, exp(-yb / 26.0) * 0.7 + halo * 0.35)));

    float gap = part * (visHalf + 140.0);
    I *= smoothstep(gap - 140.0, gap, abs(pos.x - W * 0.5));
    I *= strength;

    float m = 0.0;
    if (motes > 0.0) {
        float colW = 34.0, cellH = 70.0;
        float cx = floor(pos.x / colW);
        float sp = 18.0 + tideHash(float2(cx, 3.1)) * 26.0;
        float yy = yb - flow * sp;
        float cy = floor(yy / cellH);
        float r1 = tideHash(float2(cx, cy)), r2 = tideHash(float2(cy, cx + 7.0)), r3 = tideHash(float2(cx + 3.0, cy - 5.0));
        if (r3 < 0.25) {
            float2 mp = float2((cx + 0.2 + r1 * 0.6) * colW, (cy + 0.15 + r2 * 0.7) * cellH);
            float dd = length(float2(pos.x, yy) - mp);
            float rad = 1.0 + r3 * 5.0;
            m = exp(-dd * dd / (rad * rad)) * (0.45 + 0.35 * sin(t * 1.6 + r1 * 30.0)) * motes * 0.6
              * clamp(I * 1.6, 0.0, 1.0);
        }
    }

    half3 rgb = col * half(min(I, 1.25)) + cRim.rgb * half(m);
    rgb += half3((tideHash(pos * 1.37 + fract(t * 7.1)) - 0.5) * (1.6 / 255.0));
    float alpha = clamp(I + m, 0.0, 1.0);
    return half4(clamp(rgb, half3(0.0), half3(1.0)), half(alpha));
}

// Distance along the rim from bottom centre (0) up either side to top centre (1).
inline float tideRimParam(float2 pos, float2 size, float r) {
    float hx = size.x * 0.5, hy = size.y * 0.5;
    r = min(r, min(hx, hy));
    float2 p = float2(abs(pos.x - hx), hy - pos.y);
    float2 d = p / max(length(p), 0.001);
    float tx = d.x > 0.00001 ? hx / d.x : 1e9;
    float ty = abs(d.y) > 0.00001 ? hy / abs(d.y) : 1e9;
    float2 q = d * min(tx, ty);
    float L1 = hx - r, L2 = r * 1.5707963, L3 = 2.0 * (hy - r);
    float total = 2.0 * L1 + 2.0 * L2 + L3;
    float cx = hx - r, cyB = -hy + r, cyT = hy - r;
    float l;
    if (q.x > cx && q.y < cyB)      l = L1 + (clamp(atan2(q.y - cyB, q.x - cx), -1.5707963, 0.0) + 1.5707963) * r;
    else if (q.x > cx && q.y > cyT) l = L1 + L2 + L3 + clamp(atan2(q.y - cyT, q.x - cx), 0.0, 1.5707963) * r;
    else if (q.y <= cyB)            l = q.x;
    else if (q.y >= cyT)            l = L1 + 2.0 * L2 + L3 + (cx - q.x);
    else                            l = L1 + L2 + (q.y - cyB);
    return l / total;
}

// Light climbing the screen's rim to `climb`, with a bright front and a comet that laps from the bottom up.
[[ stitchable ]] half4 brightTideBorder(float2 pos, half4 color, float2 size, float t, float corner,
                                        float climb, float width, float strength, float head,
                                        float comet, float cometSpeed,
                                        half4 c1, half4 c2, half4 c3, half4 core) {
    if (strength <= 0.001 && comet <= 0.001) { return half4(0.0); }
    float inside = -tideRoundBox(pos - size * 0.5, size * 0.5, corner);
    if (inside > width * 5.0) { return half4(0.0); }

    float s = tideRimParam(pos, size, corner);

    float lit = 1.0 - smoothstep(climb - 0.06, climb + 0.004, s);
    float front = exp(-pow((s - climb) / 0.022, 2.0)) * head;

    float ch = fract(t * cometSpeed) * 1.2 - 0.08;
    float behind = ch - s;
    float tail = behind > 0.0 ? exp(-behind / 0.09) * 0.7 * smoothstep(0.0, 0.03, behind) : 0.0;
    float headK = exp(-pow(behind / 0.018, 2.0)) * 1.8;
    float cm = (tail + headK) * comet;
    float cmBand = exp(-inside / 7.0) * 0.9 + exp(-inside / (width * 0.5)) * 0.3;

    float band = exp(-inside / width) * 0.92 + exp(-inside / (width * 0.18)) * 0.5;
    float k = s * 8.0 - t * 0.45;
    half3 col = mix(c3.rgb, c2.rgb, half(0.5 + 0.5 * sin(k)));
    col = mix(col, c1.rgb, half(smoothstep(0.62, 1.0, 0.5 + 0.5 * sin(k * 0.61 + 1.7)) * 0.6));
    float pool = 0.88 + 0.32 * (1.0 - smoothstep(0.0, 0.55, s));
    float breathe = 0.86 + 0.14 * sin(t * 1.25);

    float I = band * (lit * pool * breathe + front * 1.6) * strength + cmBand * cm;
    float edge = exp(-inside / 2.6) * (lit * strength + cm) * 0.55;
    half3 hot = mix(core.rgb, c2.rgb, 0.35h);
    half3 rgb = col * half(I) + hot * half((front * strength + headK * comet * 0.6) * exp(-inside / 3.0) + edge);
    I += edge;
    rgb += half3((tideHash(pos * 1.91 + fract(t * 5.3)) - 0.5) * (1.6 / 255.0));
    return half4(clamp(rgb, half3(0.0), half3(1.0)), half(clamp(I, 0.0, 1.0)));
}

// The rim light's falloff and colours, spilling outwards from a card that sits `reach` inside the layer's edge.
[[ stitchable ]] half4 brightTideCardGlow(float2 pos, half4 color, float2 size, float corner, float reach, float width,
                                          half4 c2, half4 c3, half4 core) {
    float outside = tideRoundBox(pos - size * 0.5, size * 0.5 - reach, corner);
    if (outside < -1.0) { return half4(0.0); }
    float d = max(outside, 0.0);

    float band = exp(-d / width) * 0.5 + exp(-d / (width * 0.18)) * 0.3;
    band *= 1.0 - smoothstep(reach * 0.6, reach, d);
    float edge = exp(-d / 1.2) * 0.3;

    // Weighted towards cyan the way the rim beam's second cyan pass leaves it.
    float k = (pos.x + pos.y) / 40.0;
    half3 col = mix(c3.rgb, c2.rgb, half(0.5 + 0.5 * sin(k)));
    col = mix(col, c2.rgb, half(0.3 + 0.3 * smoothstep(0.62, 1.0, 0.5 + 0.5 * sin(k * 0.61 + 1.7))));
    half3 hot = mix(core.rgb, c2.rgb, 0.35h);
    half3 rgb = col * half(band) + hot * half(edge);
    return half4(clamp(rgb, half3(0.0), half3(1.0)), half(clamp(band + edge, 0.0, 1.0)));
}

// The drawn player in front of the pretend camera: head, arms, fingers and legs are worked out for every point, from the joints that
// scr_mp_player gives. No models, no photos. One loop does everything (way, surface, shadow), so that browsers compile it quickly.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;        // aspect, seconds, zoom, the place (0 living room by day, 1 by night, 2 a plain wall)
uniform vec4 u_eye;         // the camera; w: brightness of the room
uniform vec4 u_aim;         // where it looks; w: 1 = the floor is seen
uniform vec4 u_talk;        // the mouth is open, the eye on the right of the picture is closed, brows up, the eye on the left is closed (0..1)
uniform vec4 u_more;        // a smile, a kiss, where the eyes look (x, y)
uniform vec4 u_head;        // the head: turned, nodded, tilted (radians)
uniform vec4 u_body[16];    // head, neck, chest, hips, right shoulder elbow wrist, left ..., right hip knee foot, left ...
uniform vec4 u_hand[42];    // two hands: 21 points, w = how thick
uniform vec4 u_ways[12];    // for each hand: where the five nails look, then the palm

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
mat2 turn(float a) { float c = cos(a); float s = sin(a); return mat2(c, -s, s, c); }
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.0) / max(length(p / (r * r)), 0.0001); }
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / max(dot(d, d), 0.00001), 0.0, 1.0); return length(q - d * h) - mix(r1, r2, h); }
float ring(vec3 p, float r, float w) { return length(vec2(length(p.xy) - r, p.z)) - w; }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float carve(float a, float b, float k) { return -soft(-a, b, k); }

vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }

vec3 head_of(vec3 p) {      // from the scene to the head, which turns around the neck
    vec3 q = p - u_body[0].xyz + vec3(0.0, 0.95, 0.0);
    q.xy = turn(u_head.z) * q.xy;
    q.yz = turn(u_head.y) * q.yz;
    q.xz = turn(u_head.x) * q.xz;
    return q - vec3(0.0, 0.95, 0.0);
}
// materials: 1 skin, 2 hair, 3 eye, 4 inside of the mouth, 5 teeth, 6 earring, 7 lashes, 8 brows, 9 hair band, 10 hoodie, 11 cuffs, 12 trousers, 13 shoes, 14 soles,
// 18 tongue, 19 nails
void face(vec3 q) {
    float o = u_talk.x;
    float s = u_more.x;
    vec3 e = vec3(abs(q.x), q.yz);
    float d = ball(q - vec3(0.0, 0.06, 0.0), vec3(0.80, 0.88, 0.80));
    d = soft(d, ball(q - vec3(0.0, -0.46 - 0.10 * o, 0.14), vec3(0.50, 0.40, 0.54)), 0.34);
    d = soft(d, ball(e - vec3(0.42, -0.26 + 0.05 * s, 0.42), vec3(0.24, 0.22, 0.26)), 0.22);      // cheeks
    d = soft(d, ball(q - vec3(0.0, -0.13, 0.83), vec3(0.098, 0.085, 0.115)), 0.10);                // nose
    d = soft(d, ball(q - vec3(0.0, 0.04, 0.76), vec3(0.055, 0.22, 0.07)), 0.12);
    d = soft(d, ball(e - vec3(0.82, -0.04, 0.0), vec3(0.10, 0.20, 0.15)), 0.05);                  // ears
    d = carve(d, ball(e - vec3(0.32, 0.11, 0.88), vec3(0.26, 0.22, 0.17)), 0.10);
    float w = 0.215 - 0.04 * o + 0.10 * s - 0.09 * u_more.y;
    vec3 mo = q - vec3(0.0, -0.47 - 0.05 * o + q.x * q.x * (0.2 + 1.8 * s) * (1.0 - 0.6 * o), 0.70);
    float hole = ball(mo, vec3(w, 0.014 + 0.17 * o + 0.045 * smoothstep(0.55, 1.0, s), 0.26));
    float lips = ball(mo - vec3(0.0, -0.005, -0.015), vec3(w + 0.045, 0.060 + 0.17 * o + 0.03 * smoothstep(0.55, 1.0, s), 0.175));
    float inner = d + 0.10;
    d = soft(d, lips, 0.06);
    d = carve(d, hole, 0.025);
    add(d, 1.0);
    if (q.z > 0.2) {
        add(max(inner, hole - 0.05), 4.0);
        add(max(box(mo - vec3(0.0, 0.045 + 0.11 * o, -0.01), vec3(w * 0.8, 0.055, 0.06), 0.03), hole - 0.015), 5.0);
        add(max(ball(mo - vec3(0.0, -0.13 * o - 0.05, -0.06), vec3(w * 0.7, 0.08, 0.16)), hole - 0.02), 18.0);
        vec3 c = e - vec3(0.315, 0.11, 0.555);
        add(length(c) - 0.225, 3.0);
        float shut = q.x > 0.0 ? u_talk.y : u_talk.w;
        float lid = mix(0.150, -0.170, shut);
        add(max(length(c) - 0.243, lid - c.y + 0.10 * c.z + 0.10 * c.x), 1.0);
        add(max(length(c) - 0.240, c.y + 0.160 - 0.05 * s), 1.0);
        add(max(abs(length(c) - 0.250) - 0.018, abs(c.y - lid - 0.10 * c.z - 0.10 * c.x + 0.004) - 0.015), 7.0);
        float b = 0.17 * u_talk.z;
        add(soft(cone(e, vec3(0.17, 0.455 + b, 0.77), vec3(0.36, 0.480 + b, 0.695), 0.034, 0.036), cone(e, vec3(0.36, 0.480 + b, 0.695), vec3(0.56, 0.375 + b * 0.7, 0.55), 0.036, 0.016), 0.02), 8.0);
    }
}
void head(vec3 q) {
    face(q);
    // hair: a cap with a fringe to one side, locks in front of the ears, a bun with a band
    float n = 0.016 * sin(q.x * 19.0 + 4.0 * q.y) + 0.010 * sin(q.z * 27.0 + q.x * 11.0 + q.y * 5.0);
    float d = ball(q - vec3(0.0, 0.17, -0.10), vec3(0.90, 0.92, 0.90)) + n;
    float line = 0.60 - 0.42 * abs(q.x + 0.20) + 0.05 * sin(q.x * 9.0);
    d = max(d, dot(q - vec3(0.0, line, 0.50), vec3(0.0, -0.72, 0.69)));
    d = soft(d, cone(q, vec3(-0.18, 0.86, 0.42), vec3(0.46, 0.60, 0.66), 0.17, 0.10) + n, 0.10);
    d = soft(d, cone(q, vec3(0.46, 0.60, 0.66), vec3(0.78, 0.20, 0.34), 0.10, 0.05) + n, 0.06);
    d = soft(d, cone(q, vec3(-0.22, 0.86, 0.42), vec3(-0.68, 0.48, 0.46), 0.16, 0.06) + n, 0.10);
    vec3 e = vec3(abs(q.x), q.yz);
    d = soft(d, cone(e, vec3(0.80, 0.25, 0.22), vec3(0.79, -0.42, 0.20), 0.085, 0.012) + n * 0.5, 0.05);
    add(d * 0.85, 2.0);
    vec3 b = q - vec3(0.0, 1.22, -0.22);
    b.xy = turn(0.5) * b.xy;
    add((ball(b, vec3(0.40, 0.36, 0.38)) + 0.022 * sin(atan(b.x, b.z) * 6.0 + b.y * 12.0)) * 0.8, 2.0);
    add(ring((q - vec3(0.0, 0.98, -0.20)).xzy, 0.25, 0.065), 9.0);
    add(length(e - vec3(0.86, -0.28, 0.04)) - 0.050, 6.0);
}
void hands(vec3 p) {
    for (int h = 0; h < 2; h++) {
        vec3 wr = u_hand[h * 21].xyz;
        vec3 mid = mix(wr, u_hand[h * 21 + 9].xyz, 1.05);
        float big = u_hand[h * 21].w / 0.19;
        float far = length(p - mid) - 1.28 * big;
        if (far > 0.25) { add(far, 1.0); continue; }
        vec3 palm = u_ways[h * 6 + 5].xyz;
        vec3 m2 = u_hand[h * 21 + 9].xyz;
        vec3 i2 = u_hand[h * 21 + 5].xyz;
        vec3 l2 = u_hand[h * 21 + 17].xyz;
        // the palm
        float d = cone(p, wr, mix(i2, m2, 0.25) - palm * 0.02 * big, 0.17 * big, 0.135 * big);
        d = soft(d, cone(p, wr, mix(m2, l2, 0.33), 0.17 * big, 0.135 * big), 0.10 * big);
        d = soft(d, cone(p, wr, mix(m2, l2, 0.72), 0.17 * big, 0.128 * big), 0.10 * big);
        d = soft(d, cone(p, wr, l2, 0.17 * big, 0.105 * big), 0.08 * big);
        d = soft(d, cone(p, mix(wr, l2, 0.25) + palm * 0.05 * big, mix(wr, l2, 0.75) + palm * 0.04 * big, 0.155 * big, 0.120 * big), 0.10 * big);     // the edge of the hand
        vec3 t1 = u_hand[h * 21 + 1].xyz;
        vec3 t2 = u_hand[h * 21 + 2].xyz;
        d = soft(d, cone(p, mix(wr, t1, 0.8) + palm * 0.03 * big, mix(t1, t2, 0.75), 0.185 * big, 0.150 * big), 0.16 * big);                       // the ball of the thumb
        float all = d;
        float nail = 9.0;
        for (int f = 0; f < 5; f++) {
            float c = 9.0;
            for (int k = 0; k < 3; k++) {
                vec4 a = u_hand[h * 21 + f * 4 + k + 1];
                vec4 b = u_hand[h * 21 + f * 4 + k + 2];
                c = min(c, cone(p, a.xyz, b.xyz, a.w, b.w));
                if (k == 2) {
                    vec3 back = u_ways[h * 6 + f].xyz;
                    vec3 along = normalize(b.xyz - a.xyz);
                    vec3 q = p - b.xyz - back * b.w * 0.62 + along * b.w * 0.10;
                    vec3 side = cross(back, along);
                    nail = min(nail, ball(vec3(dot(q, side), dot(q, along), dot(q, back)), vec3(0.72, 1.02, 0.46) * b.w));
                }
            }
            all = min(all, soft(c, d, (f == 0 ? 0.13 : 0.09) * big));
        }
        add(all, 1.0);
        add(nail, 19.0);
    }
}
void clothes(vec3 p) {
    vec3 ne = u_body[1].xyz;
    vec3 ch = u_body[2].xyz;
    vec3 hi = u_body[3].xyz;
    add(cone(p, ne - vec3(0.0, 0.25, 0.0), mix(ne, u_body[0].xyz, 0.55), 0.33, 0.30), 1.0);
    // the hoodie: chest, belly, hood behind the neck, pocket
    float fold = 0.014 * sin(p.y * 7.0 + 2.0 * sin(p.x * 3.0)) * smoothstep(0.0, 1.5, ch.y - p.y);
    float d = cone(p, mix(ch, ne, 0.35), mix(hi, ch, 0.15), 0.84, 0.96);
    d = soft(d, ball(p - mix(ch, ne, 0.15), vec3(1.10, 0.95, 0.70)), 0.5);
    d = carve(d, 0.72 - abs(p.z - ch.z), 0.30);
    d = soft(d, cone(p, u_body[4].xyz, u_body[7].xyz, 0.42, 0.42), 0.35);
    d = soft(d, ring((p - ne - vec3(0.0, 0.02, -0.12)).xzy, 0.46, 0.17), 0.14);
    vec3 b = p - mix(hi, ch, 0.35);
    d = soft(d, box(b - vec3(0.0, 0.0, 0.84), vec3(0.58, 0.34, 0.10), 0.09), 0.06);
    d = max(d, mix(hi.y, ch.y, 0.0) - 0.12 - p.y);
    add(d * 0.9 + fold, 10.0);
    vec3 s = vec3(abs(p.x - ne.x), p.y, p.z) - vec3(0.20, ne.y - 0.22, ch.z + 0.66);
    add(cone(s, vec3(0.0), vec3(0.02, -0.62, 0.10), 0.030, 0.030), 15.0);
    add(cone(s, vec3(0.02, -0.62, 0.10), vec3(0.02, -0.74, 0.10), 0.042, 0.042), 15.0);
    for (int k = 0; k < 2; k++) {
        vec3 a = u_body[k * 3 + 4].xyz;
        vec3 e = u_body[k * 3 + 5].xyz;
        vec3 w = u_body[k * 3 + 6].xyz;
        vec3 n = normalize(w - e);
        vec3 end = w - n * 0.42;
        float h = dot(p - e, n);
        d = soft(cone(p, a, e, 0.42, 0.34), cone(p, e, end, 0.34, 0.30), 0.08);
        d += 0.016 * sin(h * 17.0 + 2.0 * sin(p.x * 5.0 + p.y * 4.0)) * smoothstep(0.5, 0.0, abs(h - 0.1));
        add(d * 0.92, 10.0);
        add(cone(p, end - n * 0.06, end + n * 0.10, 0.275, 0.265), 11.0);
        add(cone(p, end, w, 0.20, 0.175), 1.0);
        // trousers and shoes
        a = u_body[k * 3 + 10].xyz;
        e = u_body[k * 3 + 11].xyz;
        w = u_body[k * 3 + 12].xyz;
        d = soft(cone(p, a, e, 0.56, 0.42), cone(p, e, w + vec3(0.0, 0.15, 0.0), 0.42, 0.33), 0.08);
        d = soft(d, cone(p, hi - vec3(0.3, 0.1, 0.0), hi + vec3(0.3, -0.1, 0.0), 0.60, 0.60), 0.2);
        add(d, 12.0);
        vec3 f = p - w - vec3(0.0, -0.28, 0.28);
        d = ball(f, vec3(0.34, 0.33, 0.66));
        d = max(d, -f.y - 0.16);
        add(d, 13.0);
        add(box(f + vec3(0.0, 0.19, 0.0), vec3(0.33, 0.07, 0.64), 0.06), 14.0);
    }
}
vec2 map(vec3 p) {
    best = vec2(20.0, 0.0);
    float far = length(p - u_body[0].xyz - vec3(0.0, 0.25, 0.0)) - 1.45;
    if (far > 0.3) add(far, 1.0);
    else head(head_of(p));
    hands(p);
    clothes(p);
    return best;
}
float glowing(vec2 s, vec2 c, float r, float w) { return smoothstep(r + w, r - w, length(s - c)); }
float pane(vec2 s, vec2 c, vec2 h, float w) { vec2 q = abs(s - c) - h; return smoothstep(w, -w, max(q.x, q.y)); }
// the room behind her, out of focus. s: -1..1 across the height
vec3 room(vec2 s) {
    float night = u_view.w > 0.5 && u_view.w < 1.5 ? 1.0 : 0.0;
    vec3 wall = mix(vec3(0.60, 0.47, 0.36), vec3(0.72, 0.60, 0.46), smoothstep(-1.0, 1.0, s.y - 0.3 * s.x));
    if (u_view.w > 1.5) return mix(vec3(0.20, 0.42, 0.48), vec3(0.42, 0.66, 0.66), smoothstep(1.9, 0.0, length(s - vec2(-0.3, 0.3)))) * 0.62;
    vec3 c = wall * 0.55;
    c = mix(c, vec3(0.30, 0.17, 0.09), smoothstep(-0.62, -0.74, s.y));
    // a window with a garden
    float win = pane(s, vec2(-1.18, 0.42), vec2(0.42, 0.52), 0.035);
    vec3 out_ = mix(vec3(0.20, 0.42, 0.12), vec3(0.75, 0.95, 1.15), smoothstep(0.02, 0.35, s.y + 0.06 * sin(s.x * 9.0)));
    c = mix(c, vec3(0.80, 0.76, 0.68) * 0.9, pane(s, vec2(-1.18, 0.42), vec2(0.48, 0.58), 0.035));
    c = mix(c, out_ * 1.25, win);
    c = mix(c, vec3(0.80, 0.76, 0.68) * 0.9, win * max(smoothstep(0.045, 0.015, abs(s.x + 1.18)), smoothstep(0.045, 0.015, abs(s.y - 0.47))));
    // a shelf with books, a plant, a lamp
    c = mix(c, vec3(0.36, 0.19, 0.09), pane(s, vec2(1.02, 0.20), vec2(0.44, 0.022), 0.02));
    for (int i = 0; i < 7; i++) {
        float k = float(i);
        float h = 0.12 + 0.05 * hash(vec2(k, 3.0));
        vec3 b = 0.5 + 0.5 * cos(vec3(0.3, 2.0, 4.0) + hash(vec2(k, 7.0)) * 6.28);
        c = mix(c, b * vec3(0.75, 0.45, 0.35) + 0.04, pane(s, vec2(0.68 + 0.075 * k, 0.225 + h), vec2(0.032, h), 0.014));
    }
    c = mix(c, vec3(0.62, 0.28, 0.16), pane(s, vec2(1.36, 0.31), vec2(0.07, 0.085), 0.02));
    for (int i = 0; i < 6; i++) {
        float a = -1.15 + 0.46 * float(i);
        vec2 q = turn(a) * (s - vec2(1.36, 0.38));
        c = mix(c, vec3(0.10, 0.34, 0.12) * (0.8 + 0.1 * float(i)), smoothstep(0.02, -0.02, length((q - vec2(0.0, 0.17)) * vec2(3.2, 1.0)) - 0.17));
    }
    c = mix(c, vec3(0.50, 0.42, 0.20), pane(s, vec2(0.42, 0.66), vec2(0.17, 0.13), 0.02));          // a picture on the wall
    c = mix(c, vec3(0.16, 0.46, 0.50), pane(s, vec2(0.42, 0.66), vec2(0.135, 0.095), 0.02));
    c = mix(c, vec3(0.95, 0.60, 0.25), glowing(s, vec2(0.45, 0.68), 0.045, 0.02) );
    vec2 so = s - vec2(0.9, -0.80);                                                                    // a sofa
    c = mix(c, vec3(0.10, 0.34, 0.36) * (0.9 + 0.3 * s.y), smoothstep(0.03, -0.03, max(abs(so.x) - 0.95 + 0.25 * so.y * so.y, so.y - 0.42)));
    if (night > 0.5) {
        c *= vec3(0.16, 0.19, 0.34);
        c = mix(c, vec3(0.05, 0.08, 0.20), win * 0.8);
        c += vec3(1.0, 0.45, 0.12) * 0.50 * exp(-3.2 * length(s - vec2(1.46, 0.95)));
    }
    return c;
}
vec3 shade(vec3 p, vec3 rd, float id, vec3 n, float sh, float dark) {
    vec3 col = vec3(0.5);
    float shine = 0.25;
    float hard = 24.0;
    float thin = 0.0;
    vec3 q = head_of(p);
    vec3 e = vec3(abs(q.x), q.yz);
    if (id < 1.5) {
        col = vec3(0.82, 0.455, 0.30);
        if (length(q) < 1.3) {
            col = mix(col, vec3(0.95, 0.34, 0.27), 0.50 * smoothstep(0.34, 0.05, length(e - vec3(0.50, -0.20, 0.58))));
            col = mix(col, vec3(0.95, 0.38, 0.30), 0.35 * smoothstep(0.16, 0.02, length(q - vec3(0.0, -0.12, 0.94))));
            vec2 f = q.xy * 15.0;
            float k = hash(floor(f));
            col *= 1.0 - 0.28 * step(0.60, k) * smoothstep(0.20, 0.10, length(fract(f) - 0.3 - 0.4 * vec2(k, fract(k * 31.0)))) * smoothstep(0.24, 0.05, abs(length(e - vec3(0.28, -0.14, 0.75)) - 0.06)) * step(0.3, q.z);
            vec3 mo = q - vec3(0.0, -0.475 - 0.05 * u_talk.x + q.x * q.x * (0.2 + 1.8 * u_more.x) * (1.0 - 0.6 * u_talk.x), 0.70);
            col = mix(col, vec3(0.78, 0.20, 0.20), 0.85 * smoothstep(0.02, -0.01, ball(mo, vec3(0.262 + 0.10 * u_more.x - 0.09 * u_more.y - 0.04 * u_talk.x, 0.056 + 0.17 * u_talk.x + 0.03 * smoothstep(0.55, 1.0, u_more.x), 0.5))) * step(0.4, q.z));
        } else {
            // fingers: redder at the tips and joints, fine lines where they bend
            for (int i = 0; i < 42; i++) {
                float r = length(p - u_hand[i].xyz) / max(u_hand[i].w, 0.01);
                col = mix(col, vec3(0.95, 0.36, 0.28), 0.34 * smoothstep(2.1, 0.9, r));
            }
        }
        thin = 0.38;
        shine = 0.38;
    }
    else if (id < 2.5) {
        float w = sin(q.x * 46.0 + 9.0 * q.y + 5.0 * sin(q.z * 7.0));
        col = mix(vec3(0.20, 0.060, 0.022), vec3(0.42, 0.135, 0.045), 0.5 + 0.5 * w * 0.7);
        shine = 0.9;
        hard = 18.0;
    }
    else if (id < 3.5) {
        col = vec3(0.90, 0.90, 0.92);
        shine = 1.6;
        hard = 110.0;
        vec3 c = vec3(q.x > 0.0 ? q.x - 0.315 : q.x + 0.315, q.y - 0.11, q.z - 0.555);
        vec3 look = normalize(vec3(-u_head.x * 0.7 + u_more.z, u_head.y * 0.5 - 0.02 + u_more.w, 1.0));
        float a = dot(normalize(c), look);
        col *= 0.72 + 0.28 * smoothstep(0.12, 0.02, c.y);
        if (a > 0.835) col = mix(vec3(0.02, 0.10, 0.07), vec3(0.10, 0.52, 0.30), smoothstep(0.84, 0.90, a)) * (0.75 + 0.7 * smoothstep(0.03, -0.10, c.y)) + vec3(0.25, 0.22, 0.02) * smoothstep(0.91, 0.95, a);
        if (a > 0.945) col = vec3(0.004);
    }
    else if (id < 4.5) { col = vec3(0.20, 0.02, 0.03); shine = 0.5; }
    else if (id < 5.5) { col = vec3(0.95, 0.93, 0.88); shine = 0.9; hard = 60.0; }
    else if (id < 6.5) { col = vec3(0.90, 0.60, 0.15); shine = 1.4; hard = 60.0; }
    else if (id < 7.5) { col = vec3(0.02, 0.008, 0.006); }
    else if (id < 8.5) { col = vec3(0.17, 0.050, 0.020); }
    else if (id < 9.5) { col = vec3(0.10, 0.52, 0.55); }
    else if (id < 11.5) {
        vec3 k = p * (id > 10.5 ? 1.0 : 3.0);
        col = vec3(0.92, 0.38, 0.055);
        if (id > 10.5) col *= 0.88;
        col *= 0.93 + 0.12 * noise(k.xy * 9.0 + k.z * 4.0);
        thin = 0.12;
    }
    else if (id < 12.5) { col = vec3(0.10, 0.17, 0.33) * (0.85 + 0.25 * noise(p.xy * 30.0)); }
    else if (id < 13.5) { col = vec3(0.10, 0.52, 0.55); shine = 0.5; }
    else if (id < 14.5) { col = vec3(0.90, 0.88, 0.82); }
    else if (id < 15.5) { col = vec3(0.92, 0.90, 0.84); }
    else if (id < 18.5) { col = vec3(0.85, 0.22, 0.28); shine = 0.8; }
    else { col = vec3(0.95, 0.56, 0.46); shine = 1.0; hard = 60.0; }

    bool night = u_view.w > 0.5 && u_view.w < 1.5;
    vec3 lc = night ? vec3(0.55, 0.72, 1.25) * 0.95 : vec3(1.0, 0.94, 0.84) * 2.6;      // the window
    vec3 rc = night ? vec3(1.0, 0.50, 0.18) * 1.5 : vec3(1.0, 0.72, 0.42) * 1.0;        // the lamp, from behind
    vec3 fc = night ? vec3(0.20, 0.20, 0.30) : vec3(0.44, 0.41, 0.40);
    vec3 l = normalize(vec3(-0.66, 0.62, 0.70));
    float nl = dot(n, l);
    vec3 lit = vec3(max(nl, 0.0));
    if (thin > 0.3) lit = clamp(vec3((nl + 0.34) / 1.34, (nl + 0.13) / 1.13, (nl + 0.08) / 1.08), 0.0, 1.0);       // light goes through skin
    vec3 light = lc * lit * mix(vec3(0.13, 0.08, 0.07), vec3(1.0), sh);
    light += fc * (0.85 + 0.5 * n.y) * dark;
    light += fc * 0.8 * max(dot(n, normalize(vec3(0.6, -0.1, 0.9))), 0.0) * dark;
    float f = 1.0 - max(dot(n, -rd), 0.0);
    float edge = pow(f, 2.5) * (max(dot(n, normalize(vec3(0.80, 0.25, -0.55))), 0.0) + 0.5 * max(dot(n, normalize(vec3(-0.80, 0.30, -0.60))), 0.0));
    vec3 gloss = lc * pow(max(dot(n, normalize(l - rd)), 0.0), hard) * sh;
    vec3 m = reflect(rd, n);
    vec3 about = mix(fc * 0.5, lc * 0.34, smoothstep(-0.2, 0.9, m.y));
    vec3 o = col * light + about * (0.03 + 0.20 * pow(f, 4.0)) * shine * dark + gloss * shine * 0.33 + rc * edge * (0.7 + thin) * mix(col, vec3(1.0), 0.35);
    if (id > 2.5 && id < 3.5) o += vec3(1.3) * smoothstep(0.992, 0.997, dot(normalize(q - vec3(q.x > 0.0 ? 0.315 : -0.315, 0.11, 0.555)), normalize(vec3(-0.30, 0.34, 0.90))));
    return o;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 ro = u_eye.xyz;
    vec3 w = normalize(u_aim.xyz - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    vec3 rd = normalize(w * u_view.z + u * s.x + v * s.y);
    vec3 col = room(s) * u_eye.w;
    float fl = (-10.24 - ro.y) / min(rd.y, -0.0001);
    vec3 g = ro + rd * fl;
    if (u_aim.w > 0.5) {
        vec3 k = ro + rd * ((-3.6 - ro.z) / rd.z);      // the wall stands 3.6 behind her
        float night = u_view.w > 0.5 && u_view.w < 1.5 ? 0.3 : 1.0;
        if (g.z > -3.6 && rd.y < 0.0) {
            float b = floor(g.x * 0.9 + 40.0);
            float v_ = noise(vec2(g.x * 9.0 + b * 3.0, g.z * 0.8 + b * 5.0));
            col = mix(vec3(0.30, 0.155, 0.075), vec3(0.44, 0.25, 0.125), v_) * (0.82 + 0.30 * hash(vec2(b, floor(g.z * 0.16 + hash(vec2(b, 1.0)) * 3.0))));
            col *= 1.0 - 0.4 * smoothstep(0.47, 0.5, abs(fract(g.x * 0.9 + 40.0) - 0.5));
            col *= 0.72 + 0.28 * smoothstep(-3.6, -1.5, g.z);
            float r = length(g.xz * vec2(0.42, 0.75) - vec2(0.0, 0.2));         // a round carpet
            vec3 rug = mix(vec3(0.10, 0.34, 0.36), vec3(0.78, 0.66, 0.48), step(0.5, fract(r * 2.6)));
            col = mix(col, rug * 0.75, smoothstep(1.56, 1.52, r));
            vec2 f1 = (g.xz - u_body[12].xz - vec2(0.15, 0.1)) * vec2(1.3, 0.8);
            vec2 f2 = (g.xz - u_body[15].xz - vec2(0.15, 0.1)) * vec2(1.3, 0.8);
            col *= 1.0 - 0.62 * exp(-dot(f1, f1) * 2.2) * smoothstep(2.0, 0.0, u_body[12].y + 9.9);
            col *= 1.0 - 0.62 * exp(-dot(f2, f2) * 2.2) * smoothstep(2.0, 0.0, u_body[15].y + 9.9);
            vec2 f3 = (g.xz - u_body[3].xz - vec2(1.3, -0.9)) * vec2(0.45, 0.40);
            col *= 1.0 - 0.40 * exp(-dot(f3, f3) * 2.0);
            col *= u_eye.w * night * 1.15;
        }
        else col *= 1.0 - 0.45 * smoothstep(-8.0, -10.2, k.y);
    }
    vec3 l = normalize(vec3(-0.66, 0.62, 0.70));
    float t = max(length(ro) - 5.5, 0.6);
    float job = 0.0;
    float id = 0.0;
    float sh = 1.0;
    float dark = 1.0;
    float st = 0.06;
    vec3 p = ro;
    vec3 n = vec3(0.0);
    vec3 q = ro + rd * t;
    for (int i = 0; i < 150; i++) {
        vec2 h = map(q);
        if (job < 0.5) {
            if (h.x < 0.0009 * t) { id = h.y; p = q; job = 1.0; q = p + vec3(1.0, -1.0, -1.0) * 0.004; }
            else {
                t += h.x * 0.9;
                if (t > length(ro) + 4.0 || i > 110) break;
                q = ro + rd * t;
            }
        }
        else if (job < 4.5) {
            vec3 e = job < 1.5 ? vec3(1.0, -1.0, -1.0) : (job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
            n += e * h.x;
            job += 1.0;
            if (job < 2.5) q = p + vec3(-1.0, -1.0, 1.0) * 0.004;
            else if (job < 3.5) q = p + vec3(-1.0, 1.0, -1.0) * 0.004;
            else if (job < 4.5) q = p + vec3(1.0) * 0.004;
            else { n = normalize(n); q = p + n * 0.16; }
        }
        else if (job < 5.5) { dark = clamp(h.x / 0.16, 0.0, 1.0) * 0.62 + 0.38; job = 6.0; q = p + n * 0.02 + l * st; }
        else {
            sh = min(sh, 9.0 * h.x / st);
            st += clamp(h.x, 0.05, 0.35);
            if (sh < 0.02 || st > 3.5) break;
            q = p + n * 0.02 + l * st;
        }
    }
    if (id > 0.5) col = shade(p, rd, id, n, clamp(sh, 0.0, 1.0), dark);
    col *= 1.06;
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.32);
    col = pow(max(col, 0.0), vec3(0.50));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.40);
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}

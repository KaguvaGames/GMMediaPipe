// Two pictures of the page "Be the dragon", worked out for every point: the actor that the pretend camera sees, and the dragon that copies
// what GMMediaPipe finds in that picture. No models, no photos.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;    // aspect, seconds, who (0 the actor, 1 the dragon), how near
uniform vec4 u_talk;    // the mouth is open, the eye on the right of the picture is closed, brows up, the eye on the left is closed (0..1)
uniform vec4 u_more;    // a smile, a kiss, fire (0..1), wings
uniform vec4 u_head;    // the head: turned, nodded, tilted (radians), how high it is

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
float rod(vec3 p, vec3 a, vec3 b, float r) { vec3 q = p - a; vec3 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
float horn(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return (length(q - d * h) - mix(r1, r2, h)) * 0.9; }
float can(vec3 p, float r, float h) { vec2 d = vec2(length(p.xz) - r, abs(p.y) - h); return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)); }
float ring(vec3 p, float r, float w) { return length(vec2(length(p.xy) - r, p.z)) - w; }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float carve(float a, float b, float k) { return -soft(-a, b, k); }

vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }

vec3 head_of(vec3 p) {      // from the scene to the head
    p.y -= u_head.w;
    vec3 q = p - vec3(0.0, -0.95, 0.0);
    q.xy = turn(u_head.z) * q.xy;
    q.yz = turn(u_head.y) * q.yz;
    q.xz = turn(u_head.x) * q.xz;
    return q + vec3(0.0, -0.95, 0.0);
}

// materials: 1 skin, 2 hair, 3 white of the eye, 4 inside of a mouth, 5 teeth, 6 dark, 10 shirt, 18 tongue; the dragon: 30 scales, 31 horn, 32 eye, 33 fins,
// 34 belly, 35 wings, 36 lid
void face(vec3 q, float hair) {
    float o = u_talk.x;
    float d = ball(q, vec3(0.78, 0.94, 0.80));
    d = soft(d, ball(q - vec3(0.0, -0.46 - 0.12 * o, 0.12), vec3(0.54, 0.42, 0.54)), 0.30);
    d = soft(d, ball(q - vec3(0.0, -0.10, 0.80), vec3(0.13, 0.15, 0.17)), 0.12);
    d = soft(d, ball(q - vec3(0.0, 0.02, 0.76), vec3(0.07, 0.24, 0.09)), 0.10);
    vec3 e = vec3(abs(q.x), q.yz);
    d = soft(d, ball(e - vec3(0.80, -0.02, 0.02), vec3(0.11, 0.20, 0.14)), 0.06);
    d = carve(d, ball(e - vec3(0.29, 0.15, 0.86), vec3(0.21, 0.17, 0.16)), 0.10);
    float w = 0.25 - 0.05 * o + 0.09 * u_more.x - 0.09 * u_more.y;
    vec3 mo = q - vec3(0.0, -0.49 - 0.06 * o + q.x * q.x * (0.3 + 2.0 * u_more.x) * (1.0 - 0.6 * o), 0.72);
    float hole = ball(mo, vec3(w, 0.022 + 0.17 * o, 0.26));
    float lips = ball(mo - vec3(0.0, 0.0, -0.02), vec3(w + 0.055, 0.075 + 0.17 * o, 0.18));
    float inner = d + 0.10;
    d = soft(d, lips, 0.07);
    d = carve(d, hole, 0.03);
    add(d, 1.0);
    if (q.z > 0.2) {
        add(max(inner, hole - 0.05), 4.0);
        add(max(box(mo - vec3(0.0, 0.03 + 0.12 * o, -0.02), vec3(w * 0.8, 0.045, 0.06), 0.03), hole - 0.02), 5.0);
        add(max(ball(mo - vec3(0.0, -0.13 * o - 0.05, -0.06), vec3(w * 0.7, 0.08, 0.16)), hole - 0.02), 18.0);
        // eyes with lids
        vec3 c = e - vec3(0.285, 0.15, 0.60);
        add(length(c) - 0.165, 3.0);
        float lid = mix(0.10, -0.17, q.x > 0.0 ? u_talk.y : u_talk.w);
        add(max(length(c) - 0.185, lid - c.y + 0.10 * c.z), 1.0);
        add(max(length(c) - 0.182, c.y + 0.115), 1.0);
        float shut = q.x > 0.0 ? u_talk.y : u_talk.w;
        add(max(abs(length(c) - 0.185) - 0.012, abs(c.y - mix(0.10, -0.095, shut) - 0.10 * c.z - 0.6 * c.x * c.x * shut) - 0.014), 6.5);     // lashes
        float b = 0.20 * u_talk.z;
        add(rod(e, vec3(0.12, 0.315 + b, 0.84), vec3(0.46, 0.335 + b * 0.7, 0.68), 0.034), 2.0);
    }
}
void actor(vec3 p, vec3 q) {
    face(q, 1.0);
    // hair with a parting and a bun, glasses would hide the eyes
    float n = 0.02 * sin(q.x * 17.0 + 3.0 * q.y) + 0.012 * sin(q.z * 23.0 + q.x * 9.0);
    float d = ball(q - vec3(0.0, 0.18, -0.12), vec3(0.87, 0.92, 0.88)) + n;
    d = max(d, dot(q - vec3(0.0, 0.62 - 0.35 * abs(q.x + 0.12), 0.50), vec3(0.0, -0.66, 0.75)));
    d = soft(d, ball(q - vec3(0.0, 1.16, -0.25), vec3(0.36, 0.34, 0.36)) + n, 0.10);
    add(d * 0.85, 2.0);
    add(length(vec3(abs(q.x) - 0.86, q.y + 0.24, q.z - 0.06)) - 0.055, 6.0);
    add(rod(p, vec3(0.0, -1.3, -0.05), vec3(0.0, -0.7, 0.0), 0.31), 1.0);
    d = ball(p - vec3(0.0, -2.05, -0.1), vec3(1.25, 0.85, 0.62));
    add(soft(d, ring((p - vec3(0.0, -1.34, 0.02)).xzy, 0.38, 0.13), 0.12), 10.0);
}
void dragon(vec3 p, vec3 q) {
    float o = u_talk.x;
    float smile = u_more.x;
    vec3 e = vec3(abs(q.x), q.yz);
    // skull, cheeks, the upper half of the snout
    float d = ball(q - vec3(0.0, 0.15, -0.15), vec3(0.84, 0.76, 0.80));
    d = soft(d, ball(e - vec3(0.58, -0.24 + 0.07 * smile, 0.12), vec3(0.32, 0.30, 0.42)), 0.22);
    d = soft(d, ball(q - vec3(0.0, -0.16, 0.66), vec3(0.54 + 0.05 * smile, 0.27, 0.68)), 0.26);
    d = soft(d, ball(e - vec3(0.21, -0.02, 1.16), vec3(0.18, 0.16, 0.18)), 0.10);
    d = carve(d, ball(e - vec3(0.23, 0.02, 1.34), vec3(0.075, 0.05, 0.09)), 0.04);
    float b = 0.17 * u_talk.z;
    d = soft(d, rod(e, vec3(0.16, 0.45 + b * 0.8, 0.56), vec3(0.62, 0.55 + b, 0.30), 0.12), 0.10);
    d = carve(d, ball(e - vec3(0.40, 0.21, 0.70), vec3(0.25, 0.22, 0.20)), 0.08);
    // the line of the mouth goes up at its ends for a smile
    float line = rod(e, vec3(0.44, -0.33, 0.80), vec3(0.74, -0.30 + 0.24 * smile, 0.28), 0.028);
    d = carve(d, line, 0.03);
    add(d, 30.0);
    // the lower jaw turns down
    vec3 j = q - vec3(0.0, -0.32, 0.0);
    j.yz = turn(0.62 * o) * j.yz;
    d = ball(j - vec3(0.0, -0.13, 0.52), vec3(0.47 + 0.04 * smile, 0.19, 0.70));
    d = max(d, j.y - 0.02);
    d = soft(d, horn(j, vec3(0.0, -0.22, 0.95), vec3(0.0, -0.52, 1.10), 0.09, 0.015), 0.10);
    add(d, 34.0);
    add(max(ball(j - vec3(0.0, 0.0, 0.50), vec3(0.24, 0.07, 0.52)), 0.02 - o), 18.0);
    add(ball(q - vec3(0.0, -0.36, 0.05), vec3(0.42, 0.10 + 0.22 * o, 0.42)), 4.0);
    vec3 f = vec3(abs(j.x), j.yz);
    add(horn(f, vec3(0.20, -0.02, 1.04), vec3(0.21, 0.13, 1.06), 0.05, 0.008), 5.0);
    add(horn(f, vec3(0.34, -0.02, 0.84), vec3(0.35, 0.11, 0.85), 0.045, 0.008), 5.0);
    add(horn(e, vec3(0.30, -0.30, 1.08), vec3(0.31, -0.53, 1.10), 0.065, 0.008), 5.0);
    add(horn(e, vec3(0.42, -0.31, 0.86), vec3(0.43, -0.47, 0.87), 0.05, 0.008), 5.0);
    add(horn(e, vec3(0.13, -0.33, 1.22), vec3(0.13, -0.44, 1.23), 0.04, 0.006), 5.0);
    // eyes and lids
    vec3 c = e - vec3(0.40, 0.21, 0.50);
    add(length(c) - 0.225, 32.0);
    float shut = q.x > 0.0 ? u_talk.y : u_talk.w;
    add(max(length(c) - 0.245, mix(0.13, -0.24, shut) - c.y + 0.10 * c.z - 0.25 * c.x * (1.0 - shut)), 36.0);
    add(max(length(c) - 0.242, c.y + 0.155 - 0.07 * smile), 36.0);
    // horns, a comb of spikes, fins for ears
    add(horn(e, vec3(0.40, 0.70, -0.25), vec3(0.78, 1.20, -0.50), 0.17, 0.11), 31.0);
    add(horn(e, vec3(0.78, 1.20, -0.50), vec3(0.74, 1.66, -0.30), 0.11, 0.015), 31.0);
    add(horn(q, vec3(0.0, 0.80, 0.18), vec3(0.0, 1.10, 0.06), 0.12, 0.015), 31.0);
    add(horn(q, vec3(0.0, 0.86, -0.20), vec3(0.0, 1.28, -0.40), 0.14, 0.015), 31.0);
    f = e - vec3(0.72, 0.08, -0.22);
    f.xy = turn(0.25 * u_talk.z - 0.12) * f.xy;
    float a = atan(f.y, f.x);
    d = max(length(f.xy * vec2(1.0, 1.5)) - 0.70 - 0.07 * abs(cos(a * 5.0)), abs(f.z + 0.25 * f.x) - 0.025);
    add(max(d, -f.x) * 0.6, 33.0);
    // neck, chest, shoulders
    d = rod(p, vec3(0.0, -2.6, -0.45), vec3(0.0, -0.55, -0.25), 0.50);
    d = soft(d, ball(p - vec3(0.0, -2.35, -0.45), vec3(1.25, 0.90, 0.75)), 0.35);
    add(d, 30.0);
    d = max(ball(p - vec3(0.0, -1.75, -0.26), vec3(0.40, 1.35, 0.60)), -p.z - 0.2) + 0.018 * cos(p.y * 26.0);
    add(d * 0.8, 34.0);
    // wings
    vec3 w = vec3(abs(p.x) - 0.75, p.y + 1.55, p.z + 1.05);
    if (w.x > -0.4) {
        w.xy = turn(0.10 * sin(u_view.y * 1.6) + 0.22 * u_more.w) * w.xy;
        w.z += 0.12 * w.x;
        add(horn(w, vec3(0.0), vec3(1.05, 1.75, 0.0), 0.12, 0.08), 30.0);
        add(horn(w, vec3(1.05, 1.75, 0.0), vec3(2.75, 1.35, 0.0), 0.075, 0.03), 30.0);
        add(horn(w, vec3(1.05, 1.75, 0.0), vec3(2.60, 0.10, 0.0), 0.06, 0.02), 30.0);
        add(horn(w, vec3(1.05, 1.75, 0.0), vec3(1.65, -0.45, 0.0), 0.06, 0.02), 30.0);
        add(horn(w, vec3(1.05, 1.75, 0.0), vec3(0.98, 2.02, 0.05), 0.06, 0.01), 31.0);
        d = max(dot(w.xy - vec2(1.05, 1.75), normalize(vec2(0.40, 1.70))), -w.x + 0.10);
        d = max(d, dot(w.xy, normalize(vec2(-1.75, 1.05))));
        d = max(d, dot(w.xy - vec2(2.75, 1.35), normalize(vec2(1.25, -0.10))));
        d = max(d, dot(w.xy - vec2(2.60, 0.10), normalize(vec2(0.55, -0.95))));
        d = max(d, dot(w.xy - vec2(1.65, -0.45), normalize(vec2(-0.45, -1.2))));
        d = max(d, 0.42 - length(w.xy - vec2(2.95, 0.70)));
        d = max(d, 0.55 - length(w.xy - vec2(2.30, -0.45)));
        d = max(d, 0.55 - length(w.xy - vec2(0.75, -0.75)));
        add(max(d, abs(w.z) - 0.012) * 0.8, 35.0);
    }
}
vec2 map(vec3 p) {
    best = vec2(9.0, 0.0);
    vec3 q = head_of(p);
    if (u_view.z < 0.5) actor(p, q);
    else dragon(p, q);
    return best;
}
vec3 normal(vec3 p) {
    vec3 n = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        float k = float(i);
        vec3 e = vec3(k == 0.0 || k == 3.0 ? 1.0 : -1.0, k > 1.5 ? 1.0 : -1.0, k == 1.0 || k == 3.0 ? 1.0 : -1.0);
        n += e * map(p + e * 0.004).x;
    }
    return normalize(n);
}
float shadow(vec3 p, vec3 l) {
    float t = 0.08;
    float k = 1.0;
    for (int i = 0; i < 20; i++) {
        float d = map(p + l * t).x;
        k = min(k, 7.0 * d / t);
        t += clamp(d, 0.06, 0.4);
        if (k < 0.02 || t > 3.5) break;
    }
    return clamp(k, 0.0, 1.0);
}
// what is behind them, out of focus. s: -1..1 across the height
vec3 behind(vec2 s) {
    if (u_view.z < 0.5) {       // a room, out of focus
        vec3 c = mix(vec3(0.42, 0.50, 0.52), vec3(0.62, 0.66, 0.62), smoothstep(-1.0, 1.0, s.y + 0.3 * s.x));
        c = mix(c, vec3(1.1, 1.05, 0.9), smoothstep(0.10, 0.0, max(abs(s.x + 0.95) - 0.22, abs(s.y - 0.35) - 0.40)) * 0.8);
        c = mix(c, vec3(0.36, 0.22, 0.12), smoothstep(0.08, 0.0, max(abs(s.x - 1.0) - 0.30, s.y - 0.25)));
        return c * 0.45;
    }
    // a cave with a hole in its roof, and a hill of gold
    float r = noise(s * 1.7 + 3.0) * 0.6 + noise(s * 4.3) * 0.3 + noise(s * 9.0) * 0.12;
    vec3 c = mix(vec3(0.018, 0.022, 0.055), vec3(0.09, 0.075, 0.13), r);
    float beam = smoothstep(0.42, 0.0, abs(s.x + 0.75 - 0.42 * (1.0 - s.y)) - 0.10 * (1.2 - s.y));
    c += vec3(0.20, 0.42, 0.55) * beam * (0.35 + 0.35 * s.y) * (0.8 + 0.3 * noise(vec2(s.x * 6.0 - u_view.y * 0.1, s.y * 2.0 + u_view.y * 0.15)));
    vec2 g = s * 11.0 + vec2(0.0, -u_view.y * 0.35);
    vec2 k = floor(g);
    float h = hash(k);
    c += vec3(1.0, 0.6, 0.2) * step(0.86, h) * smoothstep(0.10, 0.0, length(fract(g) - 0.3 - 0.4 * vec2(h, fract(h * 17.0)))) * (0.5 + 0.5 * sin(u_view.y * 2.0 + h * 40.0));
    float hill = -0.52 + 0.20 * cos(s.x * 1.4 + 0.5) + 0.05 * noise(s.xx * 5.0) - 0.20 * exp(-3.0 * s.x * s.x);
    if (s.y < hill) {
        g = vec2(s.x, s.y * 1.6) * 15.0;
        g.x += 0.5 * mod(floor(g.y), 2.0);
        k = floor(g);
        h = hash(k + 5.0);
        vec2 f = fract(g) - 0.5;
        float coin = smoothstep(0.50, 0.42, length(f));
        vec3 gold = mix(vec3(0.35, 0.15, 0.03), vec3(1.1, 0.62, 0.12), coin * (0.35 + 0.65 * h) * (0.75 + 0.5 * f.y));
        gold += vec3(1.8, 1.4, 0.7) * step(0.93, fract(h * 7.0 + u_view.y * 0.13)) * smoothstep(0.25, 0.0, length(f + 0.15));
        if (h > 0.955) gold = 1.4 * (h > 0.985 ? vec3(0.9, 0.05, 0.10) : (h > 0.97 ? vec3(0.05, 0.75, 0.35) : vec3(0.10, 0.30, 1.0))) * (0.5 + coin);
        c = mix(c, gold * (0.45 + 0.4 * smoothstep(0.0, 0.5, hill - s.y)), smoothstep(0.0, 0.02, hill - s.y));
        c += vec3(1.0, 0.35, 0.06) * u_more.z * 0.35 * gold;
    }
    return c;
}
vec3 shade(vec3 p, vec3 rd, float id, vec3 n) {
    vec3 col = vec3(0.5);
    vec3 glow = vec3(0.0);
    float shine = 0.25;
    float hard = 24.0;
    float thin = 0.0;
    vec3 q = head_of(p);
    float w = u_view.z;
    if (id < 1.5) {
        col = vec3(0.80, 0.47, 0.32);
        col = mix(col, vec3(0.95, 0.38, 0.30), 0.45 * smoothstep(0.32, 0.05, length(vec3(abs(q.x) - 0.45, q.y + 0.22, q.z - 0.62))));
        vec3 mo = q - vec3(0.0, -0.49 - 0.06 * u_talk.x + q.x * q.x * (0.3 + 2.0 * u_more.x) * (1.0 - 0.6 * u_talk.x), 0.72);
        col = mix(col, vec3(0.70, 0.18, 0.17), smoothstep(0.03, 0.0, ball(mo, vec3(0.30 + 0.09 * u_more.x - 0.09 * u_more.y, 0.066 + 0.17 * u_talk.x, 0.4))) * step(0.4, q.z));
        thin = 0.35;
        shine = 0.35;
    }
    else if (id < 2.5) { col = vec3(0.10, 0.045, 0.025); shine = 0.6; }
    else if (id < 3.5) {
        col = vec3(0.92);
        shine = 1.4;
        hard = 90.0;
        vec3 c = vec3(abs(q.x) - 0.285, q.y - 0.15, q.z - 0.60);
        vec3 look = normalize(vec3(-u_head.x * 0.7, u_head.y * 0.5 - 0.02, 1.0));
        if (q.x < 0.0) look.x = -look.x;
        float a = dot(normalize(c), look);
        if (a > 0.86) col = vec3(0.22, 0.12, 0.05) * (0.6 + 0.9 * smoothstep(0.86, 0.96, a));
        if (a > 0.95) col = vec3(0.01);
    }
    else if (id < 4.5) { col = vec3(0.22, 0.02, 0.03); shine = 0.5; if (w > 0.5) glow = vec3(2.4, 0.8, 0.12) * u_more.z; }
    else if (id < 5.5) { col = vec3(0.95, 0.92, 0.84); shine = 0.9; hard = 60.0; }
    else if (id < 6.2) { col = vec3(0.80, 0.55, 0.15); shine = 1.0; }
    else if (id < 7.0) { col = vec3(0.02, 0.01, 0.01); }
    else if (id < 10.5) { col = vec3(0.75, 0.24, 0.10); }
    else if (id < 18.5) { col = vec3(0.85, 0.22, 0.28); shine = 0.8; }
    else if (id < 30.5 || id > 35.5) {
        // scales: rows of shields, smaller towards the snout
        vec3 a = q.y > -0.85 ? q : p;
        float big = q.y > -0.85 ? 9.0 : 6.5;
        vec2 g = vec2(atan(a.x, a.z + 1.2) * big * 1.5, a.y * big);
        if (id < 30.5 && w > 0.5 && q.z > 0.75 && q.y > -0.85) g = vec2(a.x * 13.0, a.z * 10.0);
        g.x += 0.5 * mod(floor(g.y), 2.0);
        vec2 f = fract(g) - vec2(0.5, 0.15);
        float s = length(f * vec2(1.0, 0.85));
        float k = hash(floor(g));
        col = mix(vec3(0.02, 0.30, 0.20), vec3(0.10, 0.62, 0.32), k * 0.6 + 0.4 * smoothstep(0.65, 0.1, s));
        col *= 0.55 + 0.45 * smoothstep(0.62, 0.50, s);
        col = mix(col, vec3(0.95, 0.62, 0.12), 0.55 * smoothstep(0.9, 1.35, q.z) * step(-0.85, q.y));
        if (id > 35.5) { col = vec3(0.10, 0.50, 0.30); }
        thin = 0.2;
        shine = 0.6;
        hard = 34.0;
    }
    else if (id < 31.5) { col = mix(vec3(0.95, 0.80, 0.52), vec3(0.42, 0.20, 0.10), smoothstep(0.6, 1.7, q.y)) * (0.85 + 0.15 * sin(q.y * 40.0)); shine = 0.8; hard = 40.0; }
    else if (id < 32.5) {
        vec3 c = vec3(abs(q.x) - 0.40, q.y - 0.21, q.z - 0.50);
        vec3 look = normalize(vec3(-u_head.x * 0.6, u_head.y * 0.5 - 0.05, 1.0));
        if (q.x < 0.0) look.x = -look.x;
        c = normalize(c);
        float a = dot(c, look);
        vec2 t = c.xy - look.xy;
        col = mix(vec3(0.95, 0.25, 0.02), vec3(1.0, 0.85, 0.10), smoothstep(0.70, 0.97, a));
        col *= 0.75 + 0.25 * sin(atan(t.y, t.x) * 26.0);
        if (a < 0.78) col = vec3(0.90, 0.80, 0.55);
        if (length(t * vec2(4.6, 1.1)) < 0.42) col = vec3(0.005);
        glow = col * 0.45;
        shine = 1.8;
        hard = 120.0;
    }
    else if (id < 33.5) { vec3 f = vec3(abs(q.x), q.yz) - vec3(0.72, 0.08, -0.22); float r = abs(cos(atan(f.y, f.x) * 5.0)); col = mix(vec3(1.0, 0.45, 0.08), vec3(0.75, 0.10, 0.12), smoothstep(0.1, 0.75, length(f.xy))) * (0.6 + 0.5 * r); thin = 0.8; }
    else if (id < 34.5) { col = mix(vec3(0.98, 0.72, 0.26), vec3(0.85, 0.48, 0.16), 0.5 + 0.5 * cos((q.y > -0.85 ? q.z * 1.2 : p.y) * 26.0)); thin = 0.25; shine = 0.5; }
    else { vec2 f = vec2(abs(p.x), p.y); col = mix(vec3(0.95, 0.34, 0.08), vec3(0.45, 0.06, 0.16), smoothstep(-1.6, 0.6, f.y)) * (0.7 + 0.4 * noise(f * 6.0)); thin = 0.9; }

    vec3 lc = vec3(1.0, 0.95, 0.88) * 2.4;
    vec3 rc = vec3(0.6, 0.75, 1.0) * 1.2;
    vec3 fc = vec3(0.40, 0.40, 0.42);
    if (w > 0.5) { lc = vec3(0.80, 0.95, 1.0) * 2.5; rc = vec3(1.0, 0.45, 0.12) * 2.6; fc = vec3(0.22, 0.20, 0.32); }
    vec3 l = normalize(vec3(-0.62, 0.70, 0.72));
    float sh = shadow(p + n * 0.02, l);
    float dark = clamp(map(p + n * 0.14).x / 0.14, 0.0, 1.0) * 0.65 + 0.35;
    vec3 light = lc * max(dot(n, l) * (1.0 - thin * 0.4) + thin * 0.4, 0.0) * (0.10 + 0.90 * sh);
    light += fc * (0.9 + 0.5 * n.y) * dark;
    light += vec3(0.9, 0.85, 0.9) * 0.30 * max(dot(n, normalize(vec3(0.7, 0.1, 0.9))), 0.0) * dark;
    if (w > 0.5) {
        light += vec3(1.0, 0.55, 0.15) * 0.55 * max(-n.y * 0.8 + 0.2, 0.0) * dark;      // from the gold
        vec3 v = vec3(-3.0 * sin(u_head.x) * 0.5, -0.9, 2.3) - p;
        float r = length(v);
        light += vec3(1.0, 0.45, 0.10) * 9.0 * u_more.z * (0.85 + 0.15 * sin(u_view.y * 31.0)) * max(dot(n, v / r) * 0.8 + 0.2, 0.0) / (0.5 + r * r);
    }
    float e = 1.0 - max(dot(n, -rd), 0.0);
    float edge = pow(e, 2.5) * (max(dot(n, normalize(vec3(0.75, 0.0, -0.65))), 0.0) + 0.55 * max(dot(n, normalize(vec3(-0.80, 0.30, -0.60))), 0.0));
    vec3 gloss = lc * pow(max(dot(n, normalize(l - rd)), 0.0), hard) * sh;
    vec3 m = reflect(rd, n);
    vec3 round_about = mix(fc * 0.5, lc * 0.34, smoothstep(-0.2, 0.9, m.y)) + rc * 0.22 * smoothstep(0.2, 0.9, m.x);
    return col * light + round_about * (0.03 + 0.22 * pow(e, 4.0)) * shine * dark + gloss * shine * 0.35 + rc * edge * (0.6 + thin) * mix(col, vec3(1.0), 0.35) + glow;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 ro = vec3(0.0, 0.02, 6.4);
    if (u_view.z > 0.5) ro.x = 0.25 * sin(u_view.y * 0.35);
    vec3 w = normalize(vec3(0.0, -0.10, 0.0) - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    if (u_view.z > 0.5) s.x -= 0.26;
    vec3 rd = normalize(w * u_view.w + u * s.x + v * s.y);
    vec3 col = behind(s);
    float t = 3.6;
    float id = 0.0;
    for (int i = 0; i < 90; i++) {
        vec2 h = map(ro + rd * t);
        if (h.x < 0.0011 * t) { id = h.y; break; }
        t += h.x * 0.88;
        if (t > 9.5) break;
    }
    if (id > 0.5) { vec3 p = ro + rd * t; col = shade(p, rd, id, normal(p)); }
    if (u_more.z > 0.02 && u_view.z > 0.5) {        // fire: slices of a cone that leaves the mouth, the nearest last
        vec3 o = head_of(ro);
        vec3 r = normalize(head_of(ro + rd) - o);
        for (int i = 0; i < 30; i++) {
            float z = float(i) / 29.0;
            float k = (0.70 + 2.1 * z * u_more.z - o.z) / min(r.z, -0.05);
            if (k > t) continue;
            vec3 f = o + r * k;
            vec2 a = f.xy - vec2(0.0, -0.46 - 0.42 * z);
            float g = 0.09 + 0.62 * z;
            float n = noise(a * 5.0 / (0.5 + z) + vec2(float(i) * 0.7, z * 9.0 - u_view.y * 9.0)) * 0.65 + noise(a * 11.0 / (0.5 + z) + vec2(7.0, z * 17.0 - u_view.y * 15.0)) * 0.35;
            float d = smoothstep(1.0, 0.15, length(a) / g + 1.1 * (n - 0.45)) * (1.0 - z * z * z);
            vec3 c = mix(vec3(3.0, 2.1, 0.9), vec3(2.4, 0.50, 0.05), smoothstep(0.1, 1.0, z + 0.6 * (1.0 - d)));
            col = mix(col, c, clamp(d * 0.34, 0.0, 1.0)) + c * d * 0.02;
        }
    }
    col *= 1.12;
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.35);
    col = pow(max(col, 0.0), vec3(0.50));
    if (u_view.z > 0.5) col *= 1.0 - 0.45 * dot(v_uv - 0.5, v_uv - 0.5);
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}

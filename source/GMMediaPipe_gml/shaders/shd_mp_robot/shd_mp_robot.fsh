// A giant robot in a city at sunset. Its joints come from scr_mp_robot, which takes them from the pose that MediaPipe finds.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;        // aspect, seconds, zoom, how far the picture is moved aside
uniform vec4 u_eye;
uniform vec4 u_aim;         // w: how dark the city is
uniform vec4 u_joint[16];   // chest, hips, head, 0; right shoulder elbow wrist, left ...; right hip knee foot, left ...
uniform vec4 u_way[3];      // the chest: to its side, up, ahead
uniform vec4 u_rock[3];     // falling rocks: x, y, z, size
uniform vec4 u_boom;        // the last blow: x, y, z, how bright

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
// a beam with a square, rounded section from a to b
vec3 limb;
float beam(vec3 p, vec3 a, vec3 b, vec2 w1, vec2 w2, float r) {
    vec3 d = b - a;
    float l = length(d);
    vec3 n = d / l;
    vec3 s = normalize(cross(n, vec3(0.03, 0.05, 1.0)));
    vec3 q = p - a;
    limb = vec3(dot(q, s), dot(q, n), dot(q, cross(s, n)));
    vec2 w = mix(w1, w2, clamp(limb.y / l, 0.0, 1.0));
    return box(limb - vec3(0.0, l * 0.5, 0.0), vec3(w.x, l * 0.5, w.y), r) * 0.92;
}
vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }
// 1 white, 2 red, 3 dark metal, 4 yellow, 5 light, 6 eyes, 10 buildings, 11 ground, 12 rock
void robot(vec3 p) {
    vec3 c = p - u_joint[0].xyz;
    vec3 q = vec3(dot(c, u_way[0].xyz), dot(c, u_way[1].xyz), dot(c, u_way[2].xyz));
    vec3 e = vec3(abs(q.x), q.yz);
    // chest: a wedge with plates, the light in its middle
    vec3 t = q - vec3(0.0, 0.35, 0.0);
    float w = 1.45 + 0.28 * clamp(t.y, -1.2, 1.2);
    float d = box(t, vec3(w, 1.15, 0.95 + 0.12 * t.y), 0.28) * 0.9;
    d = max(d, 0.55 - length(vec2(length(t.xy - vec2(0.0, 0.05)), t.z - 1.30)));
    add(d, 1.0);
    add(box(e - vec3(1.02, 0.55, 0.92), vec3(0.44, 0.50, 0.20), 0.10), 2.0);
    add(length((t - vec3(0.0, 0.05, 0.76)) * vec3(1.0, 1.0, 2.0)) - 0.42, 5.0);
    add(length(vec2(length(t.xy - vec2(0.0, 0.05)) - 0.50, t.z - 0.98)) - 0.075, 4.0);
    add(box(q - vec3(0.0, 1.60, -0.05), vec3(0.62, 0.22, 0.52), 0.10), 3.0);
    add(box(e - vec3(0.85, 1.35, -1.05), vec3(0.34, 1.05, 0.38), 0.14), 2.0);
    add(length(vec2(length(e.xz - vec2(0.85, -1.05)) - 0.22, q.y - 2.40)) - 0.08, 3.0);
    // head
    vec3 h = p - u_joint[2].xyz;
    h = vec3(dot(h, u_way[0].xyz), dot(h, u_way[1].xyz), dot(h, u_way[2].xyz));
    vec3 f = vec3(abs(h.x), h.yz);
    d = box(h, vec3(0.60, 0.64, 0.62), 0.22);
    d = max(d, -box(h - vec3(0.0, 0.08, 0.66), vec3(0.50, 0.17, 0.20), 0.05));
    add(d, 1.0);
    add(box(h - vec3(0.0, 0.08, 0.44), vec3(0.47, 0.13, 0.05), 0.04), 6.0);
    add(box(h - vec3(0.0, -0.38, 0.52), vec3(0.30, 0.20, 0.18), 0.06), 2.0);
    add(box(f - vec3(0.66, 0.05, 0.0), vec3(0.14, 0.30, 0.26), 0.07), 2.0);
    vec3 v = f - vec3(0.10, 0.62, 0.50);
    add(box(vec3(v.x * 0.80 - v.y * 0.60 - 0.0, v.x * 0.60 + v.y * 0.80 - 0.42, v.z), vec3(0.07, 0.46, 0.06), 0.03), 4.0);
    // waist, hips
    vec3 hi = u_joint[1].xyz;
    add(beam(p, hi, u_joint[0].xyz - u_way[1].xyz * 0.6, vec2(0.62, 0.50), vec2(0.72, 0.55), 0.2), 3.0);
    add(box(p - hi - vec3(0.0, 0.05, 0.0), vec3(1.02, 0.46, 0.66), 0.2), 1.0);
    add(box(p - hi - vec3(0.0, -0.20, 0.62), vec3(0.34, 0.46, 0.16), 0.08), 2.0);
    for (int k = 0; k < 2; k++) {
        vec3 a = u_joint[k * 3 + 4].xyz;
        vec3 b = u_joint[k * 3 + 5].xyz;
        vec3 g = u_joint[k * 3 + 6].xyz;
        vec3 n = normalize(g - b);
        // shoulder, arm, fist
        d = length(p - a) - 0.86;
        d = max(d, -(length(p - a) - 0.70));
        d = max(d, dot(p - a, normalize(vec3(a.x > u_joint[0].x ? -0.55 : 0.55, -0.85, 0.0))) - 0.30);
        add(d, 2.0);
        add(length(p - a) - 0.62, 3.0);
        add(beam(p, a, b, vec2(0.40), vec2(0.36), 0.12), 3.0);
        add(beam(p, mix(a, b, 0.25), mix(a, b, 0.80), vec2(0.50), vec2(0.46), 0.14), 1.0);
        add(length(p - b) - 0.52, 3.0);
        d = beam(p, b + n * 0.30, g - n * 0.10, vec2(0.52, 0.55), vec2(0.72, 0.72), 0.18);
        d = max(d, 0.05 - abs(abs(limb.y - 1.0) - 0.30));
        add(d, 1.0);
        add(beam(p, b + n * 0.34, g - n * 0.2, vec2(0.46), vec2(0.62), 0.1), limb.y > 1.2 && limb.y < 1.45 ? 5.0 : 3.0);
        add(beam(p, g - n * 0.02, g + n * 0.14, vec2(0.60), vec2(0.60), 0.1), 4.0);
        d = beam(p, g + n * 0.10, g + n * 1.00, vec2(0.56, 0.52), vec2(0.60, 0.56), 0.20);
        d = max(d, 0.035 - min(min(abs(limb.x), abs(abs(limb.x) - 0.29)), 9.0) - 9.0 * step(limb.y, 0.45));
        add(d, 3.0);
        // leg, foot
        a = u_joint[k * 3 + 10].xyz;
        b = u_joint[k * 3 + 11].xyz;
        g = u_joint[k * 3 + 12].xyz;
        n = normalize(g - b);
        add(length(p - a) - 0.60, 3.0);
        add(beam(p, a, b, vec2(0.44), vec2(0.42), 0.12), 3.0);
        add(beam(p, mix(a, b, 0.18), mix(a, b, 0.80), vec2(0.64, 0.62), vec2(0.54, 0.54), 0.18), 1.0);
        add(length(p - b) - 0.58, 3.0);
        add(box(p - b - vec3(0.0, 0.05, 0.42), vec3(0.42, 0.44, 0.22), 0.12), 2.0);
        add(beam(p, b + n * 0.35, g, vec2(0.56, 0.58), vec2(0.80, 0.84), 0.2), 1.0);
        add(beam(p, b + n * 1.35, b + n * 1.65, vec2(0.74, 0.78), vec2(0.78, 0.82), 0.12), 2.0);
        vec3 o = p - g - vec3(0.0, -0.22, 0.42);
        add(box(o, vec3(0.80, 0.42 - 0.16 * smoothstep(0.0, 1.2, o.z), 1.25), 0.20) * 0.9, 1.0);
        add(box(o - vec3(0.0, -0.32, 0.0), vec3(0.88, 0.14, 1.34), 0.08), 3.0);
    }
}
float tall(vec2 id) {
    float h = hash(id + 3.0);
    float r = length(id * 7.0 + vec2(0.0, 6.0));
    return (3.0 + 15.0 * h * h + 6.0 * hash(id * 1.7)) * smoothstep(6.0, 30.0, r) + 1.2;
}
void city(vec3 p) {
    add(p.y, 11.0);
    vec2 id = floor(p.xz / 7.0 + 0.5);
    vec2 f = p.xz - id * 7.0;
    float edge = 3.6 - max(abs(f.x), abs(f.y));
    if (length(id * 7.0 - vec2(0.0, 2.0)) < 10.5 || (abs(id.x) < 0.5 && id.y > -3.0) || id.y > 0.5) { add(max(edge + 0.55, 0.3), 0.0); return; }
    float h = tall(id);
    float b = box(vec3(f.x, p.y - h * 0.5, f.y), vec3(2.5, h * 0.5, 2.5), 0.05);
    float h2 = h * (1.0 + 0.35 * hash(id + 9.0));
    b = min(b, box(vec3(f.x, p.y - h2 * 0.5, f.y), vec3(1.5, h2 * 0.5, 1.5), 0.05));
    add(b, 10.0);
    add(max(edge + 0.55, 0.3), 0.0);
}
vec2 map(vec3 p) {
    best = vec2(60.0, 0.0);
    city(p);
    float far = length(p - u_joint[1].xyz - vec3(0.0, 0.8, 0.0)) - 8.5;
    if (far > 0.5) add(far, 1.0);
    else robot(p);
    for (int i = 0; i < 3; i++) {
        float d = length(p - u_rock[i].xyz) - u_rock[i].w;
        if (d < 1.0 && u_rock[i].w > 0.01) { vec3 q = (p - u_rock[i].xyz) * 2.2 / max(u_rock[i].w, 0.1); d += u_rock[i].w * 0.30 * (noise(q.xy + q.z * 0.7 + float(i) * 5.0) - 0.5); d *= 0.8; }
        if (u_rock[i].w > 0.01) add(d, 12.0);
    }
    return best;
}
const vec3 SUN = vec3(-0.30, 0.16, -0.94);
vec3 sky(vec3 d, float disc) {
    float s = max(dot(d, normalize(SUN)), 0.0);
    vec3 c = mix(vec3(1.5, 0.52, 0.16), vec3(0.52, 0.16, 0.34), smoothstep(0.0, 0.26, d.y));
    c = mix(c, vec3(0.06, 0.06, 0.22), smoothstep(0.16, 0.72, d.y));
    float n = noise(vec2(d.x * 3.0, d.y * 14.0) / (0.3 + d.y) + vec2(u_view.y * 0.02, 3.0)) * 0.6 + noise(vec2(d.x * 7.0, d.y * 31.0) / (0.3 + d.y)) * 0.4;
    c = mix(c, vec3(1.6, 0.60, 0.30), smoothstep(0.52, 0.80, n) * 0.55 * smoothstep(0.0, 0.1, d.y) * smoothstep(0.7, 0.2, d.y));
    c += vec3(1.8, 0.85, 0.25) * pow(s, 24.0) * 0.55 + vec3(3.0, 2.0, 0.9) * disc * smoothstep(0.9925, 0.9940, s);
    return c;
}
vec3 glare(vec3 ro, vec3 rd, float far) {        // rocks with their fire, and the blow
    vec3 c = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        if (u_rock[i].w < 0.01) continue;
        vec3 o = u_rock[i].xyz;
        vec3 v = normalize(o - vec3(0.0, 8.0, 4.0));
        for (int k = 0; k < 7; k++) {
            float f = float(k) * 0.55;
            vec3 a = o + v * f * u_rock[i].w * 2.1 + vec3(0.2, 0.25, 0.0) * f * sin(f * 3.0 + u_view.y * 20.0) * 0.3;
            float l = dot(a - ro, rd);
            if (l < 0.0 || l > far + 1.5) continue;
            float d = length(a - ro - rd * l) / (u_rock[i].w * (1.35 - 0.10 * f));
            c += mix(vec3(1.5, 0.75, 0.22), vec3(0.9, 0.16, 0.03), f / 3.0) * exp(-d * d * 1.6) * 0.42;
        }
    }
    vec3 v = u_boom.xyz - ro;
    float l = dot(v, rd);
    float d = length(v - rd * l);
    c += (vec3(3.0, 2.2, 1.2) * exp(-d * d * 0.35) + vec3(1.2, 0.5, 0.15) * exp(-d * 0.5)) * u_boom.w;
    return c;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    s.x -= u_view.w;
    vec3 ro = u_eye.xyz;
    vec3 w = normalize(u_aim.xyz - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    vec3 rd = normalize(w * u_view.z + u * s.x + v * s.y);
    vec3 back = sky(rd, 1.0);
    vec3 col = back;
    vec3 l = normalize(vec3(-0.70, 0.55, 0.62));
    float t = 2.0;
    float job = 0.0;
    float id = 0.0;
    float sh = 1.0;
    float dark = 1.0;
    float st = 0.10;
    vec3 p = ro;
    vec3 n = vec3(0.0);
    vec3 q = ro + rd * t;
    float e0 = 0.006;
    for (int i = 0; i < 190; i++) {
        vec2 h = map(q);
        if (job < 0.5) {
            if (h.x < 0.0007 * t && h.y > 0.5) { id = h.y; p = q; job = 1.0; q = p + vec3(1.0, -1.0, -1.0) * e0; }
            else {
                t += h.x * 0.92;
                if (t > 130.0 || i > 145) break;
                q = ro + rd * t;
            }
        }
        else if (job < 4.5) {
            vec3 e = job < 1.5 ? vec3(1.0, -1.0, -1.0) : (job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
            n += e * h.x;
            job += 1.0;
            if (job < 2.5) q = p + vec3(-1.0, -1.0, 1.0) * e0;
            else if (job < 3.5) q = p + vec3(-1.0, 1.0, -1.0) * e0;
            else if (job < 4.5) q = p + vec3(1.0) * e0;
            else { n = normalize(n); q = p + n * 0.35; }
        }
        else if (job < 5.5) { dark = clamp(h.x / 0.35, 0.0, 1.0) * 0.70 + 0.30; job = 6.0; q = p + n * 0.04 + l * st; }
        else {
            sh = min(sh, 9.0 * h.x / st);
            st += clamp(h.x, 0.08, 1.2);
            if (sh < 0.02 || st > 16.0) break;
            q = p + n * 0.04 + l * st;
        }
    }
    if (id > 0.5) {
        sh = clamp(sh, 0.0, 1.0);
        vec3 c = vec3(0.5);
        vec3 glow = vec3(0.0);
        float shine = 0.5;
        float hard = 40.0;
        float wear = noise(p.xy * 3.0 + p.z * 2.0) * 0.6 + noise(p.xy * 11.0 + p.z * 7.0) * 0.4;
        if (id < 1.5) c = vec3(0.80, 0.82, 0.86) * (0.80 + 0.30 * wear);
        else if (id < 2.5) c = vec3(0.78, 0.055, 0.045) * (0.75 + 0.40 * wear);
        else if (id < 3.5) { c = vec3(0.085, 0.095, 0.125) * (0.7 + 0.6 * wear); shine = 0.9; }
        else if (id < 4.5) { c = vec3(0.95, 0.56, 0.06); shine = 0.9; }
        else if (id < 5.5) { c = vec3(0.1, 0.5, 0.6); glow = vec3(0.35, 1.9, 2.6) * (0.85 + 0.15 * sin(u_view.y * 5.0)); }
        else if (id < 6.5) { c = vec3(0.1, 0.5, 0.6); glow = vec3(0.45, 2.3, 2.8); }
        else if (id < 10.5) {
            vec2 k = floor(p.xz / 7.0 + 0.5);
            vec3 b = mix(vec3(0.10, 0.09, 0.16), vec3(0.30, 0.19, 0.20), hash(k));
            vec2 g = vec2(abs(n.x) > abs(n.z) ? p.z : p.x, p.y) * vec2(1.7, 1.45);
            vec2 i = floor(g);
            vec2 f = abs(fract(g) - 0.5);
            float pane = smoothstep(0.34, 0.28, max(f.x, f.y * 0.85)) * step(abs(n.y), 0.5);
            float on = step(0.68, hash(i + k * 13.0));
            c = mix(b, vec3(0.05, 0.06, 0.10), pane);
            glow = mix(vec3(1.5, 0.80, 0.30), vec3(0.8, 1.0, 1.3), step(0.8, hash(i * 1.3 + k))) * pane * on * (0.4 + 0.6 * hash(i + 2.0));
            shine = 0.3 + 1.2 * pane;
        }
        else if (id < 11.5) {
            c = vec3(0.060, 0.055, 0.080) * (0.8 + 0.4 * wear);
            float road = smoothstep(3.4, 3.3, abs(p.x));
            c = mix(c * 1.7, c, road);
            c = mix(c, vec3(0.7, 0.65, 0.5), road * smoothstep(0.14, 0.10, abs(p.x)) * step(0.5, fract(p.z * 0.25)) * 0.7);
            shine = 0.30;
        }
        else { c = vec3(0.10, 0.055, 0.045) * (0.6 + wear); glow = vec3(2.6, 0.55, 0.06) * smoothstep(0.58, 0.74, noise(p.xy * 2.1 + p.z * 1.7)); }
        vec3 lc = vec3(1.0, 0.80, 0.62) * 2.1;
        vec3 rim = vec3(1.0, 0.42, 0.14) * 2.6;
        vec3 fc = vec3(0.22, 0.19, 0.38);
        float f = 1.0 - max(dot(n, -rd), 0.0);
        vec3 m = reflect(rd, n);
        vec3 light = lc * max(dot(n, l), 0.0) * sh + fc * (0.8 + 0.5 * n.y) * dark + vec3(0.45, 0.17, 0.08) * max(0.3 - 0.7 * n.y, 0.0) * dark;
        light += rim * max(dot(n, normalize(SUN)), 0.0) * 0.8;
        if (id < 9.0) { vec3 a = u_joint[0].xyz + u_way[2].xyz * 2.2 - p; light += vec3(0.1, 0.5, 0.7) * max(dot(n, normalize(a)), 0.0) * 1.6 / (1.0 + dot(a, a)); }
        vec3 a = u_boom.xyz - p;
        light += vec3(1.0, 0.62, 0.28) * 34.0 * u_boom.w * max(dot(n, normalize(a)) * 0.8 + 0.2, 0.0) / (3.0 + dot(a, a));
        for (int i = 0; i < 3; i++) { vec3 r = u_rock[i].xyz - p; light += vec3(1.0, 0.4, 0.1) * 7.0 * u_rock[i].w * max(dot(n, normalize(r)), 0.0) / (2.0 + dot(r, r)) * step(0.01, u_rock[i].w); }
        col = c * light + sky(normalize(vec3(m.x, abs(m.y) + 0.02, m.z)), 0.0) * (0.05 + 0.45 * pow(f, 4.0)) * shine * dark;
        col += lc * pow(max(dot(n, normalize(l - rd)), 0.0), hard) * shine * 0.5 * sh + rim * pow(f, 3.0) * 0.35 * (id < 9.0 ? 1.0 : 0.25) * max(0.2 + n.y, 0.0) + glow;
        // haze
        float z = 1.0 - exp(-max(t - 24.0, 0.0) * 0.022);
        col = mix(col, mix(vec3(0.95, 0.36, 0.20), vec3(0.40, 0.16, 0.34), smoothstep(-0.02, 0.22, rd.y)), z * 0.92);
    }
    col += glare(ro, rd, id > 0.5 ? t : 200.0);
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.30);
    col = pow(max(col, 0.0), vec3(0.50));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.45);
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}

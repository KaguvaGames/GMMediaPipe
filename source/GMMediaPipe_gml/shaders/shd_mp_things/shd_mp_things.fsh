// Everyday things on a table: the picture that the page "Living things" shows to MediaPipe's object detector. Worked out for every point, no photos.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;        // aspect, seconds, zoom, 0
uniform vec4 u_eye;
uniform vec4 u_aim;
uniform vec4 u_place[8];    // each thing: where it stands (x, y = how high, z), how far it is turned

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
mat2 turn(float a) { float c = cos(a); float s = sin(a); return mat2(c, -s, s, c); }
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.0) / max(length(p / (r * r)), 0.0001); }
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return length(q - d * h) - mix(r1, r2, h); }
float can(vec3 p, float r, float h, float e) { vec2 d = vec2(length(p.xz) - r, abs(p.y) - h) + e; return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)) - e; }
float ring(vec3 p, float r, float w) { return length(vec2(length(p.xy) - r, p.z)) - w; }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }

vec3 own(vec3 p, vec4 w) { p -= w.xyz; p.xz = turn(w.w) * p.xz; return p; }
void thing(int i, vec3 p) {
    float d;
    vec3 e = vec3(abs(p.x), p.yz);
    if (i == 0) {           // teddy bear
        float n = 0.007 * noise(p.xy * 40.0 + p.z * 31.0);
        d = ball(p - vec3(0.0, 0.72, 0.0), vec3(0.58, 0.66, 0.50));
        d = soft(d, ball(p - vec3(0.0, 1.66, 0.02), vec3(0.56, 0.50, 0.49)), 0.08);
        d = soft(d, cone(e, vec3(0.48, 1.05, 0.08), vec3(0.80, 0.62, 0.34), 0.19, 0.20), 0.05);
        d = soft(d, cone(e, vec3(0.34, 0.28, 0.22), vec3(0.52, 0.24, 0.78), 0.25, 0.25), 0.05);
        d = soft(d, ball(e - vec3(0.45, 2.05, 0.0), vec3(0.22, 0.22, 0.12)), 0.04);
        add(d - n, 1.0);
        add(ball(e - vec3(0.45, 2.05, 0.08), vec3(0.13, 0.13, 0.07)), 2.0);
        add(ball(p - vec3(0.0, 1.54, 0.44), vec3(0.24, 0.19, 0.17)) - n, 2.0);
        add(ball(p - vec3(0.0, 0.72, 0.16), vec3(0.40, 0.46, 0.40)) - n, 2.0);
        add(ball(e - vec3(0.53, 0.24, 0.98), vec3(0.16, 0.17, 0.08)), 2.0);
        add(ball(p - vec3(0.0, 1.61, 0.60), vec3(0.085, 0.06, 0.05)), 3.0);
        add(length(e - vec3(0.20, 1.76, 0.455)) - 0.058, 3.0);
        add(soft(cone(e, vec3(0.03, 1.22, 0.52), vec3(0.30, 1.30, 0.48), 0.05, 0.10), length(p - vec3(0.0, 1.22, 0.54)) - 0.085, 0.04), 4.0);
    }
    else if (i == 1) {      // banana
        d = 9.0;
        vec3 a = vec3(-1.02, 0.66, 0.0);
        for (int k = 1; k < 9; k++) {
            float t = float(k) / 8.0;
            vec3 b = vec3(-1.02 + 2.04 * t, 0.19 + 0.47 * (2.0 * t - 1.0) * (2.0 * t - 1.0), 0.0);
            float u1 = abs(2.0 * t - 1.25);
            float u2 = abs(2.0 * t - 1.0);
            d = soft(d, cone(p, a, b, 0.215 * sqrt(max(0.06, 1.0 - u1 * u1 * u1)), 0.215 * sqrt(max(0.06, 1.0 - u2 * u2 * u2))), 0.05);
            a = b;
        }
        add(d, 5.0);
        add(cone(p, vec3(1.00, 0.66, 0.0), vec3(1.17, 0.86, 0.0), 0.060, 0.070), 6.0);
    }
    else if (i == 2) {      // apple
        vec3 q = p - vec3(0.0, 0.46, 0.0);
        float r = length(q.xz);
        d = length(vec2(r - 0.20, q.y * 0.95 + 0.06 * r)) - 0.34;
        d = min(d, max(r - 0.2, abs(q.y) - 0.24));
        add(d * 0.9, 7.0);
        add(cone(q, vec3(0.0, 0.18, 0.0), vec3(0.07, 0.52, 0.0), 0.030, 0.038), 8.0);
        vec3 f = q - vec3(0.24, 0.50, 0.0);
        f.xy = turn(0.45) * f.xy;
        add(ball(f, vec3(0.22, 0.035, 0.10)), 9.0);
    }
    else if (i == 3) {      // cup
        d = can(p - vec3(0.0, 0.56, 0.0), 0.50, 0.56, 0.06);
        d = max(d, -can(p - vec3(0.0, 0.70, 0.0), 0.43, 0.56, 0.05));
        vec3 q = p - vec3(0.56, 0.56, 0.0);
        d = min(d, max(ring(q, 0.27, 0.070), -q.x - 0.10));
        add(d, 10.0);
        add(can(p - vec3(0.0, 0.50, 0.0), 0.44, 0.40, 0.02), 11.0);
    }
    else if (i == 4) {      // alarm clock
        vec3 q = p - vec3(0.0, 0.86, 0.0);
        add(can(q.xzy, 0.66, 0.20, 0.07), 12.0);
        add(can(q.xzy - vec3(0.0, 0.17, 0.0), 0.57, 0.05, 0.01), 13.0);
        add(max(ball(e - vec3(0.42, 1.56, 0.0), vec3(0.25, 0.20, 0.22)), dot(e - vec3(0.38, 1.50, 0.0), vec3(-0.55, -0.83, 0.0))), 14.0);
        add(cone(e, vec3(0.36, 1.40, 0.0), vec3(0.42, 1.58, 0.0), 0.035, 0.035), 14.0);
        add(cone(e, vec3(0.38, 0.32, 0.0), vec3(0.54, 0.05, 0.0), 0.055, 0.060), 14.0);
        add(cone(p, vec3(-0.06, 1.74, 0.0), vec3(0.06, 1.74, 0.0), 0.06, 0.06), 14.0);
    }
    else if (i == 5) {      // plant in a pot
        add(can(p - vec3(0.0, 0.38, 0.0), 0.44 + 0.16 * p.y, 0.38, 0.05) * 0.9, 15.0);
        add(can(p - vec3(0.0, 0.74, 0.0), 0.62, 0.10, 0.04), 15.0);
        for (int k = 0; k < 9; k++) {
            float g = fract(float(k) * 0.618);
            float l = 0.55 + 0.35 * g;
            vec3 q = p - vec3(0.0, 0.80, 0.0);
            q.xz = turn(float(k) * 2.4) * q.xz;
            q.xy = turn(-0.30 - 0.60 * (1.0 - g)) * q.xy;
            q.x -= 0.20 * q.y * q.y;
            add(ball(q - vec3(0.0, l, 0.0), vec3(0.055, l, 0.19)) * 0.55, 16.0);
        }
    }
    else if (i == 6) {      // orange
        add(length(p - vec3(0.0, 0.44, 0.0)) - 0.44 - 0.006 * noise(p.xy * 30.0 + p.z * 20.0), 17.0);
        add(ball(p - vec3(0.0, 0.875, 0.0), vec3(0.06, 0.025, 0.06)), 9.0);
    }
    else add(length(p - vec3(0.0, 0.74, 0.0)) - 0.74, 18.0);      // football
}
vec2 map(vec3 p) {
    best = vec2(p.y, 30.0);
    for (int i = 0; i < 8; i++) {
        vec4 w = u_place[i];
        float far = length(p - w.xyz - vec3(0.0, 0.95, 0.0)) - 1.45;
        if (far > 0.3) add(far, 1.0);
        else thing(i, own(p, w));
    }
    return best;
}
vec3 shade(vec3 p, vec3 rd, float id, vec3 n, float sh, float dark) {
    vec3 c = vec3(0.5);
    float shine = 0.3;
    float hard = 30.0;
    vec3 q = p;
    float who = id < 4.5 ? 0.0 : (id < 6.5 ? 1.0 : (id < 9.5 ? 2.0 : (id < 11.5 ? 3.0 : (id < 14.5 ? 4.0 : (id < 16.5 ? 5.0 : (id < 17.5 ? 6.0 : 7.0))))));
    for (int i = 0; i < 8; i++) if (abs(float(i) - who) < 0.5) q = own(p, u_place[i]);
    if (id < 1.5) { c = vec3(0.50, 0.25, 0.09) * (0.75 + 0.5 * noise(q.xy * 34.0 + q.z * 21.0)); shine = 0.1; }
    else if (id < 2.5) { c = vec3(0.86, 0.64, 0.38) * (0.85 + 0.3 * noise(q.xy * 34.0 + q.z * 21.0)); shine = 0.1; }
    else if (id < 3.5) { c = vec3(0.012); shine = 1.8; hard = 90.0; }
    else if (id < 4.5) { c = vec3(0.75, 0.05, 0.05); }
    else if (id < 5.5) {
        float a = atan(q.z, q.y - 0.2 - 0.47 * q.x * q.x);
        c = mix(vec3(0.95, 0.66, 0.04), vec3(0.75, 0.62, 0.05), 0.5 + 0.5 * sin(a * 5.0));
        c = mix(c, vec3(0.28, 0.13, 0.03), smoothstep(0.62, 0.80, noise(q.xy * vec2(9.0, 22.0))) * 0.5);
        c = mix(c, vec3(0.10, 0.05, 0.02), smoothstep(-0.96, -1.06, q.x));
        shine = 0.5;
    }
    else if (id < 6.5) c = mix(vec3(0.70, 0.60, 0.10), vec3(0.15, 0.08, 0.03), smoothstep(0.78, 0.90, q.y));
    else if (id < 7.5) { float a = atan(q.x, q.z); c = mix(vec3(0.62, 0.020, 0.020), vec3(0.85, 0.35, 0.06), smoothstep(-0.25, 0.45, q.y - 0.46) * smoothstep(0.3, 0.8, noise(vec2(a * 2.0, 1.0))) * 0.6); shine = 1.2; hard = 70.0; }
    else if (id < 8.5) c = vec3(0.16, 0.08, 0.03);
    else if (id < 9.5) c = vec3(0.12, 0.40, 0.07);
    else if (id < 10.5) { c = vec3(0.86, 0.84, 0.78); shine = 1.3; hard = 80.0; }
    else if (id < 11.5) { c = vec3(0.13, 0.055, 0.02); shine = 1.2; hard = 90.0; }
    else if (id < 12.5) { c = vec3(0.72, 0.07, 0.05); shine = 1.3; hard = 70.0; }
    else if (id < 13.5) {
        vec2 f = q.xy - vec2(0.0, 0.86);
        float r = length(f);
        float k = atan(f.x, f.y) / 6.2832 * 12.0;
        c = vec3(0.93, 0.91, 0.84);
        if (r > 0.42 && r < 0.53 && abs(fract(k + 0.5) - 0.5) < (abs(fract(k / 3.0 + 0.5) - 0.5) < 0.1 ? 0.11 : 0.055)) c = vec3(0.03);
        vec2 h1 = turn(-u_view.y * 0.5) * f;
        vec2 h2 = turn(-u_view.y * 0.5 / 12.0 - 1.9) * f;
        if (abs(h1.x) < 0.022 && h1.y > -0.06 && h1.y < 0.44) c = vec3(0.03);
        if (abs(h2.x) < 0.032 && h2.y > -0.06 && h2.y < 0.28) c = vec3(0.03);
        if (r < 0.05) c = vec3(0.70, 0.07, 0.05);
        shine = 0.8;
        hard = 90.0;
    }
    else if (id < 14.5) { c = vec3(0.75, 0.55, 0.22); shine = 1.5; hard = 50.0; }
    else if (id < 15.5) c = vec3(0.66, 0.24, 0.12) * (0.9 + 0.2 * noise(q.xy * 12.0));
    else if (id < 16.5) { c = mix(vec3(0.03, 0.20, 0.05), vec3(0.16, 0.50, 0.10), smoothstep(0.7, 2.3, q.y)); shine = 0.6; }
    else if (id < 17.5) { c = vec3(0.95, 0.36, 0.02); shine = 0.6; }
    else if (id < 18.5) {   // the twelve black fields of a football stand on the corners of an icosahedron
        vec3 b = abs(normalize(q - vec3(0.0, 0.74, 0.0)));
        float d1 = dot(b, vec3(0.0, 0.5257, 0.8507));
        float d2 = dot(b, vec3(0.5257, 0.8507, 0.0));
        float d3 = dot(b, vec3(0.8507, 0.0, 0.5257));
        float m = max(d1, max(d2, d3));
        float second = d1 + d2 + d3 - m - min(d1, min(d2, d3));
        c = vec3(0.93);
        if (m > 0.935) c = vec3(0.025);
        else if (m - second < 0.016) c = vec3(0.12);
        shine = 0.9;
        hard = 60.0;
    }
    else {                  // the table: boards
        float b = floor(p.z * 0.75 + 20.0);
        float g = noise(vec2(p.x * 0.9 + b * 7.0, p.z * 14.0)) * 0.6 + noise(vec2(p.x * 3.0 + b * 3.0, p.z * 45.0)) * 0.4;
        c = mix(vec3(0.42, 0.21, 0.09), vec3(0.66, 0.38, 0.18), g) * (0.85 + 0.25 * hash(vec2(b, 2.0)));
        c *= 1.0 - 0.45 * smoothstep(0.478, 0.49, abs(fract(p.z * 0.75) - 0.5));
        shine = 0.35;
    }
    vec3 l = normalize(vec3(-0.62, 0.78, 0.50));
    vec3 lc = vec3(1.0, 0.90, 0.74) * 2.5;
    vec3 fc = vec3(0.34, 0.37, 0.46);
    vec3 light = lc * max(dot(n, l), 0.0) * sh + fc * (0.75 + 0.45 * n.y) * dark + vec3(0.30, 0.16, 0.07) * max(-n.y * 0.7 + 0.3, 0.0) * dark;
    light += vec3(0.25, 0.21, 0.20) * max(dot(n, normalize(vec3(0.7, 0.1, 0.8))), 0.0) * dark;
    float f = 1.0 - max(dot(n, -rd), 0.0);
    vec3 m = reflect(rd, n);
    vec3 about = mix(vec3(0.20, 0.13, 0.09), vec3(0.75, 0.75, 0.80), smoothstep(-0.2, 0.9, m.y)) + 1.2 * smoothstep(0.90, 0.93, dot(m, normalize(vec3(-0.55, 0.55, 0.62))));
    vec3 o = c * light + about * (0.04 + 0.30 * pow(f, 4.0)) * shine * dark + lc * pow(max(dot(n, normalize(l - rd)), 0.0), hard) * shine * 0.35 * sh;
    return o + vec3(1.0, 0.75, 0.45) * pow(f, 3.0) * max(dot(n, normalize(vec3(0.8, 0.3, -0.5))), 0.0) * 0.6;
}
vec3 behind(vec3 rd) {      // the room, out of focus
    vec2 s = rd.xy / max(-rd.z, 0.1);
    vec3 c = mix(vec3(0.36, 0.25, 0.18), vec3(0.56, 0.42, 0.31), smoothstep(-0.6, 0.5, s.y));
    c = mix(c, vec3(1.15, 1.25, 1.35), smoothstep(0.03, -0.03, max(abs(s.x + 0.42) - 0.20, abs(s.y - 0.10) - 0.20)) * smoothstep(0.008, 0.022, abs(s.x + 0.42)));
    c = mix(c, vec3(0.10, 0.24, 0.26), smoothstep(0.04, -0.04, max(abs(s.x - 0.45) - 0.26, s.y + 0.02)));
    return (c + vec3(1.1, 0.65, 0.28) * 0.5 * smoothstep(0.10, 0.02, length((s - vec2(0.36, 0.16)) * vec2(1.0, 1.2)))) * 0.55;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 ro = u_eye.xyz;
    vec3 w = normalize(u_aim.xyz - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    vec3 rd = normalize(w * u_view.z + u * s.x + v * s.y);
    vec3 back = behind(rd);
    vec3 col = back;
    vec3 l = normalize(vec3(-0.62, 0.78, 0.50));
    float t = 3.0;
    float job = 0.0;
    float id = 0.0;
    float sh = 1.0;
    float dark = 1.0;
    float st = 0.05;
    vec3 p = ro;
    vec3 n = vec3(0.0);
    vec3 q = ro + rd * t;
    for (int i = 0; i < 170; i++) {     // one loop: the way to the surface, its slope, what is near it, the way to the light
        vec2 h = map(q);
        if (job < 0.5) {
            if (h.x < 0.0009 * t) { id = h.y; p = q; job = 1.0; q = p + vec3(1.0, -1.0, -1.0) * 0.004; }
            else {
                t += h.x * 0.92;
                if (t > 30.0 || i > 125) break;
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
            else { n = normalize(n); q = p + n * 0.22; }
        }
        else if (job < 5.5) { dark = clamp(h.x / 0.22, 0.0, 1.0) * 0.72 + 0.28; job = 6.0; q = p + n * 0.02 + l * st; }
        else {
            sh = min(sh, 9.0 * h.x / st);
            st += clamp(h.x, 0.05, 0.4);
            if (sh < 0.02 || st > 6.0) break;
            q = p + n * 0.02 + l * st;
        }
    }
    if (id > 0.5) col = mix(shade(p, rd, id, n, clamp(sh, 0.0, 1.0), dark), back, smoothstep(13.0, 22.0, t) * (id > 29.0 ? 1.0 : 0.0));
    col = col * 1.1 / (1.0 + max(max(col.r, col.g), col.b) * 0.32);
    col = pow(max(col, 0.0), vec3(0.50));
    col = mix(col, col * col * (3.0 - 2.0 * col), 0.40);
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}

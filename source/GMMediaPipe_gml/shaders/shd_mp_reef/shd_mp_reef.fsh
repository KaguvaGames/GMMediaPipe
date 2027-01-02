// A coral reef under water, for the page "Another world": sand with moving light, corals, rays from above.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;        // aspect, seconds, zoom, 0
uniform vec4 u_eye;
uniform vec4 u_aim;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.0) / max(length(p / (r * r)), 0.0001); }
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return length(q - d * h) - mix(r1, r2, h); }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float ground(vec2 p) {
    float far = smoothstep(-4.0, -15.0, p.y);
    float side = smoothstep(3.0, 9.0, abs(p.x + 0.4));
    return -4.6 + 1.5 * noise(p * 0.22 + 2.0) + (far * 2.3 + side * 1.6) * (0.4 + noise(p * 0.35 + 9.0)) + 0.025 * sin(p.y * 7.0 + 2.0 * noise(p * 1.3));
}
vec2 best;
vec3 tone;
void add(float d, float m, vec3 c) { if (d < best.x) { best = vec2(d, m); tone = c; } }
vec2 map(vec3 p) {
    float g = ground(p.xz);
    best = vec2((p.y - g) * 0.72, 1.0);
    tone = vec3(0.0);
    vec2 id = floor(p.xz / 2.3 + 0.5);
    vec2 f = p.xz - id * 2.3;
    float h = hash(id + 11.0);
    float k = hash(id + 3.7);
    if (abs(id.x) < 0.5 && id.y > -3.0) return best;
    if (id.y > 0.5) return best;
    f -= (vec2(hash(id + 5.0), hash(id + 8.0)) - 0.5) * 0.7;
    float far = length(f) - 1.05;
    vec2 c2 = p.xz - f;
    vec3 q = vec3(f.x, p.y - ground(c2), f.y);
    float s = 0.75 + 0.55 * k;
    q /= s;
    vec3 a = h < 0.30 ? vec3(0.95, 0.22, 0.34) : (h < 0.52 ? vec3(1.0, 0.50, 0.10) : (h < 0.74 ? vec3(0.55, 0.20, 0.80) : vec3(0.95, 0.75, 0.15)));
    float d = 9.0;
    float kind = fract(h * 7.3);
    if (q.y > 2.6) { add((q.y - 2.3) * s * 0.7, 0.0, a); return best; }
    if (kind < 0.33) {              // brain coral
        d = ball(q - vec3(0.0, 0.15, 0.0), vec3(0.80, 0.68, 0.80));
        if (d < 0.2) d -= 0.045 * smoothstep(0.35, 0.65, abs(sin(noise(q.xz * 3.2 + q.y * 2.0) * 16.0)));
        add(d * s * 0.7, 2.0, a);
    }
    else if (kind < 0.66) {         // tubes
        d = 9.0;
        for (int i = 0; i < 5; i++) {
            float n = float(i);
            float r = n * 1.2566 + k * 6.0;
            vec3 o = vec3(cos(r), 0.0, sin(r)) * 0.22;
            vec3 t = vec3(cos(r) * 0.50, 0.9 + 0.75 * fract(n * 0.37 + k), sin(r) * 0.50);
            float e = cone(q, o, t, 0.11, 0.17);
            e = max(e, 0.10 - length(q - t - vec3(0.0, 0.08, 0.0)));
            d = min(d, e);
        }
        add(d * s * 0.8, 3.0, a);
    }
    else {                          // branches
        d = cone(q, vec3(0.0), vec3(0.0, 0.5, 0.0), 0.14, 0.11);
        vec3 b = q;
        for (int i = 0; i < 3; i++) {
            float r = 2.0 + float(i) * 1.7 + k * 5.0;
            float cc = cos(r);
            float ss = sin(r);
            b.xz = mat2(cc, -ss, ss, cc) * b.xz;
            b.x = abs(b.x);
            float y = 0.30 + 0.38 * float(i);
            d = soft(d, cone(b, vec3(0.02 + 0.20 * float(i), y, 0.0), vec3(0.42 + 0.14 * float(i), y + 0.55, 0.06), 0.095, 0.060), 0.07);
        }
        add(d * s * 0.75, 4.0, a);
    }
    if (far > 0.3) best.x = min(best.x, max(far * 0.9, 0.25));
    return best;
}
float caustic(vec2 p) {
    p *= 1.1;
    float t = u_view.y * 0.55;
    vec2 q = p;
    for (int i = 0; i < 3; i++) {
        float k = t * (1.0 - 0.28 * float(i));
        q = p + vec2(cos(k - q.x) + sin(k + q.y), sin(k - q.y) + cos(k + q.x));
    }
    float n = abs(sin(q.x * 1.5) * sin(q.y * 1.5));
    return pow(1.0 - n, 5.0);
}
vec3 water(vec3 d) {
    vec3 c = mix(vec3(0.010, 0.16, 0.30), vec3(0.06, 0.52, 0.72), smoothstep(-0.25, 0.42, d.y));
    c += vec3(0.50, 0.85, 0.80) * pow(max(dot(d, normalize(vec3(-0.30, 0.62, -0.75))), 0.0), 9.0) * 0.9;
    return c;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 ro = u_eye.xyz;
    vec3 w = normalize(u_aim.xyz - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    vec3 rd = normalize(w * u_view.z + u * s.x + v * s.y);
    vec3 col = water(rd);
    vec3 l = normalize(vec3(-0.45, 0.85, 0.35));
    float t = 7.0;
    float job = 0.0;
    float id = 0.0;
    vec3 own = vec3(0.0);
    vec3 p = ro;
    vec3 n = vec3(0.0);
    vec3 q = ro + rd * t;
    float e0 = 0.008;
    float dark = 1.0;
    float sh = 1.0;
    float st = 0.08;
    for (int i = 0; i < 130; i++) {
        vec2 h = map(q);
        if (job < 0.5) {
            if (h.x < 0.0012 * t) { id = h.y; own = tone; p = q; job = 1.0; q = p + vec3(1.0, -1.0, -1.0) * e0; }
            else { t += h.x; if (t > 40.0 || i > 100) break; q = ro + rd * t; }
        }
        else if (job < 4.5) {
            vec3 e = job < 1.5 ? vec3(1.0, -1.0, -1.0) : (job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
            n += e * h.x;
            job += 1.0;
            if (job < 2.5) q = p + vec3(-1.0, -1.0, 1.0) * e0;
            else if (job < 3.5) q = p + vec3(-1.0, 1.0, -1.0) * e0;
            else if (job < 4.5) q = p + vec3(1.0) * e0;
            else { n = normalize(n); q = p + n * 0.30; }
        }
        else if (job < 5.5) { dark = clamp(h.x / 0.24, 0.0, 1.0) * 0.7 + 0.3; job = 6.0; q = p + n * 0.05 + l * st; }
        else { sh = min(sh, 6.0 * h.x / st); st += clamp(h.x, 0.08, 0.5); if (sh < 0.03 || st > 3.0) break; q = p + n * 0.05 + l * st; }
    }
    if (id > 0.5) {
        sh = clamp(sh, 0.0, 1.0);
        vec3 c = mix(vec3(0.62, 0.52, 0.36), vec3(0.80, 0.70, 0.50), noise(p.xz * 6.0));
        if (id > 1.5) {
            c = own * (0.55 + 0.6 * noise(p.xy * 9.0 + p.z * 7.0));
            float top = smoothstep(0.0, 1.0, n.y);
            c = mix(c * 0.55, c * 1.15, top);
            if (id > 3.5) c = mix(c, vec3(1.0, 0.92, 0.80), smoothstep(0.35, 0.75, noise(p.xz * 18.0 + p.y * 13.0)) * 0.6);
            if (id > 2.5 && id < 3.5) c *= 0.75 + 0.35 * sin(p.y * 22.0);
        }
        float cau = caustic(p.xz * 1.2 + p.y * 0.5);
        vec3 light = vec3(0.75, 1.0, 0.92) * (max(dot(n, l), 0.0) * sh * (1.15 + 2.6 * cau)) + vec3(0.10, 0.34, 0.46) * (0.9 + 0.6 * n.y) * dark;
        float f = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
        col = c * light + vec3(0.20, 0.55, 0.65) * f * 0.35 * dark;
        col = mix(water(rd), col, exp(-max(t - 6.0, 0.0) * vec3(0.105, 0.072, 0.060)));
    }
    // rays from above
    vec2 o = vec2(-1.6, 2.2);
    vec2 e = s - o;
    float a = e.x / max(-e.y, 0.1);
    float ray = noise(vec2(a * 9.0 + u_view.y * 0.16, u_view.y * 0.25)) * 0.6 + noise(vec2(a * 23.0 - u_view.y * 0.22, 4.0 + u_view.y * 0.3)) * 0.4;
    col += vec3(0.30, 0.62, 0.60) * smoothstep(0.42, 0.95, ray) * smoothstep(-1.3, 0.9, s.y) * 0.55;
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.28);
    col = pow(max(col, 0.0), vec3(0.52));
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}

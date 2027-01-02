// One fruit, whole or one half of it: a ball that is worked out for every point, with its inside where it is cut.
precision highp float;
varying vec2 v_uv;          // 0..1 over a square a little wider than the fruit
uniform vec4 u_kind;        // which fruit (0 melon, 1 orange, 2 kiwi, 3 lemon, 4 dragon fruit, 5 plum), cut (0 whole, 1 half), how long it is, seconds
uniform vec4 u_side;        // the fruit's own axes on the screen: x to the right, y up, z to the viewer
uniform vec4 u_up;          // the way out of the cut
uniform vec4 u_near;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 skin(vec3 q, out float bump, out float gloss) {
    float k = u_kind.x;
    float n = noise(q.xy * 5.0 + q.z * 3.0) * 0.6 + noise(q.yz * 11.0 + q.x * 7.0) * 0.4;
    bump = 0.0;
    gloss = 0.6;
    if (k < 0.5) {
        float a = atan(q.z, q.x) * 1.9099;
        float w = abs(fract(a + 0.16 * (noise(vec2(q.y * 6.0, floor(a))) - 0.5)) - 0.5) * 2.0;
        return mix(vec3(0.015, 0.10, 0.02), vec3(0.20, 0.46, 0.08), smoothstep(0.35, 0.62, w + 0.35 * (n - 0.5)));
    }
    if (k < 1.5) { bump = 1.0; return mix(vec3(0.95, 0.30, 0.01), vec3(1.0, 0.42, 0.03), n); }
    if (k < 2.5) { bump = 0.6; gloss = 0.12; return mix(vec3(0.15, 0.085, 0.03), vec3(0.33, 0.21, 0.08), n); }
    if (k < 3.5) { bump = 0.7; return mix(vec3(0.95, 0.68, 0.03), vec3(1.0, 0.80, 0.10), n); }
    if (k < 4.5) { float s = abs(fract(atan(q.z, q.x) * 0.955 + q.y * 1.5) - 0.5) + 0.5 * abs(fract(q.y * 2.2) - 0.5); return mix(vec3(0.85, 0.04, 0.26), vec3(0.45, 0.60, 0.10), smoothstep(0.54, 0.68, s)); }
    gloss = 1.0;
    return mix(vec3(0.20, 0.02, 0.14), vec3(0.42, 0.04, 0.16), n);
}
// the inside at r 0..1 from the middle and the angle a
vec3 inside(vec2 c, out float wet) {
    float k = u_kind.x;
    float r = length(c);
    float a = atan(c.y, c.x);
    float n = noise(c * 16.0);
    wet = 1.0;
    if (k < 0.5) {
        vec3 m = mix(vec3(0.95, 0.07, 0.07), vec3(0.80, 0.03, 0.05), n) * (0.9 + 0.25 * r);
        float i = floor(a * 2.546 + 0.5);
        for (int j = 0; j < 2; j++) {
            float ring = 0.42 + 0.24 * float(j);
            float b = (floor(a * (1.59 + 0.96 * float(j)) + 0.5)) / (1.59 + 0.96 * float(j));
            vec2 s = c - ring * vec2(cos(b), sin(b));
            s = vec2(dot(s, vec2(cos(b), sin(b))), dot(s, vec2(-sin(b), cos(b))));
            m = mix(m, vec3(0.015, 0.008, 0.005), smoothstep(0.050, 0.038, length(s * vec2(0.62, 1.15))));
        }
        m = mix(m, vec3(0.92, 0.95, 0.70), smoothstep(0.84, 0.90, r));
        return mix(m, vec3(0.10, 0.34, 0.05), smoothstep(0.94, 0.965, r));
    }
    if (k < 1.5 || (k > 2.5 && k < 3.5)) {
        vec3 m = k < 2.0 ? vec3(1.0, 0.36, 0.015) : vec3(1.0, 0.78, 0.10);
        float s = abs(fract(a * 1.5915) - 0.5);          // ten parts
        float fibre = noise(vec2(a * 14.0, r * 5.0));
        m *= 0.80 + 0.45 * fibre;
        float wall = (0.5 - s) * r;
        m = mix(vec3(1.0, 0.86, 0.60), m, smoothstep(0.012, 0.030, wall) * smoothstep(0.08, 0.13, r) * smoothstep(0.87, 0.83, r));
        return mix(m, k < 2.0 ? vec3(0.98, 0.36, 0.02) : vec3(1.0, 0.72, 0.04), smoothstep(0.94, 0.965, r));
    }
    if (k < 2.5) {
        float ray = noise(vec2(a * 9.0, 1.0));
        vec3 m = mix(vec3(0.30, 0.62, 0.04), vec3(0.52, 0.78, 0.12), ray * smoothstep(0.2, 0.7, r));
        m = mix(vec3(0.86, 0.92, 0.55), m, smoothstep(0.20, 0.36, r + 0.06 * ray));
        float b = (floor(a * 3.5 + 0.5)) / 3.5;
        for (int j = 0; j < 2; j++) {
            float g = b + (j == 0 ? 0.0 : 0.143);
            vec2 d = vec2(cos(g), sin(g));
            vec2 s = c - (0.40 + 0.11 * float(j)) * d;
            m = mix(m, vec3(0.012), smoothstep(0.046, 0.034, length(vec2(dot(s, d) * 0.6, dot(s, vec2(-d.y, d.x)) * 1.3))));
        }
        return mix(m, vec3(0.20, 0.12, 0.05), smoothstep(0.93, 0.96, r));
    }
    if (k < 4.5) {
        vec3 m = vec3(0.96, 0.94, 0.93);
        vec2 g = c * 11.0;
        vec2 i = floor(g);
        vec2 f = fract(g) - 0.5 - 0.5 * (vec2(hash(i), hash(i + 7.0)) - 0.5);
        m = mix(m, vec3(0.02), smoothstep(0.17, 0.11, length(f)) * step(r, 0.80));
        return mix(m, vec3(0.90, 0.05, 0.32), smoothstep(0.88, 0.93, r));
    }
    vec3 m = mix(vec3(0.95, 0.42, 0.06), vec3(0.80, 0.16, 0.06), smoothstep(0.3, 0.9, r)) * (0.85 + 0.3 * noise(vec2(a * 8.0, r * 3.0)));
    m = mix(vec3(0.20, 0.07, 0.03) * (0.7 + 0.6 * n), m, smoothstep(0.30, 0.34, length(c * vec2(1.0, 0.8))));
    return mix(m, vec3(0.25, 0.02, 0.12), smoothstep(0.94, 0.97, r));
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(1.6, -1.6);
    // into the fruit's own space, where it is a ball
    vec3 k = vec3(1.0, 1.0 / u_kind.z, 1.0);
    vec3 o = vec3(dot(vec3(s, 3.0), u_side.xyz), dot(vec3(s, 3.0), u_near.xyz), dot(vec3(s, 3.0), u_up.xyz)) * k;
    vec3 d = vec3(-u_side.z, -u_near.z, -u_up.z) * k;
    float a = dot(d, d);
    float b = dot(o, d);
    float c = dot(o, o) - 1.0;
    float e = b * b - a * c;
    vec4 col = vec4(0.0);
    vec3 l = normalize(vec3(-0.45, 0.65, 0.70));
    if (e > 0.0) {
        float t = (-b - sqrt(e)) / a;
        vec3 q = o + d * t;
        vec3 n;
        vec3 m;
        float gloss = 0.6;
        float bump = 0.0;
        float edge = smoothstep(0.0, 0.07, e / a);
        bool ok = true;
        if (u_kind.y > 0.5 && q.z > 0.0) {
            float u = -o.z / d.z;
            vec3 w = o + d * u;
            if (d.z < 0.0 && dot(w.xy, w.xy) < 1.0) {
                float wet;
                m = inside(w.xy, wet);
                n = normalize(u_up.xyz + 0.10 * vec3(noise(w.xy * 22.0) - 0.5, noise(w.yx * 22.0 + 5.0) - 0.5, 0.0));
                gloss = 0.75;
                edge = smoothstep(0.0, 0.025, 1.0 - dot(w.xy, w.xy)) * 1.0;
                q = w;
            }
            else ok = false;
        }
        else {
            m = skin(q, bump, gloss);
            vec3 g = q * k;
            g.xy += bump * 0.16 * (vec2(noise(q.xy * 26.0 + q.z * 19.0), noise(q.yz * 26.0 + q.x * 23.0)) - 0.5);
            n = normalize(u_side.xyz * g.x + u_near.xyz * g.y + u_up.xyz * g.z);
        }
        if (ok) {
            float up = 0.5 + 0.5 * n.y;
            vec3 light = vec3(1.0, 0.93, 0.84) * 2.0 * max(dot(n, l) * 0.85 + 0.15, 0.0) + mix(vec3(0.22, 0.16, 0.14), vec3(0.44, 0.50, 0.60), up);
            vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
            float f = pow(1.0 - max(n.z, 0.0), 3.0);
            vec3 x = m * light + vec3(1.0) * gloss * (pow(max(dot(r, l), 0.0), 30.0) * 0.9 + 0.5 * smoothstep(0.62, 0.72, r.y) * smoothstep(0.5, 0.35, abs(r.x + 0.25)) * 0.35) + vec3(0.8, 0.9, 1.0) * f * (0.25 + 0.5 * gloss) * (0.3 + 0.7 * up);
            x = x / (1.0 + max(max(x.r, x.g), x.b) * 0.30);
            x = pow(max(x, 0.0), vec3(0.52));
            col = vec4(x, edge);
        }
    }
    gl_FragColor = col;
}

precision highp float;
varying vec3 v_p;
varying vec3 v_n;
varying vec4 v_c;
varying vec3 v_w;
uniform vec4 u_look;    // kind, seconds, the camera's z, how dim
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float caustic(vec2 p) {
    float t = u_look.y * 0.55;
    vec2 q = p;
    for (int i = 0; i < 3; i++) {
        float k = t * (1.0 - 0.28 * float(i));
        q = p + vec2(cos(k - q.x) + sin(k + q.y), sin(k - q.y) + cos(k + q.x));
    }
    return pow(1.0 - abs(sin(q.x * 1.5) * sin(q.y * 1.5)), 5.0);
}
void main()
{
    float s = v_p.x;
    float h = v_p.y;
    float y = v_p.z;
    float fin = v_c.r;
    float k = u_look.x;
    vec3 c;
    vec2 eye = vec2(s - 0.130, y - 0.035);
    float big = 0.040;
    if (k < 0.5) {          // orange with white bands
        c = mix(vec3(1.0, 0.27, 0.01), vec3(1.0, 0.42, 0.04), h * 0.5 + 0.5);
        float b = min(min(abs(s - 0.27 - 0.03 * h * h), abs(s - 0.56 + 0.05 * h)), abs(s - 0.86));
        c = mix(c, vec3(0.01), smoothstep(0.072, 0.062, b));
        c = mix(c, vec3(0.95, 0.97, 1.0), smoothstep(0.050, 0.042, b));
        if (fin > 0.5) c = mix(vec3(1.0, 0.33, 0.02), vec3(0.01), smoothstep(0.75, 0.85, abs(h)));
    }
    else if (k < 1.5) {     // blue with a dark mark and a yellow tail
        c = mix(vec3(0.02, 0.10, 0.85), vec3(0.03, 0.25, 1.0), h * 0.5 + 0.5);
        float m = smoothstep(0.10, 0.07, abs(h - 0.35 + 0.9 * (s - 0.55) * (s - 0.55)) - 0.16 * smoothstep(0.15, 0.4, s));
        c = mix(c, vec3(0.005, 0.01, 0.06), m * step(0.16, s));
        c = mix(c, vec3(1.0, 0.80, 0.05), smoothstep(0.88, 0.92, s));
        if (fin > 0.5 && s < 0.9) c = mix(c, vec3(0.01, 0.02, 0.10), smoothstep(0.7, 0.9, abs(h)));
    }
    else if (k < 2.5) {     // yellow
        c = mix(vec3(1.0, 0.70, 0.02), vec3(1.0, 0.85, 0.15), h * 0.5 + 0.5);
        c = mix(c, vec3(0.01), smoothstep(0.045, 0.035, abs(s - 0.135)) * (1.0 - fin));
        c = mix(c, vec3(0.95), smoothstep(0.03, 0.02, abs(s - 0.22)) * (1.0 - fin));
    }
    else if (k < 3.5) {     // silver
        c = mix(vec3(0.75, 0.85, 0.90), vec3(0.06, 0.25, 0.35), smoothstep(0.1, 0.6, h));
        c = mix(c, vec3(1.0, 0.25, 0.20), smoothstep(0.10, 0.05, abs(h - 0.10)) * step(0.25, s) * 0.8);
    }
    else {                  // whale
        float g = smoothstep(-0.20, 0.12, h + 0.10 * sin(s * 9.0));
        c = mix(vec3(0.72, 0.80, 0.84), vec3(0.055, 0.12, 0.19), g);
        c *= mix(0.72 + 0.28 * smoothstep(0.2, 0.6, abs(sin(h * 42.0))), 1.0, smoothstep(0.45, 0.60, s) + g);
        c += 0.10 * smoothstep(0.62, 0.85, noise(vec2(s * 46.0, h * 9.0))) * g;
        eye = vec2(s - 0.205, h + 0.16) * vec2(1.0, 0.16);
        big = 0.0085;
        if (fin > 0.5) c = vec3(0.07, 0.14, 0.21);
    }
    vec3 n = normalize(v_n);
    vec3 v = normalize(vec3(0.0, 0.0, u_look.z) - v_w);
    if (fin > 0.5) n = normalize(dot(n, v) < 0.0 ? vec3(0.0, 1.2, 0.5) - n : vec3(0.0, 1.2, 0.5) + n);
    float e = length(eye);
    float gloss = 0.5;
    if (fin < 0.5 && e < big) { c = e < big * 0.66 ? vec3(0.005) : (k < 1.5 || k > 2.5 ? vec3(0.9, 0.85, 0.7) : vec3(0.9, 0.6, 0.1)); if (length(eye + vec2(big * 0.25, -big * 0.3)) < big * 0.22) c = vec3(1.6); }
    if (fin < 0.5 && k < 3.5) c *= 0.86 + 0.20 * smoothstep(0.35, 0.60, length(fract(vec2(s * 26.0 + 0.5 * mod(floor(h * 9.0), 2.0), h * 9.0)) - 0.5));
    if (fin > 0.5) c *= 0.80 + 0.30 * sin(h * 24.0 + s * 9.0);
    vec3 l = normalize(vec3(-0.45, 0.85, 0.35));
    float cau = caustic(v_w.xz * 1.4 + v_w.y * 0.6) * smoothstep(-0.1, 0.5, n.y);
    vec3 light = vec3(0.90, 1.0, 0.95) * (max(dot(n, l) * 0.8 + 0.2, 0.0) * 1.15 + cau * 1.3) + vec3(0.14, 0.36, 0.46) * (1.0 + 0.5 * n.y);
    vec3 x = c * light + vec3(0.5, 0.8, 0.9) * (pow(max(dot(n, normalize(l + v)), 0.0), 26.0) * gloss + 0.20 * pow(1.0 - abs(dot(n, v)), 3.0));
    float far = u_look.z - v_w.z;
    vec3 sea = mix(vec3(0.015, 0.22, 0.38), vec3(0.06, 0.50, 0.70), smoothstep(-3.0, 3.0, v_w.y));
    x = mix(sea, x, exp(-max(far - 5.0, 0.0) * vec3(0.095, 0.066, 0.056)));
    x = x / (1.0 + max(max(x.r, x.g), x.b) * 0.28);
    gl_FragColor = vec4(pow(max(x, 0.0), vec3(0.52)), 1.0);
}

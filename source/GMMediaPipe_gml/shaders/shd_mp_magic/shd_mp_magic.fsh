// Fire on a palm, light around the other hand, a ball of both: drawn over the camera's picture, which they light up.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_view;        // aspect, seconds, darker (0..1), a flash (0..1)
uniform vec4 u_fire;        // where (x across the height, y), how big, how strong
uniform vec4 u_bolt;        // the same for the other hand
uniform vec4 u_ball;        // the same for the ball
uniform vec4 u_wind;        // how the fire is blown aside (x, y), the ball's turn

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; a *= 0.5; } return s; }
// one tongue of fire, seen as heat: 0 cold, 1 white
float fire(vec2 p, float t) {
    p.x -= u_wind.x * max(p.y, 0.0) * max(p.y, 0.0);
    vec2 q = p * 1.9 - vec2(0.0, t * 2.3);
    vec2 w = vec2(cloud(q), cloud(q + vec2(7.3, 1.7))) - 0.5;
    p += w * vec2(0.55, 0.45) * smoothstep(-0.5, 0.9, p.y);
    float n = cloud(vec2(p.x * 3.2, p.y * 1.7) - vec2(0.0, t * 3.4));
    float body = length(vec2(p.x * (1.55 + 0.55 * max(p.y, 0.0)), p.y > 0.0 ? p.y * 0.56 : p.y * 1.7));
    float h = 1.06 - body + (n - 0.5) * 1.15 * smoothstep(-0.35, 0.7, p.y);
    h -= 0.34 * smoothstep(0.25, -0.75, p.y) + 0.10;       // thin where it starts
    return clamp(h, 0.0, 1.0);
}
vec3 heat(float h) {        // red, orange, yellow, white
    vec3 c = mix(vec3(0.0), vec3(1.1, 0.10, 0.01), smoothstep(0.02, 0.22, h));
    c = mix(c, vec3(2.2, 0.62, 0.06), smoothstep(0.16, 0.42, h));
    c = mix(c, vec3(3.0, 1.75, 0.45), smoothstep(0.36, 0.66, h));
    return mix(c, vec3(3.4, 3.0, 2.0), smoothstep(0.62, 0.95, h));
}
float lit(vec2 s, vec4 l, float reach) { float d = length(s - l.xy) / max(l.z, 0.001); return l.w / (1.0 + d * d * reach); }
void main() {
    vec2 s = vec2(v_uv.x * u_view.x, v_uv.y);
    float t = u_view.y;
    // hot air bends the picture
    vec2 f = (s - u_fire.xy) / max(u_fire.z, 0.001);
    f.y = -f.y;
    vec2 bend = (vec2(noise(s * 26.0 + vec2(0.0, t * 7.0)), noise(s * 26.0 + vec2(5.0, t * 7.0))) - 0.5) * 0.010 * u_fire.w * smoothstep(2.6, 0.6, length(f - vec2(0.0, 1.0)));
    vec2 b = (s - u_ball.xy) / max(u_ball.z, 0.001);
    float r = length(b);
    bend += -normalize(b + 0.0001) * 0.045 * u_ball.w * u_ball.z * 3.0 * smoothstep(1.9, 1.0, r) * smoothstep(0.2, 1.0, r);
    vec3 c = texture2D(gm_BaseTexture, v_uv + bend / vec2(u_view.x, 1.0)).rgb;
    c = c * c;                          // light adds up before the eye's curve
    c *= 1.0 - u_view.z * (0.42 + 0.35 * smoothstep(0.3, 1.0, length(s - vec2(u_view.x * 0.5, 0.5))));
    float flicker = 0.86 + 0.14 * noise(vec2(t * 11.0, 1.0)) + 0.08 * sin(t * 37.0);
    vec3 l = vec3(3.4, 1.25, 0.30) * lit(s, u_fire + vec4(0.0, -u_fire.z * 0.5, 0.0, 0.0), 0.30) * flicker;
    l += vec3(0.50, 1.25, 3.6) * lit(s, u_bolt, 0.30) * (0.8 + 0.4 * noise(vec2(t * 23.0, 9.0)));
    l += vec3(3.0, 1.9, 3.2) * lit(s, u_ball, 0.16);
    c = c * (1.0 + l) + l * 0.010;
    // the fire
    if (u_fire.w > 0.01 && abs(f.x) < 2.2 && f.y > -1.2 && f.y < 3.0) {
        float h = fire(f / (0.35 + 0.65 * u_fire.w), t) * smoothstep(0.0, 0.25, u_fire.w);
        float h2 = fire(f / (0.35 + 0.65 * u_fire.w) * 1.25 + vec2(0.13, 0.05), t * 1.13 + 5.0) * smoothstep(0.0, 0.25, u_fire.w);
        c = mix(c, vec3(0.0), 0.35 * smoothstep(0.1, 0.5, h));
        c += heat(h) * 0.66 + heat(h2) * 0.30;
    }
    // the light of the other hand: a small sun with threads
    vec2 g = (s - u_bolt.xy) / max(u_bolt.z, 0.001);
    float k = length(g);
    if (u_bolt.w > 0.01 && k < 2.4) {
        float a = atan(g.y, g.x);
        float n = cloud(vec2(a * 1.3 + 2.0 * sin(k * 3.0 - t * 3.0), k * 3.0 - t * 2.2)) ;
        float core = smoothstep(0.50, 0.05, k);
        float web = smoothstep(0.055, 0.0, abs(n - 0.5)) * smoothstep(1.15, 0.25, k);
        c += (vec3(0.25, 0.75, 2.6) * web * 1.5 + vec3(0.9, 1.8, 3.4) * core * core + vec3(0.10, 0.35, 1.2) * smoothstep(1.3, 0.0, k) * 0.55) * u_bolt.w;
    }
    // the ball: two streams that turn into each other
    if (u_ball.w > 0.01 && r < 2.6) {
        float z = sqrt(max(1.0 - r * r, 0.0));
        float a = atan(b.y, b.x) + u_wind.z + 2.6 * (1.0 - r);
        float n = cloud(vec2(cos(a), sin(a)) * (1.4 + 2.0 * r) + vec2(t * 0.7, -t));
        float side = 0.5 + 0.5 * sin(a * 2.0 + 4.0 * (n - 0.5));
        vec3 m = mix(vec3(2.9, 0.85, 0.10), vec3(0.25, 0.90, 3.4), smoothstep(0.35, 0.65, side));
        float in_ = smoothstep(1.02, 0.94, r);
        float rim = exp(-abs(r - 0.97) * 13.0);
        vec3 o = m * (0.25 + 1.1 * smoothstep(0.35, 0.75, n)) * in_ + vec3(3.0, 2.6, 2.8) * smoothstep(0.34, 0.0, r);
        o += m * rim * 1.6 + m * exp(-max(r - 1.0, 0.0) * 3.2) * 0.45 * step(1.0, r);
        o += vec3(1.5) * pow(clamp(0.5 - 0.6 * b.x - 0.6 * b.y + 0.3 * z, 0.0, 1.0), 9.0) * in_;
        c = mix(c, c * 0.25, in_ * u_ball.w) + o * u_ball.w;
    }
    c += vec3(1.5, 1.35, 1.6) * u_view.w * u_view.w * 2.0;
    c = c / (1.0 + max(max(c.r, c.g), c.b) * 0.22);
    gl_FragColor = vec4(sqrt(max(c, 0.0)), 1.0);
}

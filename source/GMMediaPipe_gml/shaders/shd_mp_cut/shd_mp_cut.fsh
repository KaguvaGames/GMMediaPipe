// The camera's picture, divided by MediaPipe's mask: the person (with the light of the water on her), or the room without her.
precision highp float;
varying vec2 v_uv;
uniform sampler2D u_mask;
uniform vec4 u_view;        // what (0 the person, 1 a tile of the room), seconds, how much of the water is there, how bright the tile is
uniform vec4 u_tile;        // the tile: left, top, width, height in the picture
float caustic(vec2 p) {
    float t = u_view.y * 0.55;
    vec2 q = p;
    for (int i = 0; i < 3; i++) {
        float k = t * (1.0 - 0.28 * float(i));
        q = p + vec2(cos(k - q.x) + sin(k + q.y), sin(k - q.y) + cos(k + q.x));
    }
    return pow(1.0 - abs(sin(q.x * 1.5) * sin(q.y * 1.5)), 5.0);
}
void main() {
    float m = 0.0;
    for (int i = 0; i < 9; i++) m += texture2D(u_mask, v_uv + vec2(mod(float(i), 3.0) - 1.0, floor(float(i) / 3.0) - 1.0) * vec2(0.0022, 0.0035)).a;
    m /= 9.0;
    // small holes in the middle of the person (an eye, a bright button) are closed: nearly everything around them is person
    float r = 0.0;
    for (int i = 0; i < 16; i++) { float a = float(i) * 0.3927; r += texture2D(u_mask, v_uv + vec2(cos(a), sin(a) * 1.78) * (mod(float(i), 2.0) < 0.5 ? 0.030 : 0.022)).a; }
    m = max(m, smoothstep(0.70, 0.86, r / 16.0));
    vec3 c = texture2D(gm_BaseTexture, v_uv).rgb;
    if (u_view.x < 0.5) {
        float a = smoothstep(0.50, 0.78, m);
        float g = dot(c, vec3(0.3, 0.55, 0.15));
        vec3 wet = mix(c, vec3(g), 0.05) * vec3(0.80, 0.96, 1.05);
        wet += c * vec3(0.55, 0.85, 0.80) * caustic(v_uv * vec2(7.0, 4.5)) * 0.75 * smoothstep(1.1, 0.1, v_uv.y);
        wet = mix(wet, vec3(0.05, 0.42, 0.55), 0.05 + 0.10 * v_uv.y + 0.45 * (1.0 - smoothstep(0.70, 0.98, m)));
        gl_FragColor = vec4(mix(c, wet, u_view.z), a);
        return;
    }
    vec2 e = (v_uv - u_tile.xy) / u_tile.zw;
    float edge = min(min(e.x, 1.0 - e.x) * u_tile.z * 1.78, min(e.y, 1.0 - e.y) * u_tile.w);
    c *= u_view.w;
    c += vec3(0.45, 0.95, 1.0) * u_view.z * smoothstep(0.006, 0.0, edge) * 0.8;
    gl_FragColor = vec4(c, 1.0 - smoothstep(0.30, 0.62, m));
}

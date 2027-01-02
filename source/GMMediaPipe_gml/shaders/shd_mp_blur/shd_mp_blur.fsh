// A soft blur in one direction: twice, across and down, it makes light shine
varying vec2 v_uv;
uniform vec4 u_step;    // one step (x, y), how strong
void main() {
    vec3 c = texture2D(gm_BaseTexture, v_uv).rgb * 0.2;
    for (int i = 1; i < 7; i++) {
        float k = float(i);
        float w = 0.4 * exp(-k * k * 0.075) / 1.35 * 0.5;
        c += (texture2D(gm_BaseTexture, v_uv + u_step.xy * k).rgb + texture2D(gm_BaseTexture, v_uv - u_step.xy * k).rgb) * w;
    }
    gl_FragColor = vec4(c * u_step.z, 1.0);
}

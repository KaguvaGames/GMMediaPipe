// A fish of scr_mp_reef: it bends as it swims. The camera is the one of the drawn player.
attribute vec3 in_Position;     // along the body (nose +0.5), up, aside
attribute vec3 in_Normal;
attribute vec4 in_Colour;       // r: a fin, g: bends up and down (whales)
attribute vec2 in_TextureCoord; // along 0..1, up -1..1
varying vec3 v_p;
varying vec3 v_n;
varying vec4 v_c;
varying vec3 v_w;
uniform vec4 u_cam;     // the camera: x, y, z, zoom
uniform vec4 u_size;    // the picture: width, height; how far down the camera looks; seconds
uniform vec4 u_at;      // where: x, y, z, size
uniform vec4 u_to;      // its direction (x, y, z), how strongly it swims
uniform vec4 u_fin;     // kind, phase, tilt, 0
void main()
{
    vec3 p = in_Position;
    vec3 n = in_Normal;
    float s = 0.5 - p.x;
    float b = u_to.w * s * s * sin(u_fin.y - s * 3.2);
    float db = u_to.w * (2.0 * s * sin(u_fin.y - s * 3.2) - 3.2 * s * s * cos(u_fin.y - s * 3.2));
    if (in_Colour.g > 0.5) { p.y += b; n.y += db * n.x; n.x += db * in_Normal.y; }
    else { p.z += b; n.x += db * n.z; }
    vec3 f = normalize(u_to.xyz);
    vec3 r = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
    vec3 u = cross(r, f);
    u = normalize(u + r * u_fin.z);
    r = cross(f, u);
    vec3 w = u_at.xyz + (f * p.x + u * p.y + r * p.z) * u_at.w;
    v_n = f * n.x + u * n.y + r * n.z;
    v_p = vec3(in_TextureCoord, in_Position.y);
    v_c = in_Colour;
    v_w = w;
    vec3 d = w - u_cam.xyz;
    float c = cos(u_size.z);
    float k = sin(u_size.z);
    d.yz = vec2(d.y * c - d.z * k, d.y * k + d.z * c);
    float far = max(-d.z, 0.05);
    vec2 q = d.xy / far * u_cam.w * 0.5 * u_size.y;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(u_size.x * 0.5 + q.x, u_size.y * 0.5 - q.y, 0.0, 1.0);
    gl_Position.z = clamp(far / 60.0, 0.0, 1.0) * gl_Position.w;
}

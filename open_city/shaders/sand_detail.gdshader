shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 sand_color : source_color = vec4(0.72, 0.61, 0.42, 1.0);
float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 19.19);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
    float dune = noise2(UV * 12.0);
    float grains = noise2(UV * 190.0);
    float ripples = sin(UV.y * 95.0 + dune * 7.0) * 0.025;
    ALBEDO = sand_color.rgb * (0.78 + dune * 0.22 + grains * 0.08 + ripples);
    ROUGHNESS = 0.98;
}

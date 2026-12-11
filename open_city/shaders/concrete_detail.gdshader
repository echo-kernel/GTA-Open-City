shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 concrete_color : source_color = vec4(0.48, 0.49, 0.47, 1.0);
uniform float texture_scale = 1.0;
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
    float broad = noise2(UV * 8.0 * texture_scale);
    float pores = noise2(UV * 130.0 * texture_scale);
    float aggregate = noise2(UV * 42.0 * texture_scale);
    float mottling = 0.76 + broad * 0.20 + aggregate * 0.08 + pores * 0.06;
    ALBEDO = concrete_color.rgb * mottling;
    ROUGHNESS = 0.91;
}

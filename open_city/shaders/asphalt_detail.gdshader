shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D asphalt_texture : source_color, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, repeat_enable;
uniform vec4 asphalt_tint : source_color = vec4(0.20, 0.21, 0.22, 1.0);
uniform vec2 asphalt_uv_scale = vec2(40.0, 1.3);
uniform float normal_strength = 0.48;
uniform float wear_amount = 0.18;
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
    vec3 texel = texture(asphalt_texture, UV * asphalt_uv_scale).rgb;
    float grain = noise2(UV * 210.0) * 0.10 + noise2(UV * 48.0) * 0.08;
    float patch = noise2(UV * 7.0);
    float fine_wear = noise2(UV * 95.0);
    float value = 0.78 + grain + (patch - 0.5) * wear_amount + (fine_wear - 0.5) * 0.07;
    ALBEDO = texel * asphalt_tint.rgb * value;
    ROUGHNESS = 0.94;
    METALLIC = 0.0;
    NORMAL_MAP = texture(asphalt_normal, UV * asphalt_uv_scale).rgb;
    NORMAL_MAP_DEPTH = normal_strength;
}

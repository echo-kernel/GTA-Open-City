shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.012, 0.095, 0.17, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.035, 0.30, 0.39, 1.0);
uniform float wave_height = 0.16;
uniform float wave_speed = 0.72;
uniform float wave_scale = 0.035;
varying float wave_value;
void vertex() {
    float a = sin(VERTEX.x * wave_scale + TIME * wave_speed);
    float b = sin(VERTEX.z * wave_scale * 1.43 - TIME * wave_speed * 0.74);
    float c = sin((VERTEX.x + VERTEX.z) * wave_scale * 0.52 + TIME * 0.31);
    wave_value = (a * 0.52 + b * 0.34 + c * 0.14);
    VERTEX.y += wave_value * wave_height;
}
void fragment() {
    float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
    float crest = smoothstep(0.48, 0.92, wave_value);
    vec3 water = mix(deep_color.rgb, shallow_color.rgb, 0.28 + fresnel * 0.52 + crest * 0.12);
    ALBEDO = water;
    ROUGHNESS = 0.18;
    METALLIC = 0.12;
    SPECULAR = 0.82;
}

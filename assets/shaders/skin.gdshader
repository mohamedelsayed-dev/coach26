shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform vec4 albedo : source_color = vec4(0.55, 0.36, 0.24, 1.0);
uniform float wrap_amount : hint_range(0.0, 1.0) = 0.42;
uniform float roughness_v : hint_range(0.0, 1.0) = 0.62;
uniform float sheen : hint_range(0.0, 1.0) = 0.12;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness_v;
	SPECULAR = 0.18;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float thickness = pow(1.0 - abs(ndl), 3.0) * sheen;
	DIFFUSE_LIGHT += (ALBEDO * wrapped + vec3(0.35, 0.12, 0.08) * thickness) * LIGHT_COLOR * ATTENUATION / PI;
}

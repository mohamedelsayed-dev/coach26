shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform vec4 albedo : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform float weave : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float n = hash(floor(world_pos.xz * 240.0)) * 0.5 + hash(floor(world_pos.xy * 260.0)) * 0.5;
	ALBEDO = albedo.rgb * (1.0 - weave * 0.25 + weave * 0.35 * n);
	ROUGHNESS = 0.86 - 0.08 * n;
	SPECULAR = 0.12;
	METALLIC = 0.0;
}

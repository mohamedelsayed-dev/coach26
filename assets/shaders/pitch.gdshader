shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Mowing stripes and markings are computed from world position, not sampled
// from a texture, so they stay crisp all the way to the far touchline instead
// of averaging into flat green in the mipmaps.

uniform vec3 grass_a : source_color = vec3(0.145, 0.455, 0.135);
uniform vec3 grass_b : source_color = vec3(0.098, 0.335, 0.098);
uniform float stripe_width = 4.6;
uniform vec3 line_col : source_color = vec3(0.975, 0.985, 0.965);
uniform float line_glow = 0.32;
uniform vec2 half_size = vec2(34.0, 22.0);
uniform float circle_r = 9.15;
uniform float box_w = 16.5;
uniform float box_d = 16.5;
uniform float goal_w = 5.5;
uniform float goal_d = 5.5;
uniform float line_w = 0.13;

varying vec3 wpos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float line_mask(float d, float w, float aa) {
	return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, abs(d));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sw = stripe_width * 2.0;
	float u = wpos.x / sw;
	float aa = max(fwidth(u) * 1.1, 0.0008);
	float band = smoothstep(0.5 - aa, 0.5 + aa, fract(u));
	vec3 col = mix(grass_a, grass_b, band);

	float g = hash21(floor(wpos.xz * 2.0));
	col *= 0.95 + g * 0.10;
	float fine = hash21(floor(wpos.xz * 9.0));
	col *= 0.97 + fine * 0.06;

	float la = max(fwidth(wpos.x) * 1.4, 0.004);
	float lb = max(fwidth(wpos.z) * 1.4, 0.004);
	float m = 0.0;
	m = max(m, line_mask(abs(wpos.x) - half_size.x, line_w, la));
	m = max(m, line_mask(abs(wpos.z) - half_size.y, line_w, lb));
	m = max(m, line_mask(wpos.z, line_w, lb));
	m = max(m, line_mask(length(wpos.xz) - circle_r, line_w, la));
	m = max(m, line_mask(length(wpos.xz) - 0.12, line_w * 1.6, la));

	float bx = half_size.x - box_w;
	float bz = half_size.y - box_d;
	m = max(m, line_mask(abs(wpos.x) - bx, line_w, la) * step(abs(wpos.z), bz));
	m = max(m, line_mask(abs(wpos.z) - bz, line_w, lb) * step(abs(wpos.x), bx));

	float gx = half_size.x - goal_w;
	float gz = half_size.y - goal_d;
	m = max(m, line_mask(abs(wpos.x) - gx, line_w, la) * step(abs(wpos.z), gz));
	m = max(m, line_mask(abs(wpos.z) - gz, line_w, lb) * step(abs(wpos.x), gx));

	m = clamp(m, 0.0, 1.0);
	col = mix(col, line_col, m);

	ALBEDO = col;
	ROUGHNESS = 0.96;
	EMISSION = line_col * m * line_glow;
}

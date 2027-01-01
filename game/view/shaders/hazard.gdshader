shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ground a king has made dangerous. Each map has its own, all of them have the same red rim: do not stand in it.
// kind: 0 lava, 1 ink, 2 blood, 3 spores, 4 ice, 5 whirlpool, 6 under a saw, 7 quicksand, 8 a thundercloud.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform int kind = 0;
instance uniform float progress = 1.0;      // below 1 it is only announced
instance uniform float fade = 1.0;
varying vec2 at;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float n = texture(noise, at * 0.11 + vec2(t * 0.03, -t * 0.02)).r;
	float m = texture(noise, at * 0.23 - vec2(t * 0.04, t * 0.03)).r;
	float edge = 0.955 - 0.035 * sin(a * 5.0 + t) - 0.02 * sin(a * 9.0 - t * 1.3);
	if (kind >= 5 && kind <= 6) { edge = 0.96; }
	float inside = smoothstep(edge, edge - 0.03, r);
	float rim_line = smoothstep(0.055, 0.02, abs(r - edge + 0.03));
	vec3 c = vec3(0.0);
	float body = 0.86;
	if (kind == 0) {
		c = mix(vec3(0.12, 0.02, 0.01), vec3(1.5, 0.3, 0.02), smoothstep(0.42, 0.62, n * 0.6 + m * 0.5));
		c = mix(c, vec3(1.8, 0.95, 0.2), smoothstep(0.64, 0.76, n * 0.6 + m * 0.5));
	} else if (kind == 1) {
		c = mix(vec3(0.008, 0.01, 0.03), vec3(0.05, 0.2, 0.3), smoothstep(0.56, 0.64, n * 0.7 + m * 0.4));
	} else if (kind == 2) {
		c = mix(vec3(0.16, 0.0, 0.015), vec3(0.55, 0.01, 0.03), smoothstep(0.5, 0.6, n * 0.6 + m * 0.45));
		c += vec3(0.9, 0.3, 0.3) * smoothstep(0.78, 0.84, m);
	} else if (kind == 3) {
		float cap = smoothstep(0.12, 0.05, abs(length(fract(at * 0.9) - vec2(0.5)) - 0.18 - 0.05 * sin(t * 2.0 + floor(at.x * 0.9) * 2.0)));
		c = mix(vec3(0.1, 0.02, 0.1), vec3(0.45, 0.08, 0.28), smoothstep(0.45, 0.62, n)) + vec3(0.75, 0.25, 0.3) * cap * 0.7;
		body = 0.72;
	} else if (kind == 4) {
		float crack = smoothstep(0.05, 0.01, abs(n - 0.5)) + smoothstep(0.04, 0.01, abs(m - 0.52));
		c = mix(vec3(0.32, 0.45, 0.62), vec3(0.75, 0.88, 1.0), smoothstep(0.4, 0.7, m)) + vec3(0.3) * crack;
		body = 0.66;
	} else if (kind == 5) {
		float arm = 0.5 + 0.5 * sin(a * 3.0 + r * 9.0 - t * 9.0);
		c = mix(vec3(0.02, 0.06, 0.12), vec3(0.75, 0.9, 0.95), smoothstep(0.72, 0.95, arm * 0.75 + n * 0.35));
		c = mix(c, vec3(0.0, 0.0, 0.01), smoothstep(0.3, 0.05, r));
	} else if (kind == 6) {
		c = vec3(0.35, 0.02, 0.02);
		body = 0.35;
	} else if (kind == 7) {
		float ring = 0.5 + 0.5 * sin(r * 16.0 - t * 3.0 + n * 4.0);
		c = mix(vec3(0.3, 0.13, 0.05), vec3(0.62, 0.32, 0.14), ring);
	} else {
		float bolt = smoothstep(0.03, 0.005, abs(n - 0.5)) * smoothstep(0.35, 0.65, m);
		c = mix(vec3(0.09, 0.1, 0.2), vec3(0.25, 0.27, 0.45), smoothstep(0.4, 0.65, m)) + vec3(1.0, 0.9, 0.5) * bolt;
		body = 0.78;
	}
	float warn = step(r, progress) * 0.28 + 0.1;
	float live = step(0.999, progress);
	ALBEDO = mix(mix(vec3(1.0, 0.02, 0.05) * 1.3, c, live), vec3(1.0, 0.03, 0.05) * 1.7, rim_line);
	ALPHA = clamp(max(inside * mix(warn, body, live), rim_line), 0.0, 1.0) * fade;
}

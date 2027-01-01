shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Water in a fountain, on a 2x2 plane: rings where the jets fall, light playing on it, foam along the stone.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.0, 0.32, 0.22);
uniform vec3 bright : source_color = vec3(0.5, 1.0, 0.75);
uniform float lit = 1.0;             // 0 used up, 1 ready
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float n = texture(noise, p * 0.42 + vec2(t * 0.05, t * 0.035)).r - texture(noise, p * 0.42 - vec2(t * 0.04, t * 0.05) + vec2(0.37)).r;
	float web = smoothstep(0.05, 0.02, abs(n));
	float rings = 0.0;
	for (int i = 0; i < 4; i++) {
		float b = float(i) * 1.5708 + 0.785;
		float d = distance(p, vec2(cos(b), sin(b)) * 0.56);
		rings += smoothstep(0.7, 0.95, sin(d * 26.0 - t * 8.0 + float(i))) * smoothstep(0.42, 0.05, d);
	}
	float foam = smoothstep(0.86, 0.92, r + 0.03 * sin(a * 9.0 + t * 1.4) + 0.02 * sin(a * 5.0 - t * 2.1));
	float pulse = 0.85 + 0.15 * sin(t * 2.4);
	vec3 c = mix(deep * 1.5, deep * 0.7, smoothstep(0.0, 0.9, 1.0 - r)) + bright * 0.18 * lit * pulse;
	c = mix(c, bright, clamp(web * 0.55 + rings * 0.7 * lit + foam * 0.8, 0.0, 1.0) * mix(0.25, 1.0, lit));
	ALBEDO = mix(c * 0.35 + vec3(0.05, 0.06, 0.06), c * 1.15, lit);
	ALPHA = step(r, 1.0);
}

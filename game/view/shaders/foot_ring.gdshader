shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The ring under a hero's feet, 2.8 m across with room to spare. tier 0 a plain ring, 1 with points, 2 with a second ring
// that turns, 3 with rays between the two.
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float tier = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.8;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float one = clamp(tier, 0.0, 1.0);
	float two = clamp(tier - 1.0, 0.0, 1.0);
	float three = clamp(tier - 2.0, 0.0, 1.0);
	float soft = fwidth(r) * 1.2;
	float ring = 1.0 - smoothstep(0.05, 0.05 + soft, abs(r - 0.67));
	float s = abs(fract(a * 12.0 + TIME * 0.05) - 0.5) * 2.0;
	float points = step(0.7, r) * (1.0 - smoothstep(0.0, 0.06, s - (1.0 - (r - 0.7) / (0.13 * one + 0.001)) * 0.42)) * step(0.01, one);
	float gaps = smoothstep(0.1, 0.16, abs(fract(a * 3.0 - TIME * 0.09) - 0.5) * 2.0);
	float outer = (1.0 - smoothstep(0.022, 0.022 + soft, abs(r - 0.67 - 0.31 * two))) * gaps * step(0.01, two);
	float s2 = abs(fract(a * 6.0 - TIME * 0.09) - 0.5) * 2.0;
	float rays = (1.0 - smoothstep(0.0, 0.05, s2 - (1.0 - abs(r - 1.1) / (0.2 * three + 0.001)) * 0.16)) * step(0.01, three);
	float fill = smoothstep(0.2, 0.66, r) * step(r, 0.67) * 0.16 * two;
	ALBEDO = mix(tint, vec3(1.0), 0.25 * max(points, rays));
	ALPHA = clamp(ring + (points + outer + rays) * 0.85 + fill, 0.0, 1.0);
}

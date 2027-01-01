shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
// What keeps a king from harm: whole while nothing can hurt him, cracking while it can be broken.
instance uniform float strength = 0.0;
instance uniform float left = 1.0;          // how much of it there is; 1 and `firm`: nothing breaks it
instance uniform float firm = 1.0;
instance uniform vec3 tint : source_color = vec3(1.0, 0.1, 0.16);
varying vec3 at;
void vertex() { at = VERTEX; }
float cells(vec2 p) {
	p.x *= 1.1547;
	p.y += mod(floor(p.x), 2.0) * 0.5;
	p = abs(fract(p) - vec2(0.5));
	return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0);
}
void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	vec2 p = vec2(atan(at.x, at.z) * 4.0, asin(clamp(normalize(at).y, -1.0, 1.0)) * 4.5);
	float line = 1.0 - smoothstep(0.03, 0.12, cells(p));
	vec2 cell = floor(p * vec2(1.1547, 1.0));
	float gone = step(left, fract(sin(dot(cell, vec2(41.3, 289.1))) * 43758.5453)) * (1.0 - firm);
	float wave = smoothstep(0.8, 1.0, sin(at.y * 5.0 - TIME * 3.0));
	ALBEDO = mix(tint * 1.3, vec3(1.3, 1.2, 1.1), line * 0.25);
	ALPHA = (edge * 0.7 + line * mix(0.34, 0.12, firm) + wave * 0.1 + 0.05) * strength * (1.0 - gone * 0.85);
}

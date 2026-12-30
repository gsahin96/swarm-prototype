shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A blade's trail: a ring sector swept from one side to the other. Mesh is a flat 2x2 plane.
instance uniform float progress = 1.0;
instance uniform float arc = 2.6;           // radians
instance uniform float side = 1.0;          // sweep direction
instance uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.6);
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.x, p.y) * side;        // 0 = straight ahead
	float head = mix(-arc * 0.5, arc * 0.5, min(progress * 2.2, 1.0));
	float behind = (head - a) / arc;        // 0 at the blade, 1 at the start
	float inside = step(abs(a), arc * 0.5) * step(0.0, behind);
	float trail = pow(clamp(1.0 - behind * 1.1, 0.0, 1.0), 1.6);
	float band = smoothstep(0.35, 0.8, r) * smoothstep(1.0, 0.94, r);
	float edge = smoothstep(0.84, 0.94, r) * smoothstep(1.0, 0.95, r);
	ALBEDO = tint * (1.2 + edge * 2.0);
	ALPHA = clamp((band * 0.6 + edge) * trail, 0.0, 1.0) * inside * (1.0 - smoothstep(0.45, 1.0, progress));
}

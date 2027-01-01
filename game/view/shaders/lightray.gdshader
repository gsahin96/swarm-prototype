shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The light of the harbour tower lying over the ground: narrow at the tower, wide far out, dust drifting through it.
#include "calm.gdshaderinc"
varying vec2 at;
void vertex() {
	at = VERTEX.xz;
}
void fragment() {
	float far = at.y * 0.5 + 0.5;
	float half_ = mix(0.3, 1.0, sqrt(far));
	float side = abs(at.x) / half_;
	float body = smoothstep(1.0, 0.25, side);
	float core = smoothstep(0.5, 0.0, side);
	float dust = 0.5 + 0.5 * sin(far * 190.0 - TIME * 7.0 + sin(at.x * 9.0 + far * 40.0) * 2.0);
	ALBEDO = softer(mix(vec3(1.0, 0.72, 0.28), vec3(1.0, 0.95, 0.75), core) * 1.25);
	ALPHA = body * (0.36 + 0.28 * core + 0.1 * dust) * smoothstep(1.0, 0.8, far) * smoothstep(0.0, 0.03, far) * leave(SCREEN_UV);
}

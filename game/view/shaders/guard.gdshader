shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
// The warrior's challenge: a shell that shows how long he shrugs off damage.
#include "calm.gdshaderinc"
instance uniform float strength = 0.0;
instance uniform vec3 tint : source_color = vec3(1.0, 0.55, 0.18);
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float bands = 0.5 + 0.5 * sin(UV.y * 40.0 - TIME * 6.0);
	ALBEDO = tint * mix(0.9, 0.6, fray.z);
	ALPHA = (edge * 0.8 + bands * 0.05) * strength;
}

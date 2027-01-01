shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A column of light: evolutions, miracles, chests, beacons. Ribbons with clear edges wind upwards and thin out;
// a soft core keeps it whole.
instance uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
instance uniform float strength = 0.0;
#include "calm.gdshaderinc"
void fragment() {
	float face = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float down = UV.y;                                             // 1 at the foot
	float wind = sin(UV.x * 18.85 + down * 5.0 + TIME * 3.2);
	float second = sin(UV.x * 31.4 - down * 7.0 - TIME * 2.3);
	float thin = mix(0.93, 0.35, smoothstep(0.0, 1.0, down));
	float ribbons = smoothstep(thin, thin + 0.06, wind) * 0.75 + smoothstep(thin + 0.05, thin + 0.1, second) * 0.4;
	float rungs = smoothstep(0.93, 0.97, sin(down * 26.0 + TIME * 9.0)) * 0.35;
	float body = pow(face, 1.6);
	ALBEDO = softer(mix(tint * 1.7, vec3(1.7, 1.65, 1.5), clamp(ribbons - 0.55, 0.0, 0.5)));
	ALPHA = (body * 0.3 + (ribbons + rungs) * smoothstep(0.05, 0.45, face)) * smoothstep(0.0, 0.85, down) * strength * leave(SCREEN_UV);
}

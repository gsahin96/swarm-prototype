shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The ring of the jade around the feet while it makes him harder and quicker: a smooth band and three links that turn around it.
// The plane is 3.4 m wide.
#include "calm.gdshaderinc"
global uniform float horde_time;
instance uniform vec3 tint : source_color = vec3(0.45, 0.85, 0.66);
instance uniform float strength = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 3.4;
	float r = length(p);
	float soft = fwidth(r) * 1.2;
	float a = atan(p.y, p.x) / 6.28318;
	float band = 1.0 - smoothstep(0.022, 0.022 + soft, abs(r - 1.16));
	float gap = abs(fract(a * 3.0 - horde_time * 0.22) - 0.5) * 2.0;
	float link = (1.0 - smoothstep(0.055, 0.055 + soft, abs(r - 1.34))) * smoothstep(0.5, 0.54, gap);
	float inner = smoothstep(0.75, 1.16, r) * step(r, 1.16) * 0.2;
	ALBEDO = softer(mix(tint * 1.2, vec3(1.35), link * 0.35));
	ALPHA = clamp(band * 0.8 + link * 0.85 + inner, 0.0, 1.0) * strength * mix(1.0, 0.75, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.7);
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// A blade's trail: a crescent, thick at the blade and torn into threads behind it. Mesh is a flat 2x2 plane.
instance uniform float progress = 1.0;
instance uniform float arc = 2.6;           // radians
instance uniform float side = 1.0;          // sweep direction
instance uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.6);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float friend = 0.0;
instance uniform float deep = 0.56;         // how far in it goes at the blade: where the head of the weapon is
#include "calm.gdshaderinc"
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.x, p.y) * side;        // 0 = straight ahead
	float head = mix(-arc * 0.5, arc * 0.5, 1.0 - pow(1.0 - min(progress * 1.9, 1.0), 2.0));
	float behind = (head - a) / arc;        // 0 at the blade, 1 at the start
	float inside = step(abs(a), arc * 0.5) * step(0.0, behind);
	float threads = texture(noise, vec2(a * 0.22 - progress * 0.25 * side, r * 1.7)).r * 0.65 + texture(noise, vec2(a * 0.5, r * 3.6)).r * 0.35;
	float taper = pow(clamp(1.0 - behind, 0.0, 1.0), 0.7) * smoothstep(0.0, 0.025, behind);
	float hollow = mix(0.97, deep, taper);  // the crescent's inner edge
	float across = clamp((r - hollow) / (1.0 - hollow), 0.0, 1.0);
	float body = across * taper - (1.0 - threads) * (0.18 + behind * 0.55 + max(progress - 0.45, 0.0) * 1.5);
	float shape = smoothstep(0.0, 0.06, body) * smoothstep(1.0, 0.975, r) * inside;
	float hot = smoothstep(0.42, 0.7, body) + smoothstep(0.9, 0.97, r) * taper * 0.8;
	ALBEDO = softer(mix(mix(tint * tint, tint, 0.35) * 1.25, mix(tint, vec3(1.0), 0.45) * 1.6, clamp(hot, 0.0, 1.0)));
	ALPHA = shape * 0.9 * (deep < 0.5 ? mix(0.3, 0.85, smoothstep(0.1, 0.8, across)) : 1.0) * (1.0 - smoothstep(0.75, 1.0, progress)) * mix(1.0, 0.45, friend) * leave(SCREEN_UV);
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A square somebody has to stand in: a bright frame that runs out with the time left, his sign in the middle, full once he is there.
#include "signs.gdshaderinc"
instance uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
instance uniform float progress = 0.0;      // how much of the time has gone
instance uniform float taken = 0.0;
instance uniform float mine = 1.0;          // 0: a friend's, quieter
instance uniform int sign = 0;
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	vec2 q = abs(at);
	float r = max(q.x, q.y);
	float turn = fract(atan(at.x, -at.y) / 6.28319 + 1.0);
	float line = smoothstep(0.05, 0.02, abs(r - 0.93));
	float frame = line * mix(0.25, 1.0, step(progress, turn));
	float corner = smoothstep(0.05, 0.02, abs(r - 0.8)) * smoothstep(0.45, 0.5, min(q.x, q.y));
	float wave = smoothstep(0.1, 0.0, abs(r - fract(-TIME * 0.5) * 0.85)) * 0.22 * (1.0 - taken);
	float d = sign_at(at * 1.25, sign);
	float mark = smoothstep(0.03, -0.01, d);
	float halo = smoothstep(0.3, 0.0, d) * 0.18;
	float fill = mix(0.16, 0.5, taken) * mix(0.6, 1.0, r);
	ALBEDO = mix(tint * 1.35, vec3(1.6, 1.55, 1.45), clamp(mark * 0.55 + line * 0.3 + taken * 0.2, 0.0, 0.8));
	ALPHA = clamp(frame + corner + wave + mark * 0.95 + halo + fill, 0.0, 1.0) * step(r, 0.98) * mix(0.42, 0.95, mine);
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A circle on the ground: an announced blow (red), or a place to stand in. It fills from the middle; the last moment flashes.
#include "calm.gdshaderinc"
instance uniform float progress = 0.0;
instance uniform vec3 tint : source_color = vec3(1.0, 0.66, 0.3);
instance uniform float ours = 0.0;          // 1: a blow of ours, nobody has to run from it, so it may be quiet
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = atan(UV.y - 0.5, UV.x - 0.5);
	float rim_line = smoothstep(0.05, 0.0, abs(r - 0.95));
	float turn = a + TIME * 0.35;
	float runes = smoothstep(0.03, 0.0, abs(r - 0.7)) * step(0.0, sin(turn * 14.0));
	float teeth = smoothstep(0.02, 0.0, abs(r - 0.86 + 0.05 * abs(fract(turn * 3.8197) - 0.5) * 2.0)) * 0.55;
	float front = smoothstep(0.16, 0.0, abs(r - progress)) * step(0.02, progress) * step(progress, 0.995) * 0.5;
	float fill = step(r, progress) * mix(0.14, 0.34, r);
	float last = smoothstep(0.86, 1.0, progress) * step(progress, 0.9999);
	ALBEDO = mix(tint * 1.6, vec3(1.7, 1.5, 1.4), last * 0.45);
	ALPHA = clamp(rim_line + runes + teeth + fill + front + last * 0.25 + 0.08, 0.0, 1.0) * step(r, 1.0) * 0.9;
	ALBEDO = mix(ALBEDO, softer(ALBEDO) * 0.9, ours);
	ALPHA *= mix(1.0, mix(0.9, 0.6, fray.z), ours);
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// What runs between a hero and somebody else, on a strip: UV.y = 0 at the hero, 1 at the other end.
// INSTANCE_CUSTOM = age 0..1, seed, kind (0 blood, 1 a feast of it, 2 chain with a hook, 3 time running back, 4 what a bat brings), length in metres.
global uniform float horde_time;
#include "calm.gdshaderinc"
varying flat vec4 info;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() { info = INSTANCE_CUSTOM; }
void fragment() {
	float t = info.x;
	float long = info.w;
	float u = UV.y;
	float x = UV.x - 0.5;
	vec3 c = vec3(1.0);
	float a = 0.0;
	if (info.z > 2.5 && info.z < 3.5) {
		// Dashes like the minutes of a dial, running home, brighter where the wave passes.
		float mark = smoothstep(0.34, 0.28, abs(fract(u * long * 1.6 + t * 9.0) - 0.5)) * smoothstep(0.3, 0.24, abs(x));
		float line = smoothstep(0.07, 0.03, abs(x));
		c = mix(vec3(1.0, 0.72, 0.2), vec3(0.45, 1.0, 1.0), smoothstep(0.1, 0.0, abs(u - t)));
		a = max(mark, line) * (1.0 - t) * 0.95;
	} else if (info.z > 1.5 && info.z < 2.5) {
		// Out in a blink, tight, and home with whoever hangs on it.
		float head = t < 0.24 ? smoothstep(0.0, 0.24, t) : 1.0 - smoothstep(0.42, 0.95, t);
		float m = u * long;
		float slack = sin(m * 1.4 + t * 20.0) * 0.1 * (1.0 - smoothstep(0.1, 0.24, t)) * sin(u / max(head, 0.01) * 3.14);
		float y = (x - slack) * 1.7;                                        // metres across, see CraftView.WIDE
		float turn = step(0.5, fract(m * 1.45));
		float link = (fract(m * 2.9) - 0.5) * 0.345;
		float ringy = turn > 0.5 ? smoothstep(0.34, 0.24, abs(length(vec2(y / 0.12, link / 0.19)) - 0.78)) : smoothstep(0.06, 0.04, abs(y)) * step(abs(link), 0.16);
		float shown = step(u, head - 0.5 / max(long, 1.0));
		vec2 h = vec2(y, (u - head) * long + 0.42);                         // the hook: three quarters of a ring, a shank and a barb
		float bow = smoothstep(0.1, 0.07, abs(length(h) - 0.36)) * (1.0 - step(h.x, 0.02) * step(h.y, 0.0));
		float shank = smoothstep(0.09, 0.06, abs(h.x - 0.1)) * step(-0.62, h.y) * step(h.y, -0.3);
		float barb = smoothstep(0.1, 0.06, abs(h.x + 0.24 - h.y * 0.6)) * step(-0.14, h.y) * step(h.y, 0.14);
		bow = max(bow, shank);
		c = mix(vec3(0.2, 0.85, 0.78), vec3(0.85, 1.0, 0.97), max(bow, 0.35 + 0.4 * turn));
		a = max(ringy * shown * 0.95, max(bow, barb)) * smoothstep(1.0, 0.92, t);
	} else {
		// Three threads that twist around each other, drops hurrying along them; it tears at the far end first.
		float feast = step(0.5, info.z) * step(info.z, 1.5);
		float gone = smoothstep(0.35, 1.0, t);
		float ends = smoothstep(0.0, 0.06, u) * smoothstep(1.02, 0.94, u + gone * 1.02);
		float best = 0.0;
		float core = 0.0;
		for (int n = 0; n < 3; n++) {
			float f = float(n);
			float way = sin(u * (4.0 + f * 1.7) + info.y * 20.0 + f * 2.1 + t * 7.0) * 0.26 * sin(u * 3.14);
			float wide = (0.05 + 0.03 * feast) * (1.0 - 0.55 * t) * (n == 0 ? 1.4 : 0.8);
			float d = abs(x - way);
			float beads = smoothstep(0.32, 0.2, abs(fract(u * long * 0.7 + t * 5.0 + f * 0.37) - 0.5)) * 0.055;
			best = max(best, smoothstep(wide + beads, (wide + beads) * 0.7, d));
			core = max(core, smoothstep((wide + beads) * 0.5, (wide + beads) * 0.25, d));
		}
		vec3 low = mix(vec3(0.18, 0.02, 0.62), vec3(0.3, 0.05, 0.85), feast);
		vec3 high = mix(vec3(0.6, 0.36, 1.0), vec3(0.85, 0.75, 1.0), feast);
		c = mix(low, high, core) * 1.35;
		a = best * ends * 0.95;
	}
	ALBEDO = softer(c);
	ALPHA = a * mix(0.95, 0.65, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.35);
}

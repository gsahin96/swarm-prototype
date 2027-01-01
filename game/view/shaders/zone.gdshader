shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Areas on the ground. kind: 0 poison, 1 fire, 2 holy ground, 3 shadow, 4 halo around a player, 5 the plague trail, 6 vines,
// 7 the floor of the fortress of light, 8 a whirlwind.
global uniform float horde_time;
#include "calm.gdshaderinc"
instance uniform float kind = 0.0;
instance uniform float evolved = 0.0;
instance uniform float fade = 1.0;          // 0..1, grows in and dies out
instance uniform float friend = 0.0;        // 1 = it belongs to somebody else
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = horde_time;
	float wobble = r + (noise(vec2(a * 2.0, t * 0.7)) - 0.5) * 0.16;
	vec3 c = vec3(1.0);
	float alpha = 0.0;
	if (kind > 7.5) {
		// Torn arms of wind running inwards.
		float n = texture(clouds, vec2(a / 6.2832 * 2.0 + r * 0.7 - t * 0.55, r * 0.5 + t * 0.35)).r;
		float arm = 0.5 + 0.5 * sin(a * 3.0 + r * 7.0 - t * 15.0);
		float dust = smoothstep(0.42, 0.5, n * 0.75 + arm * 0.4 - r * 0.16);
		c = mix(vec3(0.12, 0.5, 0.45), vec3(0.75, 1.0, 0.92), smoothstep(0.6, 0.66, n * 0.6 + arm * 0.45));
		alpha = dust * smoothstep(1.0, 0.85, r) * 0.75;
	} else if (kind > 6.5) {
		// A sun laid in light: rings, twelve rays, small triangles between them.
		float ring = smoothstep(0.022, 0.008, abs(r - 0.965)) + smoothstep(0.014, 0.005, abs(r - 0.9)) + smoothstep(0.014, 0.005, abs(r - 0.42));
		float s = abs(fract(a / 6.2832 * 12.0 + t * 0.03) - 0.5) * 2.0;
		float ray = smoothstep(0.05, 0.0, s - (1.0 - smoothstep(0.42, 0.88, r)) * 0.62) * step(0.42, r) * step(r, 0.88);
		float s2 = abs(fract(a / 6.2832 * 12.0 + 0.5 - t * 0.02) - 0.5) * 2.0;
		float tri = smoothstep(0.05, 0.0, s2 - (r - 0.68) * 2.2) * step(0.68, r) * step(r, 0.88);
		float heart = smoothstep(0.36, 0.34, r) * (0.35 + 0.65 * smoothstep(0.0, 0.08, sin(a * 8.0 + t * 0.6)));
		float breath = 0.75 + 0.25 * sin(t * 4.0 - r * 9.0);
		c = mix(vec3(1.0, 0.62, 0.14), vec3(1.0, 0.88, 0.52), clamp(ring + heart * 0.4, 0.0, 1.0)) * (1.15 + 0.35 * evolved);
		alpha = clamp(ring * 0.8 + (ray * 0.24 + tri * 0.18 + heart * 0.16) * breath + 0.04, 0.0, 0.85) * step(r, 1.0);
	} else if (kind > 5.5) {
		// Twisted roots: thin lines where two fields of noise cross, growing out from the middle.
		vec2 q = at * 0.9 + vec2(noise(at * 1.3), noise(at * 1.3 + vec2(9.0))) * 1.6;
		float strand = smoothstep(0.075, 0.015, abs(noise(q) - 0.5)) + smoothstep(0.06, 0.01, abs(noise(q * 1.7 + vec2(4.0)) - 0.5));
		float leaves = smoothstep(0.72, 0.8, noise(at * 3.4 + vec2(3.0)));
		c = mix(vec3(0.1, 0.14, 0.03), mix(vec3(0.3, 0.42, 0.07), vec3(0.5, 0.42, 0.1), evolved), clamp(strand, 0.0, 1.0)) + vec3(0.2, 0.42, 0.06) * leaves;
		alpha = smoothstep(1.0, 0.86, wobble / max(fade, 0.05)) * clamp(0.3 + strand + leaves, 0.0, 0.95);
	} else if (kind < 0.5 || kind > 4.5) {
		// A dark brew: lighter swirls with a clean edge, bright rings where a bubble has just burst, a glowing rim.
		vec2 flow = vec2(texture(clouds, at * 0.05 + vec2(t * 0.02, 0.0)).r, texture(clouds, at * 0.05 - vec2(0.0, t * 0.025)).r) * 0.35;
		float n = texture(clouds, at * 0.13 + flow + vec2(t * 0.03, -t * 0.02)).r;
		vec2 cell = floor(at * 1.4);
		float turn = fract(t * 0.9 + hash(cell));
		float gone = length(fract(at * 1.4) - vec2(0.3) - 0.4 * vec2(hash(cell + 3.0), hash(cell + 9.0)));
		float bubble = smoothstep(0.05, 0.02, abs(gone - turn * 0.26)) * step(hash(cell + floor(t * 0.9 + hash(cell))), 0.45) * (1.0 - turn);
		float edge = 1.0 - wobble - (texture(clouds, at * 0.16 + 0.3).r - 0.5) * 0.3;
		c = mix(vec3(0.012, 0.075, 0.01), vec3(0.05, 0.24, 0.015), smoothstep(0.5, 0.56, n));
		c = mix(c, vec3(0.09, 0.34, 0.02), smoothstep(0.86, 0.9, n));
		c += vec3(0.28, 0.8, 0.06) * (bubble * 0.8 + smoothstep(0.075, 0.03, edge) * 0.5);
		c = mix(c, c * vec3(0.8, 0.7, 2.2), evolved * 0.7);
		alpha = smoothstep(0.0, 0.035, edge) * (kind > 4.5 ? 0.55 : 0.78);
	} else if (kind < 1.5) {
		// Burning ground: soot with golden flames running over it in three clean colours, open towards the rim. Never red, see Sides.
		float n = texture(clouds, at * 0.12 + vec2(t * 0.03, t * 0.09)).r * 0.6 + texture(clouds, at * 0.26 + vec2(-t * 0.04, t * 0.15)).r * 0.4;
		float edge = 1.0 - wobble - (texture(clouds, at * 0.16).r - 0.5) * 0.35;
		float hot = n + min(edge, 0.45) * 0.35 - 0.1;
		c = mix(vec3(0.07, 0.05, 0.02), vec3(0.8, 0.3, 0.0), smoothstep(0.44, 0.48, hot));
		c = mix(c, vec3(1.3, 0.66, 0.0), smoothstep(0.6, 0.68, hot));
		c = mix(c, vec3(1.5, 1.15, 0.16), smoothstep(0.8, 0.84, hot));
		alpha = smoothstep(0.0, 0.05, edge) * mix(0.45, mix(0.9, 0.66, fray.z), smoothstep(0.4, 0.48, hot));
	} else if (kind < 2.5) {
		float ring = smoothstep(0.05, 0.0, abs(r - 0.95)) + smoothstep(0.03, 0.0, abs(r - 0.6)) * 0.7;
		float spokes = smoothstep(0.93, 1.0, abs(cos(a * 4.0 + t * 0.4))) * step(0.1, r) * step(r, 0.95);
		float rise = 0.5 + 0.5 * sin(r * 14.0 - t * 2.5);
		c = mix(vec3(1.0, 0.75, 0.25), vec3(1.0, 0.95, 0.7), ring) * (1.3 + 0.25 * evolved);
		alpha = clamp(ring + spokes * 0.6 + rise * 0.13 + 0.12, 0.0, 0.9) * step(r, 1.0);
	} else if (kind < 3.5) {
		float swirl = noise(vec2(a * 3.0 + r * 6.0 - t * 5.0, r * 4.0));
		float blades = smoothstep(0.75, 1.0, sin(a * 3.0 - t * 14.0 + r * 3.0)) * step(0.25, r);
		c = mix(vec3(0.05, 0.025, 0.25), vec3(0.42, 0.27, 1.3), max(blades, swirl * 0.5));
		alpha = smoothstep(1.0, 0.75, r) * (0.35 + 0.65 * max(blades, swirl * 0.6));
	} else {
		float ring = smoothstep(0.09, 0.0, abs(r - 0.93));
		float rays = 0.5 + 0.5 * sin(a * mix(10.0, 16.0, evolved) + t * mix(0.6, 0.9, evolved));
		float inner = smoothstep(0.2, 1.0, r) * 0.3 * rays;
		c = mix(vec3(1.0, 0.85, 0.4), vec3(1.0, 0.64, 0.12), evolved) * (1.3 + 0.3 * evolved);
		alpha = clamp(ring * 0.75 + inner + 0.05, 0.0, 0.85) * step(r, 1.0);
	}
	ALBEDO = softer(c);
	ALPHA = alpha * fade * mix(1.0, 0.5, friend) * mix(1.0, 0.8, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.45);
}

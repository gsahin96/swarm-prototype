shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Areas on the ground. kind: 0 poison, 1 fire, 2 holy ground, 3 shadow, 4 halo around a player, 5 the plague trail, 6 vines,
// 7 the floor of the fortress of light, 8 a whirlwind, 9 a pool of blood (violet, it is ours), 10 the blood plague,
// 11 the floor between the keeper's walls, 12 the dial where time runs differently, 13 the whirl of an opal.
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
	if (kind > 12.5) {
		// Milk with every pale colour in it, drawn inwards in thin bright threads.
		float turn = a + 3.4 * log(r + 0.12) + t * 6.5;
		float n = texture(clouds, vec2(a / 6.2832 * 2.0 + r * 0.5 + t * 0.4, r * 0.6 + t * 0.3)).r;
		float arm = 0.5 + 0.5 * sin(turn * 3.0);
		float thread = smoothstep(0.86, 0.97, 0.5 + 0.5 * sin(turn * 3.0 + 1.3 + n * 2.5));
		vec3 play = vec3(0.68, 0.9, 0.84) + vec3(0.2, 0.1, 0.16) * cos(6.2832 * (r * 0.9 + a / 6.2832 * 2.0 - t * 0.35 + vec3(0.0, 0.33, 0.67)));
		c = mix(play * 0.8, vec3(0.95, 1.2, 1.12), thread);
		float rim = smoothstep(0.05, 0.015, abs(r - 0.94));
		alpha = (smoothstep(0.35, 0.95, arm * 0.75 + n * 0.45) * 0.5 + thread * 0.6) * smoothstep(1.0, 0.8, r) * smoothstep(0.0, 0.16, r) + rim * 0.55;
	} else if (kind > 11.5) {
		// A dial: rings, twelve marks, two hands that run the wrong way round and leave a wake of light.
		float ring = smoothstep(0.03, 0.012, abs(r - 0.95)) + smoothstep(0.014, 0.005, abs(r - 0.86)) + smoothstep(0.012, 0.004, abs(r - 0.34));
		float s = abs(fract(a / 6.2832 * 12.0 + 0.5) - 0.5) / 12.0 * 6.2832 * r;
		float mark = smoothstep(0.024, 0.012, s) * step(0.68, r) * step(r, 0.86);
		float s2 = abs(fract(a / 6.2832 * 60.0 + 0.5) - 0.5) / 60.0 * 6.2832 * r;
		float fine = smoothstep(0.01, 0.005, s2) * step(0.8, r) * step(r, 0.86);
		float w1 = fract((a + t * 1.9) / 6.2832);
		float w2 = fract((a + t * 0.55 + 2.0) / 6.2832);
		float wake = pow(1.0 - w1, 5.0) * step(r, 0.84) * 0.5 + pow(1.0 - w2, 9.0) * step(r, 0.55) * 0.5;
		float hands = smoothstep(0.03, 0.015, min(w1, 1.0 - w1) * 6.2832 * r) * step(r, 0.8) + smoothstep(0.045, 0.025, min(w2, 1.0 - w2) * 6.2832 * r) * step(r, 0.52);
		float all = clamp(ring + mark + fine * 0.7 + hands, 0.0, 1.0);
		c = mix(mix(vec3(0.06, 0.42, 0.5), vec3(0.3, 0.16, 0.7), evolved), vec3(1.0, 0.84, 0.42), all) * 1.1;
		alpha = clamp(all * 0.85 + wake * 0.7 + 0.2, 0.0, 0.9) * step(r, 0.98);
	} else if (kind > 10.5) {
		// Between the five walls: a pentagon inside another, drowned light welling up in the middle.
		float five = cos(mod(atan(p.x, p.y), 1.25664) - 0.62832) * r;
		float line = smoothstep(0.03, 0.012, abs(five - 0.87)) + smoothstep(0.016, 0.006, abs(five - 0.78)) + smoothstep(0.016, 0.006, abs(five - 0.3));
		float ray = smoothstep(0.02, 0.008, abs(mod(atan(p.x, p.y) + 0.62832, 1.25664) - 0.62832) * r) * step(0.34, r) * step(five, 0.78);
		float n = texture(clouds, at * 0.07 + vec2(t * 0.03, -t * 0.02)).r;
		c = mix(vec3(0.03, 0.3, 0.3), vec3(0.45, 1.0, 0.9), clamp(line + ray, 0.0, 1.0));
		c = mix(c, c.bgr * vec3(0.7, 0.9, 1.1), evolved * 0.35);
		alpha = clamp(line * 0.85 + ray * 0.5 + smoothstep(0.4, 0.75, n) * 0.25 + 0.07, 0.0, 0.9) * step(five, 0.89);
	} else if (kind > 9.5) {
		// Veins that beat, a rim of thorns closing in.
		vec2 q = at * 0.8 + vec2(noise(at * 1.1 + t * 0.2), noise(at * 1.1 + vec2(7.0, t * 0.2))) * 1.5;
		float beat = 0.5 + 0.5 * sin(t * 9.0);
		float vein = smoothstep(0.07, 0.015, abs(noise(q) - 0.5)) + 0.6 * smoothstep(0.05, 0.01, abs(noise(q * 2.1 + 3.0) - 0.5));
		float tooth = abs(fract(a / 6.2832 * 28.0 + t * 0.1) - 0.5) * 2.0;
		float rim = smoothstep(0.03, 0.012, abs(r - 0.96)) + step(r, 0.95) * smoothstep(0.02, 0.0, tooth * 0.13 - (r - 0.84)) * 0.8;
		c = mix(vec3(0.085, 0.01, 0.26), vec3(0.4, 0.12, 1.0), clamp(vein * (0.5 + 0.5 * beat) + rim, 0.0, 1.0));
		alpha = clamp(0.3 + vein * 0.5 + rim, 0.0, 0.88) * step(r, 0.985);
	} else if (kind > 8.5) {
		// Thick and dark, a bright skin where it folds, ripples running outwards, an edge that is never a circle.
		float edge = 1.0 - wobble - (texture(clouds, at * 0.14 + t * 0.02).r - 0.5) * 0.4;
		edge = min(edge, 1.0 - r);           // the sheet ends there, and its straight sides must not show
		float fold = texture(clouds, at * 0.11 + vec2(texture(clouds, at * 0.06 - t * 0.03).r * 0.4, t * 0.05)).r;
		float ripple = smoothstep(0.86, 0.98, sin(r * 19.0 - t * 6.0)) * (1.0 - r);
		c = mix(vec3(0.05, 0.005, 0.2), vec3(0.17, 0.018, 0.55), smoothstep(0.46, 0.54, fold));
		c += vec3(0.55, 0.33, 1.0) * (smoothstep(0.66, 0.7, fold) * 0.55 + ripple * 0.5 + smoothstep(0.09, 0.03, edge) * 0.55);
		alpha = smoothstep(0.0, 0.035, edge) * mix(0.88, 0.7, step(0.5, evolved) * 0.4);
	} else if (kind > 7.5) {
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
		edge = min(edge, 1.0 - r);           // the sheet ends there, and its straight sides must not show
		c = mix(vec3(0.012, 0.075, 0.01), vec3(0.05, 0.24, 0.015), smoothstep(0.5, 0.56, n));
		c = mix(c, vec3(0.09, 0.34, 0.02), smoothstep(0.86, 0.9, n));
		c += vec3(0.28, 0.8, 0.06) * (bubble * 0.8 + smoothstep(0.075, 0.03, edge) * 0.5);
		c = mix(c, c * vec3(0.8, 0.7, 2.2), evolved * 0.7);
		alpha = smoothstep(0.0, 0.035, edge) * (kind > 4.5 ? 0.55 : 0.78);
	} else if (kind < 1.5) {
		// Burning ground: soot with golden flames running over it in three clean colours, open towards the rim. Never red, see Sides.
		float n = texture(clouds, at * 0.12 + vec2(t * 0.03, t * 0.09)).r * 0.6 + texture(clouds, at * 0.26 + vec2(-t * 0.04, t * 0.15)).r * 0.4;
		float edge = 1.0 - wobble - (texture(clouds, at * 0.16).r - 0.5) * 0.35;
		edge = min(edge, 1.0 - r);           // the sheet ends there, and its straight sides must not show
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
	ALPHA = alpha * fade * mix(1.0, 0.5, friend) * mix(1.0, 0.62, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.45);
}

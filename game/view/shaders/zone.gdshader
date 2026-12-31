shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Areas on the ground. kind: 0 poison, 1 fire, 2 holy ground, 3 shadow, 4 halo around a player, 5 the plague trail, 6 vines.
global uniform float horde_time;
instance uniform float kind = 0.0;
instance uniform float evolved = 0.0;
instance uniform float fade = 1.0;          // 0..1, grows in and dies out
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
	if (kind > 5.5) {
		// Twisted roots: thin lines where two fields of noise cross, growing out from the middle.
		vec2 q = at * 0.9 + vec2(noise(at * 1.3), noise(at * 1.3 + vec2(9.0))) * 1.6;
		float strand = smoothstep(0.075, 0.015, abs(noise(q) - 0.5)) + smoothstep(0.06, 0.01, abs(noise(q * 1.7 + vec2(4.0)) - 0.5));
		float leaves = smoothstep(0.72, 0.8, noise(at * 3.4 + vec2(3.0)));
		c = mix(vec3(0.1, 0.14, 0.03), mix(vec3(0.3, 0.42, 0.07), vec3(0.5, 0.42, 0.1), evolved), clamp(strand, 0.0, 1.0)) + vec3(0.2, 0.42, 0.06) * leaves;
		alpha = smoothstep(1.0, 0.86, wobble / max(fade, 0.05)) * clamp(0.3 + strand + leaves, 0.0, 0.95);
	} else if (kind < 0.5 || kind > 4.5) {
		float n = noise(at * 1.6 + vec2(t * 0.5, -t * 0.3)) * 0.6 + noise(at * 4.0 - vec2(t * 0.4)) * 0.4;
		float bubbles = smoothstep(0.6, 0.9, noise(at * 3.0 + vec2(0.0, t * 0.8)));
		c = mix(vec3(0.01, 0.08, 0.01), vec3(0.1, 0.4, 0.03), n) + vec3(0.12, 0.35, 0.03) * bubbles;
		c = mix(c, c * vec3(1.3, 0.55, 1.5), evolved * 0.6);
		alpha = smoothstep(0.98, kind > 4.5 ? 0.2 : 0.7, wobble) * (kind > 4.5 ? 0.6 : 0.72);
	} else if (kind < 1.5) {
		float n = noise(at * 1.8 + vec2(0.0, t * 1.9)) * 0.6 + noise(at * 4.5 + vec2(t, t * 2.6)) * 0.4;
		float hot = smoothstep(0.35, 0.85, n + (1.0 - r) * 0.25);
		c = mix(vec3(0.35, 0.02, 0.0), vec3(1.1, 0.36, 0.04), hot) + vec3(0.8, 0.6, 0.2) * smoothstep(0.8, 1.0, hot);
		alpha = smoothstep(1.0, 0.72, wobble) * (0.4 + 0.6 * hot);
	} else if (kind < 2.5) {
		float ring = smoothstep(0.05, 0.0, abs(r - 0.95)) + smoothstep(0.03, 0.0, abs(r - 0.6)) * 0.7;
		float spokes = smoothstep(0.93, 1.0, abs(cos(a * 4.0 + t * 0.4))) * step(0.1, r) * step(r, 0.95);
		float rise = 0.5 + 0.5 * sin(r * 14.0 - t * 5.0);
		c = mix(vec3(1.0, 0.75, 0.25), vec3(1.0, 0.95, 0.7), ring) * (1.3 + 0.7 * evolved);
		alpha = clamp(ring + spokes * 0.6 + rise * 0.13 + 0.12, 0.0, 0.9) * step(r, 1.0);
	} else if (kind < 3.5) {
		float swirl = noise(vec2(a * 3.0 + r * 6.0 - t * 5.0, r * 4.0));
		float blades = smoothstep(0.75, 1.0, sin(a * 3.0 - t * 14.0 + r * 3.0)) * step(0.25, r);
		c = mix(vec3(0.12, 0.02, 0.25), vec3(0.75, 0.25, 1.3), max(blades, swirl * 0.5));
		alpha = smoothstep(1.0, 0.75, r) * (0.35 + 0.65 * max(blades, swirl * 0.6));
	} else {
		float ring = smoothstep(0.09, 0.0, abs(r - 0.93));
		float rays = 0.5 + 0.5 * sin(a * mix(10.0, 16.0, evolved) + t * mix(1.5, 3.0, evolved));
		float inner = smoothstep(0.2, 1.0, r) * 0.3 * rays;
		c = mix(vec3(1.0, 0.85, 0.4), vec3(1.0, 0.55, 0.12), evolved) * (1.3 + evolved);
		alpha = clamp(ring * 0.75 + inner + 0.05, 0.0, 0.85) * step(r, 1.0);
	}
	ALBEDO = c;
	ALPHA = alpha * fade;
}

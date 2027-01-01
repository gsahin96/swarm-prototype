shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The whole floor while a king demands something about it. mode 0: his rage reaches everything but what lies behind a pillar;
// 1: the storm reaches everything but the wandering eye; 2: his look falls on everybody; 3: fire closes in from the edge.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int mode = 0;
uniform vec2 seat;
uniform vec4 safe[4];                   // x, z, radius, 1 if there is one
uniform float progress = 0.0;
uniform float strength = 1.0;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float n = texture(noise, at * 0.045 + vec2(TIME * 0.02, -TIME * 0.03)).r;
	vec3 red = vec3(1.0, 0.03, 0.06);
	float alpha = 0.0;
	vec3 c = red;
	if (mode == 0) {
		vec2 way = at - seat;
		float far = length(way);
		float shade = 0.0;
		float line = 0.0;
		for (int i = 0; i < 4; i++) {
			if (safe[i].w > 0.5) {
				vec2 to = safe[i].xy - seat;
				float deep = length(to);
				vec2 dir = to / max(deep, 0.01);
				float along = dot(way, dir);
				float side = abs(way.x * dir.y - way.y * dir.x) * deep / max(along, 0.1);
				float in_ = smoothstep(safe[i].z + 0.05, safe[i].z - 0.15, side) * step(deep, along);
				shade = max(shade, in_ * smoothstep(deep + 9.0, deep + 4.0, along));
				line = max(line, smoothstep(0.16, 0.05, abs(side - safe[i].z + 0.1)) * step(deep, along) * smoothstep(deep + 9.0, deep + 4.0, along));
			}
		}
		float wave = smoothstep(2.2, 0.0, abs(far - progress * 34.0)) * 0.4;
		float rays = smoothstep(0.5, 0.9, 0.5 + 0.5 * sin(atan(way.y, way.x) * 30.0 + n * 5.0)) * 0.12;
		c = mix(red * 1.3, vec3(0.3, 1.2, 1.05), shade);
		alpha = mix(0.12 + 0.24 * progress + wave + rays, 0.3, shade) + line * 0.7;
	} else if (mode == 1) {
		float d = length(at - safe[0].xy) - safe[0].z;
		float cloud = smoothstep(0.35, 0.75, texture(noise, at * 0.07 + vec2(-TIME * 0.12, TIME * 0.05)).r);
		c = mix(red * 0.9, vec3(0.3, 1.25, 1.1), smoothstep(0.25, 0.0, d));
		float ring = smoothstep(0.2, 0.06, abs(d + 0.15));
		alpha = mix(ring * 0.95 + 0.08, (0.12 + 0.3 * cloud) * strength + ring, smoothstep(-0.05, 0.1, d));
	} else if (mode == 2) {
		float far = length(at - seat);
		float shut = smoothstep(1.2, 0.0, abs(far - (1.0 - progress) * 30.0)) * step(progress, 0.999);
		alpha = shut * 0.55 + strength * (0.3 + 0.12 * n);
	} else {
		float d = length(at) - safe[0].z;
		float hot = smoothstep(0.42, 0.72, n * 0.7 + texture(noise, at * 0.11 - vec2(TIME * 0.03)).r * 0.45);
		c = mix(vec3(0.2, 0.02, 0.01), vec3(1.6, 0.35, 0.03), hot);
		c = mix(c, red * 1.8, smoothstep(0.35, 0.1, abs(d)));
		alpha = smoothstep(-0.1, 0.15, d) * 0.93;
		alpha = max(alpha, smoothstep(-2.5, 0.0, d) * 0.22 * step(d, 0.0));
	}
	ALBEDO = c;
	ALPHA = clamp(alpha, 0.0, 0.95) * mix(1.0, strength, float(mode == 0));
}

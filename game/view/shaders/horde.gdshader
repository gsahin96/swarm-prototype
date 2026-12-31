shader_type spatial;
render_mode diffuse_lambert_wrap;
// INSTANCE_CUSTOM = first animation row, frame count (negative = loop), clip start, last hit time.
// COLOR.xy = previous tick position minus current position, world xz.
// COLOR.w = frozen until; COLOR.z = when the ice hit (pose stops there), or -1 to only tint.
// CUSTOM0 = bones, CUSTOM1 = weights, CUSTOM2 = paint, its alpha is how much a vertex glows.
global uniform float horde_time;
global uniform float horde_alpha;
uniform sampler2D bone_tex : filter_nearest, repeat_disable;
uniform float rim = 0.0;
uniform float hit_flash = 1.0;       // big enemies are hit all the time, so they flash less
uniform vec3 map_tint = vec3(1.0);     // everyone looks a little like the place they come from
uniform vec3 rim_tint = vec3(0.8, 0.4, 1.0);
varying float ice;
varying float flash;
varying float shine;
varying vec3 tint;

void vertex() {
	float len = abs(INSTANCE_CUSTOM.y);
	bool looped = INSTANCE_CUSTOM.y < 0.0;
	ice = smoothstep(0.0, 0.25, COLOR.w - horde_time);
	float clock = (horde_time < COLOR.w && COLOR.z >= 0.0) ? min(COLOR.z, horde_time) : horde_time;
	float f = max(clock - INSTANCE_CUSTOM.z, 0.0) * 30.0;
	f = looped ? mod(f, len) : min(f, len - 1.0);
	int first = int(INSTANCE_CUSTOM.x);
	int frames = int(len);
	int f0 = int(f);
	int f1 = looped ? (f0 + 1) % frames : min(f0 + 1, frames - 1);
	float k = fract(f);
	vec4 r0 = vec4(0.0);
	vec4 r1 = vec4(0.0);
	vec4 r2 = vec4(0.0);
	for (int j = 0; j < 4; j++) {
		float w = CUSTOM1[j];
		if (w > 0.0) {
			int b = int(CUSTOM0[j] + 0.5) * 3;
			r0 += w * mix(texelFetch(bone_tex, ivec2(b, first + f0), 0), texelFetch(bone_tex, ivec2(b, first + f1), 0), k);
			r1 += w * mix(texelFetch(bone_tex, ivec2(b + 1, first + f0), 0), texelFetch(bone_tex, ivec2(b + 1, first + f1), 0), k);
			r2 += w * mix(texelFetch(bone_tex, ivec2(b + 2, first + f0), 0), texelFetch(bone_tex, ivec2(b + 2, first + f1), 0), k);
		}
	}
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)) + vec3(0.0, 1e-5, 0.0));
	mat3 m = mat3(MODEL_MATRIX);
	vec3 back = vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - horde_alpha);
	VERTEX += (transpose(m) * back) / dot(m[0], m[0]);
	flash = clamp(1.0 - (horde_time - INSTANCE_CUSTOM.w) * 7.0, 0.0, 1.0) * hit_flash;
	// No two of a kind have quite the same colour.
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	tint = pow(max(CUSTOM2.rgb, vec3(0.0)), vec3(2.2)) * map_tint * (0.86 + 0.28 * own);
	shine = CUSTOM2.a * (1.0 - ice);
}

void fragment() {
	if (!(dot(NORMAL, NORMAL) > 0.5)) {
		NORMAL = VIEW;              // opposite corners can cancel out to nothing, and nothing cannot be lit
	}
	vec3 c = mix(tint, vec3(0.25, 0.6, 0.95), ice * 0.75);
	// A blow makes them flare up in their own colour instead of turning into white shapes.
	ALBEDO = mix(c, vec3(1.0, 0.93, 0.82), flash * 0.3);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (c * 0.45 + vec3(0.1, 0.075, 0.05) + vec3(0.5, 0.42, 0.3) * edge) * flash + c * shine * 2.2
			+ rim_tint * edge * rim + vec3(0.1, 0.4, 0.8) * (edge + 0.25) * ice;
	ROUGHNESS = mix(0.8, 0.2, ice);
	SPECULAR = 0.3;
}

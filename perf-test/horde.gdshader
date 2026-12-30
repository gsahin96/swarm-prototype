shader_type spatial;
// Per instance: INSTANCE_CUSTOM = first row, frame count (negative = loop), clip start, last hit time.
// Per instance: COLOR.xy = previous tick position minus current position (world xz).
global uniform float horde_time;
global uniform float horde_alpha;
uniform sampler2D bone_tex : filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(0.6, 0.2, 0.2);
varying float flash;
varying float shade;

void vertex() {
	float len = abs(INSTANCE_CUSTOM.y);
	bool looped = INSTANCE_CUSTOM.y < 0.0;
	float f = max(horde_time - INSTANCE_CUSTOM.z, 0.0) * 30.0;
	f = looped ? mod(f, len) : min(f, len - 1.0);
	int base_row = int(INSTANCE_CUSTOM.x);
	int ilen = int(len);
	int f0 = int(f);
	int f1 = looped ? (f0 + 1) % ilen : min(f0 + 1, ilen - 1);
	float k = fract(f);
	vec4 r0 = vec4(0.0);
	vec4 r1 = vec4(0.0);
	vec4 r2 = vec4(0.0);
	// Four influences are always sampled, as a real rigged character would need.
	for (int j = 0; j < 4; j++) {
		int b = int(CUSTOM0[j] + 0.5) * 3;
		float w = CUSTOM1[j];
		r0 += w * mix(texelFetch(bone_tex, ivec2(b, base_row + f0), 0), texelFetch(bone_tex, ivec2(b, base_row + f1), 0), k);
		r1 += w * mix(texelFetch(bone_tex, ivec2(b + 1, base_row + f0), 0), texelFetch(bone_tex, ivec2(b + 1, base_row + f1), 0), k);
		r2 += w * mix(texelFetch(bone_tex, ivec2(b + 2, base_row + f0), 0), texelFetch(bone_tex, ivec2(b + 2, base_row + f1), 0), k);
	}
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)));
	vec3 off = vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - horde_alpha);
	mat3 m = mat3(MODEL_MATRIX);
	VERTEX += (transpose(m) * off) / dot(m[0], m[0]);
	flash = clamp(1.0 - (horde_time - INSTANCE_CUSTOM.w) * 8.0, 0.0, 1.0);
	shade = UV2.x;
}

void fragment() {
	ALBEDO = mix(tint * shade, vec3(1.0), flash);
	EMISSION = vec3(flash * 0.6);
	ROUGHNESS = 0.85;
}

shader_type spatial;
render_mode diffuse_lambert_wrap;
// INSTANCE_CUSTOM = first animation row (half a row more: the same frames, but he is dead; an eighth more: he turns into light, two: he burns, see Arsenal.ENDS), frame count (negative = loop; the fraction is how long the last blow stands still in him, see Horde._feel), clip start, last hit time.
// COLOR.xy = previous tick position minus current position, world xz.
// COLOR.w = frozen until; COLOR.z = when the ice hit (pose stops there), -1 to only tint, -2 while a bard makes them dance.
// The height of his place is no height: when he was lifted off the ground and for how long, see Horde.toss. 0: he stands.
// The Y axis of a monster is a little longer or shorter than the others: that is how big and what shade it is.
// CUSTOM0 = bones, CUSTOM1 = weights, CUSTOM2 = paint, its alpha is how much a vertex glows.
global uniform float horde_time;
global uniform float horde_alpha;
#include "calm.gdshaderinc"
uniform float death_row = 54.0;         // where the last of the three clips begins
uniform float death_time = 0.95;
uniform float thrown_row = 74.0;        // the clip after it, for those thrown off their feet
uniform float hurl_time = 1.7;          // and how long the dead among them last
uniform float air = 1.0;                // seconds they fly
uniform float hop = 2.4;                // metres they go up
uniform float tumble = 1.0;             // 0: too heavy to turn over in the air
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.12);       // the edge of what is left while they dissolve
uniform sampler2D bone_tex : filter_nearest, repeat_disable;
uniform float rim = 0.0;
uniform float hit_flash = 1.0;       // big enemies are hit all the time, so they flash less
uniform float chill = 0.75;             // how blue the frozen turn; less for a king, who would lose his face
uniform vec3 map_tint = vec3(1.0);     // everyone looks a little like the place they come from
uniform vec3 rim_tint = vec3(0.8, 0.4, 1.0);
uniform float arrived = -100.0;        // when the king came, and how: 0 out of the sky, 1 out of the sand, 2 out of thin air, 3 swooping in
uniform int manner = -1;
uniform sampler2D shape : filter_linear, repeat_disable;       // Outline.shape: metres beyond the edge
uniform vec3 crossing = vec3(0.0);     // how they come in: a leap over the wall this high, out of a depth this deep, past this brim
const float HEFT = 16.0 / 60.0;        // seconds a whole fraction would be
const float LAP = 64.0;                 // Horde.TOSS_LAP
const float PULL = 24.0;                // metres a second more every second: who is up twice as long goes four times as high
varying float ice;
varying float flash;
varying float shine;
varying vec3 tint;
varying float gone;                      // 0 alive .. 1 nothing left
varying vec3 spot;
varying float lit;                       // he turns into light
varying float burnt;                     // or is on fire: black at once, and the glow in him dies down
varying float glows;

float lump(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	vec4 h = vec4(dot(i, vec3(1.0, 57.0, 113.0)));
	vec4 a = fract(sin(h + vec4(0.0, 1.0, 57.0, 58.0)) * 43758.5453);
	vec4 b = fract(sin(h + vec4(113.0, 114.0, 170.0, 171.0)) * 43758.5453);
	vec4 c = mix(a, b, f.z);
	vec2 d = mix(c.xz, c.yw, f.x);
	return mix(d.x, d.y, f.y);
}

void vertex() {
	float len = floor(abs(INSTANCE_CUSTOM.y));
	float held = fract(abs(INSTANCE_CUSTOM.y)) * HEFT;
	float since = horde_time - INSTANCE_CUSTOM.w;
	float end = mod(floor(fract(INSTANCE_CUSTOM.x) * 8.0 + 0.5), 4.0);
	bool thrown = INSTANCE_CUSTOM.x > thrown_row - 0.25;
	float lag = thrown ? 0.0 : max(held - abs(since - held), 0.0);        // he stops, and then catches up with himself
	bool looped = INSTANCE_CUSTOM.y < 0.0;
	bool dancing = COLOR.z < -1.5 && horde_time < COLOR.w;
	ice = dancing ? 0.0 : smoothstep(0.0, 0.25, COLOR.w - horde_time);
	float clock = (horde_time < COLOR.w && COLOR.z >= 0.0) ? min(COLOR.z, horde_time) : horde_time - lag;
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
	spot = VERTEX;
	gone = thrown ? (fract(INSTANCE_CUSTOM.x) > 0.45 ? smoothstep(0.64, 1.0, (horde_time - INSTANCE_CUSTOM.z) / hurl_time) : 0.0)
			: (INSTANCE_CUSTOM.x > death_row - 0.5 ? smoothstep(0.62, 1.0, (horde_time - INSTANCE_CUSTOM.z) / death_time) : 0.0);
	float dead = horde_time - INSTANCE_CUSTOM.z;
	lit = end == 1.0 ? smoothstep(0.0, 0.22, dead) : 0.0;
	burnt = end == 2.0 ? smoothstep(0.0, 0.12, dead) : 0.0;
	glows = burnt * exp(-max(dead, 0.0) * 2.2);
	if (end == 2.0 && thrown) {
		gone = smoothstep(0.4, 0.8, dead / hurl_time);
	}
	if (end == 1.0 && !thrown) {
		gone = smoothstep(0.1, 0.8, dead / death_time);          // he does not lie there first
	}
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(r0, p), dot(r1, p), dot(r2, p));
	NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)) + vec3(0.0, 1e-5, 0.0));
	mat3 m = mat3(MODEL_MATRIX);
	float grown = length(m[1]) / max(length(m[0]), 0.001);
	float own = clamp((grown - 0.92) / 0.16, 0.0, 1.0);
	VERTEX.xz *= grown;
	if (dancing) {
		// Two beats a second, everybody with a style of his own.
		float beat = horde_time * 6.2832;
		float side = sin(beat + floor(own * 2.0) * 3.1416);
		float turn = side * 0.7 + sin(beat * 0.5) * own;
		mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.xz = r * VERTEX.xz;
		NORMAL.xz = r * NORMAL.xz;
		VERTEX.x += VERTEX.y * 0.22 * side;
		VERTEX.y *= 1.0 + 0.1 * abs(side);
		VERTEX.y += 0.24 * abs(cos(beat));
	}
	if (thrown) {
		// Some go over backwards once more, some turn like a top, some just sail. Nobody flies as high as the next one.
		float s = clamp((clock - INSTANCE_CUSTOM.z) / air, 0.0, 1.0);
		float style = floor(own * 2.99);
		float a = smoothstep(0.02, 0.96, s) * 6.2832 * tumble;
		if (style > 1.5) {
			mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
			VERTEX.xz = r * VERTEX.xz;
			NORMAL.xz = r * NORMAL.xz;
		} else if (style > 0.5) {
			mat2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
			VERTEX.yz = r * (VERTEX.yz - vec2(0.75, 0.0)) + vec2(0.75, 0.0);
			NORMAL.yz = r * NORMAL.yz;
		}
		VERTEX.y += hop * mix(0.65, 1.35, fract(own * 7.3)) * 4.0 * s * (1.0 - s) / length(m[1]);
	}
	float code = MODEL_MATRIX[3].y;
	float raise = 0.0;                      // added last: everything below takes VERTEX.y for the height of his body
	if (code > 0.0) {
		float up = mod(horde_time * 30.0 - floor(code) + LAP, LAP) / 30.0;
		float lasts = fract(code) * 2.0;
		float s = up > 1.6 ? 0.0 : clamp(up / lasts, 0.0, 1.0);
		float after = up > 1.6 ? 0.0 : max(up - lasts, 0.0);
		// Off balance up there, each in his own way; back on his feet his knees give.
		float off = sin(s * 3.1416) * min(lasts * 1.5, 1.0) * (thrown ? 0.0 : 1.0);
		float pitch = (own - 0.35) * 1.1 * off;
		float roll = (fract(own * 5.7) - 0.5) * 1.3 * off;
		mat2 r = mat2(vec2(cos(pitch), -sin(pitch)), vec2(sin(pitch), cos(pitch)));
		VERTEX.yz = r * (VERTEX.yz - vec2(0.7, 0.0)) + vec2(0.7, 0.0);
		NORMAL.yz = r * NORMAL.yz;
		r = mat2(vec2(cos(roll), -sin(roll)), vec2(sin(roll), cos(roll)));
		VERTEX.xy = r * (VERTEX.xy - vec2(0.0, 0.7)) + vec2(0.0, 0.7);
		NORMAL.xy = r * NORMAL.xy;
		float knees = smoothstep(0.0, 0.05, after) * exp(-after * 14.0) * min(lasts * 1.8, 1.0) * 1.6;
		VERTEX.y *= 1.0 - 0.3 * knees;
		VERTEX.xz *= 1.0 + 0.16 * knees;
		raise = (PULL * 0.5 * lasts * lasts * s * (1.0 - s) - code) / length(m[1]);
	}
	vec3 back = vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - horde_alpha + 30.0 * lag);
	back.x += (fract(since * 30.0) < 0.5 ? 0.05 : -0.05) * step(0.03, held) * step(since, held);      // and shivers in it
	VERTEX += (transpose(m) * back) / dot(m[0], m[0]);
	if (manner >= 0 && horde_time - arrived < 1.3) {
		float came = max(horde_time - arrived, 0.0);
		float fall = clamp(came / 0.45, 0.0, 1.0);
		float land = came > 0.45 ? exp(-(came - 0.45) * 9.0) * sin((came - 0.45) * 22.0) : 0.0;
		if (manner == 0) {
			VERTEX.y += (1.0 - fall * fall) * 5.0;
			VERTEX.y *= 1.0 - 0.22 * land;
			VERTEX.xz *= 1.0 + 0.14 * land;
		} else if (manner == 1) {
			float up = smoothstep(0.0, 1.1, came);
			VERTEX.y -= (1.0 - up) * 2.5;
			VERTEX.x += sin(came * 60.0) * 0.03 * (1.0 - up);
		} else if (manner == 2) {
			gone = max(gone, 1.0 - smoothstep(0.0, 1.15, came));
		} else {
			float in_ = 1.0 - pow(1.0 - fall, 2.0);
			VERTEX.y += (1.0 - in_) * 4.5;
			VERTEX.z -= (1.0 - in_) * 6.0;
			VERTEX.y *= 1.0 - 0.16 * land;
		}
	}
	if (crossing.x + crossing.y > 0.0) {
		float rim_ = textureLod(shape, ((MODEL_MATRIX[3].xz + back.xz + 57.6) / 0.9 + 0.5) / 129.0, 0.0).r;
		float off = (rim_ - crossing.z + 0.3) / 1.7;
		float lift = crossing.x * max(1.0 - off * off, 0.0) - crossing.y * smoothstep(crossing.z + 0.2, crossing.z + 3.0, rim_);
		VERTEX.y += lift / length(m[1]);
	}
	flash = clamp(1.0 - (horde_time - INSTANCE_CUSTOM.w) * 7.0, 0.0, 1.0) * hit_flash;
	// A blow bends them back and squeezes them a little: a heavy one further and longer, and whoever dies of it bends before he falls.
	bool alive = INSTANCE_CUSTOM.x < death_row - 0.5;
	float jolt = clamp(1.0 - max(since - held, 0.0) * (alive ? 7.0 : 11.0), 0.0, 1.0) * hit_flash * (alive || (held > 0.0 && !thrown) ? 1.0 : 0.0);
	VERTEX.z -= VERTEX.y * (0.24 + 2.6 * held) * jolt;
	VERTEX.y *= 1.0 - 0.09 * jolt;
	VERTEX.xz *= 1.0 + 0.05 * jolt;
	VERTEX.y += raise;
	if (end == 1.0) {                      // what is left of him rises and draws together
		VERTEX.y += gone * gone * 1.3;
		VERTEX.xz *= 1.0 - 0.4 * gone;
	}
	// No two of a kind have quite the same colour: dark and cool to light and warm.
	tint = pow(max(CUSTOM2.rgb, vec3(0.0)), vec3(2.2)) * map_tint * mix(vec3(0.72, 0.74, 0.86), vec3(1.2, 1.12, 1.0), own);
	shine = CUSTOM2.a * (1.0 - ice);
	flash *= mix(0.55, 0.12, fray.z);      // dozens are hit at once late in a run: they still flinch, but the crowd must not flicker
}

void fragment() {
	if (!(dot(NORMAL, NORMAL) > 0.5)) {
		NORMAL = VIEW;              // opposite corners can cancel out to nothing, and nothing cannot be lit
	}
	float left = 1.0;
	if (gone > 0.0) {
		left = lump(spot * 9.0) * 0.65 + lump(spot * 21.0) * 0.35 - gone * 1.06 + 0.03;
		if (left < 0.0) {
			discard;
		}
	}
	vec3 spark = mix(ember, vec3(0.42, 0.78, 1.0), lit);
	vec3 c = mix(mix(tint, tint * 0.1 + vec3(0.02, 0.015, 0.012), burnt), mix(vec3(0.25, 0.6, 0.95), vec3(0.16, 0.38, 0.62), fray.z), ice * chill);
	// A blow makes them flare up in their own colour instead of turning into white shapes.
	ALBEDO = mix(c, vec3(1.0, 0.93, 0.82), flash * 0.3);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (c * 0.45 + vec3(0.1, 0.075, 0.05) + vec3(0.5, 0.42, 0.3) * edge) * flash + c * shine * 2.2
			+ rim_tint * edge * rim + vec3(0.1, 0.4, 0.8) * (edge + 0.25) * ice * chill * mix(1.07, 0.4, fray.z)
			+ spark * mix(1.7, 0.7, fray.z) * smoothstep(0.11 + 0.1 * lit, 0.02, left)
			+ vec3(0.2, 0.5, 0.95) * lit * (0.25 + edge) * mix(1.0, 0.45, fray.z)
			+ vec3(1.0, 0.42, 0.05) * glows * (pow(1.0 - abs(lump(spot * 5.0) * 2.0 - 1.0), 22.0) * 0.9 + edge * 0.45) * mix(1.0, 0.5, fray.z);
	ROUGHNESS = mix(0.8, 0.2, ice);
	SPECULAR = 0.3;
}

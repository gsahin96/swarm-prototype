shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled, cull_disabled;
// Sparks and embers: a thin crystal that flies, falls and points where it is going; the faster, the longer.
// Instance matrix: column 0 = velocity, column 1 = width, length per speed, life, column 2 = birth, gravity, kind.
#include "tones.gdshaderinc"
#include "calm.gdshaderinc"
global uniform float horde_time;
varying flat int kind;
varying flat float t;
varying float along;
void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 shape = MODEL_MATRIX[1].xyz;
	vec3 info = MODEL_MATRIX[2].xyz;
	float age = max(horde_time - info.x, 0.0);
	t = (horde_time - info.x) / max(shape.z, 0.01);
	kind = clamp(int(info.z + 0.5), 0, 10);
	float drag = info.y > 1.0 ? 1.2 : 6.0;                   // what falls is heavy
	float slow = exp(-drag * age);
	vec3 at = MODEL_MATRIX[3].xyz + speed * (1.0 - slow) / drag - vec3(0.0, 0.5 * info.y * age * age, 0.0);
	vec3 now = speed * slow - vec3(0.0, info.y * age, 0.0);
	at.y = max(at.y, 0.05);
	float fast = length(now);
	vec3 dir = now / max(fast, 0.001);
	vec3 side = normalize(cross(dir, vec3(0.31, 0.83, 0.47)));
	float alive = (t < 0.0 || t > 1.0) ? 0.0 : 1.0;
	float wide = shape.x * (1.0 - t * t) * alive;
	along = VERTEX.y;
	at += dir * VERTEX.y * (wide * 1.5 + fast * shape.y) * alive + (side * VERTEX.x + cross(side, dir) * VERTEX.z) * wide;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (thins_out(SCREEN_UV, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = softer(mix(HOT[kind] * 2.0, MID[kind] * 1.6, clamp(t * 1.3 - along * 0.35, 0.0, 1.0)));
}

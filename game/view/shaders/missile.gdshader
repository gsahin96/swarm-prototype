shader_type spatial;
render_mode shadows_disabled, cull_disabled;
// Every missile shares one buffer; `kind` picks the ones this mesh stands for (see Bolts).
// COLOR.xy = movement since the last tick, COLOR.z = 1 special + 2 evolved + 4 a friend's (RunView), COLOR.w = kind.
global uniform float tick_alpha;
global uniform float horde_time;
#include "calm.gdshaderinc"
uniform float kind = 0.0;
uniform float size = 1.0;
uniform float size_evolved = 1.4;
uniform float tail = 1.0;               // stretches what lies behind the middle
uniform float tail_evolved = 1.0;
uniform float spin = 0.0;               // around the vertical, radians per second
uniform float spin_evolved = 0.0;
uniform float glow = 1.0;               // 0 = painted by its vertex colours
uniform float comet = 0.0;              // 1 = a ball of fire whose tail is torn by noise
uniform float upright = 0.0;            // 1 = always faces the camera and sways
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.1, 0.4, 1.0);
uniform vec3 light : source_color = vec3(0.7, 0.9, 1.0);
uniform vec3 dark_special : source_color = vec3(0.45, 0.25, 1.0);
uniform vec3 dark_evolved : source_color = vec3(1.0, 0.72, 0.12);
uniform vec3 light_evolved : source_color = vec3(1.0, 0.95, 0.6);
varying vec3 paint;
varying float evolved;
varying float special;
varying float back;
varying vec3 spot;
varying float own;
varying float friend;
void vertex() {
	friend = step(3.5, INSTANCE_CUSTOM.z);
	float state = INSTANCE_CUSTOM.z - 4.0 * friend;
	evolved = step(1.5, state);
	special = state - 2.0 * evolved;
	paint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	own = fract(float(INSTANCE_ID) * 0.381966);
	spot = VERTEX;
	back = clamp(-VERTEX.z * 2.0, 0.0, 1.0);
	VERTEX.z *= VERTEX.z < 0.0 ? mix(tail, tail_evolved, evolved) : 1.0;
	float a = horde_time * mix(spin, spin_evolved, evolved);
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
	if (upright > 0.5) {
		float w = 0.35 * sin(horde_time * 9.0 + own * 6.28);
		vec2 v = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * (VERTEX.xy - vec2(0.0, 0.35));
		mat3 back_to = transpose(mat3(MODEL_MATRIX));
		VERTEX = back_to * (INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y + INV_VIEW_MATRIX[2].xyz * VERTEX.z);
		NORMAL = back_to * INV_VIEW_MATRIX[2].xyz;
	}
	VERTEX *= abs(INSTANCE_CUSTOM.w - kind) < 0.5 ? mix(size, size_evolved, evolved) * (1.0 + 0.35 * special) * (1.0 - 0.28 * friend) : 0.0;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * (1.0 - tick_alpha));
}
void fragment() {
	if (thins_out(SCREEN_UV, FRAGCOORD.xy)) {
		discard;
	}
	float face = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 low = mix(mix(dark, dark_special, special), dark_evolved, evolved);
	vec3 high = mix(light, light_evolved, evolved);
	if (upright > 0.5) {
		low = own < 0.34 ? low : (own < 0.67 ? vec3(1.0, 0.62, 0.08) : vec3(0.05, 0.75, 0.72));
		low = mix(low, dark_evolved * vec3(1.0, 0.8, 0.5), evolved);
		high = mix(low, vec3(1.0), 0.12);
	}
	vec3 shine = mix(low, high, face) * (1.0 - back * 0.6);
	float g = max(glow, evolved * 0.75);
	if (comet > 0.5) {
		// Three clean steps of heat, and a tail that comes apart towards its end.
		float a = atan(spot.y, spot.x) / 6.2832;
		float n = texture(noise, vec2(a * 2.0 + own, spot.z * 1.3 + horde_time * 2.6)).r * 0.65 + texture(noise, vec2(a * 5.0 - own, spot.z * 2.2 + horde_time * 4.3)).r * 0.35;
		if (back - n * 0.85 > 0.12) {
			discard;
		}
		float heat = face * 0.75 + n * 0.45 - back * 0.85;
		shine = mix(low * 0.75, mix(low, high, 0.45), smoothstep(0.2, 0.27, heat));
		shine = mix(shine, mix(high, vec3(1.0), 0.45), smoothstep(0.55, 0.62, heat));
	}
	// A friend's are smaller and darker, so everybody finds his own.
	float mine = 1.0 - 0.5 * friend;
	ALBEDO = mix(paint, shine * (1.0 - 0.45 * upright), g) * mine * mix(1.0, 0.75, fray.z);
	EMISSION = softer(mix(paint * 0.25, shine * mix(mix(1.2, 1.05, comet), 0.7, upright), g)) * mine;
	ROUGHNESS = 0.5;
}

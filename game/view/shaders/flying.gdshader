shader_type spatial;
render_mode diffuse_lambert_wrap;
// Hammers, axes and whatever else of a weapon flies around the heroes: painted like everything else (see sculpted.gdshader),
// but it keeps clear of my own hero and glows less when a lot is going on.
#include "calm.gdshaderinc"
uniform float glow = 1.8;
uniform float shine = 0.0;
uniform vec3 wash : source_color = vec3(1.0);
uniform vec3 stain : source_color = vec3(0.0);
void fragment() {
	if (thins_out(SCREEN_UV, FRAGCOORD.xy)) {
		discard;
	}
	if (!(dot(NORMAL, NORMAL) > 0.5)) {
		NORMAL = VIEW;
	}
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * wash;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, c * 0.7, fray.z);
	EMISSION = softer(c * (COLOR.a * glow * 0.6 + shine) + vec3(0.09, 0.1, 0.12) * edge + stain * (0.35 + edge));
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
}

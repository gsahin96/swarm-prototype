shader_type spatial;
render_mode diffuse_lambert_wrap;
// Everything made by tools/models: the paint is in the vertices, alpha says how much a vertex glows.
uniform float glow = 1.8;
uniform float shine = 0.0;               // the whole thing lights up a little (loot, towers)
uniform float sway = 0.0;                // metres the top of a plant moves in the wind
uniform float rim = 0.12;                // a thin edge of light, so figures stand out from the ground
uniform vec3 rim_tint : source_color = vec3(0.75, 0.85, 1.0);
uniform vec3 wash : source_color = vec3(1.0);      // colours everything
uniform vec3 stain : source_color = vec3(0.0);     // added on top: pain, power
void vertex() {
	if (sway > 0.0) {
		vec2 p = MODEL_MATRIX[3].xz;
		float h = VERTEX.y * VERTEX.y;
		VERTEX.x += sin(TIME * 1.7 + p.x * 0.35 + p.y * 0.2) * h * sway;
		VERTEX.z += cos(TIME * 1.3 + p.y * 0.4) * h * sway * 0.6;
	}
}
void fragment() {
	if (!(dot(NORMAL, NORMAL) > 0.5)) {
		NORMAL = VIEW;              // opposite corners can cancel out to nothing, and nothing cannot be lit
	}
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * wash;
	ALBEDO = c;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * (COLOR.a * glow + shine) + rim_tint * edge * rim + stain * (0.35 + edge);
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
}

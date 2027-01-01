// The seven signs by which everybody finds his own square: not by colour alone, not everybody tells colours apart.
// p runs from -1 to 1. 0 none (a rune), 1 sun, 2 triangle, 3 square, 4 star, 5 cross, 6 moon, 7 drop.
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return max(d.x, d.y); }
float sign_at(vec2 p, int sign) {
	float r = length(p);
	float a = atan(p.y, p.x);
	if (sign == 1) { return min(r - 0.3, max(abs(r - 0.5) - 0.11, 0.16 - abs(sin(a * 4.0)) * 0.3)); }
	if (sign == 2) { return max(p.y - 0.42, abs(p.x) * 0.87 - p.y * 0.5 - 0.36); }
	if (sign == 3) { return box(p, vec2(0.42)); }
	if (sign == 4) { float w = abs(fract((a + 1.5708) / 1.25664) - 0.5) * 2.0; return r - mix(0.26, 0.64, w * w * 0.55 + w * 0.45); }
	if (sign == 5) { return min(box(p, vec2(0.15, 0.54)), box(p, vec2(0.54, 0.15))); }
	if (sign == 6) { return max(r - 0.52, 0.44 - length(p - vec2(0.27, -0.08))); }
	if (sign == 7) { vec2 q = p - vec2(0.0, 0.14); return min(length(q) - 0.36, max(abs(p.x) * 0.9 - (p.y + 0.62) * 0.42, p.y - 0.14)); }
	return abs(box(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p, vec2(0.34))) - 0.06;
}

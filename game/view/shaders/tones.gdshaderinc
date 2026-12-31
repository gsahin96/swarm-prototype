// The colours of everything that bursts, burns or leaves a mark, in the order of Effects.TONES:
// 0 arcane, 1 fire, 2 leaf, 3 dust, 4 frost, 5 holy, 6 shadow, 7 poison, 8 spirit, 9 blood, 10 star.
// HOT is the heart of it, MID its colour, ASH what is left when it cools.
const vec3 HOT[11] = { vec3(0.75, 0.95, 1.0), vec3(1.0, 0.66, 0.13), vec3(0.8, 1.0, 0.35), vec3(0.74, 0.54, 0.33), vec3(0.85, 0.98, 1.0),
		vec3(1.0, 0.86, 0.42), vec3(0.9, 0.45, 1.0), vec3(0.8, 1.0, 0.25), vec3(0.75, 1.0, 0.92), vec3(1.0, 0.5, 0.4), vec3(1.0, 0.9, 0.7) };
const vec3 MID[11] = { vec3(0.1, 0.42, 1.0), vec3(1.0, 0.16, 0.015), vec3(0.14, 0.62, 0.06), vec3(0.4, 0.25, 0.12), vec3(0.2, 0.62, 1.0),
		vec3(1.0, 0.55, 0.08), vec3(0.42, 0.05, 1.0), vec3(0.2, 0.6, 0.02), vec3(0.02, 0.7, 0.55), vec3(0.85, 0.02, 0.04), vec3(1.0, 0.25, 0.75) };
const vec3 ASH[11] = { vec3(0.02, 0.045, 0.17), vec3(0.022, 0.015, 0.014), vec3(0.02, 0.09, 0.015), vec3(0.17, 0.11, 0.065), vec3(0.3, 0.55, 0.8),
		vec3(0.75, 0.42, 0.12), vec3(0.025, 0.006, 0.06), vec3(0.015, 0.06, 0.008), vec3(0.006, 0.075, 0.08), vec3(0.07, 0.004, 0.008), vec3(0.2, 0.04, 0.22) };

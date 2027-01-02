class_name Scenery
extends RefCounted
## How the nine maps look: ground, light, weather, edge, and what lies around. Drawn by Arena.

## How each map looks. `floor` goes to the ground shader; `beyond` is the mix of its three models behind the wall,
## `strewn` how many of its six small things lie around and `grows` which of them need grown-over ground; `fields` are the
## places (x, z, radius) where the last three of them gather. `roads` are kept clear ([width, points...]), `veins` are grown over.
## `clouds` drift over the floor. What moves about there is in wildlife.gd.
const NAMES: Array[String] = ["court", "desert", "vault", "keep", "isles", "harbour", "wood", "gears", "cathedral"]
const ART: Array[Dictionary] = [
	{"slabs": "court_slabs", "over": "court_grass", "floor": {"cover": 0.5, "bumps": 0.5, "warm": Color(1.0, 0.97, 0.9), "cool": Color(0.9, 0.95, 1.0)},
		"sun": Color(1.0, 0.87, 0.66), "sun_energy": 1.35, "shade": Color(0.52, 0.6, 0.85), "shade_energy": 0.6, "haze": Color(0.42, 0.5, 0.5),
		"rocks": 3, "beyond": [0.42, 0.28], "strewn": [620, 150, 130, 46, 110, 170], "grows": [true, true, false, true, true, true],
		"fields": [Vector3(-14, 34, 12), Vector3(-34, -12, 13), Vector3(34, 13, 14), Vector3(33, -13, 12), Vector3(14, 36, 10)], "clouds": 0.2,
		"roads": [[3.2, Vector2(0, -5), Vector2(-1, -16), Vector2(0, -28)], [3.2, Vector2(5, 0), Vector2(17, 1), Vector2(28, 0)], [3.2, Vector2(0, 5), Vector2(2, 16), Vector2(1, 28)], [3.2, Vector2(-5, 0), Vector2(-17, -1), Vector2(-28, 0)],
			[1.7, Vector2(-6, -5), Vector2(-15, -16), Vector2(-27, -25)], [1.7, Vector2(6, -5), Vector2(17, -13), Vector2(28, -23)], [1.7, Vector2(-6, 5), Vector2(-13, 17), Vector2(-24, 27)], [1.7, Vector2(6, 5), Vector2(16, 15), Vector2(26, 26)]],
		"plazas": [Vector3(0, 0, 9), Vector3(0, -34, 9), Vector3(-27, -25, 4), Vector3(28, -23, 4), Vector3(-24, 27, 4), Vector3(26, 26, 4)],
		"veins": [Vector3(35, 0, 8), Vector3(-37, -4, 9), Vector3(1, 35, 8), Vector3(14, -28, 8), Vector3(-15, 22, 8)], "lamp": Color(0.4, 1.0, 0.75), "air": [Vector3(1, 0, 0.2), 0.2, 0.6, 0.14, Color(1, 1, 0.9, 0.12), 125]},
	{"slabs": "desert_slabs", "over": "desert_sand", "floor": {"cover": 0.62, "bumps": 0.5, "slab_size": 9.5, "over_size": 11.0, "warm": Color(1.0, 0.97, 0.9), "cool": Color(1.0, 0.92, 0.88)},
		"sun": Color(1.0, 0.86, 0.65), "sun_energy": 1.3, "shade": Color(0.68, 0.6, 0.72), "shade_energy": 0.55, "haze": Color(0.72, 0.56, 0.4),
		"rocks": 4, "beyond": [0.5, 0.38], "strewn": [240, 160, 60, 70, 60, 60], "grows": [true, false, true, true, false, true],
		"fields": [Vector3(36, 1, 12), Vector3(18, -35, 12), Vector3(0, 33, 12), Vector3(-18, 15, 12), Vector3(20, 14, 10)], "clouds": 0.1,
		"roads": [[3.4, Vector2(0, 6), Vector2(-5, 14), Vector2(3, 22), Vector2(0, 30)], [3.0, Vector2(5, 0), Vector2(14, -5), Vector2(22, 3), Vector2(29, 1)], [3.0, Vector2(-1, -6), Vector2(5, -15), Vector2(-2, -24), Vector2(1, -31)],
			[1.8, Vector2(-5, 2), Vector2(-14, -5), Vector2(-27, -25)]],
		"plazas": [Vector3(0, 0, 8), Vector3(0, 35, 8), Vector3(-27, -25, 5), Vector3(28, -23, 5), Vector3(-24, 27, 5), Vector3(26, 26, 5)],
		"veins": [Vector3(-37, 0, 13), Vector3(36, 1, 9), Vector3(14, 14, 7), Vector3(-14, -34, 9)], "lamp": Color(1.0, 0.7, 0.3), "air": [Vector3(1, 0.05, 0.1), 2.5, 5.0, 0.18, Color(1, 0.8, 0.5, 0.2), 325]},
	{"slabs": "vault_slabs", "over": "vault_snow", "floor": {"cover": 0.47, "bumps": 0.6, "over_size": 12.0, "warm": Color(1.0, 0.98, 0.95), "cool": Color(0.84, 0.92, 1.0)},
		"sun": Color(1.0, 0.95, 0.88), "sun_energy": 0.95, "shade": Color(0.5, 0.61, 0.88), "shade_energy": 0.62, "haze": Color(0.38, 0.5, 0.62),
		"rocks": 4, "beyond": [0.4, 0.25], "strewn": [260, 110, 110, 120, 80, 34], "grows": [true, false, false, true, true, false],
		"fields": [Vector3(0, 34, 12), Vector3(-34, 14, 11), Vector3(35, -15, 11), Vector3(0, -32, 12), Vector3(-36, -34, 10)], "clouds": 0.0,
		"roads": [[3.6, Vector2(0, -9), Vector2(0, -30)], [3.6, Vector2(0, 8), Vector2(0, 28)], [2.6, Vector2(-9, 0), Vector2(-25, 3)], [2.6, Vector2(9, 0), Vector2(25, -3)], [2.2, Vector2(-25, 3), Vector2(-27, -25)], [2.2, Vector2(25, -3), Vector2(28, -23)], [2.2, Vector2(-25, 3), Vector2(-24, 27)], [2.2, Vector2(25, -3), Vector2(26, 26)]],
		"plazas": [Vector3(0, 34, 7), Vector3(-25, 3, 6), Vector3(25, -3, 6)],
		"veins": [Vector3(0, 0, 8), Vector3(-13, -15, 8), Vector3(14, 15, 8), Vector3(38, 8, 8), Vector3(-39, -10, 8), Vector3(0, -42, 9)], "lamp": Color(0.45, 0.85, 1.0), "air": [Vector3(0.2, -1, 0.1), 1.2, 2.2, 0.2, Color(0.85, 0.95, 1, 0.55), 550]},
	{"slabs": "keep_slabs", "over": "keep_lava", "floor": {"cover": 0.36, "bumps": 0.6, "over_size": 7.0, "heat": 0.8, "heat_outside": 3.0, "warm": Color(1.0, 0.93, 0.88), "cool": Color(0.95, 0.9, 0.95)},
		"sun": Color(1.0, 0.76, 0.6), "sun_energy": 1.35, "shade": Color(0.62, 0.45, 0.52), "shade_energy": 0.75, "haze": Color(0.26, 0.1, 0.07),
		"rocks": 4, "beyond": [0.45, 0.35], "strewn": [170, 90, 60, 34, 60, 34], "grows": [false, true, false, false, true, false],
		"fields": [Vector3(-35, 0, 12), Vector3(35, 0, 12), Vector3(0, 33, 12), Vector3(-15, -33, 11), Vector3(20, 18, 10)], "clouds": 0.0,
		"roads": [[3.4, Vector2(0, -28), Vector2(0, 0), Vector2(0, 40)], [2.6, Vector2(-28, 0), Vector2(0, 0), Vector2(28, 0)]],
		"plazas": [Vector3(0, 0, 9), Vector3(0, -33, 8), Vector3(35, 0, 7), Vector3(-35, 0, 6)],
		"veins": [Vector3(-17, -14, 5), Vector3(-23, -20, 4), Vector3(17, 14, 5), Vector3(22, 20, 4), Vector3(-16, 18, 5), Vector3(18, -17, 5), Vector3(-11, -8, 3), Vector3(12, 9, 3), Vector3(36, 40, 8), Vector3(-38, -38, 8), Vector3(40, -38, 8), Vector3(-40, 38, 8)], "lamp": Color.WHITE, "air": [Vector3(0.1, 1, 0), 0.8, 2.0, 0.16, Color(1, 0.45, 0.1, 0.8), 325]},
	{"slabs": "isles_slabs", "over": "isles_grass", "floor": {"cover": 0.56, "bumps": 0.5, "over_size": 9.0, "warm": Color(1.0, 0.99, 0.94), "cool": Color(0.9, 0.96, 1.0)},
		"sun": Color(1.0, 0.94, 0.82), "sun_energy": 1.35, "shade": Color(0.55, 0.66, 0.95), "shade_energy": 0.64, "haze": Color(0.56, 0.71, 0.88),
		"rocks": 3, "beyond": [0.42, 0.33], "strewn": [420, 120, 90, 60, 60, 110], "grows": [true, true, false, true, false, true],
		"fields": [Vector3(0, 10, 12), Vector3(37, -9, 11), Vector3(25, 33, 11), Vector3(-25, 33, 11), Vector3(-37, -9, 11), Vector3(0, -35, 11)], "clouds": 0.16,
		"roads": [[4.2, Vector2(0, -8), Vector2(0, -28)], [4.2, Vector2(10, -2), Vector2(30, -8)], [4.2, Vector2(8, 10), Vector2(20, 26)], [4.2, Vector2(-8, 10), Vector2(-20, 26)], [4.2, Vector2(-10, -2), Vector2(-30, -8)],
			[3.4, Vector2(9, -29), Vector2(29, -16)], [3.4, Vector2(36, 1), Vector2(28, 23)], [3.4, Vector2(15, 33), Vector2(-15, 33)], [3.4, Vector2(-28, 23), Vector2(-36, 1)], [3.4, Vector2(-29, -16), Vector2(-9, -29)]],
		"plazas": [Vector3(0, 2, 9), Vector3(0, -35, 7), Vector3(37, -9, 5), Vector3(25.5, 33, 5), Vector3(-25.5, 33, 5), Vector3(-37, -9, 5)],
		"veins": [Vector3(0, 19, 6), Vector3(-15, -6, 6), Vector3(15, -6, 6), Vector3(43, -14, 6), Vector3(-43, -14, 6), Vector3(32, 40, 6), Vector3(-32, 40, 6)], "lamp": Color(0.55, 0.9, 1.0),
		"air": [Vector3(1, 0.1, 0.1), 0.8, 2.2, 0.13, Color(1, 1, 1, 0.3), 200]},
	{"slabs": "harbour_slabs", "over": "harbour_weed", "floor": {"cover": 0.42, "bumps": 0.6, "slab_size": 8.0, "warm": Color(1.0, 0.97, 0.92), "cool": Color(0.86, 0.95, 1.0)},
		"sun": Color(0.98, 0.92, 0.84), "sun_energy": 1.1, "shade": Color(0.44, 0.57, 0.74), "shade_energy": 0.66, "haze": Color(0.27, 0.39, 0.45),
		"rocks": 4, "beyond": [0.4, 0.34], "strewn": [200, 120, 80, 60, 50, 50], "grows": [true, false, false, true, false, false],
		"fields": [Vector3(-37, 20, 11), Vector3(37, 20, 11), Vector3(0, 30, 12), Vector3(-24, -6, 9), Vector3(24, -6, 9)], "clouds": 0.1,
		"roads": [[3.6, Vector2(0, 12), Vector2(0, -38)], [3.2, Vector2(-4, 12), Vector2(-30, 10)], [3.2, Vector2(4, 12), Vector2(30, 10)], [3.0, Vector2(0, 16), Vector2(0, 30)], [3.4, Vector2(-31, -22), Vector2(0, -36)], [3.4, Vector2(31, -22), Vector2(0, -36)]],
		"plazas": [Vector3(0, 12, 9), Vector3(0, -37, 7), Vector3(0, 35, 7), Vector3(32, 12, 7)],
		"veins": [Vector3(-36, 20, 9), Vector3(38, 24, 8), Vector3(-18, 38, 7), Vector3(18, 2, 6), Vector3(-16, 0, 6), Vector3(-38, -8, 7)], "lamp": Color(1.0, 0.86, 0.5),
		"air": [Vector3(0.3, 0.1, 0.1), 0.3, 1.0, 0.2, Color(0.8, 0.95, 1.0, 0.16), 260]},
	{"slabs": "wood_slabs", "over": "wood_moss", "floor": {"cover": 0.56, "bumps": 0.6, "over_size": 9.0, "slab_size": 8.0, "warm": Color(0.98, 1.0, 0.9), "cool": Color(0.84, 0.94, 1.0)},
		"sun": Color(0.84, 1.0, 0.84), "sun_energy": 1.05, "shade": Color(0.42, 0.46, 0.76), "shade_energy": 0.72, "haze": Color(0.11, 0.2, 0.21),
		"rocks": 4, "beyond": [0.5, 0.25], "strewn": [380, 150, 90, 130, 90, 60], "grows": [true, true, false, true, true, false],
		"fields": [Vector3(0, 0, 14), Vector3(0, -34, 11), Vector3(30, -17, 11), Vector3(30, 17, 11), Vector3(0, 34, 11), Vector3(-30, 17, 11), Vector3(-30, -17, 11)], "clouds": 0.0,
		"roads": [[3.0, Vector2(0, -6), Vector2(0, -30)], [3.0, Vector2(5, -3), Vector2(26, -15)], [3.0, Vector2(5, 3), Vector2(26, 15)], [3.0, Vector2(0, 6), Vector2(0, 30)], [3.0, Vector2(-5, 3), Vector2(-26, 15)], [3.0, Vector2(-5, -3), Vector2(-26, -15)],
			[2.6, Vector2(4, -32), Vector2(26, -20)], [2.6, Vector2(30, -12), Vector2(30, 12)], [2.6, Vector2(26, 20), Vector2(4, 32)], [2.6, Vector2(-4, 32), Vector2(-26, 20)], [2.6, Vector2(-30, 12), Vector2(-30, -12)], [2.6, Vector2(-26, -20), Vector2(-4, -32)]],
		"plazas": [Vector3(0, 0, 5), Vector3(0, 34, 4), Vector3(30, -17, 4), Vector3(-30, -17, 4)],
		"veins": [Vector3(11, 8, 6), Vector3(-11, -8, 6), Vector3(36, 20, 5), Vector3(-36, 20, 5), Vector3(6, -40, 5)], "lamp": Color(0.75, 0.55, 1.0),
		"air": [Vector3(0.1, 0.6, 0.1), 0.2, 0.7, 0.14, Color(0.75, 1.0, 0.55, 0.55), 260]},
	{"slabs": "gears_slabs", "over": "gears_rust", "floor": {"cover": 0.4, "bumps": 0.5, "slab_size": 8.0, "over_size": 8.0, "warm": Color(1.0, 0.96, 0.88), "cool": Color(0.92, 0.94, 1.0)},
		"sun": Color(1.0, 0.84, 0.62), "sun_energy": 1.25, "shade": Color(0.52, 0.48, 0.64), "shade_energy": 0.66, "haze": Color(0.27, 0.21, 0.18),
		"rocks": 3, "beyond": [0.4, 0.35], "strewn": [90, 90, 70, 40, 40, 40], "grows": [false, true, false, true, false, false],
		"fields": [Vector3(-32, 0, 11), Vector3(32, 0, 11), Vector3(0, 32, 10), Vector3(0, -30, 10), Vector3(-24, 24, 9), Vector3(24, -24, 9)], "clouds": 0.0,
		"roads": [[2.0, Vector2(0, 0), Vector2(0, -42)], [2.0, Vector2(0, 0), Vector2(0, 42)], [2.0, Vector2(13, 0), Vector2(40, 0)], [2.0, Vector2(-13, 0), Vector2(-40, 0)]],
		"plazas": [Vector3(0, 17, 6), Vector3(0, -30, 7), Vector3(-17, 0, 5), Vector3(17, 0, 5)],
		"veins": [Vector3(30, 12, 7), Vector3(-30, -12, 7), Vector3(-12, 33, 6), Vector3(13, -33, 6), Vector3(31, -20, 5), Vector3(-31, 20, 5)], "lamp": Color(1.0, 0.78, 0.35),
		"air": [Vector3(0.1, 1, 0), 0.6, 1.8, 0.16, Color(1, 0.7, 0.3, 0.5), 260]},
	{"slabs": "cathedral_slabs", "over": "cathedral_petals", "floor": {"cover": 0.42, "bumps": 0.55, "slab_size": 8.5, "warm": Color(1.0, 0.95, 0.96), "cool": Color(0.9, 0.9, 1.0)},
		"sun": Color(0.82, 0.86, 1.0), "sun_energy": 1.3, "shade": Color(0.58, 0.52, 0.78), "shade_energy": 0.88, "haze": Color(0.15, 0.1, 0.19),
		"rocks": 4, "beyond": [0.44, 0.34], "strewn": [200, 130, 90, 120, 50, 60], "grows": [true, true, false, true, false, false],
		"fields": [Vector3(33, 30, 11), Vector3(-33, 30, 11), Vector3(0, -38, 9), Vector3(36, -10, 9), Vector3(-36, -10, 9), Vector3(0, 30, 10)], "clouds": 0.0,
		"roads": [[3.4, Vector2(0, 44), Vector2(0, -34)], [3.0, Vector2(-40, -10), Vector2(40, -10)], [2.4, Vector2(10, 30), Vector2(26, 30)], [2.4, Vector2(-10, 30), Vector2(-26, 30)]],
		"plazas": [Vector3(0, -8, 8), Vector3(0, -36, 7), Vector3(36, -10, 6), Vector3(-36, -10, 6)],
		"veins": [Vector3(33, 30, 9), Vector3(-34, 34, 8), Vector3(-10, 18, 5), Vector3(10, 4, 5), Vector3(33, 8, 5), Vector3(-33, 10, 5)], "lamp": Color(1.0, 0.85, 0.5),
		"air": [Vector3(0.5, -0.6, 0.1), 0.5, 1.4, 0.17, Color(0.95, 0.25, 0.35, 0.6), 220]}]

## Other hours of the day, so the same place is not always the same: what differs from ART, how the light falls, how much
## brighter fires burn. Which one it is comes from the run's seed, so a whole party sees the same sky.
const HOURS: Array[Array] = [
	[{}, {"sun": Color(1.0, 0.66, 0.4), "sun_energy": 1.5, "shade": Color(0.56, 0.5, 0.78), "shade_energy": 0.58, "haze": Color(0.55, 0.4, 0.36), "light": Vector3(-34, 62, 0), "fires": 1.3},
		{"sun": Color(0.6, 0.74, 1.0), "sun_energy": 0.85, "shade": Color(0.36, 0.46, 0.86), "shade_energy": 0.72, "haze": Color(0.13, 0.19, 0.32), "light": Vector3(-52, -30, 0), "fires": 2.2}],
	[{}, {"sun": Color(1.0, 0.72, 0.52), "sun_energy": 1.25, "shade": Color(0.6, 0.53, 0.8), "shade_energy": 0.62, "haze": Color(0.66, 0.44, 0.36), "light": Vector3(-32, 66, 0), "fires": 1.4},
		{"sun": Color(0.62, 0.74, 1.0), "sun_energy": 0.85, "shade": Color(0.44, 0.44, 0.8), "shade_energy": 0.72, "haze": Color(0.2, 0.2, 0.34), "light": Vector3(-50, -36, 0), "fires": 2.4}],
	[{}, {"sun": Color(0.62, 1.0, 0.84), "sun_energy": 0.8, "shade": Color(0.42, 0.54, 0.86), "shade_energy": 0.66, "haze": Color(0.2, 0.44, 0.46), "light": Vector3(-46, -28, 0), "fires": 1.4},
		{"sun": Color(0.82, 0.74, 1.0), "sun_energy": 0.78, "shade": Color(0.46, 0.46, 0.9), "shade_energy": 0.68, "haze": Color(0.3, 0.28, 0.5), "light": Vector3(-54, 20, 0), "fires": 1.5}],
	[{}, {"sun": Color(1.0, 0.72, 0.56), "sun_energy": 1.15, "shade": Color(0.54, 0.44, 0.66), "shade_energy": 0.74, "haze": Color(0.24, 0.1, 0.12), "light": Vector3(-36, 60, 0), "fires": 1.5},
		{"sun": Color(0.74, 0.7, 0.95), "sun_energy": 0.85, "shade": Color(0.46, 0.4, 0.66), "shade_energy": 0.78, "haze": Color(0.12, 0.07, 0.12), "light": Vector3(-50, -32, 0), "fires": 2.0}],
	[{}, {"sun": Color(1.0, 0.76, 0.5), "sun_energy": 1.45, "shade": Color(0.62, 0.55, 0.86), "shade_energy": 0.62, "haze": Color(0.84, 0.62, 0.56), "light": Vector3(-34, 60, 0), "fires": 1.3},
		{"sun": Color(0.8, 0.84, 1.0), "sun_energy": 0.9, "shade": Color(0.5, 0.52, 0.84), "shade_energy": 0.76, "haze": Color(0.13, 0.17, 0.36), "light": Vector3(-52, -30, 0), "fires": 2.2}],
	[{}, {"sun": Color(1.0, 0.64, 0.42), "sun_energy": 1.35, "shade": Color(0.52, 0.48, 0.74), "shade_energy": 0.62, "haze": Color(0.46, 0.3, 0.32), "light": Vector3(-33, 64, 0), "fires": 1.4},
		{"sun": Color(0.6, 0.76, 1.0), "sun_energy": 0.85, "shade": Color(0.36, 0.46, 0.8), "shade_energy": 0.74, "haze": Color(0.08, 0.15, 0.22), "light": Vector3(-50, -34, 0), "fires": 2.3}],
	[{}, {"sun": Color(1.0, 0.78, 0.5), "sun_energy": 1.25, "shade": Color(0.5, 0.44, 0.72), "shade_energy": 0.68, "haze": Color(0.27, 0.19, 0.15), "light": Vector3(-36, 58, 0), "fires": 1.3},
		{"sun": Color(0.7, 0.72, 1.0), "sun_energy": 0.85, "shade": Color(0.44, 0.4, 0.86), "shade_energy": 0.78, "haze": Color(0.1, 0.09, 0.22), "light": Vector3(-52, -28, 0), "fires": 2.0}],
	[{}, {"sun": Color(1.0, 0.62, 0.38), "sun_energy": 1.35, "shade": Color(0.52, 0.42, 0.62), "shade_energy": 0.7, "haze": Color(0.32, 0.17, 0.12), "light": Vector3(-35, 62, 0), "fires": 1.5},
		{"sun": Color(0.72, 0.8, 1.0), "sun_energy": 0.88, "shade": Color(0.42, 0.44, 0.72), "shade_energy": 0.76, "haze": Color(0.11, 0.12, 0.17), "light": Vector3(-50, -32, 0), "fires": 2.1}],
	[{}, {"sun": Color(1.0, 0.72, 0.64), "sun_energy": 1.3, "shade": Color(0.58, 0.46, 0.68), "shade_energy": 0.88, "haze": Color(0.24, 0.07, 0.11), "light": Vector3(-40, 48, 0), "fires": 1.5},
		{"sun": Color(1.0, 0.86, 0.76), "sun_energy": 1.25, "shade": Color(0.54, 0.52, 0.82), "shade_energy": 0.84, "haze": Color(0.25, 0.2, 0.32), "light": Vector3(-32, -56, 0), "fires": 1.5}]]

const HOUR_NAMES: Array[Array] = [["Gündüz", "Gün batımı", "Ay ışığı"], ["Öğle sıcağı", "Gün batımı", "Çöl gecesi"], ["Donuk gün", "Kutup ışığı", "Mor gece"], ["Kızıl gün", "Kor akşamı", "Kül gecesi"],
	["Açık gök", "Altın saat", "Yıldızlı gece"], ["Sisli sabah", "Kızıl akşam", "Denizci gecesi"], ["Yeşil loşluk", "Sonbahar akşamı", "Peri gecesi"], ["Pirinç gün", "Fırın akşamı", "Buhar gecesi"], ["Dolunay", "Kanlı ay", "Şafak öncesi"]]

## Where the ground ends. `wall` is the share of the edge that has a wall or a railing on it, `brim` how far the ground reaches
## beyond the edge of the rules. With `drop` the ground is cut off there and falls that deep, drawn in by `taper`, and far below
## at `deep_y` lies what `deep` says; a VAULT has that only in its crevasses. `near` is how close trees and cliffs stand.
enum { NOTHING, SKY, SEA, LAVA, DARK }
const EDGE: Array[Dictionary] = [
	{"wall": 1.0, "brim": 1.1}, {"wall": 0.62, "brim": 1.1},
	{"wall": 1.0, "brim": 1.1, "holes": true, "drop": 9.0, "taper": 1.4, "ragged": 1.0, "deep": DARK, "deep_y": -8.0, "abyss": Color(0.03, 0.1, 0.2), "gleam": Color(0.25, 0.75, 1.0)},
	{"wall": 0.85, "brim": 0.9, "drop": 4.5, "taper": -0.6, "ragged": 0.5, "deep": LAVA, "deep_y": -2.6, "abyss": Color(0.5, 0.1, 0.02), "gleam": Color(1.0, 0.45, 0.1)},
	{"wall": 0.4, "brim": 0.8, "drop": 12.0, "taper": 5.0, "ragged": 4.0, "deep": SKY, "deep_y": -24.0, "abyss": Color(0.4, 0.58, 0.84), "gleam": Color(1.0, 1.0, 1.0)},
	{"wall": 0.5, "brim": 0.8, "drop": 3.4, "taper": -0.2, "ragged": 0.1, "deep": SEA, "deep_y": -1.5, "abyss": Color(0.04, 0.2, 0.25), "gleam": Color(0.6, 1.0, 0.95)},
	{"wall": 1.0, "brim": 1.0, "near": 3.4},
	{"wall": 0.7, "brim": 0.8, "drop": 9.0, "taper": 0.6, "ragged": 0.0, "deep": DARK, "deep_y": -17.0, "abyss": Color(0.09, 0.07, 0.07), "gleam": Color(1.0, 0.6, 0.2)},
	{"wall": 1.0, "brim": 1.1}]
## The same for the places of the kings, which mostly stand alone over something deep.
const THRONE_EDGE: Array[Dictionary] = [
	{"wall": 0.55, "drop": 11.0, "taper": 3.0, "ragged": 2.0, "deep": SKY, "deep_y": -20.0, "abyss": Color(0.2, 0.22, 0.34), "gleam": Color(0.55, 0.58, 0.78)}, {},
	{"wall": 0.3, "holes": false, "drop": 12.0, "taper": 4.0, "ragged": 2.0}, {"wall": 0.4}, {"wall": 0.0}, {"wall": 0.3}, {},
	{"wall": 0.5}, {"wall": 0.6, "drop": 12.0, "taper": 0.5, "ragged": 0.0, "deep": SKY, "deep_y": -21.0, "abyss": Color(0.14, 0.04, 0.09), "gleam": Color(0.55, 0.16, 0.26)}]

## The weather when the king comes: light, its strength, shade, haze; and how it clears up once he has fallen.
const STORM: Array[Array] = [
	[Color(0.86, 0.8, 0.96), 0.95, Color(0.47, 0.5, 0.82), Color(0.24, 0.25, 0.38)],
	[Color(1.0, 0.77, 0.56), 0.98, Color(0.6, 0.53, 0.68), Color(0.58, 0.4, 0.27)],
	[Color(0.8, 0.9, 1.0), 0.7, Color(0.42, 0.53, 0.88), Color(0.28, 0.38, 0.54)],
	[Color(0.95, 0.68, 0.68), 1.05, Color(0.5, 0.4, 0.6), Color(0.22, 0.06, 0.1)],
	[Color(0.8, 0.86, 1.0), 0.95, Color(0.46, 0.52, 0.86), Color(0.24, 0.3, 0.46)],
	[Color(0.72, 0.92, 0.95), 0.9, Color(0.36, 0.5, 0.7), Color(0.09, 0.2, 0.25)],
	[Color(0.95, 0.8, 1.0), 0.95, Color(0.48, 0.38, 0.74), Color(0.17, 0.09, 0.24)],
	[Color(1.0, 0.76, 0.5), 1.05, Color(0.52, 0.42, 0.56), Color(0.24, 0.13, 0.08)],
	[Color(1.0, 0.64, 0.7), 1.0, Color(0.5, 0.34, 0.62), Color(0.22, 0.05, 0.11)]]
## Fires and lanterns at the places of each map: where, how high, colour, reach. They flicker.
const FIRES: Array[Array] = [
	[[Vector3(0, 2.6, -39.2), Color(0.55, 0.9, 1.0), 6.0], [Vector3(-35, 1.4, -1.2), Color(0.25, 1.0, 0.6), 6.5], [Vector3(-29.8, 1.0, -2.0), Color(1.0, 0.65, 0.25), 3.5], [Vector3(-34.4, 1.0, 4.6), Color(1.0, 0.65, 0.25), 3.5]],
	[[Vector3(-4.0, 2.2, 32.2), Color(1.0, 0.7, 0.35), 5.5], [Vector3(3.6, 2.2, 32.0), Color(1.0, 0.7, 0.35), 5.5], [Vector3(0.2, 1.8, 41.0), Color(1.0, 0.6, 0.3), 5.0]],
	[[Vector3(0, 2.8, 34), Color(0.4, 0.8, 1.0), 8.0], [Vector3(0, 3.4, -39.6), Color(0.45, 0.85, 1.0), 7.0], [Vector3(0, 1.2, 0), Color(0.2, 0.6, 1.0), 8.0]],
	[[Vector3(-5.2, 2.5, -36.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(5.2, 2.5, -36.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(-5.2, 2.5, -30.4), Color(1.0, 0.5, 0.15), 6.0], [Vector3(5.2, 2.5, -30.4), Color(1.0, 0.5, 0.15), 6.0],
		[Vector3(35, 1.4, -1.4), Color(1.0, 0.42, 0.1), 8.0], [Vector3(-8.6, 2.2, 36.2), Color(1.0, 0.5, 0.15), 6.0], [Vector3(8.6, 2.2, 36.2), Color(1.0, 0.5, 0.15), 6.0]],
	[[Vector3(0, 2.4, -42), Color(0.5, 0.9, 1.0), 7.0], [Vector3(-28, 3.4, 36), Color(0.75, 0.7, 1.0), 7.0], [Vector3(28, 2.0, 37.5), Color(1.0, 0.75, 0.4), 5.5]],
	[[Vector3(0, 3.0, -35.6), Color(1.0, 0.8, 0.45), 8.0], [Vector3(27.6, 2.0, 11), Color(1.0, 0.7, 0.35), 5.0], [Vector3(36.2, 2.0, 11.4), Color(1.0, 0.7, 0.35), 5.0], [Vector3(-32, 1.6, 14.5), Color(0.3, 1.0, 0.85), 6.0]],
	[[Vector3(0, 2.0, -33.4), Color(0.6, 0.5, 1.0), 7.0], [Vector3(34.8, 2.2, 16.6), Color(0.45, 0.8, 1.0), 6.0], [Vector3(27.4, 1.8, 15.6), Color(0.85, 0.5, 1.0), 5.0], [Vector3(-31, 1.6, 19.4), Color(1.0, 0.7, 0.3), 5.5], [Vector3(-25.8, 1.2, 19.4), Color(0.5, 1.0, 0.45), 4.5]],
	[[Vector3(0, 3.0, -29.5), Color(1.0, 0.75, 0.35), 7.0], [Vector3(33.4, 1.6, 2.8), Color(1.0, 0.5, 0.2), 6.0], [Vector3(31.4, 1.6, -1.8), Color(1.0, 0.5, 0.2), 5.0], [Vector3(-32, 2.0, 5.2), Color(0.4, 0.9, 1.0), 5.0]],
	[[Vector3(0, 2.4, -39.6), Color(1.0, 0.3, 0.35), 7.0], [Vector3(-6, 2.2, -36.4), Color(1.0, 0.75, 0.4), 5.0], [Vector3(6, 2.2, -36.4), Color(1.0, 0.75, 0.4), 5.0], [Vector3(36, 2.6, -13.6), Color(0.6, 0.75, 1.0), 6.0], [Vector3(-36, 2.6, -12.6), Color(1.0, 0.75, 0.4), 6.0]]]
const DAWN: Array = [Color(1.0, 0.85, 0.6), 1.55, Color(0.7, 0.66, 0.78)]



static func edge(map: int, throne: bool) -> Dictionary:
	return EDGE[map].merged(THRONE_EDGE[map], true) if throne else EDGE[map]

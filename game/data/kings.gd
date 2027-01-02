class_name Kings
extends RefCounted
## The nine kings, one per map (index = Maps id). `moves`: what each of the three phases may use. `gates`: what he demands before
## the second and the third phase, `rites`: and now and then during them (Rite). `seated`: he never leaves his seat.
## `place`: what the place where he waits is called,
## `pool`: the ground he leaves behind, `shot`: what he throws (EnemyShots), `tough`: times Boss.HEALTH.

const LIST: Array[Dictionary] = [
	{"id": &"bone", "place": "Kemik Tahtı", "moves": [[Boss.Move.SLAM, Boss.Move.SPIKES, Boss.Move.SHARDS], [Boss.Move.SLAM, Boss.Move.SPIKES, Boss.Move.HOOP, Boss.Move.CROSS], [Boss.Move.SPIKES, Boss.Move.HOOP, Boss.Move.SPIRAL, Boss.Move.CLAP]],
		"gates": [Rite.SQUARES, Rite.HIDE], "rites": [Rite.SHARE, Rite.RUNES], "pool": &"ice", "shot": 0, "tough": 1.0},
	{"id": &"sand", "place": "Kum Çukuru", "moves": [[Boss.Move.QUAKE, Boss.Move.SPIT, Boss.Move.BURROW], [Boss.Move.BURROW, Boss.Move.QUAKE, Boss.Move.WHIRL, Boss.Move.HOOP], [Boss.Move.BURROW, Boss.Move.WHIRL, Boss.Move.SPIT, Boss.Move.GRID]],
		"gates": [Rite.EYE, Rite.SHELL], "rites": [Rite.SPREAD, Rite.SQUARES], "pool": &"sand", "shot": 0, "tough": 1.05},
	{"id": &"ice", "place": "Donmuş Taht", "moves": [[Boss.Move.CROSS, Boss.Move.BLINK, Boss.Move.TOMBS], [Boss.Move.CROSS, Boss.Move.BLINK, Boss.Move.POOLS, Boss.Move.HOOP], [Boss.Move.BLINK, Boss.Move.BEAMS, Boss.Move.TOMBS, Boss.Move.SPIRAL]],
		"gates": [Rite.HIDE, Rite.COLOURS], "rites": [Rite.STILL, Rite.CHAINS], "pool": &"ice", "shot": 1, "tough": 1.1},
	{"id": &"dragon", "place": "Ejder Ocağı", "moves": [[Boss.Move.BREATH, Boss.Move.METEORS, Boss.Move.CHARGE], [Boss.Move.BREATH, Boss.Move.METEORS, Boss.Move.CHARGE, Boss.Move.POOLS], [Boss.Move.BREATH, Boss.Move.CHARGE, Boss.Move.BEAMS, Boss.Move.METEORS]],
		"gates": [Rite.SHARE, Rite.ORBS], "rites": [Rite.SPREAD, Rite.RUNES], "pool": &"lava", "shot": 2, "tough": 1.15, "closes": 17.0},
	{"id": &"storm", "place": "Fırtına Tepesi", "moves": [[Boss.Move.FEATHERS, Boss.Move.CHARGE, Boss.Move.TOMBS], [Boss.Move.FEATHERS, Boss.Move.CHARGE, Boss.Move.CLAP, Boss.Move.HOOP], [Boss.Move.FEATHERS, Boss.Move.SPIRAL, Boss.Move.CHARGE, Boss.Move.BEAMS]],
		"gates": [Rite.EYE, Rite.CHAINS], "rites": [Rite.SPREAD, Rite.ORBS], "pool": &"storm", "shot": 3, "tough": 1.05},
	{"id": &"kraken", "place": "Derinlik Kuyusu", "moves": [[Boss.Move.ARMS, Boss.Move.SPIT, Boss.Move.POOLS], [Boss.Move.ARMS, Boss.Move.WHIRL, Boss.Move.POOLS, Boss.Move.CLAP], [Boss.Move.ARMS, Boss.Move.WHIRL, Boss.Move.SPIRAL, Boss.Move.GRID]],
		"gates": [Rite.SQUARES, Rite.SHELL], "rites": [Rite.ORBS, Rite.SHARE], "pool": &"ink", "shot": 4, "tough": 1.0, "seated": true},
	{"id": &"root", "place": "Kök Yüreği", "moves": [[Boss.Move.ARMS, Boss.Move.POOLS, Boss.Move.SHARDS], [Boss.Move.ARMS, Boss.Move.POOLS, Boss.Move.HOOP, Boss.Move.QUAKE], [Boss.Move.ARMS, Boss.Move.SPIRAL, Boss.Move.GRID, Boss.Move.POOLS]],
		"gates": [Rite.RUNES, Rite.ORBS], "rites": [Rite.CHAINS, Rite.COLOURS], "pool": &"spore", "shot": 5, "tough": 1.0, "seated": true},
	{"id": &"clock", "place": "Büyük Kadran", "moves": [[Boss.Move.BEAMS, Boss.Move.SLAM, Boss.Move.GRID], [Boss.Move.BEAMS, Boss.Move.SAWS, Boss.Move.SLAM, Boss.Move.HOOP], [Boss.Move.BEAMS, Boss.Move.SAWS, Boss.Move.GRID, Boss.Move.CLAP]],
		"gates": [Rite.COLOURS, Rite.STILL], "rites": [Rite.SQUARES, Rite.SPREAD], "pool": &"saw", "shot": 6, "tough": 1.1},
	{"id": &"blood", "place": "Kızıl Ayin Avlusu", "moves": [[Boss.Move.BLINK, Boss.Move.FEATHERS, Boss.Move.POOLS], [Boss.Move.BLINK, Boss.Move.POOLS, Boss.Move.CROSS, Boss.Move.SPIRAL], [Boss.Move.BLINK, Boss.Move.FEATHERS, Boss.Move.HOOP, Boss.Move.BEAMS]],
		"gates": [Rite.SHARE, Rite.RUNES], "rites": [Rite.STILL, Rite.ORBS], "pool": &"blood", "shot": 7, "tough": 1.08}]

const SEAT := Vector2(0, -14.5)     ## of those who never leave it


static func of(map: int) -> Dictionary:
	return LIST[clampi(map, 0, LIST.size() - 1)]


static func seated(map: int) -> bool:
	return of(map).get("seated", false)

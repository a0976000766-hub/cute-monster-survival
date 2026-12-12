class_name MonsterData
extends RefCounted
## 萌怪大冒險 monster definitions. All monster numbers live here.

const WORLD_SIZE := 2400.0

const TYPES := {
	"slime": {"name": "史萊姆", "hp": 3.0, "speed": 95.0, "radius": 26.0,
		"damage": 8.0, "xp": 1, "coin_chance": 0.12,
		"color": Color(0.45, 0.85, 0.45), "cheek": Color(1.0, 0.65, 0.70)},
	"jelly": {"name": "果凍怪", "hp": 6.0, "speed": 80.0, "radius": 32.0,
		"damage": 12.0, "xp": 2, "coin_chance": 0.20,
		"color": Color(1.0, 0.60, 0.75), "cheek": Color(1.0, 0.45, 0.55)},
	"grape": {"name": "葡萄怪", "hp": 12.0, "speed": 68.0, "radius": 40.0,
		"damage": 18.0, "xp": 4, "coin_chance": 0.35,
		"color": Color(0.62, 0.48, 0.95), "cheek": Color(0.85, 0.65, 1.0)},
	"king": {"name": "史萊姆王", "hp": 45.0, "speed": 55.0, "radius": 58.0,
		"damage": 28.0, "xp": 15, "coin_chance": 1.0,
		"color": Color(0.30, 0.70, 0.95), "cheek": Color(1.0, 0.70, 0.60)},
}

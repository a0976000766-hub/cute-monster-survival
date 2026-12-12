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
	"goblin": {"name": "哥布林", "hp": 5.0, "speed": 125.0, "radius": 28.0,
		"damage": 10.0, "xp": 2, "coin_chance": 0.25, "behavior": "dash",
		"color": Color(0.35, 0.72, 0.30), "cheek": Color(0.85, 0.95, 0.55)},
	"skeleton": {"name": "骷髏兵", "hp": 14.0, "speed": 78.0, "radius": 30.0,
		"damage": 16.0, "xp": 4, "coin_chance": 0.30, "behavior": "chase",
		"color": Color(0.94, 0.93, 0.88), "cheek": Color(0.75, 0.75, 0.72)},
	"bat": {"name": "蝙蝠", "hp": 3.0, "speed": 150.0, "radius": 24.0,
		"damage": 7.0, "xp": 2, "coin_chance": 0.15, "behavior": "sine",
		"color": Color(0.42, 0.32, 0.62), "cheek": Color(0.85, 0.60, 0.95)},
	"boss": {"name": "森林巨獸", "hp": 320.0, "speed": 52.0, "radius": 95.0,
		"damage": 30.0, "xp": 60, "coin_chance": 1.0, "behavior": "boss",
		"color": Color(0.42, 0.30, 0.18), "cheek": Color(0.55, 0.75, 0.40)},
	"king": {"name": "史萊姆王", "hp": 45.0, "speed": 55.0, "radius": 58.0,
		"damage": 28.0, "xp": 15, "coin_chance": 1.0,
		"color": Color(0.30, 0.70, 0.95), "cheek": Color(1.0, 0.70, 0.60)},
}

# Spawn/difficulty rules (P2-04), centralized.
const MAX_ALIVE := 60
const SPAWN_INTERVAL_START := 1.15
const SPAWN_INTERVAL_MIN := 0.30
const SPAWN_INTERVAL_DECAY := 0.006
const HP_SCALE_PER_SECOND := 1.0 / 90.0

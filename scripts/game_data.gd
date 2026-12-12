class_name GameData
extends RefCounted
## 萌怪大冒險 data: monster types and player skills.
## Independent from the Lost Island game; do not share assets/code.

const WORLD_SIZE := 2400.0

# kind: hp, speed, radius, damage, xp, body color, cheek color
const MONSTER_TYPES := {
	"slime": {"name": "史萊姆", "hp": 3.0, "speed": 95.0, "radius": 26.0,
		"damage": 8.0, "xp": 1, "color": Color(0.45, 0.85, 0.45),
		"cheek": Color(1.0, 0.65, 0.70)},
	"jelly": {"name": "果凍怪", "hp": 6.0, "speed": 80.0, "radius": 32.0,
		"damage": 12.0, "xp": 2, "color": Color(1.0, 0.60, 0.75),
		"cheek": Color(1.0, 0.45, 0.55)},
	"grape": {"name": "葡萄怪", "hp": 12.0, "speed": 68.0, "radius": 40.0,
		"damage": 18.0, "xp": 4, "color": Color(0.62, 0.48, 0.95),
		"cheek": Color(0.85, 0.65, 1.0)},
	"king": {"name": "史萊姆王", "hp": 45.0, "speed": 55.0, "radius": 58.0,
		"damage": 28.0, "xp": 15, "color": Color(0.30, 0.70, 0.95),
		"cheek": Color(1.0, 0.70, 0.60)},
}

# Player skill: bubble shot. Levels scale damage / fire rate / count.
const SKILL_BUBBLE := {
	"name": "泡泡攻擊",
	"base_damage": 1.0,
	"base_interval": 0.55,
	"projectile_speed": 560.0,
	"projectile_radius": 11.0,
}

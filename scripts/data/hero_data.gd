class_name HeroData
extends RefCounted
## 萌怪大冒險 hero definitions (P2-01). All hero numbers live here.

const HEROES := {
	"swordsman": {
		"name": "騎士", "title": "勇敢的小騎士",
		"desc": "血量高、劍氣傷害強，適合新手",
		"max_hp": 140.0, "speed": 250.0, "damage": 1.4,
		"fire_interval": 0.50, "attack_range": 9.0,
		"crit_chance": 0.15, "knockback": 1.6, "projectile_speed": 520.0,
		"projectile_radius": 13.0,
		"body": Color(0.72, 0.77, 0.85), "belly": Color(0.92, 0.97, 1.0),
		"projectile": Color(0.55, 0.90, 1.0, 0.85),
	},
	"mage": {
		"name": "女巫", "title": "紫帽小女巫",
		"desc": "火球攻速快，血量較低要走位",
		"max_hp": 85.0, "speed": 265.0, "damage": 1.0,
		"fire_interval": 0.42, "attack_range": 11.0,
		"crit_chance": 0.10, "knockback": 0.8, "projectile_speed": 580.0,
		"projectile_radius": 12.0,
		"body": Color(0.50, 0.26, 0.72), "belly": Color(0.97, 0.94, 1.0),
		"projectile": Color(1.0, 0.60, 0.30, 0.90),
	},
	"archer": {
		"name": "精靈弓箭手", "title": "森林小獵手",
		"desc": "移動最快、箭矢連射，風箏高手",
		"max_hp": 100.0, "speed": 300.0, "damage": 0.85,
		"fire_interval": 0.34, "attack_range": 13.0,
		"crit_chance": 0.25, "knockback": 0.5, "projectile_speed": 720.0,
		"projectile_radius": 9.0,
		"body": Color(0.55, 0.92, 0.68), "belly": Color(0.93, 1.0, 0.94),
		"projectile": Color(0.45, 0.95, 0.55, 0.90),
	},
}
const ORDER := ["swordsman", "mage", "archer"]

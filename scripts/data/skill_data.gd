class_name SkillData
extends RefCounted
## 萌怪大冒險 skill definitions. P2-05 will add the 3-choice system;
## numbers are centralized here from the start.

const SKILLS := {
	"bubble": {"name": "泡泡攻擊", "desc": "自動攻擊最近的怪物"},
	"fireball": {"name": "火球", "desc": "範圍爆炸傷害"},
	"ice_arrow": {"name": "冰箭", "desc": "穿透並緩速"},
	"lightning": {"name": "閃電", "desc": "連鎖電擊"},
	"whirlwind": {"name": "旋風劍", "desc": "環繞自身斬擊"},
	"heal": {"name": "治療", "desc": "回復生命"},
	"shield": {"name": "護盾", "desc": "吸收傷害"},
}

# Level-up growth applied to the hero's base attack.
const LEVEL_DAMAGE_GAIN := 0.6
const LEVEL_INTERVAL_FACTOR := 0.92
const LEVEL_MIN_INTERVAL := 0.20
const LEVEL_HEAL := 25.0

# Combat rules (P2-03), centralized.
const CRIT_MULTIPLIER := 2.0
const REVIVE_COUNT := 1
const REVIVE_HP_RATIO := 0.5
const REVIVE_DELAY := 3.0
const HURT_COOLDOWN := 0.55

const SKILL_INTERVAL := {"fireball": 2.2, "ice_arrow": 1.6, "lightning": 2.8}

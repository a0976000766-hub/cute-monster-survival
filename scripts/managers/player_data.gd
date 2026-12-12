class_name PlayerData
extends RefCounted
## Persistent player profile: selected hero, coins, best records.
## Saved to user://player.json. Server will own rewards in P2-07;
## until then this is local-only and never trusted for online play.

const SAVE_PATH := "user://player.json"

var selected_hero := "archer"
var total_coins := 0
var best_time := 0.0
var best_kills := 0
var games_played := 0


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		selected_hero = str(parsed.get("selected_hero", selected_hero))
		total_coins = int(parsed.get("total_coins", 0))
		best_time = float(parsed.get("best_time", 0.0))
		best_kills = int(parsed.get("best_kills", 0))
		games_played = int(parsed.get("games_played", 0))
	if not HeroData.HEROES.has(selected_hero):
		selected_hero = "archer"


func save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"selected_hero": selected_hero,
		"total_coins": total_coins,
		"best_time": best_time,
		"best_kills": best_kills,
		"games_played": games_played,
	}))


func record_run(time_survived: float, kills: int, coins: int) -> void:
	games_played += 1
	total_coins += coins
	best_time = maxf(best_time, time_survived)
	best_kills = maxi(best_kills, kills)
	save_data()

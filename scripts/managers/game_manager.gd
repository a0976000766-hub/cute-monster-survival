class_name GameManager
extends RefCounted
## Screen/state flow for 萌怪大冒險 (P2-01):
## main_menu -> lobby -> hero_select -> battle -> results -> lobby...

enum Screen { MAIN_MENU, LOBBY, HERO_SELECT, BATTLE, RESULTS }

var screen: Screen = Screen.MAIN_MENU
var run_time := 0.0
var run_kills := 0
var run_coins := 0
var run_level := 1


func go_to(next: Screen) -> void:
	screen = next


func start_run() -> void:
	run_time = 0.0
	run_kills = 0
	run_coins = 0
	run_level = 1
	screen = Screen.BATTLE

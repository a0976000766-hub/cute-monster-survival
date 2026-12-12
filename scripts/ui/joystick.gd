extends Control
## Virtual joystick drawing (P2-02). main.gd sets `knob` offset.

var move_mode := false:
	set(value):
		move_mode = value
		queue_redraw()

var knob := Vector2.ZERO:
	set(value):
		knob = value
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, 142.0, Color(1.0, 0.80, 0.20, 0.45) if move_mode else Color(1, 1, 1, 0.20))
	draw_arc(center, 142.0, 0, TAU, 48, Color(1, 1, 1, 0.55), 4.0)
	draw_circle(center + knob, 64.0, Color(1.0, 0.85, 0.30, 0.90))
	draw_arc(center + knob, 64.0, 0, TAU, 40, Color(0.90, 0.35, 0.30, 0.95), 5.0)

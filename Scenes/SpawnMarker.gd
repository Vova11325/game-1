@tool
extends Marker2D

@export var color: Color = Color.GREEN
@export var radius: float = 30.0

func _draw():
	if not Engine.is_editor_hint(): return
	draw_circle(Vector2.ZERO, radius, color, false)
	draw_circle(Vector2.ZERO, 5, color, true)

func _ready():
	queue_redraw()

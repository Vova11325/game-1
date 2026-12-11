extends Node2D

@export var shop_name: String = "Магазин"
@export var items: Array[Dictionary] = []

var player_in_range: Node2D = null
var shop_ui: Control = null
var label: Label = null

func _ready():
	var health_potion = load("res://Items/HealthPotion.tres")
	var mana_potion = load("res://Items/ManaPotion.tres")
	items = [
		{"item": health_potion, "price": 10},
		{"item": mana_potion, "price": 15},
	]
	var area = $InteractionArea
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)
		area.input_event.connect(_on_area_input_event)
	
	label = $Label
	if label:
		label.visible = false
		label.add_theme_color_override("font_color", Color.YELLOW)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 2)
	
	var ui_scene = load("res://Scenes/ShopUI.tscn")
	if ui_scene:
		shop_ui = ui_scene.instantiate()
		var canvas_layer = get_tree().current_scene.get_node_or_null("UI")
		if not canvas_layer:
			canvas_layer = CanvasLayer.new()
			canvas_layer.name = "UI"
			canvas_layer.layer = 10
			get_tree().current_scene.add_child.call_deferred(canvas_layer)
		canvas_layer.add_child(shop_ui)
		shop_ui.visible = false

func _on_body_entered(body):
	if body.is_in_group("player") and body.has_method("add_item"):
		player_in_range = body
		if label:
			label.visible = true

func _on_body_exited(body):
	if body.is_in_group("player") and body == player_in_range:
		player_in_range = null
		if label:
			label.visible = false
		if shop_ui and shop_ui.visible:
			shop_ui.visible = false

func _on_area_input_event(_viewport, event, _shape_idx):
	if event is InputEventScreenTouch and event.pressed:
		if player_in_range:
			_open_shop()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if player_in_range:
			_open_shop()

func _open_shop():
	if shop_ui and player_in_range:
		shop_ui.setup_shop(items, player_in_range)
		shop_ui.visible = true
		shop_ui.size = Vector2(400, 300)
		var screen_size = get_viewport().get_visible_rect().size
		shop_ui.position = (screen_size - shop_ui.size) / 2
		shop_ui.z_index = 100

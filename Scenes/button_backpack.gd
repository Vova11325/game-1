extends TouchScreenButton

var inventory_ui: Control = null

func _ready():
	# Пытаемся найти существующий инвентарь
	inventory_ui = get_tree().current_scene.find_child("InventoryUI", true, false)
	if not inventory_ui:
		# Если нет – загружаем и создаём
		var scene = load("res://Scenes/InventoryUI.tscn")
		if scene:
			inventory_ui = scene.instantiate()
			inventory_ui.name = "InventoryUI"
			get_tree().current_scene.add_child.call_deferred(inventory_ui)
			print("InventoryUI создан программно")
		else:
			push_error("Не найден InventoryUI.tscn")
	
	if inventory_ui:
		inventory_ui.hide()
	
	pressed.connect(_on_pressed)

func _on_pressed():
	if inventory_ui:
		inventory_ui.visible = not inventory_ui.visible
		print("Инвентарь видимость: ", inventory_ui.visible)

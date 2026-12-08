extends Control

@export var panel_background: Texture2D   # перетащите вашу текстуру (опционально)

var grid: GridContainer
var slot_scene = preload("res://Scenes/InventorySlot.tscn")
var gold_label: Label 
func _ready():
	# --- Делаем фон Control полностью прозрачным (убираем чёрный) ---
	var transparent = StyleBoxFlat.new()
	transparent.bg_color = Color.TRANSPARENT
	add_theme_stylebox_override("panel", transparent)

	# --- Фон с текстурой (если задана) ---
	if panel_background:
		var bg = TextureRect.new()
		bg.texture = panel_background
		bg.anchor_left = 0
		bg.anchor_right = 1
		bg.anchor_top = 0
		bg.anchor_bottom = 1
		bg.size = Vector2.ZERO
		bg.position = Vector2.ZERO
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		bg.expand = true
		add_child(bg)
		move_child(bg, 0)   # на задний план
		print("Фон панели - текстура")
	# Если текстуры нет, фон остаётся прозрачным (никакого чёрного)
	# Метка золота (вверху)
	gold_label = Label.new()
	gold_label.position = Vector2(86, 53)
	gold_label.add_theme_font_size_override("font_size", 10)
	gold_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(gold_label)
	# --- GridContainer (сетка ячеек) ---
	grid = GridContainer.new()
	grid.name = "GridContainer"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	grid.size = Vector2(200, 100)
	grid.position = Vector2(2, 2)
	grid.set_h_size_flags(Control.SIZE_SHRINK_CENTER)
	grid.set_v_size_flags(Control.SIZE_SHRINK_CENTER)
	add_child(grid)
	print("GridContainer создан")

	Inventory.inventory_updated.connect(_update_ui)
	_update_ui()

func _update_ui():
	# Обновляем золото
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get") and player.get("gold") != null:
		gold_label.text =  str(player.gold)
	else:
		gold_label.text = "0"

	# Обновляем ячейки
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	
	var items = Inventory.items
	for i in range(8):
		var slot = slot_scene.instantiate()
		grid.add_child(slot)
		# Размер задаём ПОСЛЕ add_child: _ready() слота выставляет 12x12
		slot.custom_minimum_size = Vector2(26, 26)
		if i < items.size():
			slot.setup(items[i].item, items[i].count)
		else:
			slot.setup(null, 0)
	
	grid.queue_sort()

# ------------------------------------------------------------
# Метод для обновления золота извне (вызывается из UIManager)
# ------------------------------------------------------------
func update_gold_display(amount: int):
	if gold_label:
		gold_label.text = str(amount)

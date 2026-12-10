extends Control

@export var panel_background: Texture2D

const CELL := Vector2(74, 74)   # измерение арта thr=45: widths [74,74,75,74] (mode 74), heights exact 74/74
const GAP := Vector2(14, 12)    # из промежутков thr=45: gaps_x=[14,14,14], gap_y=217-204-1=12; steps x=[88,88,89] y=[86]
const COLS := 4
const ROWS := 2                 # ряды ПРОЁМОВ h==74: y[131..204],[217..290]; верхняя тёмная зона — иконки/декор (h=42..52≠74), низ y[303..331] — служебная полоса
const GRID_POS := Vector2(32, 131)   # TL первого проёма: start первой колонки x=32 + start первого ряда PROЁМОВ y=131 (не header-зоны); сверено на PNG ≤2px по всем 4 сторонам каждой ячейки
const GOLD_POS := Vector2(28, 296)   # формула ТЗ: нижняя граница последнего ряда 290 + 6 px = 296

var grid: GridContainer
var gold_label: Label
var slot_scene = preload("res://Scenes/InventorySlot.tscn")

func _grid_size() -> Vector2:
	return Vector2(
		COLS * CELL.x + (COLS - 1) * GAP.x,
		ROWS * CELL.y + (ROWS - 1) * GAP.y
	)

func _ready():
	var transparent := StyleBoxFlat.new()
	transparent.bg_color = Color.TRANSPARENT
	add_theme_stylebox_override("panel", transparent)

	var bg_tex: Texture2D = panel_background
	if bg_tex == null:
		bg_tex = load("res://image18910200.png")
	if bg_tex:
		size = bg_tex.get_size()
	else:
		size = Vector2(388, 344)

	var bg := TextureRect.new()
	bg.texture = bg_tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Явная позиция по центру вьюпорта — PRESET_CENTER сбрасывал size на 0
	var vp := get_viewport().get_visible_rect().size
	position = (vp - size) / 2

	grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", int(GAP.x))
	grid.add_theme_constant_override("v_separation", int(GAP.y))
	grid.custom_minimum_size = _grid_size()
	add_child(grid)
	grid.position = GRID_POS
	grid.size = _grid_size()

	gold_label = Label.new()
	gold_label.position = GOLD_POS
	gold_label.add_theme_font_size_override("font_size", 18)
	gold_label.add_theme_color_override("font_color", Color.WHITE)
	gold_label.add_theme_color_override("font_outline_color", Color.BLACK)
	gold_label.add_theme_constant_override("outline_size", 4)
	gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gold_label)

	Inventory.inventory_updated.connect(_update_ui)
	_update_ui()


func _update_ui():
	var player = get_tree().get_first_node_in_group("player")
	if player and player.get("gold") != null:
		gold_label.text = str(player.gold)
	else:
		gold_label.text = "0"

	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	var items = Inventory.items
	for i in range(COLS * ROWS):
		var slot = slot_scene.instantiate()
		grid.add_child(slot)
		slot.custom_minimum_size = CELL
		slot.size = CELL
		if i < items.size():
			slot.setup(items[i].item, items[i].count, i)   # индекс записи для use_item_index (тап бьёт по этой записи)
		else:
			slot.setup(null, 0, -1)

	grid.size = _grid_size()
	grid.queue_sort()

func update_gold_display(amount: int):
	if gold_label != null:   # guard — gold_label может быть null если вызвано до _ready()
		gold_label.text = str(amount)

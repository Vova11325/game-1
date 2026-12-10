extends Panel

var current_item: Item = null
var _is_using: bool = false
var entry_index: int = -1   # индекс записи Inventory, по которой тапнули (для use_item_index)

@onready var _scene_icon: TextureRect = $Icon
@onready var count_label: Label = $Count

var item_icon: TextureRect

func _ready():
	# Сценовая текстура — уменьшенная копия арта панели, а не рамка слота
	_scene_icon.visible = false
	_scene_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# нашей рамки больше нет — рамки рисует арт; панель пустая
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	item_icon = TextureRect.new()
	item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Zero propagated minimum: prevents GridContainer from inflating slot size beyond CELL
	item_icon.custom_minimum_size = Vector2.ZERO
	add_child(item_icon)
	item_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item_icon.offset_left = 6
	item_icon.offset_top = 6
	item_icon.offset_right = -6
	item_icon.offset_bottom = -6

	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Zero propagated minimum (same reason as item_icon)
	count_label.custom_minimum_size = Vector2.ZERO
	count_label.add_theme_font_size_override("font_size", 16)
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	count_label.add_theme_constant_override("outline_size", 4)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count_label.offset_left = 4
	count_label.offset_top = 4
	count_label.offset_right = -6
	count_label.offset_bottom = -4

	gui_input.connect(_on_gui_input)
	resized.connect(queue_redraw)

func setup(item: Item, count: int, index: int = -1):
	entry_index = index
	current_item = item
	_is_using = false
	if item and item.icon:
		item_icon.texture = item.icon
		item_icon.visible = true
		count_label.text = str(count) if count > 1 else ""
		count_label.visible = count > 1
	else:
		item_icon.texture = null
		item_icon.visible = false
		count_label.text = ""
		count_label.visible = false

func _on_gui_input(event: InputEvent):
	if _is_using:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_use()
	elif event is InputEventScreenTouch and event.pressed:
		_handle_use()

func _handle_use():
	if _is_using or not current_item:
		return
	_is_using = true
	# Защита от повторного срабатывания — в Inventory (слот пересоздаётся при обновлении)
	Inventory.use_item_index(entry_index)   # бьём ровно по той записи, что отображается в этом слоте

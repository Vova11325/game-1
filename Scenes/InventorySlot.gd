extends Panel

var icon: TextureRect
var count_label: Label
var current_item: Item = null
var _is_using: bool = false   # флаг блокировки

func _ready():
	custom_minimum_size = Vector2(12, 12)
	size = Vector2(12, 12)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.3, 0.3, 0.8)
	style.set_border_width_all(1)
	style.border_color = Color.WHITE
	style.border_color.a = 0.3
	add_theme_stylebox_override("panel", style)
	
	icon = TextureRect.new()
	icon.size = Vector2(22, 22)
	icon.position = Vector2(2, 2)
	icon.expand = true
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	add_child(icon)
	
	count_label = Label.new()
	count_label.position = Vector2(18, 12)
	count_label.add_theme_font_size_override("font_size", 10)
	add_child(count_label)
	
	gui_input.connect(_on_gui_input)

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
	Inventory.use_item(current_item)
	# Разблокируем через 0.2 секунды (чтобы не было повторных срабатываний)
	get_tree().create_timer(0.2).timeout.connect(func(): _is_using = false)

func setup(item: Item, count: int):
	current_item = item
	_is_using = false   # сбрасываем блокировку при обновлении ячейки
	if item and item.icon:
		icon.texture = item.icon
		icon.visible = true
		if count > 1:
			count_label.text = str(count)
			count_label.visible = true
		else:
			count_label.text = ""
			count_label.visible = false
	else:
		icon.visible = false
		count_label.visible = false

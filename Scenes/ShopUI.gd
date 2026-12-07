extends Control

@export var slot_scene: PackedScene = preload("res://Scenes/ShopSlot.tscn")
@export var background_texture: Texture2D   # перетащите свою текстуру фона
@export var close_button_texture: Texture2D # перетащите свою текстуру для кнопки закрытия

var grid: GridContainer
var close_button: BaseButton
var gold_label: Label
var current_player: Node2D = null
var shop_items: Array = []

func _ready():
	grid = $GridContainer
	gold_label = $GoldLabel
	
	# --- Фон с текстурой (растягивается на всю панель) ---
	if background_texture:
		var bg = TextureRect.new()
		bg.texture = background_texture
		bg.size = size
		bg.position = Vector2.ZERO
		bg.expand = true
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(bg)
		move_child(bg, 0)   # на задний план
	else:
		# Если текстура не задана – тёмный полупрозрачный фон
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
		add_theme_stylebox_override("panel", style)
	
	# --- Кнопка закрытия ---
	var btn = $CloseButton
	if btn:
		close_button = btn
	else:
		if close_button_texture:
			close_button = TextureButton.new()
			close_button.texture_normal = close_button_texture
		else:
			close_button = Button.new()
			close_button.text = "X"
			close_button.add_theme_font_size_override("font_size", 24)
		close_button.name = "CloseButton"
		add_child(close_button)
	
	if close_button:
		# Увеличиваем кнопку
		close_button.size = Vector2(60, 60)
		# Позиция в правом верхнем углу с отступом
		close_button.position = Vector2(size.x - 70, 10)
		# Поднимаем над фоном и сеткой
		close_button.z_index = 10
		# Если это TextureButton, растягиваем текстуру
		if close_button is TextureButton and close_button_texture:
			close_button.expand_icon = true
		close_button.pressed.connect(_on_close_pressed)

func setup_shop(items: Array, player: Node2D):
	shop_items = items
	current_player = player
	_update_ui()

func _update_ui():
	if not current_player:
		return
	if gold_label:
		gold_label.text = "Gold: " + str(current_player.gold)
	
	for child in grid.get_children():
		child.queue_free()
	
	for item_data in shop_items:
		if not item_data.has("item") or not item_data.has("price"):
			continue
		var slot = slot_scene.instantiate()
		slot.setup(item_data.item, item_data.price, current_player)
		slot.purchase_made.connect(_update_ui)
		grid.add_child(slot)

func _on_close_pressed():
	visible = false

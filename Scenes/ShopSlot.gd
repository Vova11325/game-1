extends Panel

signal purchase_made

var item: Item
var price: int
var player: Node2D

var icon: TextureRect
var price_label: Label
var buy_button: Button

func _ready():
	custom_minimum_size = Vector2(80, 120)
	size = Vector2(80, 120)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.3, 0.3, 0.8)
	style.set_border_width_all(1)
	style.border_color = Color.WHITE
	add_theme_stylebox_override("panel", style)

func setup(item: Item, price: int, player: Node2D):
	self.item = item
	self.price = price
	self.player = player
	
	# Ищем иконку (если есть в сцене)
	icon = find_child("Icon", true, false)
	if not icon:
		icon = TextureRect.new()
		icon.name = "Icon"
		icon.size = Vector2(64, 64)
		icon.position = Vector2(8, 8)
		icon.expand = true
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		add_child(icon)
	icon.texture = item.icon
	icon.visible = true
	
	# Ищем метку цены
	price_label = find_child("PriceLabel", true, false)
	if not price_label:
		price_label = Label.new()
		price_label.name = "PriceLabel"
		price_label.position = Vector2(10, 75)
		price_label.add_theme_font_size_override("font_size", 14)
		add_child(price_label)
	price_label.text = str(price) + " gold"
	price_label.visible = true
	
	# Ищем кнопку покупки (ОБЯЗАТЕЛЬНО ИСПОЛЬЗУЕМ СУЩЕСТВУЮЩУЮ)
	buy_button = find_child("BuyButton", true, false)
	if not buy_button:
		# Если в сцене нет кнопки – создаём, но вы можете просто удалить этот блок, если кнопка есть.
		buy_button = Button.new()
		buy_button.name = "BuyButton"
		buy_button.text = "Купить"
		buy_button.position = Vector2(5, 90)
		buy_button.size = Vector2(70, 25)
		add_child(buy_button)
	else:
		# Настраиваем существующую кнопку
		buy_button.text = "Купить"
		buy_button.size = Vector2(70, 25)
		buy_button.position = Vector2(5, 90)
	
	# Подключаем сигнал и обновляем состояние
	buy_button.pressed.connect(_on_buy_pressed)
	buy_button.visible = true
	_update_button_state()

func _update_button_state():
	if player and buy_button:
		buy_button.disabled = (player.gold < price)

func _on_buy_pressed():
	if not player:
		return
	if player.gold >= price:
		player.gold -= price
		UIManager.update_gold(player.gold)
		player.add_item(item, 1)
		purchase_made.emit()
		_update_button_state()
	else:
		print("Недостаточно золота!")

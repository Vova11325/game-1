extends Panel

# ------------------------------------------------------------
# Карточка товара в магазине
# Отображает иконку предмета, цену и кнопку «Купить».
# Наследуется от Panel, чтобы иметь стилизованный фон.
# ------------------------------------------------------------

# Сигнал отправляется после успешной покупки.
# Магазин/родительский узел может слушать его, чтобы обновить ассортимент,
# пересчитать золото или проиграть звук.
signal purchase_made

# Данные товара
var item: Item       # сам предмет (ресурс Item)
var price: int       # цена в золоте
var player: Node2D   # ссылка на игрока (у кого списываем золото и кому даём предмет)

# Ссылки на дочерние узлы карточки
var icon: TextureRect
var price_label: Label
var buy_button: Button

# ------------------------------------------------------------
# _ready() – задаёт размеры и стиль фона карточки
# ------------------------------------------------------------
func _ready():
	# Фиксированный размер карточки товара
	custom_minimum_size = Vector2(80, 120)
	size = Vector2(80, 120)

	# Полупрозрачный тёмный фон с белой рамкой
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.3, 0.3, 0.8)
	style.set_border_width_all(1)
	style.border_color = Color.WHITE
	add_theme_stylebox_override("panel", style)

# ------------------------------------------------------------
# setup() – инициализация карточки конкретным товаром
# Вызывается снаружи (например, из ShopUI) при создании карточки.
# Если нужных дочерних узлов нет — создаёт их программно.
# ------------------------------------------------------------
func setup(item: Item, price: int, player: Node2D):
	# Запоминаем переданные данные
	self.item = item
	self.price = price
	self.player = player
	
	# --- Иконка предмета ---
	# Ищем иконку (если есть в сцене)
	icon = find_child("Icon", true, false)
	if not icon:
		# Если иконки в сцене нет — создаём её на лету
		icon = TextureRect.new()
		icon.name = "Icon"
		icon.size = Vector2(64, 64)
		icon.position = Vector2(8, 8)
		icon.expand = true
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		add_child(icon)
	icon.texture = item.icon
	icon.visible = true
	
	# --- Метка цены ---
	# Ищем метку цены
	price_label = find_child("PriceLabel", true, false)
	if not price_label:
		# Если нет — создаём
		price_label = Label.new()
		price_label.name = "PriceLabel"
		price_label.position = Vector2(10, 75)
		price_label.add_theme_font_size_override("font_size", 14)
		add_child(price_label)
	price_label.text = str(price) + " gold"
	price_label.visible = true
	
	# --- Кнопка покупки ---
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

# ------------------------------------------------------------
# _update_button_state() – блокирует кнопку, если не хватает золота
# ------------------------------------------------------------
func _update_button_state():
	if player and buy_button:
		buy_button.disabled = (player.gold < price)

# ------------------------------------------------------------
# _on_buy_pressed() – обработчик нажатия на кнопку «Купить»
# Проверяет золото, списывает цену, выдаёт предмет, обновляет UI.
# ------------------------------------------------------------
func _on_buy_pressed():
	# Нет ссылки на игрока — нечего покупать
	if not player:
		return

	# Проверяем, хватает ли золота
	if player.gold >= price:
		# Списываем цену
		player.gold -= price

		# Обновляем отображение золота в HUD/инвентаре
		UIManager.update_gold(player.gold)

		# Выдаём предмет игроку (quantity = 1)
		player.add_item(item, 1)

		# Сообщаем наружу, что покупка совершена
		purchase_made.emit()

		# Обновляем состояние кнопки (например, если золота больше нет — заблокируется)
		_update_button_state()
	else:
		print("Недостаточно золота!")

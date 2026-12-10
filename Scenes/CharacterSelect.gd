extends Control

@export var player_data_scene: PackedScene = preload("res://Scenes/PlayerDataUI.tscn")

var players: Array[PlayerData] = []
var container: VBoxContainer

# Текущий экран создания (раса/класс/имя)
var creation_screen: Control = null

# Сделанные выборы
var selected_race: String = ""
var selected_class: String = ""

const RACES = ["Эльф", "Человек", "Дворф"]
const CLASSES = ["Следопыт", "Воин", "Маг"]
const LEVEL_PATH = "res://Scenes/GameLevel.tscn"


func _ready():
	UIManager.hide_hud()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	container = $VBoxContainer
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 12)

	_load_players()


# ------------------------------------------------------------
# Список персонажей
# ------------------------------------------------------------
func _load_players():
	players = SaveManager.load_all_players()

	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

	if players.is_empty():
		var label = Label.new()
		label.text = "Нет сохранённых персонажей."
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		container.add_child(label)
	else:
		for i in range(players.size()):
			var ui = player_data_scene.instantiate()
			# сначала в дерево — здесь инициализируются @onready-узлы
			container.add_child(ui)
			ui.setup(players[i], i)
			ui.select_pressed.connect(_on_select)
			ui.delete_pressed.connect(_on_delete)

	var create_btn = Button.new()
	create_btn.text = "Создать нового"
	create_btn.custom_minimum_size = Vector2(200, 50)
	create_btn.pressed.connect(_on_create_new)
	container.add_child(create_btn)

	container.visible = true


# ------------------------------------------------------------
# Начало создания
# ------------------------------------------------------------
func _on_create_new():
	container.visible = false
	selected_race = ""
	selected_class = ""
	_show_race_screen()


# ------------------------------------------------------------
# Хелперы
# ------------------------------------------------------------
func _clear_creation_screen():
	if creation_screen != null and is_instance_valid(creation_screen):
		creation_screen.queue_free()
	creation_screen = null


func _make_screen(title_text: String) -> VBoxContainer:
	var screen = VBoxContainer.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.alignment = BoxContainer.ALIGNMENT_CENTER
	screen.add_theme_constant_override("separation", 12)

	var title = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	screen.add_child(title)

	add_child(screen)
	creation_screen = screen
	return screen


# ------------------------------------------------------------
# 1. Раса
# ------------------------------------------------------------
func _show_race_screen():
	_clear_creation_screen()
	var screen = _make_screen("Выберите расу")

	for race in RACES:
		var btn = Button.new()
		btn.text = race
		btn.custom_minimum_size = Vector2(240, 60)
		btn.pressed.connect(_on_race_selected.bind(race))
		screen.add_child(btn)

	var cancel_btn = Button.new()
	cancel_btn.text = "Отмена"
	cancel_btn.custom_minimum_size = Vector2(120, 40)
	cancel_btn.pressed.connect(_back_to_list)
	screen.add_child(cancel_btn)


func _on_race_selected(race: String):
	selected_race = race
	_show_class_screen()


# ------------------------------------------------------------
# 2. Класс
# ------------------------------------------------------------
func _show_class_screen():
	_clear_creation_screen()
	var screen = _make_screen("Выберите класс")

	var info = Label.new()
	info.text = "Раса: " + selected_race
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(info)

	for cls in CLASSES:
		var btn = Button.new()
		btn.text = cls
		btn.custom_minimum_size = Vector2(240, 60)
		btn.pressed.connect(_on_class_selected.bind(cls))
		screen.add_child(btn)

	var back_btn = Button.new()
	back_btn.text = "Назад"
	back_btn.custom_minimum_size = Vector2(120, 40)
	back_btn.pressed.connect(_show_race_screen)
	screen.add_child(back_btn)


func _on_class_selected(chosen_class: String):
	selected_class = chosen_class
	_show_name_screen()


# ------------------------------------------------------------
# 3. Имя + кнопка «Играть»
# ------------------------------------------------------------
func _show_name_screen():
	_clear_creation_screen()
	var screen = _make_screen("Введите имя персонажа")

	var info = Label.new()
	info.text = "Раса: " + selected_race + "   •   Класс: " + selected_class
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(info)

	var name_input = LineEdit.new()
	name_input.placeholder_text = "Имя"
	name_input.custom_minimum_size = Vector2(300, 40)
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen.add_child(name_input)

	var play_btn = Button.new()
	play_btn.text = "Играть"
	play_btn.custom_minimum_size = Vector2(200, 60)
	play_btn.disabled = true
	play_btn.pressed.connect(_on_play_pressed.bind(name_input, play_btn))
	screen.add_child(play_btn)

	# Включаем «Играть», как только появился непустой текст
	name_input.text_changed.connect(func(t: String):
		play_btn.disabled = t.strip_edges() == ""
	)

	var back_btn = Button.new()
	back_btn.text = "Назад"
	back_btn.custom_minimum_size = Vector2(120, 40)
	back_btn.pressed.connect(_show_class_screen)
	screen.add_child(back_btn)

	name_input.grab_focus()


func _on_play_pressed(name_input: LineEdit, play_btn: Button):
	var name_text = name_input.text.strip_edges()
	if name_text == "":
		play_btn.disabled = true
		return

	# Проверка на дубликат имени
	for p in players:
		if p != null and p.name == name_text:
			play_btn.disabled = true
			name_input.text = ""
			name_input.placeholder_text = "Такое имя уже занято"
			return

	var data = PlayerData.new()
	data.name = name_text
	data.race = selected_race
	data.character_class = selected_class

	# Стартовый инвентарь для нового персонажа (v3 формат: записи {id, count})
	var start_inv: Array[Dictionary] = [
		{"id": "health_potion", "count": 2},
		{"id": "mana_potion", "count": 2},
	]
	data.inventory = start_inv

	# 1) сохраняем нового персонажа на диск
	if not SaveManager.add_player(data):
		play_btn.disabled = true
		name_input.text = ""
		name_input.placeholder_text = "Имя занято или ошибка записи"
		return

	# Обновляем кэш персонажей после успешной записи
	players = SaveManager.load_all_players()

	# 2) убираем экран создания
	_clear_creation_screen()

	# 3) ставим текущего игрока и грузим уровень
	GameManager.set_current_player(data)
	if not GameManager.load_level(LEVEL_PATH):
		_load_players()


func _back_to_list():
	_clear_creation_screen()
	container.visible = true


# ------------------------------------------------------------
# Выбор/удаление из списка — как было
# ------------------------------------------------------------
func _on_select(index: int):
	if index < 0 or index >= players.size():
		push_warning("CharacterSelect: неверный индекс персонажа: " + str(index))
		return
	GameManager.set_current_player(players[index])
	GameManager.load_level(LEVEL_PATH)


func _on_delete(index: int):
	SaveManager.delete_player(index)
	_load_players()

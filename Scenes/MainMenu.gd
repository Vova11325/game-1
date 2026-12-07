extends Control

# Ссылки на узлы (будем искать по имени, а не по пути)
var play_button: TouchScreenButton
var quit_button: TouchScreenButton
var name_input: LineEdit

# ------------------------------------------------------------
# _ready() – инициализация меню
# ------------------------------------------------------------
func _ready():
	# Скрываем HUD (будет показан при загрузке уровня)
	UIManager.hide_hud()
	
	# Ищем узлы по имени (рекурсивно по всем дочерним)
	play_button = find_child("PlayButton", true, false)
	quit_button = find_child("QuitButton", true, false)
	name_input = find_child("NameInput", true, false)
	
	# Проверяем, найдены ли узлы, и выводим предупреждения
	if not play_button:
		push_warning("PlayButton не найден! Проверьте имя узла.")
	if not quit_button:
		push_warning("QuitButton не найден! Проверьте имя узла.")
	if not name_input:
		push_warning("NameInput не найден! Проверьте имя узла.")
	
	# Подключаем сигналы только если узлы существуют
	if play_button:
		play_button.pressed.connect(_on_play_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
	
	# (Опционально) можно установить фокус на поле ввода для быстрого вызова клавиатуры
	# if name_input:
	# 	name_input.grab_focus()

# ------------------------------------------------------------
# Обработка нажатия "Играть"
# ------------------------------------------------------------
func _on_play_pressed():
	get_tree().change_scene_to_file("res://Scenes/CharacterSelect.tscn")

# ------------------------------------------------------------
# Обработка нажатия "Выход"
# ------------------------------------------------------------
func _on_quit_pressed():
	get_tree().quit()

# ------------------------------------------------------------
# Обработка системной кнопки "Назад" на Android
# ------------------------------------------------------------
func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_BACK:
		get_tree().quit()

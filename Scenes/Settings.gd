# Settings.gd (прикрепить к корневому Panel)
extends Panel

@onready var master_slider: HSlider = $VBoxContainer/MasterSlider
@onready var music_slider: HSlider = $VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $VBoxContainer/SFXSlider
@onready var fullscreen_check: CheckBox = $VBoxContainer/FullscreenCheck
@onready var resolution_option: OptionButton = $VBoxContainer/ResolutionOption
@onready var save_button: Button = $VBoxContainer/SaveButton
@onready var close_button: Button = $VBoxContainer/CloseButton

var resolutions: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(1280, 720),
	Vector2i(1024, 768),
	Vector2i(800, 600)
]

func _ready():
	# Заполняем OptionButton с разрешениями
	for res in resolutions:
		resolution_option.add_item(str(res.x) + "x" + str(res.y))
	
	# Загружаем текущие настройки из GameManager
	master_slider.value = GameManager.master_volume
	music_slider.value = GameManager.music_volume
	sfx_slider.value = GameManager.sfx_volume
	fullscreen_check.button_pressed = GameManager.fullscreen
	# Находим индекс текущего разрешения
	var current_res = GameManager.resolution
	var idx = resolutions.find(current_res)
	if idx != -1:
		resolution_option.selected = idx
	
	# Подключаем сигналы
	save_button.pressed.connect(_on_save_pressed)
	close_button.pressed.connect(_on_close_pressed)

func _on_save_pressed():
	# Сохраняем настройки в GameManager
	GameManager.master_volume = master_slider.value
	GameManager.music_volume = music_slider.value
	GameManager.sfx_volume = sfx_slider.value
	GameManager.fullscreen = fullscreen_check.button_pressed
	var selected_idx = resolution_option.selected
	if selected_idx >= 0 and selected_idx < resolutions.size():
		GameManager.resolution = resolutions[selected_idx]
	
	# Применяем настройки
	GameManager.apply_settings()
	GameManager.save_settings()
	
	# Закрываем окно
	queue_free()

func _on_close_pressed():
	# Закрываем окно без сохранения
	queue_free()

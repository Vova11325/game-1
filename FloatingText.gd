extends Node2D

@onready var label: Label = $Label
@onready var timer: Timer = $Lifetime

var float_speed: float = 50.0   # скорость подъёма в пикселях/сек
var fade_delay: float = 0.5     # через сколько сек начать исчезать

func _ready():
	# Запускаем таймер на удаление
	timer.timeout.connect(queue_free)
	timer.start()
	
	# Начинаем с полной прозрачности и делаем видимым (чтобы был эффект появления)
	# Можно добавить небольшую задержку или анимацию появления.

func _process(delta):
	# Поднимаем вверх
	position.y -= float_speed * delta
	
	# Плавное исчезновение
	if timer.time_left < fade_delay:
		var alpha = timer.time_left / fade_delay
		label.modulate.a = alpha

# Функция для установки текста и позиции
func set_damage(amount: int, global_pos: Vector2):
	label.text = "-" + str(amount)
	# Преобразуем глобальную позицию в локальную (если родитель — это какой-то CanvasLayer)
	# Мы будем добавлять на корневой CanvasLayer, поэтому позиция будет глобальной.
	global_position = global_pos

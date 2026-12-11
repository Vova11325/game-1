extends CharacterBody2D

# ------------------------------------------------------------
# Настраиваемые параметры
# ------------------------------------------------------------
@export var speed: float = 100.0
@export var attack_cooldown: float = 1.0
@export var attack_range: float = 50.0
@export var detection_distance: float = 200.0
@export var detection_growth_rate: float = 10.0
@export var max_detection_distance: float = 500.0
@export var shop_position: Vector2 = Vector2(64, -10)
@export var shop_radius: float = 50.0
@export var bot_name: String = ""
@export var gravity: float = 980.0
@export var jump_velocity: float = -400.0
@export var respawn_time: float = 30.0
@export var health_regen_amount: int = 1
@export var health_regen_interval: float = 1.0

# --- Базовые характеристики (прокачка) ---
@export var base_max_health: int = 100
@export var base_attack_damage: int = 10
@export var base_xp_to_next_level: int = 100
@export var health_per_level: int = 15
@export var damage_per_level: int = 2

# --- Точки отдыха ---
@export var rest_point1: Vector2 = Vector2(0, 0)
@export var rest_point2: Vector2 = Vector2(100, 0)
@export var rest_radius: float = 30.0
@export var health_threshold: float = 0.5

# --- Спрайты и звуки ---
@export var sprites: Array[Texture2D] = []
@export var greeting_sound: AudioStream = preload("res://sounds/greeting.ogg")
@export var greeting_chance: float = 0.2
@export var shop_sound: AudioStream = preload("res://sounds/shop.ogg")
@export var attack_sound: AudioStream
@export var hurt_sound: AudioStream
@export var hurt_chance: float = 0.25

# ------------------------------------------------------------
# Ссылки на узлы
# ------------------------------------------------------------
@onready var sprite: Sprite2D = $Sprite2D
@onready var attack_area: Area2D = $AttackArea
@onready var collision_detector: Area2D = $CollisionDetector
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

# ------------------------------------------------------------
# Состояние бота (прогресс)
# ------------------------------------------------------------
var current_health: int
var max_health: int
var attack_damage: int
var current_xp: int = 0
var xp_to_next_level: int
var level: int = 1
var gold: int = 0

# ------------------------------------------------------------
# Время боевого состояния
# ------------------------------------------------------------
var last_damage_time: float = -100.0
var last_attack_time: float = -100.0

# ------------------------------------------------------------
# Атака и враги
# ------------------------------------------------------------
var enemies_in_range: Array = []
var current_detection_distance: float
var attack_timer: Timer
var respawn_timer: Timer
var regen_timer: Timer
var stuck_timer: Timer
var detection_growth_timer: Timer

# ------------------------------------------------------------
# Состояния ИИ, магазина и отдыха
# ------------------------------------------------------------
enum State { IDLE, MOVING_TO_ENEMY, ATTACKING, MOVING_TO_SHOP, RESTING }
var current_state: State = State.IDLE
var target: Node2D = null
var shop_target: Vector2 = Vector2.ZERO

enum ShopState { NONE, SHOPPING, WANDERING }
var shop_state: ShopState = ShopState.NONE
var shopping_sounds_count: int = 0
var shopping_timer: Timer
var wander_timer: Timer
var wander_target: Vector2 = Vector2.ZERO

var rest_target: Vector2 = Vector2.ZERO
var rest_wander_target: Vector2 = Vector2.ZERO
var rest_wander_timer: Timer
var is_resting: bool = false

# ------------------------------------------------------------
# Вспомогательные переменные
# ------------------------------------------------------------
var last_position: Vector2 = Vector2.ZERO
var stuck_counter: int = 0
var last_greeting_time: float = -100.0
var name_label: Label
var name_label_layer: CanvasLayer
var start_position: Vector2

# ------------------------------------------------------------
# Случайные имена
# ------------------------------------------------------------
const RANDOM_NAMES = [
	"Алекс", "Боб", "Карл", "Джон", "Майк",
	"Стив", "Том", "Уилл", "Фред", "Гарри",
	"Ларс", "Ник", "Оливер", "Пит", "Роб"
]

# ------------------------------------------------------------
# Базовые слои коллизий (запоминаются в _ready для корректного респавна)
# ------------------------------------------------------------
var _base_collision_layer: int = 0
var _base_collision_mask: int = 0

# ------------------------------------------------------------
# _ready()
# ------------------------------------------------------------
func _ready():
	_base_collision_layer = collision_layer
	_base_collision_mask = collision_mask
	if bot_name == "":
		bot_name = RANDOM_NAMES[randi() % RANDOM_NAMES.size()]
	if sprites.size() > 0:
		var random_texture = sprites[randi() % sprites.size()]
		if random_texture:
			sprite.texture = random_texture
	
	max_health = base_max_health
	attack_damage = base_attack_damage
	xp_to_next_level = base_xp_to_next_level
	current_health = max_health
	level = 1
	gold = 0
	current_detection_distance = detection_distance
	
	start_position = global_position
	add_to_group("player")
	_create_name_label()
	
	attack_timer = Timer.new()
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = false
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_child(attack_timer)

	respawn_timer = Timer.new()
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_respawn)
	add_child(respawn_timer)
	
	regen_timer = Timer.new()
	regen_timer.wait_time = health_regen_interval
	regen_timer.one_shot = false
	regen_timer.timeout.connect(_on_regen_timer_timeout)
	add_child(regen_timer)
	regen_timer.start()
	
	stuck_timer = Timer.new()
	stuck_timer.wait_time = 3.0
	stuck_timer.one_shot = false
	stuck_timer.timeout.connect(_check_stuck)
	add_child(stuck_timer)
	stuck_timer.start()
	
	detection_growth_timer = Timer.new()
	detection_growth_timer.wait_time = 1.0
	detection_growth_timer.one_shot = false
	detection_growth_timer.timeout.connect(_increase_detection)
	add_child(detection_growth_timer)
	detection_growth_timer.start()
	
	shopping_timer = Timer.new()
	shopping_timer.one_shot = true
	shopping_timer.timeout.connect(_on_shopping_timer_timeout)
	add_child(shopping_timer)
	
	wander_timer = Timer.new()
	wander_timer.one_shot = true
	wander_timer.timeout.connect(_on_wander_timer_timeout)
	add_child(wander_timer)
	
	rest_wander_timer = Timer.new()
	rest_wander_timer.one_shot = true
	rest_wander_timer.timeout.connect(_on_rest_wander_timer_timeout)
	add_child(rest_wander_timer)
	
	attack_area.body_entered.connect(_on_attack_area_body_entered)
	attack_area.body_exited.connect(_on_attack_area_body_exited)
	collision_detector.body_entered.connect(_on_collision_detector_body_entered)
	
	_check_enemies_in_range()
	print("Бот ", bot_name, " готов. Уровень: ", level, ", Урон: ", attack_damage, ", HP: ", max_health)

# ------------------------------------------------------------
# Увеличение радиуса поиска
# ------------------------------------------------------------
func _increase_detection():
	if enemies_in_range.is_empty() and current_state != State.ATTACKING:
		current_detection_distance = min(current_detection_distance + detection_growth_rate, max_detection_distance)

# ------------------------------------------------------------
# _physics_process()
# ------------------------------------------------------------
func _physics_process(delta):
	_update_name_label_position()
	_update_state()
	
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		if velocity.y > 0:
			velocity.y = 0
	
	match current_state:
		State.IDLE:
			velocity.x = 0
		State.MOVING_TO_ENEMY:
			if target:
				var dir = (target.global_position - global_position).normalized()
				velocity.x = dir.x * speed
			else:
				velocity.x = 0
		State.MOVING_TO_SHOP:
			var dir = (shop_target - global_position).normalized()
			velocity.x = dir.x * speed
		State.ATTACKING:
			velocity.x = 0
		State.RESTING:
			if global_position.distance_to(rest_target) > 5:
				var dir = (rest_target - global_position).normalized()
				velocity.x = dir.x * speed
			else:
				if global_position.distance_to(rest_wander_target) < 5:
					_set_new_rest_wander_target()
				else:
					var dir = (rest_wander_target - global_position).normalized()
					velocity.x = dir.x * speed * 0.5
	
	move_and_slide()

	if is_on_floor():
		for i in range(get_slide_collision_count()):
			var collision = get_slide_collision(i)
			var normal = collision.get_normal()
			if abs(normal.x) > 0.5:
				velocity.y = jump_velocity
				break
	
	if is_on_floor():
		for i in range(get_slide_collision_count()):
			var collision = get_slide_collision(i)
			var collider = collision.get_collider()
			if collider and collider.is_in_group("player") and collider != self:
				var normal = collision.get_normal()
				if normal.y < -0.5:
					velocity.y = jump_velocity
					var side = 1 if randf() > 0.5 else -1
					velocity.x = side * speed * 1.5
					break
	
	if not is_on_floor():
		for i in range(get_slide_collision_count()):
			var collision = get_slide_collision(i)
			var collider = collision.get_collider()
			if collider and collider.is_in_group("player") and collider != self:
				var dir = (global_position - collider.global_position).normalized()
				velocity.x = dir.x * speed * 1.5
				velocity.y = jump_velocity * 0.5
				break
	
	if not is_on_floor() and velocity.y >= 0:
		for i in range(get_slide_collision_count()):
			var collision = get_slide_collision(i)
			var collider = collision.get_collider()
			if collider and collider.is_in_group("player") and collider != self:
				velocity.y += gravity * delta * 2
				break
	
	# Поворот спрайта
	if current_state == State.ATTACKING and target:
		if target.global_position.x < global_position.x:
			sprite.flip_h = true
		else:
			sprite.flip_h = false
	elif velocity.length() > 0 and abs(velocity.x) > 10:
		sprite.flip_h = velocity.x < 0
	
	_check_enemies_in_range()
	last_position = global_position

# ------------------------------------------------------------
# Проверка застревания
# ------------------------------------------------------------
func _check_stuck():
	if not is_visible_in_tree():
		return
	if current_state == State.IDLE:
		stuck_counter = 0
		return
	var dist = global_position.distance_to(last_position)
	if dist < 0.5 and is_on_floor():
		stuck_counter += 1
		if stuck_counter >= 3:
			velocity.y = jump_velocity
			var side = 1 if randf() > 0.5 else -1
			velocity.x = side * speed * 1.5
			global_position.x += side * 3
			stuck_counter = 0
	else:
		stuck_counter = 0

# ------------------------------------------------------------
# Регенерация HP
# ------------------------------------------------------------
func _on_regen_timer_timeout():
	if current_health < max_health:
		current_health = min(current_health + health_regen_amount, max_health)

# ------------------------------------------------------------
# Приветствие
# ------------------------------------------------------------
func _on_collision_detector_body_entered(body: Node2D):
	if body.is_in_group("player") and body != self:
		var now = Time.get_unix_time_from_system()
		if now - last_greeting_time >= 60.0 and randf() < greeting_chance and greeting_sound and audio_player:
			last_greeting_time = now
			audio_player.global_position = global_position
			audio_player.stream = greeting_sound
			audio_player.play()

# ------------------------------------------------------------
# Проверка врагов в зоне атаки
# ------------------------------------------------------------
func _check_enemies_in_range():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy):
			continue
		var health = enemy.get("current_health") if enemy.has_method("get") else null
		if health != null and health <= 0:
			continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist <= attack_range:
			if enemy not in enemies_in_range:
				enemies_in_range.append(enemy)
				if attack_timer.is_stopped():
					attack_timer.start()
		else:
			if enemy in enemies_in_range:
				enemies_in_range.erase(enemy)
				if enemies_in_range.is_empty():
					attack_timer.stop()
					current_detection_distance = detection_distance

func on_enemy_respawned(enemy: Node):
	if not is_instance_valid(enemy):
		return
	var health = enemy.get("current_health") if enemy.has_method("get") else null
	if health != null and health <= 0:
		return
	var dist = global_position.distance_to(enemy.global_position)
	if dist <= attack_range and enemy not in enemies_in_range:
		enemies_in_range.append(enemy)
		if attack_timer.is_stopped():
			attack_timer.start()

# ------------------------------------------------------------
# Обновление состояния ИИ (включая отдых)
# ------------------------------------------------------------
func _update_state():
	for enemy in enemies_in_range.duplicate():
		if not is_instance_valid(enemy):
			enemies_in_range.erase(enemy)
			continue
		var health = enemy.get("current_health") if enemy.has_method("get") else null
		if health != null and health <= 0:
			enemies_in_range.erase(enemy)
			current_detection_distance = detection_distance
	
	var now = Time.get_unix_time_from_system()
	var should_rest = (current_health < max_health * health_threshold) and (now - last_damage_time > 4.0) and (now - last_attack_time > 4.0)
	
	var enemies = get_tree().get_nodes_in_group("enemy")
	var nearest_enemy: Node2D = null
	var nearest_dist = current_detection_distance
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var health = enemy.get("current_health") if enemy.has_method("get") else null
		if health != null and health <= 0:
			continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest_enemy = enemy
	
	if nearest_enemy:
		target = nearest_enemy
		if target in enemies_in_range:
			current_state = State.ATTACKING
		else:
			current_state = State.MOVING_TO_ENEMY
		if shop_state != ShopState.NONE:
			shop_state = ShopState.NONE
			shopping_timer.stop()
			wander_timer.stop()
		if is_resting:
			is_resting = false
			rest_wander_timer.stop()
		return
	
	if should_rest:
		if not is_resting:
			is_resting = true
			var dist1 = global_position.distance_to(rest_point1)
			var dist2 = global_position.distance_to(rest_point2)
			if dist1 < dist2:
				rest_target = rest_point1
			else:
				rest_target = rest_point2
			_set_new_rest_wander_target()
			current_state = State.RESTING
			print("Бот ", bot_name, " идёт отдыхать в точку ", rest_target)
	else:
		if is_resting:
			is_resting = false
			rest_wander_timer.stop()
		var dist_to_shop_center = global_position.distance_to(shop_position)
		if dist_to_shop_center <= shop_radius:
			if shop_state == ShopState.NONE:
				_start_shopping()
			else:
				match shop_state:
					ShopState.SHOPPING:
						velocity.x = 0
					ShopState.WANDERING:
						if global_position.distance_to(wander_target) < 5:
							_set_new_wander_target()
						else:
							var dir = (wander_target - global_position).normalized()
							velocity.x = dir.x * speed * 0.5
				current_state = State.IDLE
		else:
			if shop_state != ShopState.NONE:
				shop_state = ShopState.NONE
				shopping_timer.stop()
				wander_timer.stop()
			if current_state != State.MOVING_TO_SHOP:
				var angle = randf() * 2 * PI
				var radius = randf() * shop_radius * 0.4
				var offset = Vector2(cos(angle), sin(angle)) * radius
				shop_target = shop_position + offset
			current_state = State.MOVING_TO_SHOP

# ------------------------------------------------------------
# Логика отдыха
# ------------------------------------------------------------
func _set_new_rest_wander_target():
	var angle = randf() * 2 * PI
	var radius = randf() * rest_radius
	var offset = Vector2(cos(angle), sin(angle)) * radius
	rest_wander_target = rest_target + offset
	rest_wander_timer.start(randf_range(1.5, 4.0))

func _on_rest_wander_timer_timeout():
	if is_resting and current_state == State.RESTING:
		_set_new_rest_wander_target()

# ------------------------------------------------------------
# Магазин
# ------------------------------------------------------------
func _start_shopping():
	shop_state = ShopState.SHOPPING
	shopping_sounds_count = randi_range(1, 3)
	_play_shop_sound()
	shopping_timer.start(randf_range(0.5, 1.5))

func _on_shopping_timer_timeout():
	if shop_state == ShopState.SHOPPING:
		shopping_sounds_count -= 1
		if shopping_sounds_count > 0:
			_play_shop_sound()
			shopping_timer.start(randf_range(0.5, 1.5))
		else:
			shop_state = ShopState.WANDERING
			_set_new_wander_target()

func _play_shop_sound():
	if shop_sound and audio_player:
		audio_player.global_position = global_position
		audio_player.stream = shop_sound
		audio_player.play()

func _set_new_wander_target():
	var angle = randf() * 2 * PI
	var radius = randf() * shop_radius * 0.4
	var offset = Vector2(cos(angle), sin(angle)) * radius
	wander_target = shop_position + offset
	wander_timer.start(randf_range(1.5, 4.0))

func _on_wander_timer_timeout():
	if shop_state == ShopState.WANDERING:
		_set_new_wander_target()

# ------------------------------------------------------------
# Зона атаки (сигналы)
# ------------------------------------------------------------
func _on_attack_area_body_entered(body: Node2D):
	if body.is_in_group("enemy"):
		var health = body.get("current_health") if body.has_method("get") else null
		if health != null and health <= 0:
			return
		if body not in enemies_in_range:
			enemies_in_range.append(body)
			if attack_timer.is_stopped():
				attack_timer.start()

func _on_attack_area_body_exited(body: Node2D):
	if body.is_in_group("enemy"):
		if body in enemies_in_range:
			enemies_in_range.erase(body)
			if enemies_in_range.is_empty():
				attack_timer.stop()
				current_detection_distance = detection_distance

# ------------------------------------------------------------
# Таймер атаки (с звуком)
# ------------------------------------------------------------
func _on_attack_timer_timeout():
	for enemy in enemies_in_range.duplicate():
		if not is_instance_valid(enemy):
			enemies_in_range.erase(enemy)
			continue
		var health = enemy.get("current_health") if enemy.has_method("get") else null
		if health != null and health <= 0:
			enemies_in_range.erase(enemy)
			current_detection_distance = detection_distance
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(attack_damage, self)
			last_attack_time = Time.get_unix_time_from_system()
			if attack_sound and audio_player:
				audio_player.global_position = global_position
				audio_player.stream = attack_sound
				audio_player.play()
		else:
			enemies_in_range.erase(enemy)
	if enemies_in_range.is_empty():
		attack_timer.stop()

# ------------------------------------------------------------
# Получение урона (с бонусом со спины и звуком)
# ------------------------------------------------------------
func take_damage(amount: int, attacker: Node = null) -> void:
	if current_health <= 0:
		return
	var final_damage = amount
	if attacker and is_instance_valid(attacker) and sprite:
		var is_behind = (attacker.global_position.x < global_position.x) != sprite.flip_h
		if is_behind:
			final_damage = int(amount * 1.5)
			print("Бот ", bot_name, " получил урон со спины! (", amount, " -> ", final_damage, ")")
	current_health -= final_damage
	last_damage_time = Time.get_unix_time_from_system()
	print("Бот ", bot_name, " получил урон! HP: ", current_health)
	_show_floating_text(final_damage)
	if hurt_sound and audio_player and randf() < hurt_chance:
		audio_player.global_position = global_position
		audio_player.stream = hurt_sound
		audio_player.play()
	if current_health <= 0:
		_die()

# ------------------------------------------------------------
# Смерть бота (респавн)
# ------------------------------------------------------------
func _die():
	print("Бот ", bot_name, " погиб! Респавн через ", respawn_time, " сек.")
	attack_timer.stop()
	regen_timer.stop()
	stuck_timer.stop()
	detection_growth_timer.stop()
	shopping_timer.stop()
	wander_timer.stop()
	rest_wander_timer.stop()
	
	# Отключаем зону атаки, чтобы не наносила урон после смерти
	if has_node("AttackArea"):
		$AttackArea.monitoring = false
		$AttackArea.monitorable = false
	
	set_physics_process(false)
	set_process(false)
	hide()
	collision_layer = 0
	collision_mask = 0
	if name_label:
		name_label.hide()
	respawn_timer.start(respawn_time)

# ------------------------------------------------------------
# Возрождение бота
# ------------------------------------------------------------
func _respawn():
	print("Бот ", bot_name, " возродился!")
	current_health = max_health
	current_detection_distance = detection_distance
	is_resting = false
	set_physics_process(true)
	set_process(true)
	show()
	collision_layer = _base_collision_layer
	collision_mask = _base_collision_mask

	# Включаем зону атаки
	if has_node("AttackArea"):
		$AttackArea.monitoring = true
		$AttackArea.monitorable = true
	
	if name_label:
		name_label.show()
	
	var new_pos = GameManager.get_random_spawn_position("spawn_points_bot", 30.0)
	if new_pos != Vector2.ZERO:
		global_position = new_pos
	else:
		global_position = start_position
	
	regen_timer.start()
	stuck_timer.start()
	detection_growth_timer.start()
	_check_enemies_in_range()

# ------------------------------------------------------------
# Система опыта, уровней и золота
# ------------------------------------------------------------
func gain_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level_up()

func level_up() -> void:
	level += 1
	xp_to_next_level = int(xp_to_next_level * 1.2)
	max_health += health_per_level
	current_health = max_health
	attack_damage += damage_per_level
	print("Бот ", bot_name, " повысил уровень! Уровень: ", level, ", Урон: ", attack_damage, ", HP: ", max_health)

func add_gold(amount: int) -> void:
	gold += amount
	print("Бот ", bot_name, " получил ", amount, " золота (всего ", gold, ")")

# ------------------------------------------------------------
# Всплывающий текст урона (оранжевый)
# ------------------------------------------------------------
func _show_floating_text(amount: int) -> void:
	var label = Label.new()
	label.text = "-" + str(amount)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color.ORANGE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var default_font = ThemeDB.fallback_font
	if default_font:
		label.add_theme_font_override("font", default_font)
	var ui_layer = get_tree().current_scene.get_node_or_null("UI")
	if ui_layer == null:
		ui_layer = CanvasLayer.new()
		ui_layer.name = "UI"
		ui_layer.layer = 10
		get_tree().current_scene.add_child(ui_layer)
	ui_layer.add_child(label)
	var camera = get_viewport().get_camera_2d()
	if camera:
		var canvas_transform = camera.get_canvas_transform()
		var world_pos = global_position + Vector2(0, -10)
		var screen_pos = canvas_transform * world_pos
		label.position = screen_pos
	else:
		label.position = get_viewport().get_visible_rect().size / 2
	var tween = get_tree().create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 100, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.tween_callback(label.queue_free).set_delay(1.0)

# ------------------------------------------------------------
# Метка имени
# ------------------------------------------------------------
func _create_name_label():
	name_label = Label.new()
	name_label.text = bot_name
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color.CYAN)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_outline_color", Color.BLACK)
	name_label.add_theme_constant_override("outline_size", 2)
	name_label_layer = get_tree().current_scene.get_node_or_null("EnemyLabels")
	if name_label_layer == null:
		name_label_layer = CanvasLayer.new()
		name_label_layer.name = "EnemyLabels"
		name_label_layer.layer = 5
		get_tree().current_scene.add_child.call_deferred(name_label_layer)
	name_label_layer.add_child.call_deferred(name_label)

func _update_name_label_position():
	if name_label and is_visible_in_tree():
		var camera = get_viewport().get_camera_2d()
		if camera:
			var canvas_transform = camera.get_canvas_transform()
			var world_pos = global_position + Vector2(0, -30)
			var screen_pos = canvas_transform * world_pos
			name_label.position = screen_pos
		else:
			name_label.position = global_position + Vector2(0, -30)

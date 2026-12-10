extends CharacterBody2D

# ------------------------------------------------------------
# Настраиваемые параметры
# ------------------------------------------------------------
@export var speed: float = 20.0
@export var damage: int = 10
@export var attack_cooldown: float = 1.0
@export var activation_distance: float = 50.0
@export var respawn_time: float = 30.0
@export var xp_reward: int = 10
@export var gold_reward_amount: int = 1
@export var gold_drop_chance: float = 0.5
@export var enemy_name: String = "Враг"
@export var enemy_texture: Texture2D
@export var gravity: float = 980.0
@export var jump_velocity: float = -400.0
@export var max_health: int = 50

# --- Выпадение предметов ---
@export var drop_item: Item          # предмет, который может выпасть
@export var drop_chance: float = 0.0 # шанс выпадения (0.0 - 1.0)

# --- Звуки ---
@export var attack_sound: AudioStream
@export var hurt_sound: AudioStream
@export var hurt_chance: float = 0.25

# ------------------------------------------------------------
# Здоровье, атака, ссылки
# ------------------------------------------------------------
var current_health: int
var players_in_range: Array = []
var attack_timer: Timer
var respawn_timer: Timer
var name_label: Label
var name_label_layer: CanvasLayer
var start_position: Vector2

@onready var sprite: Sprite2D = $Sprite2D
@onready var damage_area: Area2D = $DamageArea
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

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
	if enemy_texture:
		sprite.texture = enemy_texture
	
	current_health = max_health
	start_position = global_position
	add_to_group("enemy")
	
	if has_node("DamageArea"):
		damage_area.body_entered.connect(_on_damage_area_body_entered)
		damage_area.body_exited.connect(_on_damage_area_body_exited)
	
	attack_timer = Timer.new()
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = false
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_child(attack_timer)

	respawn_timer = Timer.new()
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_respawn)
	add_child(respawn_timer)

	_create_name_label()

# ------------------------------------------------------------
# _physics_process()
# ------------------------------------------------------------
func _physics_process(delta):
	if name_label and is_visible_in_tree():
		var camera = get_viewport().get_camera_2d()
		if camera:
			var canvas_transform = camera.get_canvas_transform()
			var world_pos = global_position + Vector2(0, -30)
			var screen_pos = canvas_transform * world_pos
			name_label.position = screen_pos
		else:
			name_label.position = global_position + Vector2(0, -30)

	var nearest_player: Node2D = null
	var nearest_dist = activation_distance
	var all_players = get_tree().get_nodes_in_group("player")
	for p in all_players:
		if not is_instance_valid(p):
			continue
		var d = global_position.distance_to(p.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest_player = p

	if nearest_player:
		var direction = (nearest_player.global_position - global_position).normalized()
		velocity.x = direction.x * speed
	else:
		velocity.x = 0

	# --- Поворот спрайта в сторону движения ---
	if velocity.x > 0:
		sprite.flip_h = false
	elif velocity.x < 0:
		sprite.flip_h = true

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		if velocity.y > 0:
			velocity.y = 0

	move_and_slide()

	if is_on_floor():
		for i in range(get_slide_collision_count()):
			var collision = get_slide_collision(i)
			var normal = collision.get_normal()
			if abs(normal.x) > 0.5:
				velocity.y = jump_velocity
				break

# ------------------------------------------------------------
# Зона атаки
# ------------------------------------------------------------
func _on_damage_area_body_entered(body):
	if body.is_in_group("player"):
		if body not in players_in_range:
			players_in_range.append(body)
			if attack_timer.is_stopped():
				attack_timer.start()

func _on_damage_area_body_exited(body):
	if body.is_in_group("player"):
		if body in players_in_range:
			players_in_range.erase(body)
			if players_in_range.is_empty():
				attack_timer.stop()

# ------------------------------------------------------------
# Таймер атаки
# ------------------------------------------------------------
func _on_attack_timer_timeout():
	for player_body in players_in_range.duplicate():
		if is_instance_valid(player_body) and player_body.has_method("take_damage"):
			player_body.take_damage(damage, self)
			if attack_sound and audio_player:
				audio_player.global_position = global_position
				audio_player.stream = attack_sound
				audio_player.play()
			print("Враг нанёс урон игроку: ", player_body.name, " (", damage, ")")
		else:
			if player_body in players_in_range:
				players_in_range.erase(player_body)
	if players_in_range.is_empty():
		attack_timer.stop()

# ------------------------------------------------------------
# Получение урона (с бонусом со спины)
# ------------------------------------------------------------
func take_damage(amount: int, attacker: Node = null) -> void:
	var final_damage = amount
	if attacker and is_instance_valid(attacker) and sprite:
		var is_behind = (attacker.global_position.x < global_position.x) != sprite.flip_h
		if is_behind:
			final_damage = int(amount * 1.5)
			print("Урон со спины! (", amount, " -> ", final_damage, ")")
	current_health -= final_damage
	print("Враг получил урон! HP: ", current_health)
	_show_floating_text(final_damage)
	if hurt_sound and audio_player and randf() < hurt_chance:
		audio_player.global_position = global_position
		audio_player.stream = hurt_sound
		audio_player.play()
	if current_health <= 0:
		_die(attacker)

# ------------------------------------------------------------
# Смерть (с выдачей награды только игроку)
# ------------------------------------------------------------
func _die(attacker: Node = null):
	print("Враг погиб! Респавн через ", respawn_time, " сек.")
	
	# Награда даётся только игроку (атакующему с методом add_item)
	if attacker and attacker.has_method("add_item"):
		if attacker.has_method("gain_xp"):
			attacker.gain_xp(xp_reward)
		if attacker.has_method("add_gold"):
			if randf() < gold_drop_chance:
				attacker.add_gold(gold_reward_amount)
		if drop_item and randf() < drop_chance:
			attacker.add_item(drop_item, 1)
	# Если атакующий – бот (у него нет add_item), награда не выдаётся никому

	# Отключаем зону атаки
	if has_node("DamageArea"):
		damage_area.monitoring = false
		damage_area.monitorable = false
	attack_timer.stop()
	set_physics_process(false)
	set_process(false)
	hide()
	collision_layer = 0
	collision_mask = 0
	players_in_range.clear()
	if name_label:
		name_label.hide()
	respawn_timer.start(respawn_time)

# ------------------------------------------------------------
# Возрождение
# ------------------------------------------------------------
func _respawn():
	print("Враг возродился!")
	current_health = max_health
	set_physics_process(true)
	set_process(true)
	show()
	collision_layer = _base_collision_layer
	collision_mask = _base_collision_mask

	var new_pos = GameManager.get_random_spawn_position("spawn_points_enemy", 30.0)
	if new_pos != Vector2.ZERO:
		global_position = new_pos
	else:
		global_position = start_position
	
	# Включаем зону атаки
	if has_node("DamageArea"):
		damage_area.monitoring = true
		damage_area.monitorable = true
	if name_label:
		name_label.show()
	GameManager.notify_enemy_respawned(self)

# ------------------------------------------------------------
# Всплывающий текст урона
# ------------------------------------------------------------
func _show_floating_text(amount: int) -> void:
	var label = Label.new()
	label.text = "-" + str(amount)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color.YELLOW)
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
	name_label.text = enemy_name
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color.WHITE)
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

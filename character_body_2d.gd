extends CharacterBody2D

# ------------------------------------------------------------
# Параметры движения
# ------------------------------------------------------------
const SPEED = 100.0
const JUMP_VELOCITY = -200.0
const MAX_DODGE_CHANCE := 75

# ------------------------------------------------------------
# Ссылки на узлы
# ------------------------------------------------------------
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_area: Area2D = $AttackArea

# ------------------------------------------------------------
# Система здоровья
# ------------------------------------------------------------
@export var max_health: int = 100
var current_health: int

# ------------------------------------------------------------
# Система маны
# ------------------------------------------------------------
@export var max_mana: int = 50
var current_mana: int

# ------------------------------------------------------------
# Система опыта и уровней
# ------------------------------------------------------------
@export var xp_to_next_level: int = 100
var current_xp: int = 0
var level: int = 1

# ------------------------------------------------------------
# Система золота
# ------------------------------------------------------------
var gold: int = 0

# ------------------------------------------------------------
# Система характеристик и очков навыков
# ------------------------------------------------------------
var strength: int = 5
var agility: int = 5
var intelligence: int = 5
var skill_points: int = 0

# ------------------------------------------------------------
# Экипировка и боевые параметры
# ------------------------------------------------------------
var weapon_damage: int = 1
var armor: int = 1
var attack_damage: int = 0

# ------------------------------------------------------------
# Регенерация HP
# ------------------------------------------------------------
@export var health_regen_amount: int = 1
@export var health_regen_interval: float = 1.0
var regen_timer: Timer

# ------------------------------------------------------------
# Звук повышения уровня
# ------------------------------------------------------------
@export var level_up_sound: AudioStream
var audio_player: AudioStreamPlayer2D

# ------------------------------------------------------------
# Респавн
# ------------------------------------------------------------
@export var respawn_time: float = 5.0
var respawn_timer: Timer
var spawn_position: Vector2

# ------------------------------------------------------------
# Параметры атаки
# ------------------------------------------------------------
@export var attack_cooldown: float = 1.0
@export var attack_range: float = 50.0

var enemies_in_range: Array = []
var attack_timer: Timer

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
	# Загружаем данные персонажа
	var data = GameManager.get_current_player()
	if data:
		max_health = data.max_health
		current_health = max_health
		max_mana = data.max_mana
		current_mana = max_mana
		strength = data.strength
		agility = data.agility
		intelligence = data.intelligence
		skill_points = data.skill_points
		gold = data.gold
		weapon_damage = data.weapon_damage
		armor = data.armor
		level = data.level
		current_xp = data.current_xp
		xp_to_next_level = data.xp_to_next_level
		
		# Устанавливаем скин (аватарку в UI)
		var tex = load(data.skin_path)
		if tex:
			UIManager.set_avatar_texture(tex)
	else:
		# Если данных нет – используем значения по умолчанию
		current_health = max_health
		current_mana = max_mana
		skill_points = 1
	
	add_to_group("player")
	spawn_position = global_position
	
	audio_player = AudioStreamPlayer2D.new()
	audio_player.max_distance = 300
	audio_player.attenuation = 1.0
	add_child(audio_player)
	
	_update_attack_damage()
	
	# Обновляем UI
	UIManager.update_health(current_health, max_health)
	UIManager.update_mana(current_mana, max_mana)
	UIManager.update_xp(current_xp, xp_to_next_level)
	UIManager.update_gold(gold)
	UIManager.update_player_info(GameManager.get_current_player().name if GameManager.get_current_player() else "Игрок", level)
	
	attack_timer = Timer.new()
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = false
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_child(attack_timer)
	
	regen_timer = Timer.new()
	regen_timer.wait_time = health_regen_interval
	regen_timer.one_shot = false
	regen_timer.timeout.connect(_on_regen_timer_timeout)
	add_child(regen_timer)
	regen_timer.start()
	
	attack_area.body_entered.connect(_on_attack_area_body_entered)
	attack_area.body_exited.connect(_on_attack_area_body_exited)
	
	respawn_timer = Timer.new()
	respawn_timer.one_shot = true
	respawn_timer.wait_time = respawn_time
	respawn_timer.timeout.connect(_respawn_player)
	add_child(respawn_timer)
	
	# Стартовый инвентарь: загружаем из сейва, если данные есть; иначе выдаём зелья по умолчанию.
	if data:
		Inventory.load_entries(data.inventory)   # в v3-сейве inventory может отсутствовать → load_entries обработает пустой массив как clear()
	else:
		# Нет данных персонажа — чистый старт с дефолтными зельями.
		Inventory.clear()
		var hp = load("res://Items/HealthPotion.tres")
		var mp = load("res://Items/ManaPotion.tres")
		if hp: Inventory.add_item(hp, 2)
		if mp: Inventory.add_item(mp, 2)

	# ПОСЛЕ загрузки подключаем сохранение (именно после блока, чтобы стартовая загрузка не писала на диск).
	Inventory.inventory_updated.connect(_save_progress)

# ------------------------------------------------------------
# Пересчёт итогового урона
# ------------------------------------------------------------
func _update_attack_damage():
	attack_damage = strength + weapon_damage
	UIManager._update_stats_panel()

# Шанс уклонения (кап MAX_DODGE_CHANCE, чтобы ловкость >100 не делала игрока неуязвимым)
func get_dodge_chance() -> int:
	return mini(agility, MAX_DODGE_CHANCE)

# ------------------------------------------------------------
# _physics_process()
# ------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	var direction := Input.get_axis("Move_Left", "Move_Right")
	if direction > 0:
		animated_sprite.flip_h = false
	elif direction < 0:
		animated_sprite.flip_h = true
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
	move_and_slide()
	_check_enemies_in_range()

# ------------------------------------------------------------
# Регенерация HP
# ------------------------------------------------------------
func _on_regen_timer_timeout():
	if current_health < max_health:
		current_health = min(current_health + health_regen_amount, max_health)
		UIManager.update_health(current_health, max_health)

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

# ------------------------------------------------------------
# Таймер атаки
# ------------------------------------------------------------
func _on_attack_timer_timeout():
	for enemy in enemies_in_range.duplicate():
		if not is_instance_valid(enemy):
			enemies_in_range.erase(enemy)
			continue
		var health = enemy.get("current_health") if enemy.has_method("get") else null
		if health != null and health <= 0:
			enemies_in_range.erase(enemy)
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(attack_damage, self)
		else:
			enemies_in_range.erase(enemy)
	if enemies_in_range.is_empty():
		attack_timer.stop()

# ------------------------------------------------------------
# Получение урона (с уклонением, броней, бонусом со спины)
# ------------------------------------------------------------
func take_damage(amount: int, attacker: Node = null) -> void:
	if current_health <= 0:
		return
	if randf() * 100 < get_dodge_chance():
		show_floating_text_dodge()
		print("Уворот! (Ловкость ", agility, "%)")
		return
	var final_damage = amount
	if attacker and is_instance_valid(attacker) and animated_sprite:
		var is_behind = (attacker.global_position.x < global_position.x) != animated_sprite.flip_h
		if is_behind:
			final_damage = int(amount * 1.5)
			print("Игрок получил урон со спины! (", amount, " -> ", final_damage, ")")
	final_damage = max(0, final_damage - armor)
	current_health -= final_damage
	print("Получен урон! HP: ", current_health)
	show_floating_text(final_damage)
	UIManager.update_health(current_health, max_health)
	if current_health <= 0:
		die()

# ------------------------------------------------------------
# Всплывающий текст "Увернулся"
# ------------------------------------------------------------
func show_floating_text_dodge():
	var label = Label.new()
	label.text = "Увернулся!"
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color.GREEN)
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
		var world_pos = global_position + Vector2(0, -20)
		var screen_pos = canvas_transform * world_pos
		label.position = screen_pos
	else:
		label.position = get_viewport().get_visible_rect().size / 2
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 80, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.tween_callback(label.queue_free).set_delay(1.0)

# ------------------------------------------------------------
# Лечение, мана, опыт, уровень
# ------------------------------------------------------------
func heal(amount: int) -> void:
	current_health = min(current_health + amount, max_health)
	UIManager.update_health(current_health, max_health)

func add_mana(amount: int) -> void:
	current_mana = min(current_mana + amount, max_mana)
	UIManager.update_mana(current_mana, max_mana)

func use_mana(amount: int) -> bool:
	if current_mana >= amount:
		current_mana -= amount
		UIManager.update_mana(current_mana, max_mana)
		return true
	return false

func gain_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level_up()
	UIManager.update_xp(current_xp, xp_to_next_level)

func level_up() -> void:
	level += 1
	xp_to_next_level = int(xp_to_next_level * 1.2)
	print("Повышение уровня! Уровень: ", level)
	max_health += 10
	max_mana += 5
	current_health = max_health
	current_mana = max_mana
	UIManager.update_health(current_health, max_health)
	UIManager.update_mana(current_mana, max_mana)
	UIManager.update_player_level(level)
	skill_points += 1
	UIManager._update_stats_panel()
	if level_up_sound and audio_player:
		audio_player.global_position = global_position
		audio_player.stream = level_up_sound
		audio_player.play()
	# Сохраняем прогресс
	_save_progress()

# ------------------------------------------------------------
# Сохранение прогресса
# ------------------------------------------------------------
func sync_to_data() -> void:
	var data = GameManager.get_current_player()
	if data == null:
		return
	data.level = level
	data.current_xp = current_xp
	data.xp_to_next_level = xp_to_next_level
	data.gold = gold
	data.strength = strength
	data.agility = agility
	data.intelligence = intelligence
	data.skill_points = skill_points
	data.max_health = max_health
	data.max_mana = max_mana
	data.weapon_damage = weapon_damage
	data.armor = armor
	data.inventory = Inventory.to_entries()   # v3: сериализуем текущий инвентарь при каждой синхронизации

func _save_progress() -> void:
	sync_to_data()
	GameManager.save_current_player()

# ------------------------------------------------------------
# Улучшение характеристик (с сохранением)
# ------------------------------------------------------------
func increase_strength():
	if skill_points > 0:
		strength += 1
		skill_points -= 1
		_update_attack_damage()
		UIManager._update_stats_panel()
		_save_progress()
		print("Сила увеличена! Теперь: ", strength)

func increase_agility():
	if skill_points > 0:
		agility += 1
		skill_points -= 1
		UIManager._update_stats_panel()
		_save_progress()
		print("Ловкость увеличена! Теперь: ", agility)

func increase_intelligence():
	if skill_points > 0:
		intelligence += 1
		skill_points -= 1
		UIManager._update_stats_panel()
		_save_progress()
		print("Интеллект увеличен! Теперь: ", intelligence)

# ------------------------------------------------------------
# Добавление золота (с сохранением)
# ------------------------------------------------------------
func add_gold(amount: int) -> void:
	gold += amount
	print("Золото: ", gold)
	UIManager.update_gold(gold)
	_save_progress()

# ------------------------------------------------------------
# Экипировка оружия (с сохранением)
# ------------------------------------------------------------
func equip_weapon(bonus: int) -> void:
	weapon_damage += bonus
	_update_attack_damage()
	UIManager._update_stats_panel()
	_save_progress()

# ------------------------------------------------------------
# Добавление предмета в инвентарь
# ------------------------------------------------------------
func add_item(item: Item, count: int = 1) -> bool:
	return Inventory.add_item(item, count)

# ------------------------------------------------------------
# Смерть и респавн
# ------------------------------------------------------------
func die() -> void:
	print("Игрок погиб! Респавн через ", respawn_time, " сек.")
	set_process(false)
	set_physics_process(false)
	hide()
	collision_layer = 0
	collision_mask = 0
	if has_node("AttackArea"):
		$AttackArea.monitoring = false
		$AttackArea.monitorable = false
	attack_timer.stop()
	regen_timer.stop()
	enemies_in_range.clear()
	respawn_timer.start()

func _respawn_player():
	print("Игрок возродился!")
	current_health = max_health
	current_mana = max_mana
	UIManager.update_health(current_health, max_health)
	UIManager.update_mana(current_mana, max_mana)
	global_position = spawn_position
	set_process(true)
	set_physics_process(true)
	show()
	collision_layer = _base_collision_layer
	collision_mask = _base_collision_mask
	if has_node("AttackArea"):
		$AttackArea.monitoring = true
		$AttackArea.monitorable = true
	regen_timer.start()

# ------------------------------------------------------------
# Всплывающий текст урона (красный)
# ------------------------------------------------------------
func show_floating_text(amount: int) -> void:
	var label = Label.new()
	label.text = "-" + str(amount)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color.RED)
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
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 100, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.tween_callback(label.queue_free).set_delay(1.0)

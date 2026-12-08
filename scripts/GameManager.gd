extends Node

var current_player_data: PlayerData = null

func set_current_player(data: PlayerData):
	current_player_data = data

func get_current_player() -> PlayerData:
	return current_player_data

func save_current_player():
	if current_player_data:
		var players = SaveManager.load_all_players()
		for i in range(players.size()):
			if players[i].name == current_player_data.name:
				players[i] = current_player_data
				SaveManager.save_all_players(players)
				return
		# если не найден по имени – добавляем как нового
		SaveManager.add_player(current_player_data)

# ------------------------------------------------------------
# Загрузка уровня (смена сцены)
# ------------------------------------------------------------
func load_level(level_path: String) -> bool:
	var packed := load(level_path) as PackedScene
	if packed == null:
		push_error("GameManager: не удалось загрузить уровень: " + level_path)
		return false
	var err = get_tree().change_scene_to_packed(packed)
	if err != OK:
		push_error("GameManager: ошибка переключения сцены (код " + str(err) + ")")
		return false
	UIManager.show_hud()
	return true

# ------------------------------------------------------------
# Респавн NPC: точки спавна и оповещение игроков
# ------------------------------------------------------------
func get_random_spawn_position(group_name: String, min_dist_from_players: float = 30.0) -> Vector2:
	var markers: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group(group_name):
		if node is Node2D and is_instance_valid(node):
			markers.append(node.global_position)
	if markers.is_empty():
		push_warning("GameManager: в группе '" + group_name + "' нет маркеров спавна")
		return Vector2.ZERO

	# отбираем маркеры дальше min_dist_from_players от каждого игрока
	var pool: Array[Vector2] = []
	for pos in markers:
		var far_enough := true
		for player in get_tree().get_nodes_in_group("player"):
			if player is Node2D and is_instance_valid(player):
				if pos.distance_to(player.global_position) < min_dist_from_players:
					far_enough = false
					break
		if far_enough:
			pool.append(pos)
	if pool.is_empty():
		pool = markers
	return pool[randi() % pool.size()]


func notify_enemy_respawned(enemy: Node) -> void:
	if not is_instance_valid(enemy):
		return
	for p in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		if not p.has_method("on_enemy_respawned"):
			continue
		# пропускаем мёртвых игроков
		var hp = p.get("current_health")
		if hp != null and hp <= 0:
			continue
		p.on_enemy_respawned(enemy)

func quit_game():
	get_tree().quit()

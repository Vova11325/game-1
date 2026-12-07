extends Node

var current_level: Node = null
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

func load_level(level_path: String):
	if current_level:
		current_level.queue_free()
		await current_level.tree_exited
	var level = load(level_path).instantiate()
	get_tree().current_scene.add_child(level)
	current_level = level
	UIManager.show_hud()

func quit_game():
	get_tree().quit()

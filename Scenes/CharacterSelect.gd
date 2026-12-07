extends Control

@export var player_data_scene: PackedScene = preload("res://Scenes/PlayerDataUI.tscn")
@export var create_player_scene: PackedScene = preload("res://Scenes/CreatePlayer.tscn")

var players: Array[PlayerData] = []
var container: VBoxContainer

func _ready():
	container = $VBoxContainer
	_load_players()

func _load_players():
	players = SaveManager.load_all_players()
	for child in container.get_children():
		child.queue_free()
	
	if players.is_empty():
		var label = Label.new()
		label.text = "Нет сохранённых персонажей."
		container.add_child(label)
	else:
		for i in range(players.size()):
			var ui = player_data_scene.instantiate()
			ui.setup(players[i], i)
			ui.select_pressed.connect(_on_select)
			ui.delete_pressed.connect(_on_delete)
			container.add_child(ui)
	
	var create_btn = Button.new()
	create_btn.text = "Создать нового"
	create_btn.pressed.connect(_on_create_new)
	container.add_child(create_btn)

func _on_select(index: int):
	GameManager.set_current_player(players[index])
	GameManager.load_level("res://Scenes/Levels/GameLevel.tscn")

func _on_delete(index: int):
	SaveManager.delete_player(index)
	_load_players()

func _on_create_new():
	var create_ui = create_player_scene.instantiate()
	add_child(create_ui)
	create_ui.player_created.connect(_on_player_created)

func _on_player_created(player_data: PlayerData):
	SaveManager.add_player(player_data)
	_load_players()

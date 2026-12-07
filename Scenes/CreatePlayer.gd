extends Control

signal player_created(player_data: PlayerData)

@onready var name_line: LineEdit = $NameLine
@onready var skin_buttons: HBoxContainer = $SkinButtons
var selected_skin: String = "res://face.png"

func _ready():
	# Назначаем каждую кнопку
	for btn in skin_buttons.get_children():
		if btn is TextureButton:
			btn.pressed.connect(_on_skin_selected.bind(btn))
			# Сохраняем путь к текстуре в метаданных
			if btn.texture_normal:
				btn.set_meta("skin_path", btn.texture_normal.resource_path)

func _on_skin_selected(btn):
	if btn and btn.get_meta("skin_path"):
		selected_skin = btn.get_meta("skin_path")
		# Сбросить выделение
		for b in skin_buttons.get_children():
			b.modulate = Color.WHITE
		btn.modulate = Color.YELLOW

func _on_create_pressed():
	var name = name_line.text.strip_edges()
	if name == "":
		name = "Игрок"
	var player = PlayerData.new()
	player.name = name
	player.skin_path = selected_skin
	player.max_health = 100
	player.max_mana = 50
	player.strength = 5
	player.agility = 5
	player.intelligence = 5
	player.skill_points = 1
	player.gold = 0
	player.weapon_damage = 1
	player.armor = 1
	player.level = 1
	player.current_xp = 0
	player.xp_to_next_level = 100
	player_created.emit(player)
	queue_free()

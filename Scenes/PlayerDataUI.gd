extends HBoxContainer
#ВСЁ ЭТО ДЛЯ ПОВЫШЕНИЯ УРОВНЯ
signal select_pressed(index: int)
signal delete_pressed(index: int)

var player: PlayerData
var index: int

@onready var name_label: Label = $NameLabel
@onready var level_label: Label = $LevelLabel
@onready var select_button: Button = $SelectButton
@onready var delete_button: Button = $DeleteButton

func setup(p: PlayerData, idx: int):
	player = p
	index = idx
	if name_label == null or level_label == null or select_button == null or delete_button == null:
		push_error("PlayerDataUI: setup() вызван до add_child() — дочерние узлы ещё не готовы")
		return
	name_label.text = p.name
	level_label.text = "Ур. " + str(p.level)
	select_button.pressed.connect(_on_select)
	delete_button.pressed.connect(_on_delete)

func _on_select():
	select_pressed.emit(index)

func _on_delete():
	delete_pressed.emit(index)

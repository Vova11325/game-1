extends Node

signal inventory_updated

var items: Array = []   # массив словарей { "item": Item, "count": int }
const USE_COOLDOWN_MS := 200
var _last_use_ms: int = 0
var audio_player: AudioStreamPlayer2D
func _ready():
	# Создаём плеер (позиционный, будет привязан к игроку)
	audio_player = AudioStreamPlayer2D.new()
	audio_player.max_distance = 300
	audio_player.attenuation = 1.0
	add_child(audio_player)
func add_item(item: Item, count: int = 1) -> bool:
	if not item:
		return false
	if item.stackable:
		for entry in items:
			if entry.item == item:
				entry.count += count
				inventory_updated.emit()
				return true
	items.append({ "item": item, "count": count })
	inventory_updated.emit()
	return true

func remove_item(item: Item, count: int = 1) -> bool:
	for i in range(items.size()):
		var entry = items[i]
		if entry.item == item:
			entry.count -= count
			if entry.count <= 0:
				items.remove_at(i)
			inventory_updated.emit()
			return true
	return false

func get_item_count(item: Item) -> int:
	for entry in items:
		if entry.item == item:
			return entry.count
	return 0

func clear():
	items.clear()
	inventory_updated.emit()
func use_item(item: Item):
	if not item:
		return
	var now := Time.get_ticks_msec()
	if now - _last_use_ms < USE_COOLDOWN_MS:
		return
	_last_use_ms = now
	for i in range(items.size()):
		var entry = items[i]
		if entry.item == item:
			# Находим игрока
			var player = get_tree().get_first_node_in_group("player")
			if not player:
				print("Игрок не найден")
				return

			# --- Воспроизводим звук (если есть) ---
			if item.use_sound and audio_player:
				audio_player.global_position = player.global_position
				audio_player.stream = item.use_sound
				audio_player.play()

			# Выполняем действие
			match item.id:
				"health_potion":
					if player.has_method("heal"):
						player.heal(20)
					else:
						print("У игрока нет метода heal")
				"mana_potion":
					if player.has_method("add_mana"):
						player.add_mana(20)
					else:
						print("У игрока нет метода add_mana")
				_:
					print("Использование предмета ", item.name, " не реализовано")
					return

			# Уменьшаем количество
			entry.count -= 1
			if entry.count <= 0:
				items.remove_at(i)
			inventory_updated.emit()
			return

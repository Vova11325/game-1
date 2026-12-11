extends Node

signal inventory_updated

var items: Array = []   # массив словарей { "item": Item, "count": int }
const USE_COOLDOWN_MS := 200

# Реестр предметов для сериализации по id (Resource не храним в сейве — только путь)
const ITEM_PATHS := {
	"health_potion": "res://Items/HealthPotion.tres",
	"mana_potion": "res://Items/ManaPotion.tres",
	"Better_Weapon": "res://Items/Better_Weapon.tres",
}

var _last_use_ms: int = 0
var audio_player: AudioStreamPlayer2D
func _ready():
	# Создаём плеер (позиционный, будет привязан к игроку)
	audio_player = AudioStreamPlayer2D.new()
	audio_player.max_distance = 300
	audio_player.attenuation = 1.0
	add_child(audio_player)
func add_item(item: Item, count: int = 1) -> bool:
	if item == null or count <= 0:
		return false
	var remaining := count
	if item.stackable:
		for entry in items:
			if entry.item == item and entry.count < item.max_stack:
				var take: int = mini(item.max_stack - entry.count, remaining)
				entry.count += take
				remaining -= take
				if remaining <= 0:
					break
	while remaining > 0:
		var cap: int = maxi(1, item.max_stack) if item.stackable else 1
		var take_new: int = mini(cap, remaining)
		items.append({"item": item, "count": take_new})
		remaining -= take_new
	inventory_updated.emit()
	return true

func remove_item(item: Item, count: int = 1) -> bool:
	var left := count
	for i in range(items.size() - 1, -1, -1):
		if items[i].item == item:
			var take: int = mini(items[i].count, left)
			items[i].count -= take
			left -= take
			if items[i].count <= 0:
				items.remove_at(i)
			if left <= 0:
				break
	if left == count:
		return false
	inventory_updated.emit()
	return true

func get_item_count(item: Item) -> int:
	var total := 0
	for entry in items:
		if entry.item == item:
			total += entry.count
	return total

func clear():
	items.clear()
	inventory_updated.emit()

# ------------------------------------------------------------
# Сериализация инвентаря для сейва (Resource → по id)
# ------------------------------------------------------------
func to_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in items:
		if e.item != null:
			out.append({"id": e.item.id, "count": e.count})
	return out

func load_entries(entries: Array) -> void:
	items.clear()
	for d in entries:
		var id := str(d.get("id", ""))
		var count := int(d.get("count", 0))
		if count <= 0 or not ITEM_PATHS.has(id):
			continue
		var res = load(ITEM_PATHS[id])
		if res:
			add_item(res, count)
	inventory_updated.emit()

# Обёртка совместимости: находит запись по предмету и делегирует use_item_index
func use_item(item: Item) -> void:
	if item == null:
		return
	for i in range(items.size()):
		if items[i].item == item:
			use_item_index(i)
			return

func use_item_index(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	var now := Time.get_ticks_msec()
	if now - _last_use_ms < USE_COOLDOWN_MS:
		return
	_last_use_ms = now
	var entry = items[index]
	var item: Item = entry.item
	if item == null:
		return
	var i := index   # индекс найденной записи для remove_at (тело сохранено дословно, без цикла-поиска)
	# Находим игрока (перебор с дискриминатором: у бота нет add_item, он в группе "player" для таргетинга/приветствий)
	var player: Node = null
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p.has_method("add_item"):
			player = p
			break
	if player == null:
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
		"Better_Weapon":
			if player.has_method("equip_weapon"):
				player.equip_weapon(1)
			else:
				print("У игрока нет метода equip_weapon")
				return
		_:
			print("Использование предмета ", item.name, " не реализовано")
			return

	# Уменьшаем количество
	entry.count -= 1
	if entry.count <= 0:
		items.remove_at(i)
	inventory_updated.emit()

extends Node

const SAVE_DIR = "user://saves/"
const SAVE_FILE = "players.save"

# Загружает всех сохранённых персонажей
func load_all_players() -> Array[PlayerData]:
	var path = SAVE_DIR + SAVE_FILE
	if not FileAccess.file_exists(path):
		return []

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		print("Ошибка открытия файла: ", path)
		return []

	var data = file.get_var()
	file.close()

	# Приводим к Array[PlayerData] с проверкой типов.
	# Это отсеивает старые сохранения (EncodedObjectAsID) и битые записи.
	var result: Array[PlayerData] = []
	if data is Array:
		for p in data:
			if p is PlayerData:
				result.append(p)
			else:
				print("Пропущен битый элемент сохранения: ", p)
	return result

# Сохраняет список персонажей
func save_all_players(players: Array[PlayerData]):
	var path = SAVE_DIR + SAVE_FILE

	# Открываем корневую папку user://
	var dir = DirAccess.open("user://")
	if not dir:
		print("Не удалось открыть папку user://")
		return

	# Проверяем, существует ли папка saves
	if not dir.dir_exists("saves"):
		var err = dir.make_dir("saves")
		if err != OK:
			print("Ошибка создания папки saves: ", err)
			return

	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		print("Не удалось создать файл: ", path)
		return

	# full_objects = true — иначе PlayerData сохраняются как EncodedObjectAsID
	file.store_var(players, true)
	file.close()

# Добавляет нового персонажа
func add_player(player_data: PlayerData):
	var players = load_all_players()
	players.append(player_data)
	save_all_players(players)

# Удаляет персонажа по индексу
func delete_player(index: int):
	var players = load_all_players()
	if index >= 0 and index < players.size():
		players.remove_at(index)
		save_all_players(players)

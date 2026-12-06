extends Node
## Autoload: SaveSystem — حفظ آمن (tmp + backup) + حفظ عند الـpause في Android.
var SAVE := "user://save.json"
var TMP := "user://save.tmp"
var BAK := "user://save.bak"
const VERSION := 1

var _dirty := false

func _ready() -> void:
	# مسار حفظ بديل للاختبارات — ملف اللاعب الحقيقي ميتفتحش للكتابة من أي سكربت اختبار
	var _p := OS.get_environment("HAW_SAVE")
	if _p != "":
		SAVE = _p
		TMP = _p + ".tmp"
		BAK = _p + ".bak"
	process_mode = Node.PROCESS_MODE_ALWAYS
	World.object_added.connect(_mark)
	World.object_removed.connect(_mark)
	World.object_moved.connect(_mark)
	World.object_changed.connect(_mark)
	GameState.coins_changed.connect(_mark)
	Orders.changed.connect(_mark)
	Quests.changed.connect(_mark)
	GameState.inventory_changed.connect(_mark.bind(null))
	var t := Timer.new()
	t.wait_time = 10.0
	t.autostart = true
	t.timeout.connect(func(): if _dirty: save_game())
	add_child(t)

func _mark(_a = null) -> void:
	_dirty = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func save_game() -> void:
	var data := {
		"version": VERSION,
		"last_exit_unix": Time.get_unix_time_from_system(),
		"game": GameState.to_dict(),
		"world": World.to_dict(),
		"orders": Orders.to_dict(),
		"quests": Quests.to_dict(),
		"farm": Farm.to_dict(),
	}
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: cannot write tmp")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open(SAVE.get_base_dir())
	var bs := SAVE.get_file()
	var bb := BAK.get_file()
	if dir.file_exists(bs):
		if dir.file_exists(bb):
			dir.remove(bb)
		dir.rename(bs, bb)
	dir.rename(TMP.get_file(), bs)
	_dirty = false

func load_game() -> bool:
	for path in [SAVE, BAK]:
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			var data := _migrate(parsed)
			GameState.from_dict(data.get("game", {}))
			World.from_dict(data.get("world", {}))
			if data.has("orders"):
				Orders.from_dict(data["orders"])
			else:
				Orders.new_game()
			if data.has("farm"):
				Farm.from_dict(data["farm"])
			else:
				Farm.new_game()
			if data.has("quests"):
				Quests.from_dict(data["quests"])
			else:
				Quests.new_game()
			GameState.last_exit_unix = float(data.get("last_exit_unix", 0.0))
			GameState.offline_seconds = maxf(0.0, Time.get_unix_time_from_system() - GameState.last_exit_unix)
			_dirty = false
			return true
	return false

func _migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("version", 0))
	# if v < 2: ... حوّل الشكل القديم هنا
	data["version"] = VERSION
	return data

func delete_save() -> void:
	for p in [SAVE, BAK, TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

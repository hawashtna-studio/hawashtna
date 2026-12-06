extends SceneTree
## فحص تحميل data/art.json عبر ArtDB بدون فتح اللعبة.
func _init() -> void:
	var db = load("res://core/art_db.gd")
	var t: Dictionary = db.load_table()
	print("ART entries: ", t.size())
	print("errors: ", db.last_errors().size(), " warnings: ", db.last_warnings().size())
	var sample := ["house", "pen", "goat", "saqiya", "well"]
	for k in sample:
		if t.has(k):
			print("  ", k, " -> ", t[k])
		else:
			print("  ", k, " -> MISSING")
	quit()

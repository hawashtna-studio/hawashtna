extends RefCounted
## input/interaction.gd — ترجمة اللمس إلى نية (intent) وبس.
## الدالة بتقرا الحالة الحالية (read-only) وبترجّع قرار واحد، والتنفيذ مسؤولية main.
## ترتيب الفحوص هنا هو ترتيب main.on_tap القديم بالحرف — أي تغيير في الترتيب
## بيغيّر سلوك اللعبة، فمتحرّكش سطر من غير ما tools/smoke.sh يعدّي.

const NONE := "none"
const NEST := "nest"
const REMOVE := "remove"
const EDGE := "edge"
const ANIMAL := "animal"
const WELL := "well"
const FIELD := "field"
const SELECT := "select"
const HIT_CELL := "hit_cell"
const CELL := "cell"
const MOVE := "move"

static func _r(kind: String, hide_plant: bool) -> Dictionary:
	return {"kind": kind, "hide_plant": hide_plant}

## hit: نتيجة main._hit_asset (أو null). selected: الأوبجكت المختار (أو null).
static func classify(hit, selected, remove_mode: bool, plant_open: bool) -> Dictionary:
	var hide_plant: bool = plant_open and hit == null
	if hit != null and bool(hit.get("nest", false)):
		return _r(NEST, hide_plant)
	if remove_mode:
		return _r(REMOVE, hide_plant)
	if hit != null and bool(hit.get("edge", false)):
		return _r(EDGE, hide_plant)
	if hit != null and String(hit.get("type_id", "")) != "" and selected == null:
		if Livestock.is_animal(World.objects.get(hit.oid, null)):
			return _r(ANIMAL, hide_plant)
		var tid := String(hit.get("type_id", ""))
		if tid == "well":
			return _r(WELL, hide_plant)
		if tid == "field":
			return _r(FIELD, hide_plant)
	if hit != null and (selected == null or hit == selected):
		return _r(SELECT, hide_plant)
	if hit != null:
		return _r(HIT_CELL, hide_plant)
	if selected == null:
		return _r(CELL, hide_plant)
	return _r(MOVE, hide_plant)

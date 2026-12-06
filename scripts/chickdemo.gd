extends "res://scripts/demo.gd"
## Chicken atlas demo: idle -> eat -> produce -> collect (short).

func _ready() -> void:
	await _wait(0.5)
	main.iso_camera.target_pos = Vector3(11.5, 0, 11.3)
	main.iso_camera.target_size = 2.4
	await _wait(1.2)
	var ch = null
	for o in World.objects.values():
		if o.type == "chicken":
			ch = o
			break
	var av = main.views.get(ch.id, null)
	var act = av["actor"] if av != null and av.get("actor", null) != null else null
	print("DBG view=", av != null, " actor=", act != null, " node_vis=", av.node.visible if av != null else false)
	if act != null:
		print("DBG pos=", act.global_position, " px=", act.sprite.pixel_size, " anim=", act.sprite.animation)
	_say("١) واقفة idle")
	await _wait(2.2)
	GameState.add_item("corn", 3)
	print("DBG feed=", Livestock.feed(ch.id))
	_say("٢) بتاكل eat")
	await _wait(2.2)
	print("DBG anim_eat=", act.sprite.animation if act != null else "none")
	ch.state["started_at"] = Livestock.now() - 9999.0
	World.notify_changed(ch)
	await _wait(1.6)
	_say("٣) باضت produce")
	await _wait(1.2)
	print("DBG anim_produce=", act.sprite.animation if act != null else "none", " ready=", Livestock.is_ready(ch))
	print("DBG collect=", Livestock.collect(ch.id), " egg=", int(GameState.inventory.get("egg", 0)))
	_say("٤) اتحمعت")
	await _wait(1.6)
	print("DBG done")
	get_tree().quit()

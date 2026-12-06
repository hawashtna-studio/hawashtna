extends SceneTree
## اختبار المرحلة ٤ — الاقتصاد المركزي (headless، بدون مشهد).
## ١) تطابق كل الأسعار والمكافآت مع المصدر القديم بالحرف.
## ٢) كل خصم/إضافة بيمرّ من Economy: مفيش خصم مزدوج، مفيش بيع مرتين، مفيش مكافأة مرتين.
## ٣) فحص بنيوي: مفيش ملف تاني بينادي GameState.spend_coins/add_coins غير الخزنة وEconomy.
func _initialize() -> void:
	var World = root.get_node("World")
	var Farm = root.get_node("Farm")
	var Orders = root.get_node("Orders")
	var GameState = root.get_node("GameState")
	var ItemDB = root.get_node("ItemDB")
	var Quests = root.get_node("Quests")
	await process_frame
	await process_frame
	var Eco = load("res://core/economy.gd")
	var R := {"checks": 0, "fails": 0}
	var chk := func(name: String, cond: bool, extra := "") -> void:
		R["checks"] += 1
		if not cond:
			R["fails"] += 1
			print("FAIL ", name, "  ", extra)
		else:
			print("ok   ", name)

	var n_price := 0
	var bad_price := ""
	for id in ItemDB.items.keys():
		var want := int(ItemDB.items[id].get("price", 0))
		if Eco.price_of(id) != want:
			bad_price = "%s: %d != %d" % [id, Eco.price_of(id), want]
		n_price += 1
	chk.call("سعر الشراء لكل %d عنصر مطابق" % n_price, bad_price == "", bad_price)

	var n_sell := 0
	var bad_sell := ""
	for id in ItemDB.products.keys() + ItemDB.crops.keys():
		var src: Dictionary = ItemDB.products.get(id, ItemDB.crops.get(id, {}))
		var want2 := int(src.get("sell_price", 0))
		if Eco.sell_price_of(id) != want2:
			bad_sell = "%s: %d != %d" % [id, Eco.sell_price_of(id), want2]
		n_sell += 1
	chk.call("سعر البيع لكل %d منتج مطابق" % n_sell, bad_sell == "", bad_sell)

	var n_seed := 0
	var bad_seed := ""
	for id in ItemDB.crops.keys():
		var want3 := int(ItemDB.crops[id].get("seed_cost", 0))
		if Eco.seed_cost_of(id) != want3:
			bad_seed = "%s: %d != %d" % [id, Eco.seed_cost_of(id), want3]
		n_seed += 1
	chk.call("تكلفة البذور لكل %d محصول مطابقة" % n_seed, bad_seed == "", bad_seed)

	World.reset()
	GameState.new_game()
	var pen_price: int = Eco.price_of("pen")
	var before: int = GameState.coins
	var ok_buy: bool = Eco.spend(pen_price)
	chk.call("شراء: الخصم مرة واحدة", ok_buy and GameState.coins == before - pen_price,
		"coins=%d expected=%d" % [GameState.coins, before - pen_price])
	chk.call("شراء: مفيش خصم تاني بعد العملية", GameState.coins == before - pen_price)

	var bal: int = GameState.coins
	var ok_rich: bool = Eco.spend(bal + 1)
	chk.call("رفض الشراء لما الرصيد مش كافي", not ok_rich)
	chk.call("الرصيد ما اتغيرش بعد الرفض", GameState.coins == bal)

	GameState.add_item("molokhia", 5)
	var price1: int = Eco.sell_price_of("molokhia")
	var c0: int = GameState.coins
	var sold_ok: bool = Eco.sell("molokhia", 3)
	chk.call("بيع ٣: الرصيد زاد بالقيمة الصح", sold_ok and GameState.coins == c0 + price1 * 3,
		"coins=%d expected=%d" % [GameState.coins, c0 + price1 * 3])
	chk.call("بيع: الكمية نقصت مرة واحدة", GameState.count("molokhia") == 2, str(GameState.count("molokhia")))
	var c1: int = GameState.coins
	var over: bool = Eco.sell("molokhia", 10)
	chk.call("رفض بيع أكتر من المتاح", not over)
	chk.call("الرصيد ما اتغيرش بعد الرفض", GameState.coins == c1)
	chk.call("quote البيع = سعر × كمية", Eco.sell_quote("molokhia", 2) == price1 * 2)

	var twice_a: bool = Eco.sell("molokhia", 2)
	var twice_b: bool = Eco.sell("molokhia", 2)
	chk.call("بيع نفس الكمية مرتين: التانية مرفوضة", twice_a and not twice_b)
	chk.call("مفيش رصيد زيادة من البيع المكرر", GameState.coins == c1 + price1 * 2,
		"coins=%d expected=%d" % [GameState.coins, c1 + price1 * 2])

	World.reset()
	GameState.new_game()
	GameState.level = 6   # أول توسيع بيتطلب مستوى ٢ — بنرفع المستوى عشان نختبر الخصم نفسه
	var exp_info: Dictionary = World.next_expansion()
	var exp_cost: int = Eco.expansion_cost(exp_info)
	var before_exp: int = GameState.coins
	var msg: String = World.expand()
	chk.call("توسيع الأرض: نجح", msg == "", msg)
	chk.call("توسيع الأرض: خصم مرة واحدة", GameState.coins == before_exp - exp_cost,
		"coins=%d expected=%d" % [GameState.coins, before_exp - exp_cost])

	World.reset()
	GameState.new_game()
	var field = World.add_object("field", Vector2i(6, 6), {}, false)
	var seed_cost: int = Eco.seed_cost_of("molokhia")
	var before_plant: int = GameState.coins
	# مكافآت المهام بتتصرف تلقائيًا عند أول زراعة (سلوك قديم) — بنحسبها عشان نعزل خصم البذور
	var QuestReward := {"sum": 0}
	Quests.quest_completed.connect(func(q): QuestReward["sum"] += int(q.get("coins", 0)))
	var planted: bool = Farm.plant(field.id, "molokhia")
	chk.call("زراعة: نجحت", planted)
	var want_plant: int = before_plant - seed_cost + int(QuestReward["sum"])
	chk.call("زراعة: خصم البذور مرة واحدة (+ مكافأة مهمة إن وجدت)",
		GameState.coins == want_plant,
		"coins=%d expected=%d (بذور %d، مكافآت %d)" % [GameState.coins, want_plant, seed_cost, int(QuestReward["sum"])])
	chk.call("زراعة: مفيش خصم مزدوج (الفرق = البذور بالظبط)",
		before_plant + int(QuestReward["sum"]) - GameState.coins == seed_cost,
		"delta=%d seed=%d" % [before_plant + int(QuestReward["sum"]) - GameState.coins, seed_cost])

	World.reset()
	GameState.new_game()
	Orders.new_game()
	var order: Dictionary = Orders.slots[0]["order"]
	var reward: int = int(order["coins"])
	for id in order["lines"].keys():
		GameState.add_item(String(id), int(order["lines"][id]))
	var before_del: int = GameState.coins
	var delivered: bool = Orders.deliver(0)
	chk.call("تسليم الطلب: نجح", delivered)
	chk.call("تسليم الطلب: المكافأة اتضافت مرة واحدة", GameState.coins == before_del + reward,
		"coins=%d expected=%d" % [GameState.coins, before_del + reward])
	var after_del: int = GameState.coins
	var again: bool = Orders.deliver(0)
	chk.call("تسليم نفس الطلب تاني: مرفوض", not again)
	chk.call("مفيش مكافأة مكررة", GameState.coins == after_del)

	var offenders: Array = []
	for path in _gd_files("res://core") + _gd_files("res://scripts"):
		if path.ends_with("core/game_state.gd") or path.ends_with("core/economy.gd"):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var txt := f.get_as_text()
		f.close()
		if txt.contains("GameState.spend_coins(") or txt.contains("GameState.add_coins("):
			offenders.append(path)
	chk.call("مفيش ملف برّه الخزنة/Economy بيخصم أو يضيف عملات", offenders.is_empty(), str(offenders))

	print("ECONOMY RESULT: ", "PASS" if int(R["fails"]) == 0 else "FAIL",
		"  (", R["checks"], " فحص، ", R["fails"], " فشل)")
	quit(1 if int(R["fails"]) > 0 else 0)

func _gd_files(dir_path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if d.current_is_dir():
			if not n.begins_with("."):
				out += _gd_files(dir_path.path_join(n))
		elif n.ends_with(".gd"):
			out.append(dir_path.path_join(n))
		n = d.get_next()
	d.list_dir_end()
	return out

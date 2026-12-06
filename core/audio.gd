extends Node
## Autoload: Audio — أصوات الأحداث والموسيقى. الملفات الناقصة تتجاهل بهدوء (res://audio/).
const POOL := 8
var sfx_on := true
var music_on := true
var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -10.0
	add_child(_music)
	for k in ItemDB.sounds.get("sfx", {}):
		var path := "res://audio/" + String(ItemDB.sounds["sfx"][k])
		if ResourceLoader.exists(path):
			_sfx[k] = load(path)

	_on(Farm.crop_planted, "plant")
	_on(Farm.crop_harvested, "harvest")
	_on(Farm.crop_ready, "ready")
	_on(Livestock.animal_fed, "feed")
	_on(Livestock.product_collected, "collect")
	_on(Livestock.product_ready, "ready")
	_on(Orders.order_delivered, "order_done")
	_on(GameState.level_up, "level_up")
	_on(GameState.goods_sold, "coin")
	_on(Quests.quest_completed, "quest")
	_on(World.expanded, "expand")
	_on(World.object_removed, "remove")
	World.object_added.connect(func(_o): if not World.bulk_loading: play("place"))
	get_tree().node_added.connect(func(n): if n is BaseButton: n.pressed.connect(func(): play("ui_click")))
	play_music("main")

func _on(sig: Signal, sound: String) -> void:
	sig.connect(func(_a = null, _b = null, _c = null): play(sound))

func play(sound: String, pitch_jitter: float = 0.06) -> void:
	if not sfx_on or not _sfx.has(sound):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sfx[sound]
			p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
			p.play()
			return

func play_music(name: String) -> void:
	var path := "res://audio/" + String(ItemDB.sounds.get("music", {}).get(name, ""))
	if not music_on or not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	_music.stream = s
	_music.play()

func set_music_enabled(on: bool) -> void:
	music_on = on
	if on:
		play_music("main")
	else:
		_music.stop()

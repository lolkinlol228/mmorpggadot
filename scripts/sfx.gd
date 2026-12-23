extends Node
## Звук. Действия — синтезированные звуки (tools/audio/sfx_synth.py → assets/sfx/gen), интерфейс и монеты —
## Kenney (CC0). Sfx.play("hit") — случайный вариант группы с лёгким разбросом высоты.
## Сведение: шины SFX / UI / Ambient, компрессор на эффектах и лимитер на мастере (громкие сцены не хрипят),
## один и тот же звук не чаще раза в 45 мс и не больше трёх одновременно (без «пулемёта»).
## Фон локаций — петли ветра, птиц, реки, пещеры и сверчков (set_ambience), плавно сменяются.

const DIR := "res://assets/sfx/"
const GEN := "res://assets/sfx/gen/"
const GROUPS := {
	"swing": ["gen:swing", 3], "hit": ["gen:hit", 3], "crit": ["gen:crit", 2], "hurt": ["gen:hurt", 2],
	"enemy_die": ["gen:die", 2], "step": ["gen:step", 5],
	"chop": ["gen:chop", 3], "pick": ["gen:pick", 3], "hit_stone": ["gen:pick", 3], "cut": ["gen:cut", 3],
	"splash": ["gen:splash", 2], "rustle": ["gen:rustle", 3], "anvil": ["gen:anvil", 2],
	"pickup": ["handlesmallleather", "handlesmallleather2"],
	"coins": ["handlecoins", "handlecoins2"],
	"shimmer": ["impactglass_light_000", "impactglass_light_001"],
	"bell": ["impactbell_heavy_000", "impactbell_heavy_001", "impactbell_heavy_002"],
	"equip_metal": ["metalclick", "metallatch"],
	"equip_cloth": ["cloth1", "cloth2", "cloth3", "beltHandle1"],
	"click": ["click_001", "click_002"],
	"hover": ["select_001", "select_002"],
	"open": ["bookopen"],
	"close": ["bookclose"],
	"invite": ["open_001"],
	"confirm": ["confirmation_001", "confirmation_002"],
	"error": ["error_001", "error_004"],
	"toggle": ["toggle_001"],
	"drop": ["drop_002"],
}
const UI_GROUPS := ["click", "hover", "open", "close", "invite", "confirm", "error", "toggle"]
## громкость групп (дБ): удары громче, шаги и шорохи тише
const VOLUME := {"step": -20.0, "hover": -16.0, "click": -8.0, "swing": -11.0, "hit": -5.0, "crit": -2.0,
	"hurt": -4.0, "enemy_die": -7.0, "chop": -5.0, "pick": -7.0, "hit_stone": -7.0, "cut": -8.0, "splash": -9.0,
	"rustle": -11.0, "anvil": -9.0, "bell": -4.0}
const AMBIENT := ["amb_wind", "amb_birds", "amb_river", "amb_cave", "amb_crickets"]
const POOL := 16

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}                  # группа -> время последнего запуска (мс)
var _amb := {}                   # петля -> AudioStreamPlayer
var _amb_target := {}            # петля -> целевая громкость (дБ)


func _ready() -> void:
	_buses()
	for g in GROUPS:
		var list: Array = []
		var spec: Array = GROUPS[g]
		if str(spec[0]).begins_with("gen:"):
			for i in int(spec[1]):
				var path: String = GEN + str(spec[0]).trim_prefix("gen:") + "_%d.wav" % i
				if ResourceLoader.exists(path):
					list.append(load(path))
		else:
			for f in spec:
				var path: String = DIR + str(f).to_lower() + ".ogg"
				if ResourceLoader.exists(path):
					list.append(load(path))
		_streams[g] = list
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for name in AMBIENT:
		var a := AudioStreamPlayer.new()
		a.bus = "Ambient"
		a.volume_db = -60.0
		var path: String = GEN + name + ".wav"
		if ResourceLoader.exists(path):
			a.stream = load(path)
		add_child(a)
		_amb[name] = a
		_amb_target[name] = -60.0


## Шины: эффекты с компрессором, интерфейс, фон; лимитер на мастере.
func _buses() -> void:
	if AudioServer.get_bus_index("SFX") != -1:
		return
	for b in [["SFX", -1.0], ["UI", -3.0], ["Ambient", -6.0]]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_volume_db(i, b[1])
		AudioServer.set_bus_send(i, "Master")
	var comp := AudioEffectCompressor.new()
	comp.threshold = -14.0
	comp.ratio = 3.0
	comp.attack_us = 2000.0
	comp.release_ms = 120.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), comp)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)


func play(group: String, volume_db := 0.0, pitch := 1.0, jitter := true) -> void:
	var list: Array = _streams.get(group, [])
	if list.is_empty() or DisplayServer.get_name() == "headless":
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(group, -1000)) < 45:
		return                                            # тот же звук только что прозвучал
	var busy := 0
	for pl in _players:
		if pl.playing and pl.get_meta("group", "") == group:
			busy += 1
	if busy >= 3:
		return
	_last[group] = now
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = list.pick_random()
	p.bus = "UI" if group in UI_GROUPS else "SFX"
	p.set_meta("group", group)
	p.volume_db = VOLUME.get(group, -6.0) + volume_db
	p.pitch_scale = pitch * (randf_range(0.92, 1.08) if jitter else 1.0)
	p.play()


## Звук в мире: тише с расстоянием от своего героя (по кривой), далеко — не слышно.
func play_at(group: String, pos: Vector2, listener: Vector2, pitch := 1.0) -> void:
	var d := pos.distance_to(listener)
	if d > 420.0:
		return
	play(group, linear_to_db(clampf(1.0 - d / 420.0, 0.05, 1.0)) * 1.4, pitch)


## Фон по месту героя: какие петли звучат и насколько громко; смена — плавная.
func set_ambience(region: String, near_water: float, night: float) -> void:
	var t := {"amb_wind": -60.0, "amb_birds": -60.0, "amb_river": -60.0, "amb_cave": -60.0, "amb_crickets": -60.0}
	match region:
		"town", "cross":
			t.amb_birds = -16.0
			t.amb_wind = -24.0
		"meadow":
			t.amb_birds = -12.0
			t.amb_wind = -17.0
		"forest":
			t.amb_wind = -13.0
			t.amb_birds = -17.0
		"sands":
			t.amb_wind = -8.0
		"sky":
			t.amb_wind = -7.0
		"foundry":
			t.amb_wind = -22.0
		"sunken":
			t.amb_wind = -18.0
		"tract":
			t.amb_wind = -11.0
			t.amb_birds = -19.0
		"swamp":
			t.amb_wind = -16.0
			t.amb_crickets = -18.0
		"arena":
			t.amb_wind = -10.0
		"cave", "mine":
			t.amb_cave = -8.0
	if region in ["town", "cross", "meadow", "forest"]:
		t.amb_birds -= night * 20.0                       # ночью птицы стихают, слышны сверчки
		t.amb_crickets = lerpf(-60.0, -15.0, night)
	t.amb_river = lerpf(-60.0, -11.0, clampf(near_water, 0.0, 1.0))
	_amb_target = t


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for name in _amb:
		var a: AudioStreamPlayer = _amb[name]
		if a.stream == null:
			continue
		var target: float = _amb_target.get(name, -60.0)
		a.volume_db = move_toward(a.volume_db, target, delta * 14.0)
		if a.volume_db > -55.0 and not a.playing:
			a.play(randf() * 4.0)
		elif a.volume_db <= -59.0 and a.playing:
			a.stop()


## Мега-дроп: колокола по нотам мажорного аккорда.
func fanfare(rarity: int) -> void:
	var notes := [1.0, 1.26, 1.5, 2.0, 2.52]
	var count := clampi(rarity - 1, 3, notes.size())
	for i in count:
		get_tree().create_timer(i * 0.13).timeout.connect(_note.bind(notes[i], i))
	get_tree().create_timer(count * 0.13).timeout.connect(func():
		_last.erase("shimmer")
		play("shimmer", 0.0, 1.2, false))


## Одна нота колокола нужной высоты: трубы пещеры, загадки.
func tone(pitch: float) -> void:
	_note(pitch, 0)


func _note(pitch: float, i: int) -> void:
	_last.erase("bell")                                   # аккорд: колокола не глушат друг друга
	play("bell", -2.0 - i, pitch, false)

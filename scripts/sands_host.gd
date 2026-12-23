extends "res://scripts/riddle_base.gd"
## Хост Стеклянных песков: жар и тень, камень из отражения, два водоноса, дверь первого мастера.

const Sands := preload("res://scripts/sands.gd")
const Cross := preload("res://scripts/crossroads.gd")
const Moves := preload("res://scripts/sands_moves.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Wake := preload("res://scripts/stone_wake.gd")
const SUN := 1.05                    # жара в секунду на солнце: до полного около полутора минут
const SKIN := 0.55                   # с бурдюком жар копится вдвое медленнее
const COOL := 7.0                    # в тени
const NIGHT := 3.0
const AWAY := 12.0
const FULL := 100.0
const LEAST := 0.3                   # ниже этой доли здоровья жар не опускает
const STAND := 2500                  # мс: столько стоят на месте камня
const COPY_AGAIN := 45000            # мс: через столько двойник водоноса возвращается
const LOCK := 8000                   # мс: после ошибки стена молчит
const BOSS_KEY := "kill:boss_mirror"
const DOOR_KEY := "secret:first_master"
const SKIN_KEY := "secret:waterskin"

var heat := {}                       # pid -> 0..100
var shown := {}                      # pid -> [жар, в тени, бурдюк], что уже знает клиент
var burn_at := {}
var stand := {}                      # pid -> [место, с какого времени]
var liar := -1                       # который из двух водоносов ненастоящий
var liar_at := 0
var arch_at := 0
var last := 0


func door() -> int:
	return absi(world_seed() * 13 + 5) % Sands.ARCHES.size()


func welcome(pid: int) -> void:
	send(pid)


func send(pid: int) -> void:
	host._to(pid, "c_secret", ["sands", {"door": door(), "liar": liar if last >= liar_at else -1}])


func _send_all() -> void:
	for pid in host.players:
		send(pid)


func tick(t: int) -> void:
	var delta := clampf((t - last) / 1000.0, 0.0, 0.5) if last > 0 else 0.0
	var back: bool = liar == -1 or (liar_at > 0 and t >= liar_at)
	last = t
	if back:
		liar = randi() % 2
		liar_at = 0
		_send_all()
	for pid in heat.keys():
		if not host.players.has(pid):
			for d in [heat, shown, burn_at, stand]:
				d.erase(pid)
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.has("hp"):
			_warm(pid, p, t, delta)
			_stand(pid, p, t)


# ---------- жар ----------

## Тень от навеса, стены и глыбы, а в бою ещё и тень самого Зеркального.
func shaded(at: Vector2) -> bool:
	return Sands.shaded(at) or host.enemies.values().any(func(e): return e.kind == Moves.BOSS and at.distance_to(e.pos + Moves.SHADOW) <= Moves.SHADOW_R)


func _warm(pid: int, p: Dictionary, t: int, delta: float) -> void:
	var here := Sands.inside(p.pos)
	var was := float(heat.get(pid, 0.0))
	if not here and was <= 0.0:
		if shown.has(pid):
			shown.erase(pid)
			host._to(pid, "c_secret", ["sands_warm", []])
		return
	var skin: bool = SKIN_KEY in p.get("firsts", [])
	var cool := here and shaded(p.pos)
	var night: bool = World.night > 0.5
	var step := -AWAY if not here else -COOL if cool else -NIGHT if night else SUN * (SKIN if skin else 1.0)
	var now := clampf(was + step * delta, 0.0, FULL) if int(p.hp) > 0 else 0.0
	heat[pid] = now
	if here and now >= FULL and int(p.hp) > 0 and t >= int(burn_at.get(pid, 0)):
		burn_at[pid] = t + 2000
		host._to(pid, "c_hero_effect", ["slow", 2.1, Vector2.ZERO])
		var least := ceili(float(p.max_hp) * LEAST)
		if int(p.hp) > least:
			var loss := mini(int(p.hp) - least, maxi(1, roundi(float(p.max_hp) * 0.02)))
			p.hp -= loss
			host._all("c_hp", [pid, p.hp, p.max_hp, -loss])
		if was < FULL:
			tell(pid, "Жар! Ноги вязнут, силы уходят. В тень или к рососборнику.", Color.ORANGE)
	var view := [roundi(now), cool, skin, night]
	if shown.get(pid, []) != view:
		shown[pid] = view
		host._to(pid, "c_secret", ["sands_warm", view])


func _drink(pid: int) -> void:
	heat[pid] = 0.0
	host._all("c_world_pulse", [host.players[pid].pos, 24.0, Color(0.5, 0.85, 1.0)])
	tell(pid, "Роса холодная. Жар отступил.", Color(0.6, 0.9, 1.0))


# ---------- камень, которого не видно ----------

func _stand(pid: int, p: Dictionary, t: int) -> void:
	if p.pos.distance_to(Sands.STONE) > 30.0 or int(p.hp) <= 0 or Stones.awake(p, "sands"):
		stand.erase(pid)
		return
	if not stand.has(pid) or stand[pid][0].distance_to(p.pos) > 3.0:
		stand[pid] = [p.pos, t]
		host._all("c_world_pulse", [Sands.STONE, 24.0, Color(0.5, 0.9, 0.88)])
	elif t - int(stand[pid][1]) >= STAND:
		stand.erase(pid)
		Wake.wake(host, pid, "sands")
		tell(pid, "Ты встал на его место, и камень поверил отражению.", GOLD)


# ---------- кнопки ----------

func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	match what:
		"dew":
			if i >= 0 and i < Sands.DEW.size() and p.pos.distance_to(Sands.DEW[i]) <= REACH:
				_drink(pid)
		"twin":
			if _by_twin(p, i):
				tell(pid, "Ильяс: «%s»" % ["Я тут двадцать лет воду ношу! А этот вылез из стекла и моим голосом говорит.", "Не верь ему! Слова у нас одни. Смотри не на рот, смотри под ноги."][i])
		"trust":
			if _by_twin(p, i):
				_trust(pid, p, i)
		"arch":
			if i >= 0 and i < Sands.ARCHES.size() and p.pos.distance_to(Sands.ARCHES[i]) <= REACH:
				_arch(pid, p, i)
		"zahra":
			if p.pos.distance_to(Sands.ZAHRA) <= REACH * 1.3:
				talk(pid, "Захра", "«%s»" % _zahra(p))
		"buried":
			if p.pos.distance_to(Sands.BURIED) <= REACH:
				_share(pid, Sands.BURIED, "secret:buried", "Стоянка под стеклом", 140, {"cobalt_ore": 2, "gem": 1}, "Под стеклом стоят повозки, и вода в колодце не шелохнётся. На борту нацарапано: «Звон шёл с востока. Песок запел и потёк».")


func _by_twin(p: Dictionary, i: int) -> bool:
	return i in [0, 1] and p.pos.distance_to(Sands.TWINS[i]) <= REACH


func _trust(pid: int, p: Dictionary, i: int) -> void:
	if SKIN_KEY in p.get("firsts", []):
		tell(pid, "Ильяс: «Бурдюк не течёт? Вот и носи. Двойник ещё ходит, да меня уже не спутаешь».")
	elif last < liar_at:
		tell(pid, "Второй ещё не вернулся. Подожди: в одиночку они оба честные.")
	elif i != liar:
		_share(pid, Sands.TWINS[i], SKIN_KEY, "Настоящий Ильяс", 120, {"rich_hide": 2}, "Ильяс снял с плеча бурдюк: «Под ноги посмотрел? Молодец». Теперь жар копится вдвое медленнее, навсегда.")
	else:
		liar_at = last + COPY_AGAIN
		var e: Dictionary = host.enemies[host.host_enemies.spawn_at("glass_double", host.Sites.open_point(World, Sands.TWINS[i] + Vector2(0, 26)), maxi(17, int(p.level)), "warrior", true)]
		host.combat.provoked(e, pid)
		tell(pid, "Водонос пошёл трещинами и бросился на тебя! Стекло не отбрасывает тени.", Color.ORANGE)
		_send_all()


func _zahra(p: Dictionary) -> String:
	var firsts: Array = p.get("firsts", [])
	if DOOR_KEY in firsts:
		return "Значит, мастер ещё жив и ушёл дальше. А я-то каждый день стучала в эту стену"
	if BOSS_KEY in firsts:
		return "Осколок от хозяина печи у тебя? Мастер запирал дверь таким. Дверь видно только в стекле, что лежит под стеной"
	if not Stones.awake(p, "sands"):
		return "Жар не терпи: тень и роса его снимают, а ночью солнца нет. И взгляни на стекло у дороги. В нём стоит камень, которого наверху нет"
	return "Печь топили солнцем, девять зеркал было. Одно встало и пошло. Их в бою бывает четверо, а тень всегда одна"


func _arch(pid: int, p: Dictionary, i: int) -> void:
	if DOOR_KEY in p.get("firsts", []):
		tell(pid, "Мастерская пуста: на столе остался след от чертежа." if i == door() else "Глухой камень.")
	elif BOSS_KEY not in p.get("firsts", []):
		tell(pid, "Над аркой паз под осколок зеркала. Такой носит в себе хозяин Солнечной печи.")
	elif last < arch_at:
		tell(pid, "Стена ещё звенит. Подожди.")
	elif i == door():
		var who: String = Cross.MASTERS[Cross.masters(world_seed())[0]]
		_share(pid, Sands.ARCHES[i], DOOR_KEY, "Первый мастер: " + who, 260, {"gem": 2, "star_iron": 3}, "Осколок лёг в паз, и камень отошёл. Мастерская! На столе первый кусок чертежа колокола.")
		for other in host.players:
			if DOOR_KEY in host.players[other].get("firsts", []):
				Story.show(host, other, "story:first_master")
	else:
		arch_at = last + LOCK
		tell(pid, "Глухой камень. Стекло под ногами треснуло, и из него полезли двойники! Дверь ищи в отражении.", Color.ORANGE)
		for k in 2:
			var at: Vector2 = host.Sites.open_point(World, Sands.ARCHES[i] + Vector2(-40 + 80 * k, 66))
			var eid: int = host.host_enemies.spawn_at("glass_double", at, maxi(18, int(p.level)), "warrior", true)
			host.combat.provoked(host.enemies[eid], pid)

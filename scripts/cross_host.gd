extends "res://scripts/riddle_base.gd"
## Хост: дела Перекрёстка. Напёрсточник, которого надо поймать за руку, следы трёх мастеров и кулачный круг (arena.gd).

const Cross := preload("res://scripts/crossroads.gd")
const BET := 20
const FINE := 60
const SHOW := 1200                   # мс: сначала показывает шарик
const SWAP := 620
const SWAPS := 6
const PICK := 20000                  # мс на выбор
const SULK := 15000                  # обиделся: столько не играет

var arena = preload("res://scripts/arena.gd").new():
	get:
		arena.host = host
		return arena
var game := {}                       # pid, at, ball, swaps, slip, sleeve
var sulk := 0
var dial := []
var last := 0


func welcome(pid: int) -> void:
	host._to(pid, "c_secret", ["cross", {"dial": _dial(), "shell": _public()}])


func _dial() -> Array:
	if dial.is_empty():
		dial = Cross.scrambled(world_seed())
	return dial


## Что видно всем: где шарик ушёл в рукав, видно только по движению, поэтому клиент знает всю игру.
func _public() -> Dictionary:
	return game.duplicate()


func arena_view(data: Dictionary) -> void:
	host._all("c_secret", ["cross_arena", data])


func handle(pid: int, what: String, i: int) -> void:
	var p: Dictionary = host.players[pid]
	var near := func(at: Vector2, r := REACH) -> bool: return p.pos.distance_to(at) <= r
	match what:
		"gong":
			if near.call(Cross.GONG):
				arena.gong(pid, last)
		"bout":
			if near.call(Cross.O + Vector2(812, 682)):
				arena.bout(pid, last)
		"shell":
			if near.call(Cross.TABLE, 80.0):
				_play(pid, p)
		"cup":
			if near.call(Cross.TABLE, 80.0):
				_cup(pid, i)
		"sleeve":
			if near.call(Cross.TABLE, 90.0):
				_grab(pid, p, i)
		"ledger":
			if near.call(Cross.O + Vector2(690, 490)):
				talk(pid, "Агата", "Агата раскрывает весовую книгу: «Ночь после третьего удара. Три мастера сдали на вес по куску чертежа и забрали обратно: Аглая, знак ковш; Тихон, знак клещи; Остап, знак молот. Кто какой дорогой ушёл, не записано»")
				_note(pid)
		"tell":
			if i >= 0 and i < 3 and near.call([Cross.O + Vector2(996, 400), Cross.O + Vector2(786, 672), Cross.O + Vector2(520, 392)][i]):
				talk(pid, ["Савва", "Марта", "Бруно"][i], clue(i))
				_note(pid)
		"mark":
			if i >= 0 and i < 3 and near.call(Cross.SIGNS[i]):
				_turn(pid, i)


func tick(t: int) -> void:
	last = t
	arena.tick(t)
	if not game.is_empty() and t > int(game.at) + SHOW + SWAP * SWAPS + PICK:
		_clear()
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if p.pos.distance_to(Cross.SCALES) < 90.0 and "story:luck" not in p.get("firsts", []):
			Story.show(host, pid, "story:luck")


# ---------- напёрстки ----------

func _play(pid: int, p: Dictionary) -> void:
	if "secret:shells" in p.get("firsts", []):
		tell(pid, "Лис: «С тобой больше не играю. У тебя глаз как у кошки».")
	elif not game.is_empty():
		tell(pid, "Лис: «Не торопись, партия ещё идёт».")
	elif last < sulk:
		tell(pid, "Лис обиженно протирает стаканы. Подожди немного.")
	elif int(p.coins) < BET:
		tell(pid, "Лис: «Без %d монет не играю»." % BET)
	else:
		p.coins -= BET
		host._send_self(pid)
		game = {"pid": pid, "at": last, "ball": randi_range(0, 2), "swaps": [], "slip": randi_range(2, SWAPS - 1), "sleeve": randi_range(0, 2)}
		for k in SWAPS:
			game.swaps.append([[0, 1], [1, 2], [0, 2]].pick_random())
		tell(pid, "Лис: «Следи за шариком! Угадаешь стакан, верну вдвое».")
		_send_all()


func _send_all() -> void:
	host._all("c_secret", ["cross_shell", _public()])


func _clear() -> void:
	game = {}
	_send_all()


func _open(pid: int) -> bool:
	return not game.is_empty() and int(game.pid) == pid and last >= int(game.at) + SHOW + SWAP * SWAPS


## Под стаканами шарика нет никогда: он уже в рукаве.
func _cup(pid: int, i: int) -> void:
	if not _open(pid) or i < 0 or i > 2:
		return
	tell(pid, "Пусто! Лис ловко поднимает другой стакан: шарик там. Но он был в руке, а не под стаканом. Смотри не на стаканы, а куда шарик пропадает.", Color.ORANGE)
	_clear()


func _grab(pid: int, p: Dictionary, i: int) -> void:
	if not _open(pid) or i < 0 or i > 2:
		return
	var right: bool = i == int(game.sleeve)
	_clear()
	if right:
		_share(pid, Cross.TABLE, "secret:shells", "Напёрсточник пойман", 150, {"gem": 1}, "Шарик выкатился на стол! Площадь хохочет, Лис возвращает деньги всем, кого обманул.")
		return
	p.coins = maxi(0, int(p.coins) - FINE)
	host._send_self(pid)
	sulk = last + SULK
	tell(pid, "Там пусто. Лис кричит на всю площадь, и ты платишь %d монет за обиду. Следи, куда блеснёт шарик, когда он меняет стаканы." % FINE, Color.ORANGE)


# ---------- следы мастеров ----------

func clue(i: int) -> String:
	var who: Array = Cross.masters(world_seed())              # запад, север, юг
	match i:
		0: return "«Помню одного. Купил у меня четыре бурдюка: впереди, говорит, ни капли воды, одно стекло. На сумке был выжжен %s»." % Cross.MARKS[who[0]]
		1: return "«Знак %s? Был такой. Глянул на дорогу к скалам, побелел и отвернулся: высоты боялся до дрожи»." % Cross.MARKS[who[2]]
	return "«Они поссорились и разошлись по трём дорогам, каждый своей. Просили поставить их знаки на столбах, да я побоялся. Поставишь ты, скажу, зачем»."


func _note(pid: int) -> void:
	tell(pid, "На столбах трёх дорог висят знаки, но не те. Поверни их так, чтобы каждый мастер стоял у своей дороги.", Color(0.78, 0.86, 1.0))


func _turn(pid: int, i: int) -> void:
	if _dial() == Cross.masters(world_seed()):
		tell(pid, "Знаки стоят верно.")
		_masters(pid)
		return
	dial[i] = (int(dial[i]) + 1) % 3
	host._all("c_secret", ["cross_dial", dial])
	host._all("c_world_pulse", [Cross.SIGNS[i], 24.0, GOLD])
	if dial == Cross.masters(world_seed()):
		_masters(pid)
	else:
		tell(pid, "%s: теперь здесь %s." % [Cross.ROADS[i], Cross.MARKS[dial[i]]])


func _masters(pid: int) -> void:
	if "secret:masters" not in host.players[pid].get("firsts", []):
		_share(pid, host.players[pid].pos, "secret:masters", "Следы трёх мастеров", 160, {"gem": 1, "ingot": 3}, "Три знака встали на свои дороги. Теперь ясно, где искать каждого мастера.")


func _page(pid: int, p: Dictionary) -> void:
	if "secret:masters" in p.get("firsts", []):
		Story.show(host, pid, "story:masters")

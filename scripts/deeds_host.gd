extends "res://scripts/riddle_base.gd"
## Хост: решения героя в разговоре и то, чем они оборачиваются позже. Дела и цены — deeds.gd, окно — deed_window.gd.

const Deeds := preload("res://scripts/deeds.gd")
const Questions := preload("res://scripts/town_questions.gd")
const DAYS := 1440                   # секунд до последствий судьбы колокола: три игровых дня
const PAUSE := 45000                 # мс между листками, чтобы новости не сыпались разом

var bell_at := -1.0
var next_at := {}                    # герой -> когда можно показать следующий листок; очередь общая с вехами (feats_host.gd)
var look_at := {}                    # герой -> когда снова проверить его память: каждый кадр незачем


## i — номер дела * 10 + номер варианта.
func handle(pid: int, what: String, i: int) -> void:
	if what != "deed" or i < 0 or i % 10 > 1 or i / 10 >= Deeds.LIST.size():
		return
	var p: Dictionary = host.players[pid]
	var row: Dictionary = Deeds.LIST[i / 10]
	var firsts: Array = p.get_or_add("firsts", [])
	if int(p.hp) <= 0 or row.need not in firsts or Deeds.chosen(i / 10, firsts) != "":
		return
	if not Questions.places(row.who).any(func(at): return p.pos.distance_to(at) <= Questions.NEAR):
		return
	Story.show(host, pid, "deed:%s:%s" % [row.id, row.ways[i % 10][0]])
	host._send_self(pid)
	if row.id == "eve":
		host.land.riddles.eve.decided(pid, "deed:eve:" + str(row.ways[i % 10][0]))


func tick(t: int) -> void:
	for pid in host.players:
		var p: Dictionary = host.players[pid]
		if not p.has("hp") or int(p.hp) <= 0 or World.region_at(p.pos) not in ["town", "cross"] or t < maxi(int(next_at.get(pid, 0)), int(look_at.get(pid, 0))):
			continue
		look_at[pid] = t + 2000
		var key := Deeds.echo(p.get("firsts", []))
		if key == "":
			key = _bell(p.get("firsts", []))
		if key != "" and Story.show(host, pid, key):
			next_at[pid] = t + PAUSE
			host._send_self(pid)


func _bell(firsts: Array) -> String:
	if World.bell == "" or "secret:bell_fate" not in firsts or "story:%s_later" % World.bell in firsts:
		return ""
	if bell_at < 0.0:
		bell_at = float(Save.load_world().get("bell_at", 0.0))
	return "story:%s_later" % World.bell if Time.get_unix_time_from_system() - bell_at >= DAYS else ""

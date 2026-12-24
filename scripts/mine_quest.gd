extends RefCounted

const EVENTS := ["fisher", "smith", "shell", "interrupt", "warden"]
const GOALS := [1, 1, 3, 2, 1]
const XP := [400, 400, 1200, 1200, 4000]
const TASKS := ["Расспросить Рыбака у Пристани", "Показать Горну осколок ядра",
	"Победить панцирников", "Прервать звон звонаря", "Победить Колокольного Стража"]

static func sanitize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		raw = {}
	var step := clampi(int(raw.step), 0, 5) if raw.get("step") is float or raw.get("step") is int else 0
	var count := 0
	if step < 5 and (raw.get("count") is int or raw.get("count") is float):
		count = clampi(int(raw.count), 0, GOALS[step] - 1)
	# «Путь героя» (journey.gd) хранится здесь же; ветераны, уже победившие Голема, его не проходят
	var journey: int = clampi(int(raw.journey), 0, 8) if raw.get("journey") is float or raw.get("journey") is int else (8 if raw.get("golem") == true else 0)
	var jcount: int = clampi(int(raw.jcount), 0, 99) if raw.get("jcount") is float or raw.get("jcount") is int else 0
	return {"step": step, "count": count, "golem": raw.get("golem") == true, "journey": journey, "jcount": jcount}


static func progress(q: Dictionary, event: String) -> bool:
	if q.step >= EVENTS.size() or EVENTS[q.step] != event:
		return false
	q.count += 1
	if q.count >= GOALS[q.step]:
		q.step += 1
		q.count = 0
	return true


static func objective(q: Dictionary) -> String:
	if q.step >= EVENTS.size():
		return "Колокольный Страж побеждён"
	return "%d/5 · %s (%d/%d)" % [q.step + 1, TASKS[q.step], q.count, GOALS[q.step]]


static func has_shard(p: Dictionary) -> bool:
	return p.inv.any(func(item): return item.base == "golem_shard")


static func dialogue(actor: String, opened: bool, p: Dictionary) -> String:
	var q: Dictionary = p.quests
	if actor == "fisher":
		if not opened:
			return "Тут шахта была, да её залило. Говорят, пока Голем в лугах ходит, вода не уйдёт. Мне-то что, рыбе нравится."
		var news := "Голема, говорят, завалили? То-то у меня вода ушла!" if q.golem else "Тут без тебя Голема завалили, и вода ушла!"
		return news + " Вон, проход открылся. Камень от Голема остался? Снеси его Горну в Брод, он в рудах понимает."
	if not opened or q.step == 0:
		return "Голема бы свалить, он в лугах бродит. Потом сходи на Пристань к Рыбаку, спроси, что с водой. А мне принеси кусок от Голема, поглядим."
	if q.step == 1 and not has_shard(p):
		return "А кусок от Голема где? Он там каждому достаётся, кто дрался. Нет своего, у друга выменяй."
	if q.step == 1:
		return "Стой, это же отцово клеймо! Выходит, он Голема и сделал, чтоб в шахту никто не лез. Что там такое? Ладно, давай оружие улучшу: надень его и открой у верстака «Перековка, разбор»."
	return "Так это ж руда из той шахты! Давай оружие улучшу: надень его и открой у верстака «Перековка, разбор». А в шахту зови друзей, там панцирники, один не ходи."

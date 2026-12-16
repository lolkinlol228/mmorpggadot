extends Container
## Делает любой ряд или карточку «вещью»: при наведении показывает полную подсказку предмета.

var item := {}
var note := ""           # строка под подсказкой: «Есть 5, нужно 2»


func setup(it: Dictionary, text := "") -> void:
	item = it
	note = text
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = "tip:%d" % hash([it.get("base"), it.get("uid"), text])


func _make_custom_tooltip(_text: String) -> Object:
	return load("res://scripts/item_slot.gd").make_item_tooltip(item, note)

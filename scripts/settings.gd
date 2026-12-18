extends Node
## Настройки игрока (user://settings.cfg): окно, разрешение, сколько мира видно, чёткость пикселей,
## вертикальная синхронизация, громкость по шинам. Применяются при запуске и сразу при изменении.

const PATH := "user://settings.cfg"
const MODES := ["Окно", "Полный экран", "Эксклюзивный полный экран"]
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
## сколько мира видно: базовый размер картинки, который растягивается на экран
const VIEWS := [["Крупно", Vector2i(640, 360)], ["Обычно", Vector2i(800, 450)], ["Далеко", Vector2i(960, 540)]]
const CHATS := ["Гаснут сами", "Видны всегда", "Скрыты до Enter"]
const MAPS := ["Вся локация", "Рядом с героем", "Прозрачная", "Скрыта"]
const BUSES := {"master": "Master", "sfx": "SFX", "ambient": "Ambient", "ui": "UI"}

var data := {"mode": 0, "resolution": 0, "view": 0, "pixel_perfect": true, "vsync": true,
	"chat": 0, "map": 0, "master": 80, "sfx": 100, "ambient": 70, "ui": 80, "pins": []}   # pins: закреплённые путевые камни


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in data:
			data[k] = cfg.get_value("settings", k, data[k])
	if not data.pins is Array:
		data.pins = []
	data.pins = data.pins.filter(func(v): return v is String and v.length() < 20)
	if data.resolution == 0 and not cfg.has_section_key("settings", "resolution"):
		data.resolution = _fit_resolution()                 # первый запуск: самое большое окно, что влезает
	apply.call_deferred()


## Наибольшее разрешение из списка, которое помещается на экран с запасом под рамку и панель задач.
func _fit_resolution() -> int:
	var screen := DisplayServer.screen_get_usable_rect().size
	var best := 0
	for i in RESOLUTIONS.size():
		if RESOLUTIONS[i].x <= screen.x - 40 and RESOLUTIONS[i].y <= screen.y - 60:
			best = i
	return best


func set_value(key: String, value) -> void:
	data[key] = value
	apply()
	var cfg := ConfigFile.new()
	for k in data:
		cfg.set_value("settings", k, data[k])
	cfg.save(PATH)


func apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var root := get_tree().root
	root.content_scale_size = VIEWS[clampi(int(data.view), 0, VIEWS.size() - 1)][1]
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if data.pixel_perfect else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
	var mode: int = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][clampi(int(data.mode), 0, 2)]
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	var test_run := Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("--winsize") or str(a) == "--background")
	if mode == DisplayServer.WINDOW_MODE_WINDOWED and not test_run:
		var size: Vector2i = RESOLUTIONS[clampi(int(data.resolution), 0, RESOLUTIONS.size() - 1)]
		if DisplayServer.window_get_size() != size:
			DisplayServer.window_set_size(size)
			var screen := DisplayServer.screen_get_usable_rect()
			DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)
	for key in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		if bus != -1:
			var v := clampf(float(data[key]) / 100.0, 0.0, 1.0)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)) + (0.0 if key == "master" else _base_db(key)))
			AudioServer.set_bus_mute(bus, v <= 0.001)


## Своя громкость шины из сведения (sfx.gd), поверх которой работает ползунок.
func _base_db(key: String) -> float:
	return {"sfx": -1.0, "ambient": -6.0, "ui": -3.0}.get(key, 0.0)

extends Control
## 메인: 테두리 없는 투명 창 위에 책 UI 를 띄운다.
## - 오른쪽 탭 레일로 페이지 전환
## - 책 테두리를 드래그해서 창 이동
## - 최소화 버튼 → 솥 위젯(최소화 UI), 닫기 버튼 → 저장 후 종료

const MAIN_SIZE := Vector2i(542, 298)
const MINI_SIZE := Vector2i(128, 152)

@onready var book: Control = $Book
@onready var base: TextureRect = $Book/Base
@onready var pages: Control = $Book/Pages
@onready var tabs: Array[Node] = $Book/Tabs.get_children()
@onready var settings_page = $Book/Pages/SettingsPage
@onready var mini = $Mini

var _scale := 3
var _always_on_top := false
var _dragging := false
var _drag_mouse := Vector2i.ZERO
var _drag_window := Vector2i.ZERO


func _ready() -> void:
	for t in tabs:
		t.pressed.connect(_select_tab.bind(t))
	_select_tab(tabs[0])
	$Book/MinimizeButton.pressed.connect(_enter_mini)
	$Book/CloseButton.pressed.connect(_quit)
	base.gui_input.connect(_on_drag_input)
	mini.drag_input.connect(_on_drag_input)
	mini.restore_requested.connect(_exit_mini)
	settings_page.always_on_top_toggled.connect(func(on: bool):
		_always_on_top = on
		get_window().always_on_top = on)

	_scale = _fit_scale(MAIN_SIZE)
	_apply_window(MAIN_SIZE, _scale)
	var usable := _usable_rect()
	get_window().position = usable.position + (usable.size - get_window().size) / 2
	_handle_dev_args()


## 개발용: godot --path . -- --tab=1 --mini --screenshot=out.png
func _handle_dev_args() -> void:
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tab="):
			_select_tab(tabs[int(a.get_slice("=", 1))])
		elif a == "--book":
			$Book/Pages/CraftPage/RecipeBook.show()
		elif a == "--mini":
			_enter_mini()
		elif a.begins_with("--select="):
			for id in a.get_slice("=", 1).split(","):
				Game.select_material(id)
		elif a == "--craft":
			Game.start_craft()
		elif a.begins_with("--elapsed="):
			Game.craft_started -= float(a.get_slice("=", 1))
		elif a.begins_with("--screenshot="):
			shot = a.get_slice("=", 1)
	if shot != "":
		for i in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save()


func _select_tab(tab: RailTab) -> void:
	for t in tabs:
		t.selected = t == tab
	for p in pages.get_children():
		p.visible = p.name == tab.page_name


# ---------- 창 크기 / 최소화 ----------

func _usable_rect() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())


## 화면에 들어가는 가장 큰 정수 배율 (픽셀아트가 뭉개지지 않도록).
func _fit_scale(content: Vector2i) -> int:
	var usable := _usable_rect()
	var s := int(minf(usable.size.x * 0.9 / content.x, usable.size.y * 0.9 / content.y))
	return clampi(s, 1, 6)


func _apply_window(content: Vector2i, s: int) -> void:
	var win := get_window()
	win.content_scale_size = content
	win.min_size = content
	win.size = content * s


func _enter_mini() -> void:
	var win := get_window()
	var right := win.position.x + win.size.x
	book.hide()
	mini.show()
	_apply_window(MINI_SIZE, maxi(_scale - 1, 1))
	win.position = Vector2i(right - win.size.x, win.position.y)
	win.always_on_top = true


func _exit_mini() -> void:
	var win := get_window()
	var right := win.position.x + win.size.x
	mini.hide()
	book.show()
	_apply_window(MAIN_SIZE, _scale)
	var usable := _usable_rect()
	win.position = Vector2i(
		clampi(right - win.size.x, usable.position.x, usable.end.x - win.size.x),
		clampi(win.position.y, usable.position.y, usable.end.y - win.size.y))
	win.always_on_top = _always_on_top


func _quit() -> void:
	Game.save()
	get_tree().quit()


# ---------- 창 드래그 ----------

func _on_drag_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_dragging = e.pressed
		_drag_mouse = DisplayServer.mouse_get_position()
		_drag_window = get_window().position
	elif e is InputEventMouseMotion and _dragging:
		get_window().position = _drag_window + DisplayServer.mouse_get_position() - _drag_mouse

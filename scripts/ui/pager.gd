class_name Pager
extends Control
## 2-3 페이지 변경: ◀ ● ● ● ▶ (Figma 2-3arrowLeft / dot / dotGreen / arrowRight).
## center_x 를 기준으로 가운데 정렬된다.

signal page_changed(page: int)

const ARROW_L := preload("res://assets/ui/arrow_left.png")
const ARROW_R := preload("res://assets/ui/arrow_right.png")
const DOT := preload("res://assets/ui/page_dot.png")
const DOT_ACTIVE := preload("res://assets/ui/page_dot_active.png")
const DOT_STEP := 5

@export var center_x := 383.5

var page_count := 1
var page := 0

var _left: TextureButton
var _right: TextureButton
var _dots: Array[TextureRect] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left = _make_arrow(ARROW_L, -1)
	_right = _make_arrow(ARROW_R, 1)
	set_pages(page_count, page)


func set_pages(count: int, current := 0) -> void:
	page_count = maxi(count, 1)
	page = clampi(current, 0, page_count - 1)
	if not is_node_ready():
		return
	for d in _dots:
		d.queue_free()
	_dots.clear()
	for i in page_count:
		var d := TextureRect.new()
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.position = Vector2(7 + i * DOT_STEP, 2)
		add_child(d)
		_dots.append(d)
	var w := 7 + page_count * DOT_STEP + 1 + 6
	_right.position = Vector2(w - 6, 0)
	size = Vector2(w, 9)
	position.x = roundf(center_x - w / 2.0)
	_refresh()


func _make_arrow(tex: Texture2D, dir: int) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = tex
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): _go(page + dir))
	add_child(b)
	return b


func _go(p: int) -> void:
	p = wrapi(p, 0, page_count)
	if p == page:
		return
	page = p
	_refresh()
	page_changed.emit(page)


func _refresh() -> void:
	for i in _dots.size():
		_dots[i].texture = DOT_ACTIVE if i == page else DOT
	var many := page_count > 1
	_left.modulate.a = 1.0 if many else 0.5
	_right.modulate.a = 1.0 if many else 0.5

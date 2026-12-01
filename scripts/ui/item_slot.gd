class_name ItemSlot
extends TextureButton
## 27x27 재료/아이템 칸 (Figma 1-4materialFrame / 1-4materialFrameAdd).
## 아이콘이 있으면 아이콘, 없으면 emoji 로 표시하고 우하단에 보유 수량을 표시한다.

const FRAME_TEX := preload("res://assets/ui/material_frame.png")
const ADD_TEX := preload("res://assets/ui/material_frame_add.png")
const HIGHLIGHT_OUTER := Color("cc7320")
const HIGHLIGHT_INNER := Color("ff9d3f")

## 비어 있을 때 '+' 프레임을 보여줄지 (제작 재료 칸).
@export var show_add_when_empty := false

var item_id := ""
var highlighted := false:
	set(v):
		highlighted = v
		queue_redraw()

var _icon: TextureRect
var _emoji: Label
var _count: Label


func _init() -> void:
	texture_normal = FRAME_TEX
	custom_minimum_size = Vector2(27, 27)
	size = Vector2(27, 27)
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	_icon = TextureRect.new()
	_icon.position = Vector2(3, 3)
	_icon.size = Vector2(21, 21)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)

	_emoji = Label.new()
	_emoji.position = Vector2(0, 0)
	_emoji.size = Vector2(27, 26)
	_emoji.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emoji.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_emoji.add_theme_font_size_override("font_size", 13)
	_emoji.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_emoji)

	_count = Label.new()
	_count.theme_type_variation = &"CountLabel"
	_count.position = Vector2(1, 17)
	_count.size = Vector2(24, 9)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	set_item("")


## count < 0 이면 수량 숨김. dim 이면 반투명(고를 수 없는 상태).
func set_item(id: String, count := -1, dim := false) -> void:
	item_id = id
	var empty := id == ""
	texture_normal = ADD_TEX if (empty and show_add_when_empty) else FRAME_TEX
	if not is_node_ready():
		return
	var tex: Texture2D = null if empty else ItemDB.icon_of(id)
	_icon.texture = tex
	_emoji.text = "" if (empty or tex != null) else ItemDB.emoji_of(id)
	_count.text = "" if (empty or count < 0) else str(count)
	_icon.modulate.a = 0.45 if dim else 1.0
	_emoji.modulate.a = 0.45 if dim else 1.0
	if empty:
		tooltip_text = "재료를 골라 주세요" if show_add_when_empty else ""
	else:
		var item := ItemDB.get_item(id)
		tooltip_text = "%s  %s\n%s" % [item.name, ItemDB.rarity_stars(id), item.desc]


func _draw() -> void:
	if not highlighted:
		return
	# Figma 아이템 목록의 선택 표시(주황 모서리 브래킷): 두께 3px, 가운데 1px 밝은 선
	var a := Vector2(-2, -2)
	var b := size + Vector2(2, 2)
	var arm := 7.0
	var t := 3.0
	for corner in 4:
		var right := corner == 1 or corner == 2
		var bottom := corner >= 2
		var hx := b.x - arm if right else a.x
		var hy := b.y - t if bottom else a.y
		var vx := b.x - t if right else a.x
		var vy := b.y - arm if bottom else a.y
		draw_rect(Rect2(hx, hy, arm, t), HIGHLIGHT_OUTER)
		draw_rect(Rect2(vx, vy, t, arm), HIGHLIGHT_OUTER)
		draw_rect(Rect2(hx + 1, hy + 1, arm - 2, 1), HIGHLIGHT_INNER)
		draw_rect(Rect2(vx + 1, vy + 1, 1, arm - 2), HIGHLIGHT_INNER)

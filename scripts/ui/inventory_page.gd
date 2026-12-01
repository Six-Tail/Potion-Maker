extends Control
## 인벤토리 (page2description): 3 아이템 info(메인/서브) + 4 아이템 목록(제목/분류 탭/4x5/페이지).

const PER_PAGE := 20
const CATEGORIES := [
	{"type": "재료", "label": "재", "tip": "재료"},
	{"type": "포션", "label": "포", "tip": "포션"},
	{"type": "기타", "label": "기", "tip": "기타"},
]
const C_TAB := Color("e9caa3")
const C_TAB_BORDER := Color("a88869")
const C_TAB_SEL := Color("ff9d3f")
const C_TAB_SEL_BORDER := Color("cc7320")

@onready var icon: TextureRect = $InfoBox/IconBox/Icon
@onready var emoji: Label = $InfoBox/IconBox/Emoji
@onready var name_label: Label = $InfoBox/Name
@onready var type_label: Label = $InfoBox/Type
@onready var stars: Label = $InfoBox/Stars
@onready var desc: Label = $InfoBox/Desc
@onready var sub1_head: Label = $SubBox1/Head
@onready var sub1_body: Label = $SubBox1/Body
@onready var sub2_head: Label = $SubBox2/Head
@onready var sub2_body: Label = $SubBox2/Body
@onready var sub3_head: Label = $SubBox3/Head
@onready var sub3_body: Label = $SubBox3/Body
@onready var categories: Control = $Categories
@onready var grid: GridContainer = $ItemGrid
@onready var pager: Pager = $Pager

var _category := 0
var _page := 0
var _selected := ""
var _grid_slots: Array[ItemSlot] = []
var _cat_buttons: Array[Button] = []


func _ready() -> void:
	for i in CATEGORIES.size():
		var b := Button.new()
		b.text = CATEGORIES[i].label
		b.tooltip_text = CATEGORIES[i].tip
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.position = Vector2(i * 16, 0)
		b.size = Vector2(14, 12)
		b.add_theme_font_size_override("font_size", 7)
		b.pressed.connect(_set_category.bind(i))
		categories.add_child(b)
		_cat_buttons.append(b)
	for i in PER_PAGE:
		var s := ItemSlot.new()
		grid.add_child(s)
		s.pressed.connect(func(): _select(s.item_id))
		_grid_slots.append(s)
	pager.page_changed.connect(func(p: int):
		_page = p
		_refresh())
	Game.inventory_changed.connect(_refresh)
	_set_category(0)


func _set_category(i: int) -> void:
	_category = i
	_page = 0
	for j in _cat_buttons.size():
		_style_tab(_cat_buttons[j], j == i)
	var items := _items()
	_selected = items[0] if items.size() > 0 else ""
	_refresh()


func _style_tab(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = C_TAB_SEL if on else (C_TAB.lightened(0.15) if state == "hover" else C_TAB)
		sb.border_color = C_TAB_SEL_BORDER if on else C_TAB_BORDER
		sb.set_border_width_all(1)
		sb.anti_aliasing = false
		b.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)


## 현재 분류에서 1개 이상 보유한 아이템.
func _items() -> Array[String]:
	var out: Array[String] = []
	for id in ItemDB.ids_of_type(CATEGORIES[_category].type):
		if Game.count_of(id) > 0:
			out.append(id)
	return out


func _select(id: String) -> void:
	if id == "":
		return
	_selected = id
	_refresh()


func _refresh() -> void:
	var items := _items()
	if _selected != "" and _selected not in items:
		_selected = items[0] if items.size() > 0 else ""
	var pages := ceili(items.size() / float(PER_PAGE))
	_page = clampi(_page, 0, maxi(pages - 1, 0))
	pager.set_pages(pages, _page)
	for i in PER_PAGE:
		var idx := _page * PER_PAGE + i
		var s := _grid_slots[i]
		if idx < items.size():
			s.set_item(items[idx], Game.count_of(items[idx]))
			s.disabled = false
			s.highlighted = items[idx] == _selected
		else:
			s.set_item("")
			s.disabled = true
			s.highlighted = false
	_show_info(_selected)


func _show_info(id: String) -> void:
	if id == "":
		icon.texture = null
		emoji.text = ""
		name_label.text = "비어 있어요"
		type_label.text = CATEGORIES[_category].tip
		stars.text = ""
		desc.text = "아직 이 분류의 아이템이 없어요."
		for l in [sub1_body, sub2_body, sub3_body]:
			l.text = "-"
		return
	var item := ItemDB.get_item(id)
	var tex := ItemDB.icon_of(id)
	icon.texture = tex
	emoji.text = "" if tex else ItemDB.emoji_of(id)
	name_label.text = item.name
	type_label.text = item.type
	stars.text = ItemDB.rarity_stars(id)
	desc.text = item.desc
	sub2_head.text = "📌 보유량"
	sub2_body.text = "%d개" % Game.count_of(id)
	if item.type == ItemDB.TYPE_POTION:
		sub1_head.text = "📌 효과"
		sub1_body.text = item.get("effect", "-")
		sub3_head.text = "📌 제작재료"
		var r := ItemDB.recipe_for(id)
		sub3_body.text = ItemDB.describe_inputs(r.inputs) if not r.is_empty() else "레시피 없음"
	else:
		sub1_head.text = "📌 용도"
		var uses := ItemDB.recipes_using(id).filter(func(r): return r.output in Game.discovered)
		sub1_body.text = ", ".join(uses.map(func(r): return ItemDB.item_name(r.output))) if uses.size() > 0 else "아직 몰라요"
		sub3_head.text = "📌 획득처"
		sub3_body.text = item.get("source", "-")

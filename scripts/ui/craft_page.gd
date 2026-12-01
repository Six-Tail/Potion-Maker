extends Control
## 1 메인화면(포션제작) + 2 메인화면(포션재료).
## 1-1 상태 실링왁스 / 1-2 제작시간 게이지 / 1-3 필름사진 / 1-4 선택 재료 3칸 / 1-5 제작 버튼
## 2-1 '재료' 제목 / 2-2 재료창 4x5 / 2-3 페이지 / 2-4 도감 버튼

const PER_PAGE := 20
const GAUGE_INNER_W := 97  # gauge_base(101) 안쪽 폭
const STRIPS := {
	0: preload("res://assets/minimized/cauldron_idle.png"),
	1: preload("res://assets/minimized/cauldron_crafting.png"),
	2: preload("res://assets/minimized/cauldron_done.png"),
}

@onready var gauge_base: TextureRect = $GaugeBase
@onready var gauge_fill: NinePatchRect = $GaugeFill
@onready var seal: TextureButton = $Seal
@onready var seal_label: Label = $Seal/Label
@onready var photo_view: Control = $PhotoView
@onready var cauldron: SpriteStrip = $PhotoView/Cauldron
@onready var slots: Array[ItemSlot] = [$SelectedSlots/Slot0, $SelectedSlots/Slot1, $SelectedSlots/Slot2]
@onready var craft_button: TextureButton = $CraftButton
@onready var grid: GridContainer = $MaterialGrid
@onready var pager: Pager = $Pager
@onready var book_button: TextureButton = $BookButton
@onready var recipe_book: Control = $RecipeBook
@onready var recipe_list: VBoxContainer = $RecipeBook/VBox/List

var _grid_slots: Array[ItemSlot] = []
var _page := 0
var _tick := 0.0


func _ready() -> void:
	gauge_base.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in PER_PAGE:
		var s := ItemSlot.new()
		grid.add_child(s)
		s.pressed.connect(_on_material_pressed.bind(s))
		_grid_slots.append(s)
	for i in slots.size():
		slots[i].pressed.connect(_on_selected_slot_pressed.bind(i))
	craft_button.pressed.connect(_on_craft_pressed)
	seal.pressed.connect(_collect)
	photo_view.gui_input.connect(_on_photo_input)
	pager.page_changed.connect(func(p: int):
		_page = p
		_refresh_grid())
	book_button.pressed.connect(_toggle_book)
	recipe_book.visibility_changed.connect(func():
		if recipe_book.visible:
			_build_recipe_book())
	recipe_book.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			recipe_book.hide())

	Game.inventory_changed.connect(_refresh_all)
	Game.selection_changed.connect(_refresh_all)
	Game.craft_state_changed.connect(func(_s): _refresh_all())
	_refresh_all()


func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 0.25:
		_tick = 0.0
		_refresh_status()


func _materials() -> Array[String]:
	return ItemDB.ids_of_type(ItemDB.TYPE_MATERIAL)


func _refresh_all() -> void:
	var pages := ceili(_materials().size() / float(PER_PAGE))
	_page = clampi(_page, 0, maxi(pages - 1, 0))
	pager.set_pages(pages, _page)
	_refresh_grid()
	_refresh_slots()
	_refresh_status()
	if recipe_book.visible:
		_build_recipe_book()


func _refresh_grid() -> void:
	var ids := _materials()
	for i in PER_PAGE:
		var idx := _page * PER_PAGE + i
		var s := _grid_slots[i]
		if idx < ids.size():
			var id := ids[idx]
			var avail := Game.available(id)
			s.set_item(id, avail, avail <= 0)
			s.disabled = false
		else:
			s.set_item("")
			s.disabled = true


func _refresh_slots() -> void:
	for i in slots.size():
		slots[i].set_item(Game.selection[i] if i < Game.selection.size() else "")
		if i < Game.selection.size():
			slots[i].tooltip_text += "\n(클릭하면 빼기)"
	craft_button.disabled = not Game.can_craft()
	craft_button.mouse_default_cursor_shape = Control.CURSOR_ARROW if craft_button.disabled else Control.CURSOR_POINTING_HAND
	craft_button.tooltip_text = _craft_tooltip()


func _craft_tooltip() -> String:
	match Game.state:
		Game.CraftState.CRAFTING:
			return "포션을 만드는 중이에요"
		Game.CraftState.DONE:
			return "완성된 포션을 먼저 받아 주세요 (실링왁스 클릭)"
	if Game.selection.size() < Game.SLOT_COUNT:
		return "재료 %d개를 더 골라 주세요" % (Game.SLOT_COUNT - Game.selection.size())
	var r := ItemDB.find_recipe(Game.selection)
	var known: bool = r.output in Game.discovered
	return "%s 만들기 (%s)" % [ItemDB.item_name(r.output) if known else "???", Game.format_time(r.time)]


func _refresh_status() -> void:
	var p := Game.progress()
	var w := int(round(GAUGE_INNER_W * p))
	gauge_fill.visible = w > 0
	gauge_fill.size.x = maxi(w, 8)
	seal_label.text = Game.state_text()
	if cauldron.strip != STRIPS[Game.state]:
		cauldron.strip = STRIPS[Game.state]
	match Game.state:
		Game.CraftState.IDLE:
			gauge_base.tooltip_text = "쉬는중 — 재료 3개를 골라 포션을 만들어 보세요"
			seal.tooltip_text = "쉬는중"
		Game.CraftState.CRAFTING:
			gauge_base.tooltip_text = "제작중  %s / %s\n남은 시간 %s" % [
				Game.format_time(Game.elapsed()), Game.format_time(Game.craft_total), Game.format_time(Game.remaining())]
			seal.tooltip_text = "제작중 — 남은 시간 %s" % Game.format_time(Game.remaining())
		Game.CraftState.DONE:
			gauge_base.tooltip_text = "제작 완료!"
			seal.tooltip_text = "완료! 클릭해서 %s 받기" % ItemDB.item_name(Game.craft_output)
	seal.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if Game.state == Game.CraftState.DONE else Control.CURSOR_ARROW
	photo_view.tooltip_text = seal.tooltip_text


func _on_material_pressed(s: ItemSlot) -> void:
	if s.item_id != "":
		Game.select_material(s.item_id)


func _on_selected_slot_pressed(i: int) -> void:
	Game.deselect_at(i)


func _on_craft_pressed() -> void:
	Game.start_craft()


func _on_photo_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_collect()


func _collect() -> void:
	Game.collect()


# ---------- 2-4 도감 ----------

func _toggle_book() -> void:
	recipe_book.visible = not recipe_book.visible


func _build_recipe_book() -> void:
	for c in recipe_list.get_children():
		c.queue_free()
	for r in ItemDB.RECIPES:
		var known: bool = r.output in Game.discovered
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := Label.new()
		icon.text = ItemDB.emoji_of(r.output) if known else "❔"
		icon.add_theme_font_size_override("font_size", 11)
		icon.custom_minimum_size = Vector2(16, 0)
		row.add_child(icon)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := Label.new()
		name_l.theme_type_variation = &"HeadingLabel"
		name_l.text = ItemDB.item_name(r.output) if known else "???"
		var in_l := Label.new()
		in_l.theme_type_variation = &"BodyLabel"
		in_l.text = ItemDB.describe_inputs(r.inputs) if known else "? + ? + ?"
		col.add_child(name_l)
		col.add_child(in_l)
		row.add_child(col)
		recipe_list.add_child(row)

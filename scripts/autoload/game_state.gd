extends Node
## 게임 진행 상태: 인벤토리, 선택한 재료(최대 3칸), 포션 제작 상태.
## Figma 1-1 상태창 기준 3가지 상태 — 쉬는중 / 제작중 / 제작완료.

signal inventory_changed
signal selection_changed
signal craft_state_changed(state: int)

enum CraftState { IDLE, CRAFTING, DONE }

const SLOT_COUNT := 3
const SAVE_PATH := "user://potion_save_v2.json"  # 이전 프로젝트의 save.json 과 분리
const DEV_SAVE_PATH := "user://potion_save_dev.json"  # 개발용 플래그 실행 시 실제 저장을 건드리지 않음
const SAVE_VERSION := 2
const STATE_TEXT := {CraftState.IDLE: "쉬는중", CraftState.CRAFTING: "제작중", CraftState.DONE: "완료"}

var inventory: Dictionary = {}
var selection: Array[String] = []
var discovered: Array[String] = []
var state: int = CraftState.IDLE
var craft_started: float = 0.0  # unix time
var craft_total: float = 0.0
var craft_inputs: Array = []
var craft_output: String = ""


var _save_path := SAVE_PATH


func _ready() -> void:
	# `-- --screenshot=...` 같은 개발용 실행은 항상 새 데이터로 시작하고 별도 파일에 저장한다
	if not OS.get_cmdline_user_args().is_empty():
		_save_path = DEV_SAVE_PATH
		inventory = ItemDB.STARTING_INVENTORY.duplicate()
	elif not _load():
		inventory = ItemDB.STARTING_INVENTORY.duplicate()


func _process(_delta: float) -> void:
	if state == CraftState.CRAFTING and elapsed() >= craft_total:
		_set_state(CraftState.DONE)
		save()


# ---------- 재료 선택 (1-4) ----------

func count_of(id: String) -> int:
	return inventory.get(id, 0)


## 선택 슬롯에 올라간 수량을 뺀, 아직 고를 수 있는 수량.
func available(id: String) -> int:
	return count_of(id) - selection.count(id)


func select_material(id: String) -> bool:
	if selection.size() >= SLOT_COUNT or available(id) <= 0:
		return false
	selection.append(id)  # 왼쪽부터 고른 순서대로 채워짐
	selection_changed.emit()
	return true


func deselect_at(index: int) -> void:
	if index < 0 or index >= selection.size():
		return
	selection.remove_at(index)
	selection_changed.emit()


func clear_selection() -> void:
	selection.clear()
	selection_changed.emit()


# ---------- 제작 (1-5) ----------

func can_craft() -> bool:
	return state == CraftState.IDLE and selection.size() == SLOT_COUNT


func start_craft() -> bool:
	if not can_craft():
		return false
	var recipe := ItemDB.find_recipe(selection)
	for id in selection:
		inventory[id] = count_of(id) - 1
		if inventory[id] <= 0:
			inventory.erase(id)
	craft_inputs = selection.duplicate()
	craft_output = recipe.output
	craft_total = recipe.time
	craft_started = Time.get_unix_time_from_system()
	selection.clear()
	inventory_changed.emit()
	selection_changed.emit()
	_set_state(CraftState.CRAFTING)
	save()
	return true


## 완성된 포션 수령 → 쉬는중으로 복귀.
func collect() -> String:
	if state != CraftState.DONE:
		return ""
	var out := craft_output
	inventory[out] = count_of(out) + 1
	if out != "potion_mystery" and out not in discovered:
		discovered.append(out)
	craft_output = ""
	craft_inputs = []
	inventory_changed.emit()
	_set_state(CraftState.IDLE)
	save()
	return out


func elapsed() -> float:
	if state == CraftState.IDLE:
		return 0.0
	return Time.get_unix_time_from_system() - craft_started


func progress() -> float:
	match state:
		CraftState.CRAFTING:
			return clampf(elapsed() / maxf(craft_total, 0.001), 0.0, 1.0)
		CraftState.DONE:
			return 1.0
	return 0.0


func remaining() -> float:
	return maxf(craft_total - elapsed(), 0.0) if state == CraftState.CRAFTING else 0.0


func state_text() -> String:
	return STATE_TEXT[state]


static func format_time(sec: float) -> String:
	var s := int(ceil(sec))
	return "%d:%02d" % [s / 60, s % 60]


func _set_state(s: int) -> void:
	state = s
	craft_state_changed.emit(s)


# ---------- 저장 ----------

func save() -> void:
	var f := FileAccess.open(_save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "inventory": inventory, "discovered": discovered, "state": state,
		"craft_started": craft_started, "craft_total": craft_total,
		"craft_inputs": craft_inputs, "craft_output": craft_output,
	}))


func _load() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != SAVE_VERSION:
		return false
	inventory = {}
	for k in data.get("inventory", {}):
		inventory[k] = int(data.inventory[k])
	discovered.assign(data.get("discovered", []))
	state = int(data.get("state", CraftState.IDLE))
	craft_started = float(data.get("craft_started", 0.0))
	craft_total = float(data.get("craft_total", 0.0))
	craft_inputs = data.get("craft_inputs", [])
	craft_output = str(data.get("craft_output", ""))
	return true

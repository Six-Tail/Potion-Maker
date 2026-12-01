extends Control
## 최소화 UI (Figma 최소화UI): 상태 라벨 + 진행 바 + 펼치기 버튼 + 솥 애니메이션.
## 쉬는중(✕) / 제작중(…) / 완료(✓) 세 가지 상태.

signal restore_requested
signal drag_input(event: InputEvent)

const STRIPS := {
	0: preload("res://assets/minimized/cauldron_idle.png"),
	1: preload("res://assets/minimized/cauldron_crafting.png"),
	2: preload("res://assets/minimized/cauldron_done.png"),
}
const LABELS := {0: "쉬는 중..", 1: "제작중", 2: "완료!"}

@onready var state_label: Label = $StateLabel
@onready var progress: PillProgress = $Progress
@onready var restore_button: Button = $RestoreButton
@onready var cauldron: SpriteStrip = $Cauldron

var _tick := 0.0


func _ready() -> void:
	restore_button.pressed.connect(func(): restore_requested.emit())
	cauldron.mouse_filter = Control.MOUSE_FILTER_STOP
	cauldron.gui_input.connect(_on_cauldron_input)
	visibility_changed.connect(_refresh)
	Game.craft_state_changed.connect(func(_s): _refresh())
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick >= 0.25:
		_tick = 0.0
		_refresh()


func _refresh() -> void:
	var s: int = Game.state
	if cauldron.strip != STRIPS[s]:
		cauldron.strip = STRIPS[s]
	state_label.text = LABELS[s]
	if s == Game.CraftState.CRAFTING:
		state_label.text += "  " + Game.format_time(Game.remaining())
	progress.value = Game.progress()


func _on_cauldron_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.double_click and e.button_index == MOUSE_BUTTON_LEFT:
		restore_requested.emit()
		return
	drag_input.emit(e)

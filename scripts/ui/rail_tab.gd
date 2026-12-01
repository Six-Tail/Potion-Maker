class_name RailTab
extends TextureButton
## 오른쪽 세로 탭 (Figma UItoc1~5). 선택 시 34px 로 왼쪽으로 튀어나오고 초록색이 된다.

const X_NORMAL := 488.0
const X_SELECTED := 481.0

@export var tex_normal: Texture2D
@export var tex_selected: Texture2D
@export var page_name := ""

var selected := false:
	set(v):
		selected = v
		_apply()


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply()


func _apply() -> void:
	texture_normal = tex_selected if selected else tex_normal
	position.x = X_SELECTED if selected else X_NORMAL
	size = Vector2(34 if selected else 27, 23)

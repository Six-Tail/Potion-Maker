extends Control
## 설정 탭. 지금은 '항상 위에 표시'만 제공한다.

signal always_on_top_toggled(on: bool)

@onready var always_on_top: CheckBox = $Options/AlwaysOnTop


func _ready() -> void:
	always_on_top.toggled.connect(func(on: bool): always_on_top_toggled.emit(on))

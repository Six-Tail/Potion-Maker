class_name SpriteStrip
extends TextureRect
## 가로로 이어 붙인 프레임 스트립을 재생하는 TextureRect (솥 애니메이션 등).

@export var strip: Texture2D:
	set(v):
		strip = v
		_frame = 0
		_update()
@export var frame_size := Vector2i(128, 128)
@export var fps := 10.0

var _frame := 0
var _t := 0.0
var _atlas := AtlasTexture.new()


func _ready() -> void:
	texture = _atlas
	_update()


func _process(delta: float) -> void:
	if strip == null:
		return
	_t += delta
	if _t >= 1.0 / fps:
		_t = 0.0
		_frame = (_frame + 1) % maxi(strip.get_width() / frame_size.x, 1)
		_update()


func _update() -> void:
	if strip == null:
		return
	_atlas.atlas = strip
	_atlas.region = Rect2(_frame * frame_size.x, 0, frame_size.x, frame_size.y)

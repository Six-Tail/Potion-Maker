class_name PillProgress
extends Control
## 최소화 UI 의 진행 바 (Figma 최소화UI › Progress track).
## 회색(#ADADAD) 트랙 위에 #F9AC4D → #FFFFA7 그라데이션을 픽셀 단위로 그린다.

const TRACK := Color("adadad")
const FROM := Color("f9ac4d")
const TO := Color("ffffa7")

var value := 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	var w := int(size.x)
	var h := int(size.y)
	var fill_w := int(round(w * value))
	var r := h / 2.0
	for x in w:
		# 캡슐 모양: 양 끝으로 갈수록 세로 길이를 줄인다
		var dx := 0.0
		if x < r:
			dx = r - x - 0.5
		elif x >= w - r:
			dx = x - (w - r) + 0.5
		var half := sqrt(maxf(r * r - dx * dx, 0.0))
		var top := roundf(r - half)
		var col_h := h - top * 2
		if col_h <= 0:
			continue
		var c := TRACK
		if x < fill_w:
			c = FROM.lerp(TO, float(x) / maxf(fill_w - 1, 1))
		draw_rect(Rect2(x, top, 1, col_h), c)

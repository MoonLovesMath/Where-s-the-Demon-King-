@tool
extends ColorRect

@export var corner_color: Color = Color.WHITE
@export var corner_length: float = 10.0
@export var corner_thickness: float = 3.0

func _draw():
	var w = size.x
	var h = size.y
	var l = corner_length
	var t = corner_thickness

	# Top-Left
	draw_rect(Rect2(0, 0, l, t), corner_color)
	draw_rect(Rect2(0, 0, t, l), corner_color)

	# Top-Right
	draw_rect(Rect2(w - l, 0, l, t), corner_color)
	draw_rect(Rect2(w - t, 0, t, l), corner_color)

	# Bottom-Left
	draw_rect(Rect2(0, h - t, l, t), corner_color)
	draw_rect(Rect2(0, h - l, t, l), corner_color)

	# Bottom-Right
	draw_rect(Rect2(w - l, h - t, l, t), corner_color)
	draw_rect(Rect2(w - t, h - l, t, l), corner_color)

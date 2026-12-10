extends Control

const INK := Color("#242321")
const SHADE := Color("#b0a895")
const PAPER := Color("#ded6c3")
const SEAL := Color("#8a302b")

var motif := "room"

func _ready() -> void:
	custom_minimum_size.y = 116
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var width := size.x
	var middle := width * 0.6
	draw_line(Vector2(0, size.y - 1), Vector2(width, size.y - 1), SHADE)
	if motif in ["river", "boat"]:
		var skyline := PackedVector2Array([
			Vector2(0, 69), Vector2(width * 0.15, 36), Vector2(width * 0.28, 56),
			Vector2(width * 0.43, 30), Vector2(width * 0.63, 65), Vector2(width, 36)
		])
		draw_polyline(skyline, SHADE, 2, true)
		for index in range(4):
			var y := 78.0 + float(index) * 9.0
			draw_line(Vector2(width * 0.08 * index, y), Vector2(width * (0.92 - 0.08 * index), y), SHADE, 1)
		if motif == "boat":
			draw_colored_polygon(PackedVector2Array([
				Vector2(middle - 91, 82), Vector2(middle + 86, 80),
				Vector2(middle + 58, 96), Vector2(middle - 63, 95)
			]), INK)
			draw_line(Vector2(middle, 50), Vector2(middle - 4, 82), INK, 10)
			draw_colored_polygon(PackedVector2Array([
				Vector2(middle - 23, 50), Vector2(middle + 1, 38), Vector2(middle + 23, 50)
			]), INK)
			draw_line(Vector2(middle + 34, 54), Vector2(middle - 30, 104), INK, 2)
			draw_rect(Rect2(middle + 58, 65, 9, 11), SEAL)
		return
	for offset in [-54.0, 0.0, 54.0]:
		draw_line(Vector2(middle + offset, 18), Vector2(middle + offset, 99), SHADE, 2)
	for y in [18.0, 56.0, 99.0]:
		draw_line(Vector2(middle - 54, y), Vector2(middle + 54, y), SHADE, 2)
	if motif == "threshold":
		draw_line(Vector2(0, 98), Vector2(width, 98), INK, 2)
		draw_rect(Rect2(middle - 5, 74, 10, 13), SEAL)
	else:
		draw_line(Vector2(middle - 175, 101), Vector2(middle - 61, 101), INK, 3)
		draw_arc(Vector2(middle - 116, 89), 10, 0, PI, 14, INK, 2, true)

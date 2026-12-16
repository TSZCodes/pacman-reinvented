class_name HeatmapOverlay
extends Node2D

@export var maze: Maze
@export var low_color: Color = Color(0.1, 0.4, 1.0, 0.15)
@export var high_color: Color = Color(1.0, 0.15, 0.0, 0.75)

var probs: Dictionary = {}

func update_probs(new_probs: Dictionary) -> void:
	probs = new_probs
	queue_redraw()

func _draw() -> void:
	if maze == null or probs.is_empty():
		return

	var max_p := 0.0
	for p in probs.values():
		if p > max_p:
			max_p = p
	if max_p <= 0.0:
		return

	var tile_size := Vector2(maze.tile_set.tile_size)
	for tile in probs:
		var p: float = probs[tile]
		if p <= 0.0001:
			continue

		var t := clampf(p / max_p, 0.0, 1.0)
		var color := low_color.lerp(high_color, t)
		var center := maze.get_state_center_local(tile)
		var rect := Rect2(center - tile_size * 0.5, tile_size)
		draw_rect(rect, color)

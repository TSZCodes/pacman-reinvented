class_name Maze
extends TileMapLayer

const DIRS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

# Set in Inspector to the top-left 8x8 cell of ANY 2x2 walkable corridor
@export var start_anchor: Vector2i = Vector2i(0, 0)
@export var portal_left: Vector2i = Vector2i(-15, 4)
@export var portal_right: Vector2i = Vector2i(13, 4)

var neighbors: Dictionary = {}
var steady_state: Dictionary = {}

func _ready() -> void:
	build_graph()
	steady_state = compute_steady_state(100)

func build_graph() -> void:
	neighbors.clear()
	var bounds := get_used_rect()
	if not _is_2x2_empty(start_anchor):
		push_error("start_anchor is not the top-left of an empty 2x2 corridor!")
		return

	var queue: Array[Vector2i] = [start_anchor]
	neighbors[start_anchor] = []

	while not queue.is_empty():
		var curr: Vector2i = queue.pop_front()
		for dir in DIRS:
			var next_cell: Vector2i = curr + dir
			if bounds.has_point(next_cell) and _is_2x2_empty(next_cell):
				neighbors[curr].append(next_cell)
				if not neighbors.has(next_cell):
					neighbors[next_cell] = []
					queue.append(next_cell)
				if neighbors.has(portal_left) and neighbors.has(portal_right):
					neighbors[portal_left].append(portal_right)
					neighbors[portal_right].append(portal_left)

func _is_2x2_empty(top_left: Vector2i) -> bool:
	for dx in range(2):
		for dy in range(2):
			if get_cell_source_id(top_left + Vector2i(dx, dy)) != -1:
				return false
	return true

func get_state_center_local(top_left: Vector2i) -> Vector2:
	var ts := Vector2(tile_set.tile_size)
	return map_to_local(top_left) + ts * 0.5

func step_markov(v_curr: Dictionary, stay_prob: float = 0.05) -> Dictionary:
	var v_next: Dictionary = {}
	for tile in neighbors:
		v_next[tile] = 0.0

	for tile in v_curr:
		var prob: float = v_curr[tile]
		if prob <= 0.0:
			continue

		var adj: Array = neighbors[tile]
		if adj.is_empty():
			v_next[tile] += prob
			continue

		v_next[tile] += prob * stay_prob
		var move_prob := (1.0 - stay_prob) / float(adj.size())
		for n in adj:
			v_next[n] += prob * move_prob

	return v_next

func predict_k_steps(start_tile: Vector2i, k: int, stay_prob: float = 0.05) -> Dictionary:
	var v: Dictionary = {}
	for tile in neighbors:
		v[tile] = 0.0

	if not v.has(start_tile):
		return v

	v[start_tile] = 1.0
	for i in range(k):
		v = step_markov(v, stay_prob)
	return v

func compute_steady_state(iterations: int = 100, stay_prob: float = 0.05) -> Dictionary:
	var v: Dictionary = {}
	var count := neighbors.size()
	if count == 0:
		return v

	var init_prob := 1.0 / float(count)
	for tile in neighbors:
		v[tile] = init_prob

	for i in range(iterations):
		v = step_markov(v, stay_prob)
	return v

func get_max_prob_tile(probs: Dictionary) -> Vector2i:
	var best_tile := Vector2i.ZERO
	var best_prob := -1.0
	for tile in probs:
		if probs[tile] > best_prob:
			best_prob = probs[tile]
			best_tile = tile
	return best_tile

func get_next_step_bfs(start: Vector2i, goal: Vector2i) -> Vector2i:
	if start == goal or not neighbors.has(start) or not neighbors.has(goal):
		return start

	var queue: Array[Vector2i] = [start]
	var came_from: Dictionary = { start: start }

	while not queue.is_empty():
		var curr: Vector2i = queue.pop_front()
		if curr == goal:
			break
		for n in neighbors[curr]:
			if not came_from.has(n):
				came_from[n] = curr
				queue.append(n)

	if not came_from.has(goal):
		return start

	# Backtrack from goal to find the immediate neighbor of start
	var step := goal
	while came_from[step] != start:
		step = came_from[step]
	return step
	
func sample_prob_tile(probs: Dictionary) -> Vector2i:
	var r := randf()
	var cumulative := 0.0
	for tile in probs:
		cumulative += probs[tile]
		if r <= cumulative:
			return tile
	return get_max_prob_tile(probs)

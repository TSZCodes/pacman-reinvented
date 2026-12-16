class_name Ghost
extends Node2D

enum AIMode { CLASSIC_EUCLIDEAN, MARKOV_K_STEP, MARKOV_STEADY_STATE }

@export var maze: Maze
@export var ghost_frames: SpriteFrames
@export var ai_mode: AIMode = AIMode.CLASSIC_EUCLIDEAN
@export var speed: float = 85.0

# Set this to the top-left 8x8 coord of the 2x2 corridor right ABOVE the ghost box door
@export var exit_tile: Vector2i = Vector2i(0, 0)
@export var release_delay: float = 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var current_tile: Vector2i
var next_tile: Vector2i
var current_dir: Vector2i = Vector2i.ZERO
var target_goal: Vector2i = Vector2i.ZERO
var is_moving: bool = false
var in_box: bool = true
var delay_timer: float = 0.0

func _ready() -> void:
	if ghost_frames:
		anim.sprite_frames = ghost_frames
	anim.play("default")
	delay_timer = release_delay

func _process(delta: float) -> void:
	# Phase 1: Wait in the box, line up under the gate, then slide straight out
	if in_box:
		if delay_timer > 0.0:
			delay_timer -= delta
			return

		var exit_pos := maze.to_global(maze.get_state_center_local(exit_tile))

		# Step 1: Move horizontally to the center of the box
		if absf(global_position.x - exit_pos.x) > 0.5:
			var align_pos := Vector2(exit_pos.x, global_position.y)
			global_position = global_position.move_toward(align_pos, speed * delta)
			return

		if _is_tile_occupied(exit_tile):
			return
		
		# Step 2: Move straight up through the gate
		global_position.x = exit_pos.x
		global_position = global_position.move_toward(exit_pos, speed * delta)

		if global_position.distance_to(exit_pos) < 0.5:
			global_position = exit_pos
			current_tile = exit_tile
			next_tile = exit_tile
			in_box = false
			_pick_next_tile()
		return

	# Phase 2: Normal grid movement
	if not is_moving:
		_pick_next_tile()
		return

	var next_pos := maze.to_global(maze.get_state_center_local(next_tile))
	global_position = global_position.move_toward(next_pos, speed * delta)

	if global_position.distance_to(next_pos) < 0.5:
		global_position = next_pos
		current_tile = next_tile
		is_moving = false
		_pick_next_tile()

func _pick_next_tile() -> void:
	var adj: Array = maze.neighbors.get(current_tile, [])
	if adj.is_empty():
		return

	# Only consider neighbors not occupied or claimed by another ghost
	var free_adj := adj.filter(func(t): return not _is_tile_occupied(t))
	if free_adj.is_empty():
		# Temporarily boxed in: wait on current_tile until a neighbor clears
		next_tile = current_tile
		is_moving = false
		return

	var best_tile: Vector2i

	if ai_mode == AIMode.CLASSIC_EUCLIDEAN:
		var reverse_tile := current_tile - current_dir
		var candidates := free_adj.filter(func(t): return t != reverse_tile)
		if candidates.is_empty():
			candidates = free_adj

		best_tile = candidates[0]
		var best_dist := INF
		for tile in candidates:
			var dist := Vector2(tile).distance_squared_to(Vector2(target_goal))
			if dist < best_dist:
				best_dist = dist
				best_tile = tile
	else:
		if ai_mode == AIMode.MARKOV_STEADY_STATE and current_tile == target_goal:
			target_goal = maze.sample_prob_tile(maze.steady_state)

		best_tile = maze.get_next_step_bfs(current_tile, target_goal)
		# If BFS step is blocked or already at goal, pick the closest free neighbor
		if best_tile == current_tile or _is_tile_occupied(best_tile):
			best_tile = free_adj[0]
			var best_dist := INF
			for tile in free_adj:
				var dist := Vector2(tile).distance_squared_to(Vector2(target_goal))
				if dist < best_dist:
					best_dist = dist
					best_tile = tile

	# Portal warp check
	if (best_tile - current_tile).length_squared() > 1:
		current_tile = best_tile
		next_tile = best_tile
		global_position = maze.to_global(maze.get_state_center_local(best_tile))
		is_moving = false
		return

	current_dir = best_tile - current_tile
	next_tile = best_tile
	is_moving = true
	
func _is_tile_occupied(tile: Vector2i) -> bool:
	for node in get_parent().get_children():
		if node is Ghost and node != self and not node.in_box:
			if node.current_tile == tile or node.next_tile == tile:
				return true
	return false

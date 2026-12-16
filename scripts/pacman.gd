class_name PacMan
extends Node2D

signal tile_entered(tile: Vector2i)

@export var maze: Maze
@export var speed: float = 100.0
@export var start_tile: Vector2i = Vector2i(-1, 15)

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var current_tile: Vector2i
var target_tile: Vector2i
var current_dir: Vector2i = Vector2i.ZERO
var queued_dir: Vector2i = Vector2i.ZERO
var is_moving: bool = false


func _ready() -> void:
	anim.play("default")
	current_tile = start_tile
	target_tile = start_tile
	global_position = maze.to_global(maze.get_state_center_local(current_tile))


func _process(delta: float) -> void:
	_read_input()

	if not is_moving:
		_try_start_move()
		return

	var target_pos := maze.to_global(maze.get_state_center_local(target_tile))
	global_position = global_position.move_toward(target_pos, speed * delta)

	if global_position.distance_to(target_pos) < 0.5:
		global_position = target_pos
		current_tile = target_tile
		is_moving = false
		tile_entered.emit(current_tile)
		_try_start_move()

	if is_moving:
		anim.play("default")
	else:
		anim.play("idle")


func _read_input() -> void:
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		queued_dir = Vector2i.UP
	elif Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		queued_dir = Vector2i.DOWN
	elif Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		queued_dir = Vector2i.LEFT
	elif Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		queued_dir = Vector2i.RIGHT


func _try_start_move() -> void:
	if queued_dir != Vector2i.ZERO and _can_move(queued_dir):
		current_dir = queued_dir

	# Check for portal warp
	if current_tile == maze.portal_left and current_dir == Vector2i.LEFT:
		_warp_to(maze.portal_right)
		return
	elif current_tile == maze.portal_right and current_dir == Vector2i.RIGHT:
		_warp_to(maze.portal_left)
		return

	if current_dir != Vector2i.ZERO and _can_move(current_dir):
		target_tile = current_tile + current_dir
		is_moving = true
		_update_sprite_dir()

func _warp_to(dest: Vector2i) -> void:
	current_tile = dest
	target_tile = dest
	global_position = maze.to_global(maze.get_state_center_local(dest))
	tile_entered.emit(current_tile)
	if maze.neighbors.has(current_tile + current_dir):
		target_tile = current_tile + current_dir
		is_moving = true

func _can_move(dir: Vector2i) -> bool:
	if current_tile == maze.portal_left and dir == Vector2i.LEFT:
		return true
	if current_tile == maze.portal_right and dir == Vector2i.RIGHT:
		return true
	return maze.neighbors.has(current_tile + dir)


func _update_sprite_dir() -> void:
	match current_dir:
		Vector2i.RIGHT:
			anim.rotation = 0.0
			anim.flip_h = false
		Vector2i.LEFT:
			anim.rotation = 0.0
			anim.flip_h = true
		Vector2i.UP:
			anim.rotation = -PI / 2.0
			anim.flip_h = false
		Vector2i.DOWN:
			anim.rotation = PI / 2.0
			anim.flip_h = false

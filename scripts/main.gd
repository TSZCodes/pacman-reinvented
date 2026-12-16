extends Node2D

@export var lookahead_k: int = 5

@export var maze: Maze
@export var heatmap: HeatmapOverlay
@export var pacman: PacMan
@export var ghosts: Array[Node]

func _ready() -> void:
	print("Ghosts found: ", ghosts.size())
	pacman.tile_entered.connect(_on_pacman_tile_entered)
	_on_pacman_tile_entered(pacman.start_tile)

func _on_pacman_tile_entered(pac_tile: Vector2i) -> void:
	var v_k := maze.predict_k_steps(pac_tile, lookahead_k)
	heatmap.update_probs(v_k)

	var markov_target := maze.get_max_prob_tile(v_k)
	var steady_target := maze.get_max_prob_tile(maze.steady_state)
	print("Pac: ", pac_tile, " | Markov: ", markov_target)

	for ghost: Ghost in ghosts:
		match ghost.ai_mode:
			Ghost.AIMode.CLASSIC_EUCLIDEAN:
				ghost.target_goal = pac_tile
			Ghost.AIMode.MARKOV_K_STEP:
				ghost.target_goal = markov_target
			Ghost.AIMode.MARKOV_STEADY_STATE:
				ghost.target_goal = steady_target

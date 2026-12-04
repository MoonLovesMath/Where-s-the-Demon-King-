class_name RangeOverlay
extends Node2D

var tile_map: TileMapLayer
var move_cells: Array[Vector2i] = []
var attack_cells: Array[Vector2i] = []
var came_from: Dictionary = {} # Stores the path to every reachable tile

func calculate_and_show(map: TileMapLayer, unit: Unit, origin: Vector2i, occupied_cells: Array[Vector2i]):
	tile_map = map
	move_cells.clear()
	attack_cells.clear()
	came_from.clear()

	# 1. Inner Blue: BFS flood-fill (blocked by any occupied tile)
	var standable_cells: Array[Vector2i] = [origin]
	if not unit.has_moved:
		var queue: Array = [[origin, 0]]
		var visited: Dictionary = { origin: true }
		came_from[origin] = origin

		while not queue.is_empty():
			var current = queue.pop_front()
			var cell: Vector2i = current[0]
			var dist: int = current[1]

			if dist >= unit.mov:
				continue

			for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next_cell = cell + dir
				if visited.has(next_cell):
					continue
				if map.get_cell_source_id(next_cell) == -1:
					continue
				if next_cell in occupied_cells:
					continue # Blocked by another unit!

				visited[next_cell] = true
				came_from[next_cell] = cell
				move_cells.append(next_cell)
				standable_cells.append(next_cell)
				queue.append([next_cell, dist + 1])

	# 2. Outer Red: Tiles attackable from any reachable tile, minus the blue area
	var attack_dict = {}
	for stand_cell in standable_cells:
		for x in range(-unit.rng, unit.rng + 1):
			for y in range(-unit.rng, unit.rng + 1):
				var dist = abs(x) + abs(y)
				if dist > 0 and dist <= unit.rng:
					var c = stand_cell + Vector2i(x, y)
					if map.get_cell_source_id(c) != -1:
						if unit.has_moved or (c != origin and c not in move_cells):
							attack_dict[c] = true

	for c in attack_dict.keys():
		attack_cells.append(c)

	queue_redraw()

func get_grid_path(target_cell: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not came_from.has(target_cell):
		return path
	var curr = target_cell
	while came_from[curr] != curr:
		path.push_front(curr)
		curr = came_from[curr]
	return path

func clear():
	move_cells.clear()
	attack_cells.clear()
	came_from.clear()
	queue_redraw()

func _draw():
	if not tile_map:
		return
	var tile_size = Vector2(tile_map.tile_set.tile_size)
	
	# Inner Blue
	for cell in move_cells:
		var pos = to_local(tile_map.to_global(tile_map.map_to_local(cell))) - (tile_size / 2.0)
		draw_rect(Rect2(pos, tile_size), Color(0.1, 0.45, 1.0, 0.45))
		
	# Outer Red
	for cell in attack_cells:
		var pos = to_local(tile_map.to_global(tile_map.map_to_local(cell))) - (tile_size / 2.0)
		draw_rect(Rect2(pos, tile_size), Color(1.0, 0.15, 0.15, 0.45))

class_name RangeOverlay
extends Node2D

var tile_map: TileMapLayer
var move_cells: Array[Vector2i] = []
var attack_cells: Array[Vector2i] = []

func calculate_and_show(map: TileMapLayer, unit: Unit, origin: Vector2i, occupied_cells: Array[Vector2i]):
	tile_map = map
	move_cells.clear()
	attack_cells.clear()

	# 1. Inner Blue: Reachable movement tiles
	var standable_cells: Array[Vector2i] = [origin]
	if not unit.has_moved:
		for x in range(-unit.mov, unit.mov + 1):
			for y in range(-unit.mov, unit.mov + 1):
				if abs(x) + abs(y) <= unit.mov:
					var c = origin + Vector2i(x, y)
					if map.get_cell_source_id(c) != -1 and (c == origin or c not in occupied_cells):
						if c != origin:
							move_cells.append(c)
						if c not in standable_cells:
							standable_cells.append(c)

	# 2. Outer Red: Tiles attackable from any standable tile, minus the blue area
	var attack_dict = {}
	for stand_cell in standable_cells:
		for x in range(-unit.rng, unit.rng + 1):
			for y in range(-unit.rng, unit.rng + 1):
				var dist = abs(x) + abs(y)
				if dist > 0 and dist <= unit.rng:
					var c = stand_cell + Vector2i(x, y)
					if map.get_cell_source_id(c) != -1:
						# Only draw red if it's NOT already a blue move tile (or origin)
						if unit.has_moved or (c != origin and c not in move_cells):
							attack_dict[c] = true

	for c in attack_dict.keys():
		attack_cells.append(c)

	queue_redraw()

func clear():
	move_cells.clear()
	attack_cells.clear()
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

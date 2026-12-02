extends Node2D

@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var units_container: Node2D = $Units

var selected_unit: Node2D = null

func _ready():
	# Snap all 4 characters to the exact center of their starting tiles
	for unit in units_container.get_children():
		var grid_pos = tile_map.local_to_map(tile_map.to_local(unit.global_position))
		unit.global_position = tile_map.to_global(tile_map.map_to_local(grid_pos))

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var clicked_cell = tile_map.local_to_map(tile_map.to_local(get_global_mouse_position()))
		handle_click(clicked_cell)

func handle_click(cell: Vector2i):
	# Ignore clicks on empty void outside your painted map
	if tile_map.get_cell_source_id(cell) == -1:
		return

	# 1. If we clicked a unit, select it
	var clicked_unit = get_unit_at_cell(cell)
	if clicked_unit:
		select_unit(clicked_unit)
		return

	# 2. If a unit is already selected and we clicked an empty tile, move it
	if selected_unit:
		move_unit(selected_unit, cell)

func get_unit_at_cell(cell: Vector2i) -> Node2D:
	for unit in units_container.get_children():
		var unit_cell = tile_map.local_to_map(tile_map.to_local(unit.global_position))
		if unit_cell == cell:
			return unit
	return null

func select_unit(unit: Node2D):
	if selected_unit:
		selected_unit.modulate = Color.WHITE
	
	selected_unit = unit
	selected_unit.modulate = Color.YELLOW # Visual feedback that it's selected

func move_unit(unit: Node2D, target_cell: Vector2i):
	var target_pos = tile_map.to_global(tile_map.map_to_local(target_cell))
	
	# Smooth 0.15s glide to the new tile
	var tween = create_tween()
	tween.tween_property(unit, "global_position", target_pos, 0.15)
	
	unit.modulate = Color.WHITE
	selected_unit = null

extends Node2D

enum Turn { PLAYER, ENEMY }

@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var range_overlay: RangeOverlay = $RangeOverlay
@onready var combat_overlay: CombatOverlay = $CombatOverlay
@onready var units_container: Node2D = $Units
@onready var cursor: ColorRect = $Cursor

@onready var hud: CanvasLayer = $HUD
@onready var phase_label: Label = $HUD/PhaseLabel
@onready var unit_info_label: Label = $HUD/UnitInfoLabel

@onready var game_over_overlay: CanvasLayer = $GameOverOverlay
@onready var result_text: Label = $GameOverOverlay/ColorRect/ResultText
@onready var restart_button: Button = $GameOverOverlay/ColorRect/RestartButton

var current_turn: Turn = Turn.PLAYER
var selected_unit: Unit = null
var cursor_cell: Vector2i = Vector2i.ZERO
var is_busy: bool = false
var phase_count: int = 1

func _ready():
	game_over_overlay.visible = false
	restart_button.pressed.connect(func(): get_tree().reload_current_scene())

	for unit in get_all_units():
		var grid_pos = get_cell(unit)
		unit.global_position = tile_map.to_global(tile_map.map_to_local(grid_pos))
	
	var players = get_team_units(false)
	if players.size() > 0:
		cursor_cell = get_cell(players[0])
		
	style_hud_box(phase_label)
	style_hud_box(unit_info_label)
	
	set_phase_ui(Turn.PLAYER)
	update_cursor_visual()

func _unhandled_input(event):
	if current_turn != Turn.PLAYER or is_busy:
		return

	var move_dir = Vector2i.ZERO
	if event.is_action_pressed("ui_up") or is_key_just_pressed(event, KEY_W):
		move_dir = Vector2i.UP
	elif event.is_action_pressed("ui_down") or is_key_just_pressed(event, KEY_S):
		move_dir = Vector2i.DOWN
	elif event.is_action_pressed("ui_left") or is_key_just_pressed(event, KEY_A):
		move_dir = Vector2i.LEFT
	elif event.is_action_pressed("ui_right") or is_key_just_pressed(event, KEY_D):
		move_dir = Vector2i.RIGHT

	if move_dir != Vector2i.ZERO:
		var next_cell = cursor_cell + move_dir
		if tile_map.get_cell_source_id(next_cell) != -1:
			cursor_cell = next_cell
			update_cursor_visual()
		return

	if event.is_action_pressed("ui_accept"):
		handle_confirm(cursor_cell)
	elif event.is_action_pressed("ui_cancel"):
		clear_selection()
	elif is_key_just_pressed(event, KEY_TAB):
		end_player_turn()

func is_key_just_pressed(event: InputEvent, keycode: int) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode

func update_cursor_visual():
	var center_pos = tile_map.to_global(tile_map.map_to_local(cursor_cell))
	cursor.global_position = center_pos - (cursor.size / 2.0)
	update_unit_info()

func handle_confirm(cell: Vector2i):
	var clicked_unit = get_unit_at_cell(cell)

	if clicked_unit:
		if not clicked_unit.is_enemy:
			if clicked_unit == selected_unit and selected_unit.has_moved:
				finish_unit_turn(selected_unit)
			elif not clicked_unit.has_acted:
				select_unit(clicked_unit)
		elif selected_unit and not selected_unit.has_acted:
			if manhattan_dist(get_cell(selected_unit), cell) <= selected_unit.rng:
				attack_unit(selected_unit, clicked_unit)
		return

	if selected_unit and not selected_unit.has_moved and cell in range_overlay.move_cells:
		is_busy = true
		var path = range_overlay.get_grid_path(cell)
		range_overlay.clear()
		await move_unit_along_path(selected_unit, path)
		selected_unit.has_moved = true
		is_busy = false
		
		if not has_enemy_in_range(selected_unit):
			finish_unit_turn(selected_unit)
		else:
			range_overlay.calculate_and_show(tile_map, selected_unit, get_cell(selected_unit), get_occupied_cells())

func select_unit(unit: Unit):
	clear_selection()
	selected_unit = unit
	selected_unit.modulate = Color.YELLOW
	range_overlay.calculate_and_show(tile_map, unit, get_cell(unit), get_occupied_cells())

func clear_selection():
	if selected_unit and not selected_unit.has_acted:
		selected_unit.modulate = Color.WHITE
	selected_unit = null
	range_overlay.clear()

func move_unit(unit: Unit, target_cell: Vector2i):
	var target_pos = tile_map.to_global(tile_map.map_to_local(target_cell))
	var tween = create_tween()
	tween.tween_property(unit, "global_position", target_pos, 0.15)
	await tween.finished

func run_combat(attacker: Unit, defender: Unit):
	var dmg = attacker.calculate_damage_to(defender)
	hud.visible = false # Hide HUD during battle
	await combat_overlay.play_combat(attacker, defender, dmg)
	hud.visible = true
	defender.take_damage(dmg)

func attack_unit(attacker: Unit, defender: Unit):
	is_busy = true
	range_overlay.clear()
	await run_combat(attacker, defender)
	is_busy = false
	
	if check_win_lose():
		return
	finish_unit_turn(attacker)

func end_player_turn():
	clear_selection()
	set_phase_ui(Turn.ENEMY)
	run_enemy_turn()

func run_enemy_turn():
	is_busy = true
	await get_tree().create_timer(0.4).timeout
	
	for enemy in get_team_units(true):
		if not is_instance_valid(enemy):
			continue
		var target = get_nearest_player(enemy)
		if not target:
			break
			
		var steps_left = enemy.mov
		while steps_left > 0 and manhattan_dist(get_cell(enemy), get_cell(target)) > enemy.rng:
			var next_cell = get_step_toward(get_cell(enemy), get_cell(target))
			if next_cell == get_cell(enemy):
				break
			await move_unit(enemy, next_cell)
			steps_left -= 1
			
		if is_instance_valid(target) and manhattan_dist(get_cell(enemy), get_cell(target)) <= enemy.rng:
			await run_combat(enemy, target)
			if check_win_lose():
				return
			await get_tree().create_timer(0.2).timeout

	for player in get_team_units(false):
		player.reset_turn()
	phase_count += 1
	set_phase_ui(Turn.PLAYER)
	is_busy = false
	update_unit_info()

# --- UI & Grid Helpers ---

func style_hud_box(label: Label):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.65) # Transparent black
	box.set_corner_radius_all(4)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	label.add_theme_stylebox_override("normal", box)

func set_phase_ui(turn: Turn):
	current_turn = turn
	phase_label.text = "Phase %d" % phase_count
	if turn == Turn.PLAYER:
		phase_label.add_theme_color_override("font_color", Color(0.3, 0.7, 1.0)) # Blue
	else:
		phase_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3)) # Red

func update_unit_info():
	var u = get_unit_at_cell(cursor_cell)
	if u:
		unit_info_label.visible = true
		unit_info_label.text = "%s\nHP: %d/%d\nATK: %d   MAG: %d\nDEF: %d   RES: %d" % [
			u.unit_name, u.current_hp, u.max_hp, u.atk, u.mag, u.def, u.res
		]
	else:
		unit_info_label.visible = false

func get_all_units() -> Array[Unit]:
	var list: Array[Unit] = []
	for child in units_container.get_children():
		if child is Unit and is_instance_valid(child) and not child.is_queued_for_deletion():
			list.append(child)
	return list

func get_team_units(is_enemy_team: bool) -> Array[Unit]:
	return get_all_units().filter(func(u): return u.is_enemy == is_enemy_team)

func get_occupied_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for u in get_all_units():
		cells.append(get_cell(u))
	return cells

func get_cell(unit: Unit) -> Vector2i:
	return tile_map.local_to_map(tile_map.to_local(unit.global_position))

func get_unit_at_cell(cell: Vector2i) -> Unit:
	for unit in get_all_units():
		if get_cell(unit) == cell:
			return unit
	return null

func manhattan_dist(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

func get_nearest_player(enemy: Unit) -> Unit:
	var nearest: Unit = null
	var best_dist = 9999
	for p in get_team_units(false):
		var d = manhattan_dist(get_cell(enemy), get_cell(p))
		if d < best_dist:
			best_dist = d
			nearest = p
	return nearest

func get_step_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	var best_cell = from
	var best_dist = manhattan_dist(from, to)
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var candidate = from + dir
		if tile_map.get_cell_source_id(candidate) != -1 and get_unit_at_cell(candidate) == null:
			var d = manhattan_dist(candidate, to)
			if d < best_dist:
				best_dist = d
				best_cell = candidate
	return best_cell

func has_enemy_in_range(unit: Unit) -> bool:
	var unit_cell = get_cell(unit)
	for enemy in get_team_units(true):
		if manhattan_dist(unit_cell, get_cell(enemy)) <= unit.rng:
			return true
	return false

func finish_unit_turn(unit: Unit):
	unit.mark_done()
	clear_selection()
	if get_team_units(false).all(func(u): return u.has_acted):
		end_player_turn()

func check_win_lose() -> bool:
	if get_team_units(true).is_empty():
		show_game_over("VICTORY!")
		return true
	if get_team_units(false).is_empty():
		show_game_over("DEFEAT!")
		return true
	return false

func show_game_over(message: String):
	is_busy = true
	clear_selection()
	hud.visible = false
	result_text.text = message
	game_over_overlay.visible = true
	
func move_unit_along_path(unit: Unit, path: Array[Vector2i]):
	for step in path:
		var target_pos = tile_map.to_global(tile_map.map_to_local(step))
		var tween = create_tween()
		tween.tween_property(unit, "global_position", target_pos, 0.1)
		await tween.finished

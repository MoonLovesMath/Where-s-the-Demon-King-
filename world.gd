extends Node2D

enum Turn { PLAYER, ENEMY }

@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var units_container: Node2D = $Units
@onready var cursor: ColorRect = $Cursor

# Combat Screen Nodes
@onready var combat_overlay: CanvasLayer = $CombatOverlay
@onready var attacker_sprite: TextureRect = $CombatOverlay/Background/AttackerSprite
@onready var defender_sprite: TextureRect = $CombatOverlay/Background/DefenderSprite
@onready var battle_text: Label = $CombatOverlay/Background/BattleText

# Game Over Nodes
@onready var game_over_overlay: CanvasLayer = $GameOverOverlay
@onready var result_text: Label = $GameOverOverlay/ColorRect/ResultText
@onready var restart_button: Button = $GameOverOverlay/ColorRect/RestartButton

var current_turn: Turn = Turn.PLAYER
var selected_unit: Unit = null
var cursor_cell: Vector2i = Vector2i.ZERO
var is_busy: bool = false

func _ready():
	combat_overlay.visible = false
	game_over_overlay.visible = false
	restart_button.pressed.connect(func(): get_tree().reload_current_scene())

	for unit in get_all_units():
		var grid_pos = get_cell(unit)
		unit.global_position = tile_map.to_global(tile_map.map_to_local(grid_pos))
	
	var players = get_team_units(false)
	if players.size() > 0:
		cursor_cell = get_cell(players[0])
	update_cursor_visual()
	print("--- PLAYER TURN (WASD/Arrows: Move | Space: Select/Act | Esc: Cancel | Tab: End Turn) ---")

func _unhandled_input(event):
	if current_turn != Turn.PLAYER or is_busy:
		return

	# 1. Cursor Movement (Arrow keys OR WASD)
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

	# 2. Confirm (Space / Enter)
	if event.is_action_pressed("ui_accept"):
		handle_confirm(cursor_cell)
		return

	# 3. Cancel Selection (Esc)
	if event.is_action_pressed("ui_cancel"):
		if selected_unit and not selected_unit.has_acted:
			selected_unit.modulate = Color.WHITE
			selected_unit = null
		return

	# 4. End Turn (Tab)
	if is_key_just_pressed(event, KEY_TAB):
		end_player_turn()

func is_key_just_pressed(event: InputEvent, keycode: int) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == keycode

func update_cursor_visual():
	var center_pos = tile_map.to_global(tile_map.map_to_local(cursor_cell))
	cursor.global_position = center_pos - (cursor.size / 2.0)

func handle_confirm(cell: Vector2i):
	var clicked_unit = get_unit_at_cell(cell)

	# 1. Clicked a unit
	if clicked_unit:
		if not clicked_unit.is_enemy:
			if clicked_unit == selected_unit and selected_unit.has_moved:
				finish_unit_turn(selected_unit)
			elif not clicked_unit.has_acted:
				select_unit(clicked_unit)
		elif selected_unit and not selected_unit.has_acted:
			if manhattan_dist(get_cell(selected_unit), cell) <= selected_unit.attack_range:
				attack_unit(selected_unit, clicked_unit)
		return

	# 2. Clicked an empty tile -> move selected unit
	if selected_unit and not selected_unit.has_moved:
		if manhattan_dist(get_cell(selected_unit), cell) <= selected_unit.move_range:
			is_busy = true
			await move_unit(selected_unit, cell)
			selected_unit.has_moved = true
			is_busy = false
			
			if not has_enemy_in_range(selected_unit):
				finish_unit_turn(selected_unit)

func select_unit(unit: Unit):
	if selected_unit and not selected_unit.has_acted:
		selected_unit.modulate = Color.WHITE
	selected_unit = unit
	selected_unit.modulate = Color.YELLOW

func move_unit(unit: Unit, target_cell: Vector2i):
	var target_pos = tile_map.to_global(tile_map.map_to_local(target_cell))
	var tween = create_tween()
	tween.tween_property(unit, "global_position", target_pos, 0.15)
	await tween.finished

func attack_unit(attacker: Unit, defender: Unit):
	is_busy = true
	await play_combat_screen(attacker, defender)
	defender.take_damage(attacker.attack_power)
	is_busy = false
	
	if check_win_lose():
		return
	finish_unit_turn(attacker)

func play_combat_screen(attacker: Unit, defender: Unit):
	attacker_sprite.texture = attacker.get_node("Sprite2D").texture
	defender_sprite.texture = defender.get_node("Sprite2D").texture
	
	var predicted_hp = max(0, defender.current_hp - attacker.attack_power)
	battle_text.text = "%s attacks %s for %d damage! (%d -> %d HP)" % [
		attacker.unit_name, defender.unit_name, attacker.attack_power, defender.current_hp, predicted_hp
	]
	
	combat_overlay.visible = true
	await get_tree().create_timer(0.3).timeout
	
	var start_x = attacker_sprite.position.x
	var tween = create_tween()
	tween.tween_property(attacker_sprite, "position:x", start_x + 60, 0.12)
	tween.tween_property(defender_sprite, "modulate", Color.RED, 0.08)
	tween.tween_property(defender_sprite, "modulate", Color.WHITE, 0.08)
	tween.tween_property(attacker_sprite, "position:x", start_x, 0.12)
	await tween.finished
	
	await get_tree().create_timer(0.8).timeout
	combat_overlay.visible = false

func end_player_turn():
	if selected_unit and not selected_unit.has_acted:
		selected_unit.modulate = Color.WHITE
	selected_unit = null
	current_turn = Turn.ENEMY
	run_enemy_turn()

func run_enemy_turn():
	is_busy = true
	print("--- ENEMY TURN ---")
	await get_tree().create_timer(0.4).timeout
	
	for enemy in get_team_units(true):
		if not is_instance_valid(enemy):
			continue
		var target = get_nearest_player(enemy)
		if not target:
			break
			
		var steps_left = enemy.move_range
		while steps_left > 0 and manhattan_dist(get_cell(enemy), get_cell(target)) > enemy.attack_range:
			var next_cell = get_step_toward(get_cell(enemy), get_cell(target))
			if next_cell == get_cell(enemy):
				break
			await move_unit(enemy, next_cell)
			steps_left -= 1
			
		if is_instance_valid(target) and manhattan_dist(get_cell(enemy), get_cell(target)) <= enemy.attack_range:
			await play_combat_screen(enemy, target)
			target.take_damage(enemy.attack_power)
			if check_win_lose():
				return
			await get_tree().create_timer(0.2).timeout

	for player in get_team_units(false):
		player.reset_turn()
	current_turn = Turn.PLAYER
	is_busy = false
	print("--- PLAYER TURN ---")

# --- Helper Functions ---

func get_all_units() -> Array[Unit]:
	var list: Array[Unit] = []
	for child in units_container.get_children():
		if child is Unit and is_instance_valid(child) and not child.is_queued_for_deletion():
			list.append(child)
	return list

func get_team_units(is_enemy_team: bool) -> Array[Unit]:
	return get_all_units().filter(func(u): return u.is_enemy == is_enemy_team)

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
	var players = get_team_units(false)
	var nearest: Unit = null
	var best_dist = 9999
	for p in players:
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
		if manhattan_dist(unit_cell, get_cell(enemy)) <= unit.attack_range:
			return true
	return false

func finish_unit_turn(unit: Unit):
	unit.mark_done()
	selected_unit = null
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
	result_text.text = message
	game_over_overlay.visible = true

class_name CombatOverlay
extends CanvasLayer

@onready var attacker_sprite: TextureRect = $Background/AttackerSprite
@onready var defender_sprite: TextureRect = $Background/DefenderSprite
@onready var battle_text: Label = $Background/BattleText

func _ready():
	visible = false
	layer = 10 # Guarantees combat always renders on top of everything

func play_combat(attacker: Unit, defender: Unit, dmg: int):
	attacker_sprite.texture = attacker.get_node("Sprite2D").texture
	defender_sprite.texture = defender.get_node("Sprite2D").texture
	
	var predicted_hp = max(0, defender.current_hp - dmg)
	battle_text.text = "%s attacks %s for %d damage! (%d -> %d HP)" % [
		attacker.unit_name, defender.unit_name, dmg, defender.current_hp, predicted_hp
	]
	
	visible = true
	await get_tree().create_timer(0.3).timeout
	
	var start_x = attacker_sprite.position.x
	var tween = create_tween()
	tween.tween_property(attacker_sprite, "position:x", start_x + 60, 0.12)
	tween.tween_property(defender_sprite, "modulate", Color.RED, 0.08)
	tween.tween_property(defender_sprite, "modulate", Color.WHITE, 0.08)
	tween.tween_property(attacker_sprite, "position:x", start_x, 0.12)
	await tween.finished
	
	await get_tree().create_timer(0.8).timeout
	visible = false

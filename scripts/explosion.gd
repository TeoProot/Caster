extends Node2D

@export var explosion_damage = 2.0
@onready var hitbox = $Hitbox

var already_hit = []


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target = area.get_parent()
	if target in already_hit:
		return
	already_hit.append(target)

	var hit_something = false
	if target.has_method("take_damage"):
		target.take_damage(explosion_damage, global_position)
		hit_something = true

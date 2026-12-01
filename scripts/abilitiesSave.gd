class_name Abilities
extends Resource

enum Ability { SLASH = 1, CAST = 2, DASH = 4, SLASH_DASH = 8, WALL_JUMP = 16 }

@export_flags("Slash", "Cast", "Dash", "Slash Dash", "Wall Jump") var unlocked = 0
@export var use_in_editor_runs = true

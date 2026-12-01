extends Area2D
class_name HurtHitBox


func _ready() -> void:
	body_entered.connect(_on_body_entered)
func _on_body_entered(body: Node2D):
	if body is TileMapLayer:
		get_parent().take_hit()

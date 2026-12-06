extends Area2D

@export var room_camera: PhantomCamera2D
@export var active_priority := 10
@export var inactive_priority := 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if room_camera:
		room_camera.priority = inactive_priority
		_bind_target.call_deferred()


func _bind_target() -> void:
	if room_camera.follow_target == null:
		room_camera.follow_target = get_tree().get_first_node_in_group("player") as Node2D


func _on_body_entered(body: Node2D) -> void:
	if room_camera and body.is_in_group("player"):
		room_camera.priority = active_priority


func _on_body_exited(body: Node2D) -> void:
	if room_camera and body.is_in_group("player"):
		room_camera.priority = inactive_priority

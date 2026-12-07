extends Node


@export var base_offset := Vector2(0, -36)
@export var look_ahead := 40.0
@export var look_ahead_speed := 3.0
@export var damping_x := 0.1
@export var damping_y_grounded := 0.12
@export var damping_y_airborne := 0.3
@export var damping_y_falling := 0.03
@export var fall_speed_start := 300.0
@export var fall_speed_full := 700.0
@export var damping_blend_speed := 6.0
@export var ledge_look_down := 60.0
@export var ledge_delay := 0.5
@export var ledge_check_x := 14.0
@export var ledge_drop := 40.0
@export var ledge_pan_speed := 3.0

var _pcam: PhantomCamera2D
var _facing := 1.0
var _bias := 0.0
var _ledge_y := 0.0
var _ledge_timer := 0.0
var _damp_y := 0.12


func _ready() -> void:
	_pcam = get_parent() as PhantomCamera2D
	if _pcam == null:
		push_warning("put this under a node under a phantomcamera 2 d")
		set_physics_process(false)
		return
	_pcam.follow_damping = true
	_damp_y = damping_y_grounded
	snap_to_target()

func snap_to_target() -> void:
	var target := _pcam.follow_target as Node2D
	if target == null:
		target = get_parent().get_parent().global_position
	if target:
		_pcam.global_position = target.global_position + base_offset

func _physics_process(delta: float) -> void:
	var body := _pcam.follow_target as CharacterBody2D
	if body == null:
		return

	# Facing: player.gd flips its Sprite2D when turning
	var spr = body.get("sprite")
	if spr is Sprite2D:
		_facing = -1.0 if spr.flip_h else 1.0

	# Direction bias
	_bias = lerpf(_bias, _facing * look_ahead, _smooth(look_ahead_speed, delta))

	# Ledge look-down
	if _at_ledge(body):
		_ledge_timer += delta
	else:
		_ledge_timer = 0.0
	var ledge_target := ledge_look_down if _ledge_timer >= ledge_delay else 0.0
	_ledge_y = lerpf(_ledge_y, ledge_target, _smooth(ledge_pan_speed, delta))

	# Vertical damping from vertical velocity
	var target_damp := damping_y_grounded
	if not body.is_on_floor():
		target_damp = damping_y_airborne
		if body.velocity.y > 0.0:
			var t := clampf(inverse_lerp(fall_speed_start, fall_speed_full, body.velocity.y), 0.0, 1.0)
			target_damp = lerpf(damping_y_airborne, damping_y_falling, t)
	_damp_y = lerpf(_damp_y, target_damp, _smooth(damping_blend_speed, delta))

	_pcam.follow_offset = Vector2(base_offset.x + _bias, base_offset.y + _ledge_y)
	_pcam.follow_damping_value = Vector2(damping_x, _damp_y)


func _at_ledge(body: CharacterBody2D) -> bool:
	if not body.is_on_floor() or absf(body.velocity.x) > 5.0:
		return false
	var from := body.global_position + Vector2(_facing * ledge_check_x, -4.0)
	var to := from + Vector2(0.0, ledge_drop + 4.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, body.collision_mask)
	query.exclude = [body.get_rid()]
	query.hit_from_inside = true  # standing against a wall shouldn't read as a ledge
	return body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _smooth(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)

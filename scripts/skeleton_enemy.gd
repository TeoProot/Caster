extends CharacterBody2D

enum State {
	PATROL,
	NOTICING,
	CHASE,
	ATTACK,
	HURT,
	DEAD,
}

@export var hit_sound: AudioStream
@export var speed: float = 50.0
@export var chase_multiplier: float = 1.6
@export var dmg: float = 1.0
@export var axe_dmg: float = 2.0
@export var walker: bool = false
@export var attack_range: float = 45.0
@export var attack_cooldown: float = 1.5
@export var lose_sight_time: float = 1.5

@onready var hitbox = $DamageBox
@onready var ap = $AnimationPlayer
@onready var raycast = $RayCast2D
@onready var sprite = $visual/Skeleton
@onready var visuals = $visual
@onready var axe = $DamageBox/Axe

var health: int = 3
var direction: int = -1
var state: State = State.PATROL
var target: Node2D = null
var sight_timer: float = 0.0
var attack_cd: float = 0.0


func _ready() -> void:
	ap.animation_finished.connect(_on_animation_finished)
	face(direction)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	attack_cd = maxf(attack_cd - delta, 0.0)

	match state:
		State.PATROL:
			patrol()
		State.CHASE:
			chase(delta)
		_:
			velocity.x = 0.0

	move_and_slide()
	if state != State.DEAD:
		dmg_touching_player()
	update_animation()


func patrol() -> void:
	if walker:
		if is_on_wall():
			face(-direction)
		velocity.x = speed * direction
	else:
		velocity.x = 0.0
	if can_see_player():
		start_noticing()


func chase(delta: float) -> void:
	if not is_instance_valid(target):
		target = null
		state = State.PATROL
		return

	var dx := target.global_position.x - global_position.x
	if absf(dx) > 4.0:
		face(1 if dx > 0.0 else -1)

	if can_see_player():
		sight_timer = lose_sight_time
	else:
		sight_timer -= delta
		if sight_timer <= 0.0:
			target = null
			state = State.PATROL
			return

	if absf(dx) <= attack_range:
		velocity.x = 0.0
		if attack_cd <= 0.0:
			start_attack()
	elif walker and not is_on_wall():
		velocity.x = speed * chase_multiplier * direction
	else:
		velocity.x = 0.0


func can_see_player() -> bool:
	var c = raycast.get_collider()
	if c != null and c.is_in_group("player"):
		target = c
		return true
	return false


func start_noticing() -> void:
	state = State.NOTICING
	sight_timer = lose_sight_time
	ap.stop()
	ap.play("SeePlayer")


func start_attack() -> void:
	state = State.ATTACK
	attack_cd = attack_cooldown
	ap.stop()
	ap.play("Attack")


func face(dir: int) -> void:
	direction = dir
	visuals.scale.x = dir
	hitbox.scale.x = dir
	raycast.target_position.x = absf(raycast.target_position.x) * dir


func update_animation() -> void:
	if state == State.PATROL or state == State.CHASE:
		ap.play("Walk" if absf(velocity.x) > 1.0 else "Idle")


func _on_animation_finished(anim_name: StringName) -> void:
	match anim_name:
		&"SeePlayer":
			if state == State.NOTICING:
				state = State.CHASE
		&"Attack":
			if state == State.ATTACK:
				state = State.CHASE
		&"TakeHit":
			if state == State.HURT:
				state = State.CHASE if target != null else State.PATROL
		&"Death":
			if state == State.DEAD:
				queue_free()


func play_sound(stream: AudioStream):
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.pitch_scale = randf_range(0.9, 1.1)
	p.stream = stream
	p.pitch_scale = randf_range(0.9, 1.1)
	p.global_position = global_position
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.play()


func dmg_touching_player() -> void:
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)
	if state == State.ATTACK:
		for body in axe.get_overlapping_bodies():
			if body.is_in_group("player"):
				body.take_hit(axe_dmg, global_position)


func take_damage(amount: int, from_position: Vector2) -> void:
	if state == State.DEAD:
		return
	play_sound(hit_sound)
	health -= amount
	if health <= 0:
		die()
		return

	modulate = Color(1.0, 0.0, 0.0, 0.51)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)

	var dx := from_position.x - global_position.x
	if target == null and dx != 0.0:
		face(1 if dx > 0.0 else -1)

	state = State.HURT
	sight_timer = lose_sight_time
	ap.stop()
	ap.play("TakeHit")


func die() -> void:
	state = State.DEAD
	modulate = Color.WHITE
	hitbox.set_deferred("monitoring", false)
	axe.set_deferred("monitoring", false)
	ap.stop()
	ap.play("Death")

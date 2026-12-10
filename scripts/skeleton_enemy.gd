extends CharacterBody2D

@export var hit_sound: AudioStream
@export var speed: float = 50.0
@export var dmg: float = 1.0
@export var walker: bool = false

@onready var hitbox = $HitBox
@onready var ap = $AnimationPlayer
@onready var raycast = $RayCast2D

var health: int = 3
var direction: int = -1
var taking_dmg: bool = false
var is_dead: bool = false
var seeing_player: bool = false


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	if is_dead:
		velocity.x = 0
		move_and_slide()
		return
	dmg_touching_player()
	if walker:
		if is_on_wall():
			direction *= -1
		velocity.x = speed * direction
		$Skeleton.flip_h = direction == -1
		if check_for_player():
			seeing_player = true
	else:
		velocity.x = 0
	if taking_dmg:
		velocity.x = 0
	move_and_slide()
	animation_manager()


func check_for_player():
	return raycast.get_collider()


func play_sound(stream: AudioStream):
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.pitch_scale = randf_range(0.9, 1.1)
	p.stream = stream
	p.global_position = global_position
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.play()


func animation_manager() -> void:
	if is_dead:
		ap.play("Death")
	elif taking_dmg:
		ap.play("TakeHit")
	elif walker:
		ap.play("Walk")
	else:
		ap.play("Idle")


func dmg_touching_player() -> void:
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)


func take_damage(amount: int, _from_position: Vector2) -> void:
	if is_dead:
		return
	play_sound(hit_sound)
	health -= amount
	print(health)
	if health <= 0:
		die()
		return
	modulate = Color(1.0, 0.0, 0.0, 0.51)
	get_tree().create_timer(0.1).timeout.connect(
		func():
			modulate = Color.WHITE,
	)

	taking_dmg = true
	ap.stop() # restart the animation if hit again mid-hurt
	ap.play("TakeHit")
	await ap.animation_finished
	taking_dmg = false


func die() -> void:
	is_dead = true
	modulate = Color.WHITE
	hitbox.get_child(0).set_deferred("disabled", true)
	ap.play("Death")
	await ap.animation_finished
	queue_free()

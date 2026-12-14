extends CharacterBody2D

@export var hit_sound: AudioStream
@export var health: float = 3.0
@export var dmg: int = 1
@onready var hitbox := $HitBox
@onready var ap = $AnimatedSprite2D


func play_sound(stream: AudioStream):
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.global_position = global_position
	p.pitch_scale = randf_range(0.9, 1.1)
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.play()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	move_and_slide()
	dmgTouchingPlayer()
	if health > 3:
		modulate = Color(1.0, 0.0, 0.0, 1.0)
	elif health > 2:
		modulate = Color(0.0, 1.0, 0.0, 1.0)
	elif health > 1:
		modulate = Color(1.0, 0.0, 1.0, 1.0)
	else:
		modulate = Color(1.0, 1.0, 1.0, 1.0)


func dmgTouchingPlayer():
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)


func take_damage(amount, fromPosition): #fromPosition might be used in the future, idk
	play_sound(hit_sound)
	health -= amount
	modulate = Color(1.0, 0.989, 0.984, 1.0)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if health <= 0:
		hitbox.get_child(0).set_deferred("disabled", true)
		ap.play("Death")
		await ap.animation_finished
		queue_free()

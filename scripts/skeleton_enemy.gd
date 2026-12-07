extends CharacterBody2D

@export var speed: float = 50

@onready var hitbox = $HitBox

var direction: int = -1

func _physics_process(delta: float) -> void:
	if is_on_wall():
		direction *= -1
	velocity.x = speed * direction
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	move_and_slide()
	$Skeleton.flip_h = direction == -1

func dmgTouchingPlayer():
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)

func take_damage(amount, fromPosition): #fromPosition might be used in the future, idk
	health -= amount
	modulate = Color(1.0, 0.989, 0.984, 1.0)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if health <= 0:
		hitbox.get_child(0).set_deferred("disabled", true)
		ap.play("Death")
		await ap.animation_finished
		queue_free()

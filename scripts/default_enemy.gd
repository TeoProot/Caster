extends CharacterBody2D

@export var speed: float = 50
@export var dmg: float = 1
@export var walker: bool = false
@export var health : float = 3.0

@onready var hitbox = $HitBox
@onready var ap = $AnimationPlayer


var direction: int = -1

func _process(delta: float) -> void:
	dmgTouchingPlayer()

func _physics_process(delta: float) -> void:
	if not is_on_floor():     
		velocity.y += get_gravity().y * delta
	move_and_slide()
	if health <= 0:
		return
	if walker == false:
		ap.play("Idle")
		return
	if is_on_wall():
		direction *= -1
	velocity.x = speed * direction
	$Skeleton.flip_h = direction == -1
	ap.play("Walk")

func dmgTouchingPlayer():
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)

func take_damage(amount, fromPosition): #fromPosition might be used in the future, idk
	health -= amount
	print(health)
	modulate = Color(1.0, 0.0, 0.0, 0.51)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	ap.play("TakeHit")
	if health <= 0:
		hitbox.get_child(0).set_deferred("disabled", true)
		ap.play("Death")
		await ap.animation_finished
		queue_free()

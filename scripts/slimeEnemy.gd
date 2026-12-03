extends CharacterBody2D

@export var health: float = 5.0
@export var dmg: int = 1;

@onready var hitbox := $HitBox

@onready var ap = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	move_and_slide()
	dmgTouchingPlayer()

func dmgTouchingPlayer():
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.take_hit(dmg, global_position)

func take_damage(amount, fromPosition): #fromPosition might be used in the future, idk
	health -= amount
	modulate = Color(1, 0.4, 0.4)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if health <= 0:
		ap.play("Death")
		await ap.animation_finished
		queue_free()

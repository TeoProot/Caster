extends CharacterBody2D

signal lives_changed(lives: int)

@export_category("Movement")
@export var speed: float = 300.0
@export var acceleration: float = 1800.0
@export var deceleration: float = 2400.0
@export var turn_acceleration: float = 3000.0

@export_category("Jumping & Gravity")
@export var gravity: float = 1800.0
@export var jump_force: float = 450.0
@export var jump_cut: float = 0.4
@export var max_fall_speed: float = 1000.0
@export var fall_gravity_multiplier: float = 1.6
@export var apex_gravity_multiplier: float = 0.5
@export var apex_threshold: float = 80.0

@export_category("Wall & Ledge")
@export var wall_slide_speed: float = 100.0
@export var wall_jump_force: Vector2 = Vector2(300.0, 420.0)
@export var wall_jump_lock_time: float = 0.15
@export var wall_coyote_time: float = 0.1
@export var ledge_forgiveness_height: int = 6
@export var ledge_forgiveness_push: float = 2.0

@export_category("Spells & Recoil")
@export var max_charges: int = 2
@export var shoot_cooldown: float = 0.3
@export var spell_speed: float = 600.0
@export var spell_blast_radius: float = 80.0
@export var spell_blast_force: float = 600.0
@export var blast_decay: float = 1500.0
@export var recoil_force: float = 150.0
@export var recoil_vertical_scale: float = 0.25

@export_category("Aiming")
@export var aim_time_scale: float = 0.4
@export var aim_max_distance: float = 800.0
@export var dot_spacing: float = 18.0
@export var dot_speed: float = 50.0
@export var dot_radius: float = 2.0
@export var aim_rotation_speed: float = 3.5
@export var aim_start_delay: float = 0.1

@export_category("Melee")
@export var slash_damage: float = 1.0
@export var slash_move_multiplier: float = 0.3

@export_category("Health & Damage")
@export var max_lives: int = 4
@export var knockback_on_hurt: Vector2 = Vector2(200.0, -250.0)
@export var stun_time: float = 0.4
@export var invincible_time: float = 1.0

@export var maxChainSlash = 3
@export var combo_window = 0.3
@export var comboMultipliers: Array[float] = [1.0, 1.0, 1.2]
@export var hitstop_time: float = 0.05
@export var pogo_force = 400

@onready var ap = $AnimationPlayer
@onready var sprite = $VisualPivot/Sprite2D
@onready var cshape = $PhysicsHitbox
@onready var crouch_raycast1 = $Crouch_Raycast_1
@onready var crouch_raycast2 = $Crouch_Raycast_2
@onready var crouch_raycast3 = $Crouch_Raycast_3
@onready var coyote_timer = $CoyoteTimer
@onready var jump_buffer_timer = $JumpBufferTimer
@onready var hurtbox = $HurtHitBox
@onready var slash_pivot = $VisualPivot/Slash
@onready var slash_hitbox = $VisualPivot/Slash/SlashHitbox
@onready var slash_shapes = [
	$VisualPivot/Slash/SlashHitbox/ForwardShape,
	$VisualPivot/Slash/SlashHitbox/UpShape,
	$VisualPivot/Slash/SlashHitbox/DownShape,
]
@onready var slash_effect = $VisualPivot/Slash/SlashEffect
@onready var camera_shaker: PhantomCameraNoiseEmitter2D = $CameraShake
@onready var visual = $VisualPivot

var standing_cshape = preload("res://resources/knight_standing_cshape.tres")
var crouching_cshape = preload("res://resources/knight_crouching_cshape.tres")
var spell_scene = preload("res://resources/Game/Player/spell.tscn")

var slash_noise: AudioStream = preload("res://assets/Sound/Effects/SwordWhoosh.mp3")

var is_crouching = false
var stuck_under_object = false
var can_coyote_jump = false
var jump_buffered = false
var is_jumping = false

var is_wall_sliding = false
var wall_normal = Vector2.ZERO
var wall_jump_lock = 0.0
var wall_coyote = 0.0

var run_speed_x = 0.0
var knockback = Vector2.ZERO
var can_shoot = true
var charges = 2

var aim_end = Vector2.ZERO
var aim_visible = false
var aim_angle = 0.0
var hold_start_msec = 0
var last_aim_msec = 0

var dead = false
var stunned = false
var invincible = false
var lives = 0:
	set(value):
		lives = clampi(value, 0, max_lives)
		lives_changed.emit(lives)

enum SlashTypes {
	FORWARD,
	UP,
	DOWN,
}
enum Action {
	NONE,
	SLASH,
	CHARGE,
	CAST,
	DASH,
}
var action = Action.NONE

var already_hit = []
var action_time_left = 0.0

var slashIndex = 0
var combo_timer = 0.0
var slash_buffered = false
var currentSlashDamage = 1.0
var slash_kind = SlashTypes.FORWARD

var hitstop_left = 0.0


func _ready():
	lives = max_lives
	add_to_group("player")
	slash_effect.visible = false
	disable_slash_hitbox()
	sprite.scale = Vector2(1, 1)


func _process(_delta):
	if action == Action.CHARGE:
		rotate_aim()
	var show_aim = action == Action.CHARGE and get_hold_seconds() > aim_start_delay
	if show_aim:
		update_aim_target()
	if show_aim or aim_visible:
		aim_visible = show_aim
		queue_redraw()


func _physics_process(delta):
	if hitstop_left > 0.0:
		hitstop_left -= delta
	if hitstop_left > 0.0:
		return
	hitstop_left = 0.0
	ap.speed_scale = 1.0

	if dead or stunned:
		velocity.y = velocity.y + gravity * delta
		velocity.x = move_toward(velocity.x, 0, 10)
		move_and_slide()
		return

	update_action(delta)

	if Input.is_action_just_pressed("attack"):
		try_slash()

	update_wall_state(delta)

	if !is_on_floor() && !can_coyote_jump:
		var g = gravity
		if abs(velocity.y) < apex_threshold && Input.is_action_pressed("jump"):
			g *= apex_gravity_multiplier
		elif velocity.y > 0:
			g *= fall_gravity_multiplier
		velocity.y = min(velocity.y + g * delta, max_fall_speed)

	if is_wall_sliding:
		velocity.y = min(velocity.y, wall_slide_speed)

	if Input.is_action_just_pressed("jump"):
		jump()

	if Input.is_action_just_released("jump") && is_jumping && velocity.y < 0:
		velocity.y *= jump_cut
		is_jumping = false

	handle_cast()

	var horizontal_direction = signf(Input.get_axis("move_left", "move_right"))

	if wall_jump_lock > 0.0:
		wall_jump_lock -= delta
	else:
		var target_speed = speed * horizontal_direction
		var rate = acceleration
		if horizontal_direction == 0:
			rate = deceleration
		elif sign(horizontal_direction) != sign(run_speed_x) and run_speed_x != 0:
			rate = turn_acceleration
		run_speed_x = move_toward(run_speed_x, target_speed, rate * delta)

	knockback.x = move_toward(knockback.x, 0, blast_decay * delta)
	var move_scale = 1.0
	if is_crouching:
		move_scale = 0.6
	#if action == Action.SLASH and is_on_floor():
	#move_scale *= slash_move_multiplier
	velocity.x = run_speed_x * move_scale + knockback.x

	if action == Action.CHARGE:
		var aim_x = cos(aim_angle)
		if abs(aim_x) > 0.1:
			switch_direction(signf(aim_x))
	elif horizontal_direction != 0 and action != Action.SLASH:
		switch_direction(horizontal_direction)

	if Input.is_action_just_pressed("crouch") and is_on_floor():
		crouch()
	elif (
		is_crouching and (!Input.is_action_pressed("crouch") or !is_on_floor())
		and above_head_is_empty()
	):
		stand()

	var was_on_floor = is_on_floor()

	move_and_slide()
	try_ledge_forgiveness()

	if is_on_floor():
		charges = max_charges

	if is_on_wall():
		run_speed_x = 0.0

	if velocity.y >= 0:
		is_jumping = false

	# Started to fall
	if was_on_floor && !is_on_floor() && velocity.y >= 0:
		can_coyote_jump = true
		coyote_timer.start()

	# Touched ground
	if !was_on_floor && is_on_floor():
		if jump_buffered:
			jump_buffered = false
			jump()

	update_animations(horizontal_direction)


func _draw():
	draw_aim_dots()


func draw_aim_dots():
	if !aim_visible:
		return
	var from = Vector2(0, -16)
	var to = to_local(aim_end)
	var length = from.distance_to(to)
	if length < 1.0:
		return
	var dir = (to - from) / length

	var d = fmod(Time.get_ticks_msec() / 1000.0 * dot_speed, dot_spacing)
	while d < length:
		var fade = 1.0 - (d / length) * 0.6
		draw_circle(from + dir * d, dot_radius, Color(1, 1, 1, fade))
		d += dot_spacing

	draw_circle(to, 6.0, Color.RED)
	draw_arc(to, spell_blast_radius, 0.0, TAU, 32, Color(1, 1, 1, 0.3), 1.0)


func jump():
	if is_on_floor() || can_coyote_jump:
		velocity.y = -jump_force
		is_jumping = true
		can_coyote_jump = false
	elif is_wall_sliding || wall_coyote > 0.0:
		wall_jump()
	else:
		if !jump_buffered:
			jump_buffered = true
			jump_buffer_timer.start()


func trigger_death():
	dead = true
	cancel_action()
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()


func heal(amount = 1):
	if dead:
		return
	lives += amount


func wall_jump():
	velocity.y = -wall_jump_force.y
	run_speed_x = wall_normal.x * wall_jump_force.x
	wall_jump_lock = wall_jump_lock_time
	wall_coyote = 0.0
	is_wall_sliding = false
	is_jumping = true
	can_coyote_jump = false
	switch_direction(sign(wall_normal.x))


func take_hit(damage: int = 1, fromPosition = null):
	if invincible or dead:
		return
	cancel_action()
	lives -= damage
	apply_knockback(fromPosition)
	ap.play("get_hit")
	start_hitstop(hitstop_time)
	if lives <= 0:
		trigger_death()
		return
	stunned = true
	invincible = true
	await get_tree().create_timer(stun_time).timeout
	stunned = false
	await get_tree().create_timer(max(invincible_time - stun_time, 0.0)).timeout
	invincible = false
	for body in hurtbox.get_overlapping_bodies():
		if body is TileMapLayer:
			take_hit()
			break


func apply_knockback(fromPosition = null):
	var dir: float
	if fromPosition == null:
		dir = 1.0 if sprite.flip_h else -1.0
	else:
		dir = signf(global_position.x - fromPosition.x)
		if dir == 0.0:
			dir = 1.0
	run_speed_x = 0.0
	knockback.x = 0.0
	velocity = Vector2(dir * knockback_on_hurt.x, knockback_on_hurt.y)
	ap.play("fall") #Soon to be knockback


func handle_cast():
	if !GameState.has_ability(Abilities.Ability.CAST):
		return
	if Input.is_action_pressed("cast") and action == Action.NONE and can_shoot and charges > 0:
		start_aim()
	if action == Action.CHARGE:
		var held = get_hold_seconds()
		Engine.time_scale = aim_time_scale if held > aim_start_delay else 1.0
		if !Input.is_action_pressed("cast"):
			shoot()


func start_aim():
	action = Action.CHARGE
	hold_start_msec = Time.get_ticks_msec()
	last_aim_msec = hold_start_msec
	aim_angle = PI if sprite.flip_h else 0.0
	var bars = get_tree().get_first_node_in_group("black_bars")
	if bars:
		bars.stop_time_effect()


func get_hold_seconds():
	return (Time.get_ticks_msec() - hold_start_msec) / 1000.0


func rotate_aim():
	var now = Time.get_ticks_msec()
	var real_delta = minf((now - last_aim_msec) / 1000.0, 0.1)
	last_aim_msec = now
	var turn = Input.get_axis("aim_left", "aim_right")
	aim_angle = wrapf(aim_angle + turn * aim_rotation_speed * real_delta, -PI, PI)


func update_aim_target():
	var origin = global_position + Vector2(0, -16)
	var dir = Vector2.from_angle(aim_angle)
	var far_point = origin + dir * aim_max_distance

	var query = PhysicsRayQueryParameters2D.create(origin, far_point)
	query.exclude = [get_rid()]
	query.hit_from_inside = true
	var hit = get_world_2d().direct_space_state.intersect_ray(query)
	aim_end = hit.position if hit else far_point


func shoot():
	var origin = global_position + Vector2(0, -16)
	var aim_direction = Vector2.from_angle(aim_angle)

	var spell = spell_scene.instantiate()
	spell.global_position = origin + aim_direction * 16.0
	spell.setup(aim_direction, spell_speed, spell_blast_radius, spell_blast_force)
	get_parent().add_child(spell)

	var recoil = -aim_direction * recoil_force
	knockback.x += recoil.x
	velocity.y += recoil.y * recoil_vertical_scale

	charges -= 1
	action = Action.NONE
	Engine.time_scale = 1.0
	can_shoot = false
	await get_tree().create_timer(shoot_cooldown).timeout
	can_shoot = true


func apply_blast(impulse: Vector2):
	knockback.x += impulse.x
	if impulse.y < 0:
		velocity.y = impulse.y
	else:
		velocity.y += impulse.y
	can_coyote_jump = false
	is_jumping = false


func update_wall_state(delta):
	var dir = signf(Input.get_axis("move_left", "move_right"))
	is_wall_sliding = false
	wall_coyote = max(wall_coyote - delta, 0.0)

	if is_on_wall_only():
		wall_normal = get_wall_normal()
		wall_coyote = wall_coyote_time

		if velocity.y > 0 and dir != 0 and sign(dir) == -sign(wall_normal.x):
			is_wall_sliding = true


func try_ledge_forgiveness():
	if !is_on_wall() or is_on_floor() or is_crouching:
		return

	var dir = -sign(get_wall_normal().x)
	if dir == 0 or signf(Input.get_axis("move_left", "move_right")) != dir:
		return
	for i in range(1, ledge_forgiveness_height + 1):
		if test_move(global_transform, Vector2(0, -1)):
			return
		var raised = global_transform.translated(Vector2(0, -i))
		if !test_move(raised, Vector2(dir * ledge_forgiveness_push, 0)):
			global_position += Vector2(dir * ledge_forgiveness_push, -i)
			return


func _on_coyote_timer_timeout():
	can_coyote_jump = false


func _on_jump_buffer_timer_timeout():
	jump_buffered = false


func above_head_is_empty() -> bool:
	var result = !crouch_raycast1.is_colliding() && !crouch_raycast2.is_colliding() && !crouch_raycast3.is_colliding()
	return result


func update_animations(horizontal_direction):
	if action == Action.SLASH:
		return
	elif is_on_floor() || can_coyote_jump:
		if horizontal_direction == 0:
			if is_crouching:
				ap.play("crouch")
			else:
				ap.play("idle")
		else:
			if is_crouching:
				ap.play("crouch_walk")
			else:
				ap.play("run")
	else:
		if velocity.y < 0:
			ap.play("jump")
		else:
			ap.play("fall")


func switch_direction(horizontal_direction):
	sprite.flip_h = (horizontal_direction == -1)
	sprite.position.x = horizontal_direction * 4


func crouch():
	if is_crouching:
		return
	is_crouching = true
	cshape.shape = crouching_cshape
	cshape.position.y = -12


func stand():
	if not is_crouching:
		return
	is_crouching = false
	cshape.shape = standing_cshape
	cshape.position.y = -18


func choose_slash_type() -> SlashTypes:
	if Input.is_action_pressed("lookUp"):
		return SlashTypes.UP
	if !is_on_floor() and !can_coyote_jump and Input.is_action_pressed("crouch"):
		return SlashTypes.DOWN
	return SlashTypes.FORWARD


func slash_animation_name() -> String:
	match slash_kind:
		SlashTypes.UP:
			return "slash_up"
		SlashTypes.DOWN:
			return "slash_down"
	return "slash_forward"


func try_slash():
	if !GameState.has_ability(Abilities.Ability.SLASH):
		return
	if is_wall_sliding:
		return
	if action == Action.SLASH:
		slash_buffered = true
	elif action == Action.NONE:
		start_slash()


func play_sound(stream: AudioStream):
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.pitch_scale = randf_range(0.9, 1.1)
	p.stream = stream
	p.global_position = global_position
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.play(0.1)


func start_slash():
	action = Action.SLASH
	already_hit.clear()
	slash_buffered = false
	slash_kind = choose_slash_type()

	if slash_kind == SlashTypes.FORWARD and combo_timer > 0.0:
		slashIndex = (slashIndex + 1) % maxChainSlash
	else:
		slashIndex = 0
	combo_timer = 0.0

	currentSlashDamage = slash_damage * get_combo_multi()

	var h = signf(Input.get_axis("move_left", "move_right"))
	if h != 0:
		switch_direction(h)
	slash_pivot.scale.x = -1 if sprite.flip_h else 1

	var anim := slash_animation_name()
	if ap.has_animation(anim):
		ap.stop()
		ap.play(anim)
		action_time_left = ap.get_animation(anim).length
		play_sound(slash_noise)


func get_combo_multi() -> float:
	return comboMultipliers[min(slashIndex, comboMultipliers.size() - 1)]


func update_action(delta):
	combo_timer = max(combo_timer - delta, 0.0)
	if action == Action.SLASH:
		action_time_left -= delta
		if action_time_left <= 0.0:
			end_slash()


func end_slash():
	var chain = slash_buffered
	cancel_action()
	combo_timer = combo_window
	if chain:
		start_slash()


func _on_slash_hitbox_area_entered(area):
	var target = area.get_parent()
	if target in already_hit:
		return
	already_hit.append(target)

	var hit_something = false
	if target.has_method("take_damage"):
		target.take_damage(currentSlashDamage, global_position)
		hit_something = true
		camera_shaker.emit()
		freeze_target(target, hitstop_time)
	if area.is_in_group("pogoable") or target.is_in_group("pogoable"):
		hit_something = true
	if !hit_something:
		return

	start_hitstop(hitstop_time)
	if slash_kind == SlashTypes.DOWN:
		pogo()


func start_hitstop(duration: float):
	hitstop_left = max(hitstop_left, duration)
	ap.speed_scale = 0.0


func freeze_target(target: Node, duration: float) -> void:
	if not is_instance_valid(target):
		return
	var old_mode := target.process_mode
	target.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(duration, true, false, true).timeout
	if is_instance_valid(target):
		target.process_mode = old_mode


func pogo():
	velocity.y = -pogo_force
	is_jumping = false
	can_coyote_jump = false


func cancel_action():
	if action == Action.CHARGE:
		Engine.time_scale = 1.0
	if ap.current_animation.begins_with("slash"):
		ap.seek(ap.current_animation_length, true)
	disable_slash_hitbox()
	action = Action.NONE
	slash_buffered = false
	combo_timer = 0.0
	ap.speed_scale = 1.0
	hitstop_left = 0.0


func disable_slash_hitbox():
	for shape in slash_shapes:
		shape.set_deferred("disabled", true)


func is_aiming() -> bool:
	return action == Action.CHARGE


func _exit_tree() -> void:
	Engine.time_scale = 1.0

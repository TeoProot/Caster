extends Area2D

@export var speed = 600.0
@export var blast_radius = 80.0
@export var blast_force = 600.0

@export var cinematic_duration := 1.5
@export var shake_strength := 0.7
@export var slow_scale := 0.4
@export var max_shake_offset := 16.0
@export var shake_decay := 1.5

@export_flags_2d_physics var wall_mask = 1

const explosion_noise: AudioStream = preload("res://assets/Sound/Effects/ExplosionNoise.mp3")

var explosion_scene = preload("res://resources/Game/Player/explosion.tscn")

var direction = Vector2.RIGHT

var life := 0.0


func setup(dir: Vector2, new_speed: float, new_radius: float, new_force: float):
	direction = dir
	speed = new_speed
	blast_radius = new_radius
	blast_force = new_force


func _ready():
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)


func _physics_process(delta):
	global_position += direction * speed * delta
	life += delta
	if life > 2.5:
		queue_free()


func _on_body_entered(_body):
	if _body.is_in_group("player"):
		return
	explode()


func trigger_cinematic_bars():
	var black_bars = get_tree().get_first_node_in_group("black_bars")
	black_bars.trigger(0.2, 1.25, slow_scale)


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


func explode():
	play_sound(explosion_noise)
	trigger_cinematic_bars()
	var e = explosion_scene.instantiate()
	e.global_position = global_position
	get_tree().current_scene.add_child(e)
	var player = get_tree().get_first_node_in_group("player")
	if player:
		var offset = (player.global_position + Vector2(0, -16)) - global_position
		var dist = offset.length()

		if dist < blast_radius:
			var falloff = 1.0 - dist / blast_radius
			var push_dir = offset.normalized() if dist > 1.0 else -direction
			player.apply_blast(push_dir * blast_force * falloff)
	queue_free()

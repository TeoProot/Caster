extends Node2D

@export var candle_scene: PackedScene  
@export var candle_spacing = 24.0

var candles: Array = []
var candle_lit: Array = []
var candle_gen: Array = []

func _ready():
	var player = get_tree().get_first_node_in_group("player")
	if player == null or candle_scene == null:
		return
	for i in player.max_lives:
		var c = candle_scene.instantiate()
		c.position = Vector2(i * candle_spacing, 0)
		add_child(c)
		c.get_node("Top").play("On")
		candles.append(c)
		candle_lit.append(true)
		candle_gen.append(0)
	player.lives_changed.connect(set_lives)
	set_lives(player.lives)

func set_lives(n):
	for i in candles.size():
		set_candle_lit(i, i < n)

func set_candle_lit(i, lit):
	if candle_lit[i] == lit:
		return
	candle_lit[i] = lit
	candle_gen[i] += 1
	var gen = candle_gen[i]
	var top: AnimatedSprite2D = candles[i].get_node("Top")

	if lit:
		if top.sprite_frames.has_animation("TurnOn"):
			top.play("TurnOn")
		else:
			top.play_backwards("TurnOff")
	else:
		top.play("TurnOff")

	await top.animation_finished
	if gen != candle_gen[i]:
		return
	top.play("On" if lit else "Off")

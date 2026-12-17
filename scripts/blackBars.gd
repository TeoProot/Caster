extends CanvasLayer

var tween: Tween
var time_tween: Tween

@onready var closed_y: float = $BottomBar.position.y
@onready var top_closed_y: float = $TopBar.position.y

var default_zoom := Vector2(1, 1)


func _ready():
	add_to_group("black_bars")


func _get_pcam():
	var cam = get_viewport().get_camera_2d()
	if cam == null:
		return null
	for child in cam.get_children():
		if child is PhantomCamera2D:
			return child.get_active_pcam() as PhantomCamera2D
	return null


func trigger(duration: float = 1.0, zoom_amount: float = 1.25, slow_scale: float = 0.7) -> void:
	var interrupted = tween and tween.is_valid()
	if interrupted:
		tween.kill()
	stop_time_effect()

	var cam = _get_pcam()
	if cam and !interrupted:
		default_zoom = cam.zoom

	# Bars and zoom
	tween = create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tween.tween_property($BottomBar, "position:y", closed_y - 20, 0.7)
	tween.parallel().tween_property($TopBar, "position:y", top_closed_y + 20, 0.7)
	if cam:
		tween.parallel().tween_property(cam, "zoom", default_zoom * zoom_amount, 0.7)

	tween.tween_interval(duration)

	tween.tween_property($BottomBar, "position:y", closed_y, 0.7)
	tween.parallel().tween_property($TopBar, "position:y", top_closed_y, 0.7)
	if cam:
		tween.parallel().tween_property(cam, "zoom", default_zoom, 0.7)

	# Slow-mo: skipped if the player is aiming, because aiming owns the time scale then
	var player = get_tree().get_first_node_in_group("player")
	if player and player.is_aiming():
		return

	time_tween = create_tween()
	time_tween.set_ignore_time_scale(true)
	time_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	time_tween.tween_property(Engine, "time_scale", slow_scale, 0.7)
	time_tween.tween_interval(duration)
	time_tween.tween_property(Engine, "time_scale", 1.0, 0.7)


func stop_time_effect() -> void:
	if time_tween and time_tween.is_valid():
		time_tween.kill()

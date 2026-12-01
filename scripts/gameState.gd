extends Node

signal ability_unlocked(ability: int)

const SAVE_PATH = "user://save.json"
const DEV_PATH = "res://resources/devAbilities.tres"
const STARTING = Abilities.Ability.SLASH | Abilities.Ability.CAST | Abilities.Ability.WALL_JUMP

var unlocked = STARTING
var using_dev_override = false

func _ready():
	var dev = load(DEV_PATH)
	if OS.has_feature("editor") and dev and dev.use_in_editor_runs:
		unlocked = dev.unlocked
		using_dev_override = true
	else:
		load_game()

func has_ability(ability: int) -> bool:
	return (unlocked & ability) != 0

func unlock(ability: int):
	unlocked |= ability
	if !using_dev_override:
		save_game()
	ability_unlocked.emit(ability)

func save_game():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"unlocked": unlocked}))

func load_game():
	if !FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is Dictionary:
		unlocked = int(data.get("unlocked", STARTING))

extends Node
## An "autoload" (Godot's version of a global singleton). Godot creates this
## node once when the game starts and keeps it alive while scenes change.
## Any script can reach it by name, e.g. GameState.start_level("friday_5pm").
##
## Jobs: switching scenes, remembering things between scenes (current level,
## last result), and the player's manager profile (name + gender), which is
## saved on the device so it's only asked once.

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const MANAGER_SETUP_SCENE := "res://scenes/manager_setup.tscn"
const GAMEPLAY_SCENE := "res://scenes/gameplay.tscn"
const RESULTS_SCENE := "res://scenes/results_screen.tscn"
const DEFAULT_LEVEL_ID := "friday_5pm"

## Every playable level, by id. To add a level later: create a new file in
## res://levels/ with a static create() function, then register it here.
const LEVELS := {
	"friday_5pm": preload("res://levels/friday_5pm.gd"),
}

## "user://" is a private, per-app folder on the device. Nothing is uploaded.
const PROFILE_PATH := "user://profile.cfg"
const GENDER_MALE := "male"
const GENDER_FEMALE := "female"
const MAX_MANAGER_NAME_LENGTH := 14
const NAME_IDEAS := {
	"male": ["Greg", "Derek", "Chad", "Trevor", "Gary", "Brad", "Kevin", "Rick"],
	"female": ["Linda", "Brenda", "Veronica", "Sharon", "Patricia", "Tiffany", "Diane", "Karen"],
}

var current_level_id: String = DEFAULT_LEVEL_ID
var last_result: Dictionary = {}

var manager_name: String = ""
var manager_gender: String = GENDER_MALE
var has_manager_profile: bool = false
## Tests switch this off so they never overwrite your real profile.
var save_enabled: bool = true

## Where to go after the manager setup screen: true = straight into the level.
var _play_after_setup: bool = false


func _ready() -> void:
	load_manager_profile()


# --- Scene switching ---

## The Play button: asks about the manager first if we don't know them yet.
func play_default_level() -> void:
	if has_manager_profile:
		start_level(DEFAULT_LEVEL_ID)
	else:
		open_manager_setup(true)


func start_level(level_id: String) -> void:
	current_level_id = level_id
	last_result = {}
	get_tree().change_scene_to_file(GAMEPLAY_SCENE)


func show_results(result: Dictionary) -> void:
	last_result = result
	get_tree().change_scene_to_file(RESULTS_SCENE)


func go_to_main_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func open_manager_setup(play_afterwards: bool) -> void:
	_play_after_setup = play_afterwards
	get_tree().change_scene_to_file(MANAGER_SETUP_SCENE)


func finish_manager_setup() -> void:
	if _play_after_setup:
		_play_after_setup = false
		start_level(DEFAULT_LEVEL_ID)
	else:
		go_to_main_menu()


# --- Levels ---

## Builds a fresh copy of a level's data (so every attempt starts clean).
## Returns a Resource because future level types may use different data.
func create_level(level_id: String) -> Resource:
	if not LEVELS.has(level_id):
		push_error("Unknown level id: %s" % level_id)
		level_id = DEFAULT_LEVEL_ID
	return LEVELS[level_id].create()


func create_current_level() -> Resource:
	return create_level(current_level_id)


# --- Manager profile ---

func save_manager_profile(new_name: String, gender: String) -> void:
	manager_gender = gender if gender == GENDER_FEMALE else GENDER_MALE
	manager_name = clean_manager_name(new_name)
	if manager_name == "":
		manager_name = random_manager_name(manager_gender)
	has_manager_profile = true
	if not save_enabled:
		return
	var config := ConfigFile.new()
	config.set_value("manager", "name", manager_name)
	config.set_value("manager", "gender", manager_gender)
	config.save(PROFILE_PATH)


func load_manager_profile() -> void:
	var config := ConfigFile.new()
	if config.load(PROFILE_PATH) != OK:
		return # First launch: nothing saved yet.
	manager_name = clean_manager_name(str(config.get_value("manager", "name", "")))
	var gender := str(config.get_value("manager", "gender", GENDER_MALE))
	manager_gender = gender if gender == GENDER_FEMALE else GENDER_MALE
	has_manager_profile = manager_name != ""


## Trims spaces and limits the length so the name fits on screen.
static func clean_manager_name(raw_name: String) -> String:
	return raw_name.strip_edges().left(MAX_MANAGER_NAME_LENGTH).strip_edges()


func random_manager_name(gender: String) -> String:
	var ideas: Array = NAME_IDEAS.get(gender, NAME_IDEAS[GENDER_MALE])
	return ideas[randi() % ideas.size()]


func display_manager_name() -> String:
	return manager_name if manager_name != "" else "Your manager"


## Replaces {manager}, {he}, {him}, {his}, {He}, {His} in level text with the
## chosen name and the right pronouns.
func personalize(text: String) -> String:
	var is_male := manager_gender != GENDER_FEMALE
	return text.format({
		"manager": display_manager_name(),
		"he": "he" if is_male else "she",
		"He": "He" if is_male else "She",
		"him": "him" if is_male else "her",
		"his": "his" if is_male else "her",
		"His": "His" if is_male else "Her",
	})


## Android's back button/gesture: go back to the menu, or quit from the menu.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == MAIN_MENU_SCENE:
		get_tree().quit()
	else:
		go_to_main_menu()

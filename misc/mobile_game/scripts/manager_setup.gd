extends Control
## "Who's your manager?" screen. The player picks a gender and a name, which
## the whole game then uses (dialogue, nameplate, results).

@onready var preview: CharacterStage = %Preview
@onready var male_button: Button = %MaleButton
@onready var female_button: Button = %FemaleButton
@onready var name_edit: LineEdit = %NameEdit
@onready var random_button: Button = %RandomButton
@onready var error_label: Label = %ErrorLabel
@onready var confirm_button: Button = %ConfirmButton
@onready var cancel_button: Button = %CancelButton

var _gender: String = GameState.GENDER_MALE


func _ready() -> void:
	UiStyle.style_toggle_button(male_button, UiStyle.CALM_BLUE, 32)
	UiStyle.style_toggle_button(female_button, Color("e05297"), 32)
	UiStyle.style_button(random_button, UiStyle.MANAGER, 26)
	UiStyle.style_button(confirm_button, UiStyle.GOOD, 38)
	UiStyle.style_button(cancel_button, UiStyle.PANEL.lightened(0.2), 26)
	UiStyle.style_line_edit(name_edit, 34)

	# A ButtonGroup makes the two toggle buttons work like radio buttons:
	# selecting one automatically unselects the other.
	var gender_group := ButtonGroup.new()
	male_button.button_group = gender_group
	female_button.button_group = gender_group
	# "toggled" fires for the button that turned on AND the one that turned off.
	male_button.toggled.connect(_on_gender_toggled.bind(GameState.GENDER_MALE))
	female_button.toggled.connect(_on_gender_toggled.bind(GameState.GENDER_FEMALE))

	name_edit.max_length = GameState.MAX_MANAGER_NAME_LENGTH
	name_edit.text_changed.connect(_on_name_changed)
	name_edit.text_submitted.connect(func(_text: String) -> void: _on_confirm_pressed())
	random_button.pressed.connect(_on_random_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(GameState.go_to_main_menu)
	cancel_button.visible = GameState.has_manager_profile

	preview.manager_mood_cycle.assign(["smug", "suspicious", "looking", "busy"])

	# Start from what was saved before (if anything).
	name_edit.text = GameState.manager_name
	if GameState.manager_gender == GameState.GENDER_FEMALE:
		female_button.button_pressed = true
	else:
		male_button.button_pressed = true
	_set_gender(GameState.manager_gender)


func _on_gender_toggled(is_on: bool, gender: String) -> void:
	if is_on:
		_set_gender(gender)


func _set_gender(gender: String) -> void:
	_gender = gender
	var example := "Linda" if gender == GameState.GENDER_FEMALE else "Greg"
	name_edit.placeholder_text = "e.g. %s" % example
	_refresh_preview()


func _on_name_changed(_new_text: String) -> void:
	error_label.text = ""
	_refresh_preview()


func _on_random_pressed() -> void:
	name_edit.text = GameState.random_manager_name(_gender)
	error_label.text = ""
	_refresh_preview()


func _on_confirm_pressed() -> void:
	var chosen_name := GameState.clean_manager_name(name_edit.text)
	if chosen_name == "":
		error_label.text = "Every villain needs a name. Type one or tap RANDOM."
		return
	GameState.save_manager_profile(chosen_name, _gender)
	GameState.finish_manager_setup()


func _refresh_preview() -> void:
	preview.manager_gender = _gender
	preview.manager_name = GameState.clean_manager_name(name_edit.text)

extends Control
## Main menu: title, the employee and *your* manager, and the Play button.

@onready var title_label: Label = %TitleLabel
@onready var stage: CharacterStage = %Stage
@onready var manager_label: Label = %ManagerLabel
@onready var change_manager_button: Button = %ChangeManagerButton
@onready var level_label: Label = %LevelLabel
@onready var play_button: Button = %PlayButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	UiStyle.style_button(play_button, UiStyle.GOOD, 44)
	UiStyle.style_button(quit_button, UiStyle.PANEL.lightened(0.2), 28)
	UiStyle.style_button(change_manager_button, UiStyle.MANAGER, 24)

	var level := GameState.create_level(GameState.DEFAULT_LEVEL_ID) as EscapeLevelDefinition
	level_label.text = "Level 1: %s" % level.title

	if GameState.has_manager_profile:
		manager_label.text = "Your manager: %s" % GameState.manager_name
		change_manager_button.text = "CHANGE"
	else:
		manager_label.text = "Your manager: not chosen yet"
		change_manager_button.text = "CHOOSE"
	stage.manager_gender = GameState.manager_gender
	stage.manager_name = GameState.manager_name
	stage.employee_expression = "sneaky"

	# "pressed" is a signal; connect() says "when it fires, call this function".
	play_button.pressed.connect(GameState.play_default_level)
	change_manager_button.pressed.connect(GameState.open_manager_setup.bind(false))
	quit_button.pressed.connect(_on_quit_pressed)
	# Phones (especially iPhones) expect apps to be closed by the system.
	quit_button.visible = not OS.has_feature("mobile")
	_animate_title()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _animate_title() -> void:
	title_label.resized.connect(func() -> void: title_label.pivot_offset = title_label.size / 2.0)
	title_label.pivot_offset = title_label.size / 2.0
	# set_loops() with no number repeats forever (until the scene is closed).
	var tween := create_tween().set_loops()
	tween.tween_property(title_label, "rotation", deg_to_rad(2.5), 1.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(title_label, "rotation", deg_to_rad(-2.5), 1.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

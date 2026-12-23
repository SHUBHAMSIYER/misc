extends Control
## Results screen: shows the result that GameState remembered for us, with
## the employee and the manager reacting to how it went.

@onready var headline_label: Label = %HeadlineLabel
@onready var level_label: Label = %LevelLabel
@onready var stage: CharacterStage = %Stage
@onready var reason_label: Label = %ReasonLabel
@onready var score_panel: PanelContainer = %ScorePanel
@onready var score_label: Label = %ScoreLabel
@onready var stats_label: Label = %StatsLabel
@onready var rating_label: Label = %RatingLabel
@onready var retry_button: Button = %RetryButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	UiStyle.style_button(retry_button, UiStyle.GOOD, 40)
	UiStyle.style_button(menu_button, UiStyle.PANEL.lightened(0.2), 32)
	score_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PAPER, 26, 6, UiStyle.ACCENT, 24.0))
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(GameState.go_to_main_menu)
	stage.manager_gender = GameState.manager_gender
	stage.manager_name = GameState.manager_name
	_show_result(GameState.last_result)


func _show_result(result: Dictionary) -> void:
	if result.is_empty():
		# Happens if you run this scene on its own with F6.
		headline_label.text = "NO RESULTS YET"
		level_label.text = ""
		reason_label.text = "Play a level first."
		stats_label.text = ""
		rating_label.text = ""
		return

	var completed: bool = result.get("completed", false)
	headline_label.text = GameState.personalize(str(result.get("headline", "")))
	headline_label.add_theme_color_override("font_color", UiStyle.GOOD if completed else UiStyle.DANGER)
	level_label.text = GameState.personalize(str(result.get("level_title", "")))
	reason_label.text = GameState.personalize(str(result.get("reason", "")))

	var meltdown_ratio := float(result.get("meltdown", 0.0)) / maxf(float(result.get("max_meltdown", 100.0)), 1.0)
	_set_up_stage(str(result.get("outcome", "")), meltdown_ratio)

	stats_label.text = "Pranks pulled: %d / %d\n%s's meltdown: %d%%\nTimes spotted: %d\nTime left: %ds" % [
		int(result.get("pranks_done", 0)),
		int(result.get("prank_total", 0)),
		GameState.display_manager_name(),
		roundi(meltdown_ratio * 100.0),
		int(result.get("times_spotted", 0)),
		ceili(float(result.get("time_left", 0.0))),
	]
	rating_label.text = GameState.personalize(str(result.get("rating", "")))
	_count_up_score(int(result.get("score", 0)))


## The characters act out the ending.
func _set_up_stage(outcome: String, meltdown_ratio: float) -> void:
	if outcome == EscapeRules.OUTCOME_ESCAPED:
		stage.employee_pose = "cheer"
		stage.employee_expression = "happy"
		stage.manager_mood = "fuming" if meltdown_ratio >= 0.5 else "suspicious"
		stage.manager_meltdown = meltdown_ratio
	elif outcome == EscapeRules.OUTCOME_CAUGHT:
		stage.employee_pose = "scared"
		stage.employee_expression = "scared"
		stage.manager_mood = "smug"
		stage.manager_pose = "point"
		stage.manager_meltdown = meltdown_ratio * 0.5
	else:
		stage.employee_pose = "scared"
		stage.employee_expression = "scared"
		stage.manager_mood = "shouting"
		stage.manager_pose = "point"


func _count_up_score(final_score: int) -> void:
	_set_score_text(0.0)
	var tween := create_tween()
	tween.tween_method(_set_score_text, 0.0, float(final_score), 0.8)


func _set_score_text(value: float) -> void:
	score_label.text = "Score: %d" % int(value)


func _on_retry_pressed() -> void:
	GameState.start_level(str(GameState.last_result.get("level_id", GameState.current_level_id)))

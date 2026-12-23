extends Control
## The gameplay screen for escape levels.
##
## This script is the "glue" between the rules (EscapeRules, no UI) and the
## nodes on screen. It:
##   1. tells the rules what the player wants (tap a spot, hold the prank button),
##   2. moves the rules' clock forward every frame,
##   3. listens to the rules' signals and updates labels, bars and banners.
## All text goes through GameState.personalize(), so it uses YOUR manager's
## name and pronouns.

## How long the ending banner stays up before the results screen opens.
const RESULTS_DELAY_SECONDS := 1.8
const MELTDOWN_COLOR := Color("ff7a3d")

@onready var level_title_label: Label = %LevelTitleLabel
@onready var back_to_menu_button: Button = %BackToMenuButton
@onready var timer_label: Label = %TimerLabel
@onready var timer_bar: ProgressBar = %TimerBar
@onready var suspicion_label: Label = %SuspicionLabel
@onready var suspicion_bar: ProgressBar = %SuspicionBar
@onready var meltdown_label: Label = %MeltdownLabel
@onready var meltdown_bar: ProgressBar = %MeltdownBar
@onready var comment_bubble: PanelContainer = %CommentBubble
@onready var comment_label: Label = %CommentLabel
@onready var office_view: OfficeView3D = %OfficeView
@onready var hint_label: Label = %HintLabel
@onready var prank_button: Button = %PrankButton
@onready var prank_progress: ProgressBar = %PrankProgress
@onready var manager_banner: PanelContainer = %ManagerBanner
@onready var banner_label: Label = %BannerLabel
@onready var intro_overlay: ColorRect = %IntroOverlay
@onready var intro_panel: PanelContainer = %IntroPanel
@onready var intro_title_label: Label = %IntroTitleLabel
@onready var intro_stage: CharacterStage = %IntroStage
@onready var intro_body_label: Label = %IntroBodyLabel
@onready var start_button: Button = %StartButton
@onready var change_manager_button: Button = %ChangeManagerButton

var level: EscapeLevelDefinition
var rules: EscapeRules
## False during the intro and after the level ends: the clock is paused.
var is_playing: bool = false

var _pending_result: Dictionary = {}
## A Timer node that belongs to this scene. If the player leaves early (MENU),
## the timer is deleted with the scene, so the results screen never pops up.
var _results_timer: Timer
var _comment_tween: Tween


func _ready() -> void:
	_apply_styles()

	# A fresh copy of the level data and fresh rules = a clean restart.
	level = GameState.create_current_level() as EscapeLevelDefinition
	rules = EscapeRules.new(level)
	rules.time_changed.connect(_on_time_changed)
	rules.suspicion_changed.connect(_on_suspicion_changed)
	rules.meltdown_changed.connect(_on_meltdown_changed)
	rules.prank_progressed.connect(_on_prank_progressed)
	rules.prank_completed.connect(_on_prank_completed)
	rules.player_spotted.connect(_on_player_spotted)
	rules.comment_posted.connect(_on_comment_posted)
	rules.manager_restless.connect(_on_manager_restless)
	rules.level_finished.connect(_on_level_finished)

	office_view.setup(rules, GameState.manager_gender, GameState.display_manager_name())
	office_view.spot_tapped.connect(_on_spot_tapped)
	# button_down / button_up (not "pressed") so the prank works while HELD.
	prank_button.button_down.connect(_on_prank_button_down)
	prank_button.button_up.connect(_on_prank_button_up)
	back_to_menu_button.pressed.connect(GameState.go_to_main_menu)
	start_button.pressed.connect(_on_start_pressed)
	change_manager_button.pressed.connect(GameState.open_manager_setup.bind(true))

	_results_timer = Timer.new()
	_results_timer.one_shot = true
	_results_timer.timeout.connect(_go_to_results)
	add_child(_results_timer)

	level_title_label.text = GameState.personalize(level.title)
	intro_title_label.text = GameState.personalize(level.title)
	intro_body_label.text = GameState.personalize(level.intro_text)
	intro_stage.manager_gender = GameState.manager_gender
	intro_stage.manager_name = GameState.manager_name
	intro_stage.manager_mood = "smug"
	intro_stage.employee_expression = "sneaky"

	rules.start() # Sends the starting values to the labels (clock still paused).
	_refresh_prank_ui()
	_refresh_hint()
	intro_overlay.show()


func _process(delta: float) -> void:
	if not is_playing:
		return
	rules.advance_time(delta)
	_refresh_prank_ui()
	_refresh_hint()


# --- Player actions ---

func _on_start_pressed() -> void:
	intro_overlay.hide()
	office_view.start_camera()
	is_playing = true


func _on_spot_tapped(spot_index: int) -> void:
	if not is_playing:
		return
	if rules.request_move(spot_index):
		_refresh_prank_ui()


func _on_prank_button_down() -> void:
	if is_playing:
		rules.start_prank()


func _on_prank_button_up() -> void:
	rules.stop_prank()


# --- Reacting to the rules' signals ---

func _on_time_changed(time_left: float, time_limit: float) -> void:
	timer_label.text = "Escape in %ds" % ceili(time_left)
	timer_bar.value = time_left / time_limit * 100.0
	_set_font_color(timer_label, UiStyle.DANGER if time_left <= 10.0 else Color.WHITE)


func _on_suspicion_changed(value: float, max_value: float) -> void:
	var percent := value / max_value * 100.0
	suspicion_label.text = "Suspicion %d%%" % roundi(percent)
	suspicion_bar.value = percent


func _on_meltdown_changed(value: float, max_value: float) -> void:
	var percent := value / max_value * 100.0
	meltdown_label.text = "%s's meltdown %d%%" % [GameState.display_manager_name(), roundi(percent)]
	meltdown_bar.value = percent


func _on_prank_progressed(_spot_index: int, ratio: float) -> void:
	prank_progress.value = ratio * 100.0


func _on_prank_completed(_spot_index: int) -> void:
	_pop(meltdown_bar)
	_refresh_prank_ui()


func _on_player_spotted() -> void:
	office_view.flash_spotted()
	_pop(suspicion_bar)


func _on_comment_posted(text: String) -> void:
	comment_label.text = GameState.personalize(text)
	_pop(comment_bubble)


func _on_manager_restless(message: String) -> void:
	# Shown in the comment bubble (not a banner) so it never covers the office.
	_on_comment_posted(message)
	comment_bubble.add_theme_stylebox_override("panel", UiStyle.box(Color("ffe0b2"), 18, 4, UiStyle.WARNING, 12.0))


func _on_level_finished(result: Dictionary) -> void:
	is_playing = false
	prank_button.disabled = true
	_pending_result = result
	var color := UiStyle.GOOD if result.get("completed", false) else UiStyle.DANGER
	_show_banner(GameState.personalize(str(result.get("headline", ""))), color)
	hint_label.text = ""
	_results_timer.start(RESULTS_DELAY_SECONDS)


func _go_to_results() -> void:
	GameState.show_results(_pending_result)


# --- UI helpers ---

## Updates the prank button for the spot the player is at.
func _refresh_prank_ui() -> void:
	var spot := level.spots[rules.current_spot]
	var text := ""
	if rules.is_finished:
		text = "Level over"
	elif rules.is_dashing():
		text = "Sneaking..."
	elif rules.can_prank():
		text = "HOLD: %s" % GameState.personalize(spot.prank_label)
	elif spot.has_prank():
		text = "Prank done here! Keep moving."
	else:
		text = "Nothing to prank here. Keep moving!"
	_set_text_if_changed(prank_button, text)
	prank_button.disabled = not rules.can_prank()
	prank_progress.value = rules.current_prank_ratio() * 100.0
	# Fade instead of hide, so the layout above doesn't jump.
	prank_progress.modulate.a = 1.0 if rules.can_prank() else 0.0


## The hint under the office explains what is happening RIGHT NOW.
func _refresh_hint() -> void:
	if rules.is_finished:
		return
	var text := ""
	match rules.attention.state:
		ManagerAttention.State.LOOKING:
			if rules.is_pranking:
				text = "LET GO! {He} can see you!"
			elif rules.is_dashing():
				text = "{He}'s looking! Get to cover!"
			else:
				text = "{He}'s looking around... stay hidden."
		ManagerAttention.State.WARNING:
			text = "Careful! {He}'s about to look up!"
		_:
			if rules.can_prank():
				text = "{He}'s busy. HOLD the prank button, or tap the glowing spot to move."
			else:
				text = "{He}'s busy. Tap the glowing spot to sneak ahead."
	_set_text_if_changed(hint_label, GameState.personalize(text))
	var warning := rules.attention.state != ManagerAttention.State.BUSY
	_set_font_color(hint_label, UiStyle.ACCENT if warning else Color(1, 1, 1, 0.85))


# Re-setting the same text or color every frame makes Godot re-measure the
# control for nothing, so these two helpers only change what's different.
func _set_text_if_changed(control: Control, text: String) -> void:
	if control is Label and (control as Label).text != text:
		(control as Label).text = text
	elif control is Button and (control as Button).text != text:
		(control as Button).text = text


func _set_font_color(label: Label, color: Color) -> void:
	if label.get_theme_color("font_color") != color:
		label.add_theme_color_override("font_color", color)


## The big ending message over the office ("YOU ESCAPED!", "BUSTED!").
func _show_banner(text: String, color: Color) -> void:
	banner_label.text = text
	manager_banner.add_theme_stylebox_override("panel", UiStyle.box(color, 24, 6, UiStyle.INK, 18.0))
	manager_banner.show()
	manager_banner.modulate.a = 0.0
	manager_banner.pivot_offset = manager_banner.size / 2.0
	manager_banner.scale = Vector2(0.6, 0.6)
	var tween := create_tween().set_parallel()
	tween.tween_property(manager_banner, "modulate:a", 1.0, 0.2)
	tween.tween_property(manager_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A quick "boing" so the player notices a change.
func _pop(control: Control) -> void:
	control.pivot_offset = control.size / 2.0
	if control == comment_bubble and _comment_tween != null:
		_comment_tween.kill()
	var tween := create_tween()
	control.scale = Vector2(1.06, 1.06)
	tween.tween_property(control, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if control == comment_bubble:
		_comment_tween = tween


func _apply_styles() -> void:
	UiStyle.style_button(back_to_menu_button, UiStyle.PANEL.lightened(0.2), 24)
	UiStyle.style_button(prank_button, UiStyle.MANAGER, 26)
	UiStyle.style_button(start_button, UiStyle.GOOD, 40)
	UiStyle.style_button(change_manager_button, UiStyle.PANEL.lightened(0.2), 22)
	UiStyle.style_progress_bar(timer_bar, UiStyle.ACCENT)
	UiStyle.style_progress_bar(suspicion_bar, UiStyle.DANGER)
	UiStyle.style_progress_bar(meltdown_bar, MELTDOWN_COLOR)
	UiStyle.style_progress_bar(prank_progress, UiStyle.ACCENT)
	comment_bubble.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PAPER, 18, 4, UiStyle.INK, 12.0))
	intro_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PAPER, 28, 6, UiStyle.INK, 28.0))

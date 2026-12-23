extends SceneTree
## Automated checks for the rules plus a full play-through of the real
## screens. Run from a terminal in the project folder:
##
##   <path-to>\Godot_v4.7.2-stable_win64_console.exe --headless --script res://tests/run_tests.gd
##
## Prints every failed check and exits with code 0 only if all pass.
## Your real saved manager profile is never overwritten (saving is switched off).

const FridayLevel := preload("res://levels/friday_5pm.gd")
const BUSY := ManagerAttention.State.BUSY
const WARNING := ManagerAttention.State.WARNING
const LOOKING := ManagerAttention.State.LOOKING

var _checks: int = 0
var _failures: int = 0
## Test scripts compile before autoloads exist, so GameState is looked up by path.
var game_state: Node


func _initialize() -> void:
	_run_all()


func _run_all() -> void:
	game_state = root.get_node("GameState")
	game_state.save_enabled = false
	# Let GameState finish _ready() (it loads any saved profile) before the
	# tests reset the profile, or the saved one would sneak back in.
	await process_frame

	_test_attention_cycle()
	_test_distraction()
	_test_moves_only_to_neighbours()
	_test_seen_while_dashing()
	_test_hidden_is_safe()
	_test_spotted_once_per_look()
	_test_pranks()
	_test_escape_finishes_once()
	_test_caught()
	_test_timeout_and_restless()
	_test_personalize()
	_test_level_text_placeholders()
	await _test_full_ui_playthrough()
	print("")
	print("%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


# --- Manager attention ---

func _test_attention_cycle() -> void:
	var attention := ManagerAttention.new(42)
	var states: Array[int] = []
	attention.state_changed.connect(func(state: int) -> void: states.append(state))
	attention.start()
	_check(attention.state == BUSY, "manager starts busy")
	attention.advance(3.4)
	_check(attention.state == BUSY, "first busy period lasts 3.5 s")
	attention.advance(0.2)
	_check(attention.state == WARNING, "warning comes after busy")
	attention.advance(0.75)
	_check(attention.state == LOOKING, "looking comes after the warning")

	for i in 1200:
		attention.advance(0.05)
	var order_ok := true
	for i in range(1, states.size()):
		if states[i] == LOOKING and states[i - 1] != WARNING:
			order_ok = false
		if states[i] == WARNING and states[i - 1] != BUSY:
			order_ok = false
	_check(order_ok and states.count(LOOKING) > 5, "every look is announced by a warning first")


func _test_distraction() -> void:
	var attention := ManagerAttention.new(7)
	attention.force_state(BUSY, 1.0)
	attention.distract(2.0)
	attention.advance(2.5)
	_check(attention.state == BUSY, "distraction keeps a busy manager busy longer")
	attention.advance(0.6)
	_check(attention.state == WARNING, "manager looks up after the distraction ends")

	attention.force_state(LOOKING, 0.5)
	attention.distract(5.0)
	attention.advance(0.6)
	_check(attention.state == BUSY and attention.state_duration >= 5.0 + attention.busy_seconds.x,
		"a distraction during a look is added to the next busy period")


# --- Escape rules ---

func _test_moves_only_to_neighbours() -> void:
	var rules := _new_rules()
	rules.start()
	rules.attention.force_state(BUSY, 999.0)
	_check(not rules.request_move(2), "can't skip a hiding spot")
	_check(not rules.request_move(0), "can't move to the spot you're at")
	_check(rules.request_move(1), "can move to the next spot")
	_check(rules.is_dashing() and rules.is_exposed(), "dashing makes you visible")
	_check(not rules.request_move(2), "can't change course mid-dash")
	_advance(rules, 0.6)
	_check(rules.current_spot == 1 and not rules.is_dashing(), "dash arrives after 0.55 s")
	_check(not rules.is_exposed(), "hidden again after arriving")
	_check(rules.request_move(0), "can go back one spot")


func _test_seen_while_dashing() -> void:
	var rules := _new_rules()
	var spotted: Array[int] = []
	rules.player_spotted.connect(func() -> void: spotted.append(1))
	rules.start()
	rules.attention.force_state(LOOKING, 999.0)
	rules.request_move(1)
	rules.advance_time(0.1)
	_check(spotted.size() == 1 and rules.times_spotted == 1, "moving while the manager looks gets you spotted")
	_check(is_equal_approx(rules.suspicion, 24.0), "spotted: +20 suspicion, then +40 per second")
	rules.advance_time(0.1)
	_check(is_equal_approx(rules.suspicion, 28.0), "suspicion keeps rising while seen")
	_advance(rules, 0.5)
	var after_dash := rules.suspicion
	_advance(rules, 1.0)
	_check(is_equal_approx(rules.suspicion, after_dash - 4.0), "suspicion slowly drops while hidden")


func _test_hidden_is_safe() -> void:
	var rules := _new_rules()
	rules.start()
	rules.attention.force_state(LOOKING, 999.0)
	_advance(rules, 5.0)
	_check(is_zero_approx(rules.suspicion) and rules.times_spotted == 0, "hiding while the manager looks is safe")


func _test_spotted_once_per_look() -> void:
	var rules := _new_rules()
	rules.start()
	rules.attention.force_state(LOOKING, 999.0)
	rules.request_move(1)
	_advance(rules, 0.6)
	rules.request_move(2)
	_advance(rules, 0.3)
	_check(rules.times_spotted == 1, "one look = spotted once, even across two dashes")
	rules.attention.force_state(BUSY, 999.0)
	_advance(rules, 0.5)
	rules.attention.force_state(LOOKING, 999.0)
	rules.request_move(3)
	rules.advance_time(0.1)
	_check(rules.times_spotted == 2, "a new look can spot you again")


func _test_pranks() -> void:
	var rules := _new_rules()
	var completed: Array[int] = []
	rules.prank_completed.connect(func(index: int) -> void: completed.append(index))
	rules.start()
	rules.attention.force_state(BUSY, 100.0)
	_check(rules.can_prank(), "the desk has a prank")
	_check(rules.start_prank() and rules.is_exposed(), "pranking makes you visible")
	_advance(rules, 1.3)
	_check(completed.size() == 1 and completed[0] == 0 and rules.pranks_done[0], "desk prank completes after 1.2 s")
	_check(is_equal_approx(rules.meltdown, 20.0), "desk prank adds 20 meltdown")
	_check(not rules.is_pranking and not rules.can_prank(), "a finished prank can't be repeated")
	_check(rules.attention.state_duration > 101.0, "a finished prank distracts the manager")
	_check(not rules.start_prank(), "start_prank refuses a finished prank")

	rules.request_move(1)
	_advance(rules, 0.6)
	_check(not rules.can_prank(), "the plant has no prank")
	rules.request_move(2)
	_advance(rules, 0.6)
	rules.start_prank()
	_advance(rules, 0.9)
	rules.stop_prank()
	_check(is_equal_approx(rules.current_prank_ratio(), 0.5), "letting go keeps prank progress (50%)")
	_advance(rules, 1.0)
	_check(is_equal_approx(rules.current_prank_ratio(), 0.5), "no progress while not holding")
	rules.start_prank()
	rules.request_move(3)
	_check(not rules.is_pranking, "moving away stops the prank")
	_check(rules.prank_total() == 4, "the level has 4 pranks")


func _test_escape_finishes_once() -> void:
	var rules := _new_rules()
	var finished: Array[Dictionary] = []
	rules.level_finished.connect(func(result: Dictionary) -> void: finished.append(result))
	rules.start()
	rules.attention.force_state(BUSY, 9999.0)
	for index in rules.level.spots.size():
		if index > 0:
			rules.request_move(index)
			_advance(rules, 0.6)
		if rules.can_prank():
			rules.start_prank()
			_advance(rules, 2.1)
	_check(finished.size() == 1, "reaching the exit finishes the level once")
	if finished.size() != 1:
		return
	var result := finished[0]
	_check(result["outcome"] == EscapeRules.OUTCOME_ESCAPED and result["completed"], "outcome is escaped")
	_check(result["pranks_done"] == 4 and result["prank_total"] == 4, "result counts 4/4 pranks")
	_check(is_equal_approx(rules.meltdown, 100.0), "all pranks = 100% meltdown")
	var expected_score := 500 + 400 + 1000 + ceili(rules.time_left) * 10
	_check(result["score"] == expected_score, "score = meltdown + pranks + escape + time bonus")
	_check(str(result["rating"]).contains("{manager}"), "rating is left for the UI to personalize")
	_check(not rules.request_move(4) and not rules.start_prank(), "nothing works after the end")
	_advance(rules, 60.0)
	_check(finished.size() == 1, "level_finished is never emitted twice")


func _test_caught() -> void:
	var rules := _new_rules()
	var finished: Array[Dictionary] = []
	rules.level_finished.connect(func(result: Dictionary) -> void: finished.append(result))
	rules.start()
	rules.attention.force_state(LOOKING, 999.0)
	_shuffle_until_finished(rules)
	_check(finished.size() == 1, "getting caught finishes the level once")
	_check(finished.size() == 1 and finished[0]["outcome"] == EscapeRules.OUTCOME_CAUGHT, "outcome is caught")
	_check(is_equal_approx(rules.suspicion, 100.0), "suspicion is full when caught")
	_check(finished.size() == 1 and not finished[0]["completed"], "caught is not a success")


func _test_timeout_and_restless() -> void:
	var rules := _new_rules()
	var finished: Array[Dictionary] = []
	var restless: Array[String] = []
	rules.level_finished.connect(func(result: Dictionary) -> void: finished.append(result))
	rules.manager_restless.connect(func(message: String) -> void: restless.append(message))
	rules.start()
	_advance(rules, 24.0)
	_check(restless.is_empty() and is_equal_approx(rules.attention.busy_scale, 1.0), "manager is calm before 25 s")
	_advance(rules, 2.0)
	_check(restless.size() == 1 and is_equal_approx(rules.attention.busy_scale, 0.7), "manager gets restless at 25 s")
	_advance(rules, 30.0)
	_check(restless.size() == 1, "restless happens only once")
	_check(finished.size() == 1 and finished[0]["outcome"] == EscapeRules.OUTCOME_TIMEOUT, "staying put = timeout")
	_check(is_zero_approx(rules.time_left), "time left is zero")


# --- Manager profile / personalization ---

func _test_personalize() -> void:
	game_state.save_manager_profile("  Linda  ", "female")
	_check(game_state.manager_name == "Linda" and game_state.manager_gender == "female", "name is trimmed, gender saved")
	_check(game_state.personalize("{manager} said {he} wants {his} deck. Ask {him}. {He}! {His}!")
		== "Linda said she wants her deck. Ask her. She! Her!", "female pronouns")
	game_state.save_manager_profile("Greg", "male")
	_check(game_state.personalize("{manager}: {he}/{him}/{his}/{He}/{His}") == "Greg: he/him/his/He/His", "male pronouns")
	game_state.save_manager_profile("Pat", "robot")
	_check(game_state.manager_gender == "male", "unknown gender falls back safely")
	_check(game_state.clean_manager_name("Bartholomew-Maximilian").length() == 14, "long names are cut to 14 letters")
	game_state.save_manager_profile("    ", "female")
	_check(game_state.NAME_IDEAS["female"].has(game_state.manager_name), "an empty name gets a random one")


func _test_level_text_placeholders() -> void:
	var level := FridayLevel.create() as EscapeLevelDefinition
	var texts: Array[String] = [level.title, level.intro_text, level.intro_comment, level.restless_message,
		level.escaped_reason, level.caught_reason, level.timeout_reason]
	texts.append_array(level.spotted_comments)
	for spot in level.spots:
		texts.append(spot.prank_label)
		texts.append(spot.prank_reaction)
	var leftovers: Array[String] = []
	for text in texts:
		var personalized: String = game_state.personalize(text)
		if personalized.contains("{") or personalized.contains("}"):
			leftovers.append(personalized)
	_check(leftovers.is_empty(), "every level text personalizes cleanly %s" % [leftovers])


# --- Full UI play-through using the real scenes ---

func _test_full_ui_playthrough() -> void:
	# Pretend it's the very first launch.
	game_state.has_manager_profile = false
	game_state.manager_name = ""
	game_state.manager_gender = "male"

	change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait_frames(3)
	var menu = current_scene
	_check(menu != null and menu.name == "MainMenu", "main menu loads")
	_check(menu.manager_label.text.contains("not chosen"), "menu says no manager yet")

	# First Play asks who the manager is.
	menu.play_button.pressed.emit()
	await _wait_frames(3)
	var setup = current_scene
	_check(setup != null and setup.name == "ManagerSetup", "first Play opens the manager setup")
	_check(not setup.cancel_button.visible, "no Cancel on the very first setup")
	setup.female_button.button_pressed = true
	_check(setup._gender == "female" and not setup.male_button.button_pressed, "female toggle selected, male unselected")
	_check(setup.preview.manager_gender == "female", "preview switches to the female manager")
	setup.name_edit.text = ""
	setup.confirm_button.pressed.emit()
	await _wait_frames(2)
	_check(current_scene == setup and setup.error_label.text != "", "an empty name is refused with a hint")
	setup.random_button.pressed.emit()
	_check(game_state.NAME_IDEAS["female"].has(setup.name_edit.text), "RANDOM fills in a name")
	setup.name_edit.text = "Linda"
	setup.confirm_button.pressed.emit()
	await _wait_frames(3)
	_check(game_state.manager_name == "Linda" and game_state.manager_gender == "female", "profile stored: Linda, female")

	var gameplay = current_scene
	_check(gameplay != null and gameplay.name == "Gameplay", "setup continues straight into the level")
	_check(gameplay.intro_overlay.visible and not gameplay.is_playing, "intro panel is shown, clock paused")
	_check(gameplay.intro_body_label.text.contains("Linda") and gameplay.intro_body_label.text.contains("before she spots you"),
		"intro text uses the name and 'she'")
	_check(gameplay.office_view.manager_gender == "female" and gameplay.office_view._manager.gender == "female",
		"office builds the female 3D manager")
	await _wait_seconds(0.4)
	_check(is_equal_approx(gameplay.rules.time_left, 50.0), "timer waits for SNEAK OUT")

	gameplay.start_button.pressed.emit()
	_check(gameplay.is_playing and not gameplay.intro_overlay.visible, "SNEAK OUT starts the level")
	await _wait_seconds(0.3)
	_check(gameplay.rules.time_left < 50.0, "timer counts down")
	gameplay.rules.attention.force_state(BUSY, 999.0) # Keep Linda busy for the walkthrough.

	# Real input: hold the prank button with the "mouse" (touch works the same).
	var prank_center: Vector2 = gameplay.prank_button.get_global_rect().get_center()
	_click(prank_center, true)
	await _wait_seconds(1.5)
	_click(prank_center, false)
	await _wait_frames(2)
	_check(gameplay.rules.pranks_done[0], "holding the prank button completes the desk prank")
	_check(gameplay.meltdown_label.text == "Linda's meltdown 20%", "meltdown label uses the name")
	_check(gameplay.comment_label.text.contains("Linda") and not gameplay.comment_label.text.contains("{"),
		"prank reaction is personalized")

	# Real input: tap the next hiding spot on the office floor.
	var floor_point: Vector2 = gameplay.office_view.get_global_transform_with_canvas() * gameplay.office_view.spot_tap_point(1)
	_click(floor_point, true)
	_click(floor_point, false)
	await _wait_frames(2)
	_check(gameplay.rules.target_spot == 1 or gameplay.rules.current_spot == 1, "tapping the plant starts a dash")
	await _wait_seconds(0.7)
	_check(gameplay.rules.current_spot == 1, "player arrives at the plant")
	_check(gameplay.prank_button.disabled, "no prank button at the plant")

	# The rest of the route via the same functions the taps and button call.
	for index in range(2, gameplay.rules.level.spots.size()):
		gameplay._on_spot_tapped(index)
		await _wait_seconds(0.65)
		if gameplay.rules.can_prank():
			gameplay._on_prank_button_down()
			await _wait_seconds(2.2)
			gameplay._on_prank_button_up()
	await _wait_frames(2)
	_check(gameplay.rules.is_finished and gameplay.rules.outcome == EscapeRules.OUTCOME_ESCAPED, "reaching the exit escapes")
	_check(gameplay.manager_banner.visible and gameplay.banner_label.text == "YOU ESCAPED!", "ending banner shows")
	_check(not gameplay.is_playing and gameplay.prank_button.disabled, "controls stop after the end")

	await _wait_seconds(2.2)
	var results = current_scene
	_check(results != null and results.name == "ResultsScreen", "results screen appears")
	_check(results.headline_label.text == "YOU ESCAPED!", "results headline")
	_check(results.reason_label.text.contains("Linda"), "results reason uses the name")
	_check(results.stats_label.text.contains("Pranks pulled: 4 / 4") and results.stats_label.text.contains("Linda's meltdown: 100%"),
		"results stats")
	_check(not results.rating_label.text.contains("{"), "rating is personalized")
	_check(results.stage.employee_pose == "cheer" and results.stage.manager_mood == "fuming", "characters act out the escape")
	await _wait_seconds(1.0)
	_check(results.score_label.text.begins_with("Score: ") and results.score_label.text != "Score: 0", "score is shown")

	# Retry resets everything.
	results.retry_button.pressed.emit()
	await _wait_frames(3)
	gameplay = current_scene
	_check(gameplay != null and gameplay.name == "Gameplay", "Retry reloads the level")
	_check(is_equal_approx(gameplay.rules.time_left, 50.0), "Retry resets the timer")
	_check(gameplay.rules.current_spot == 0 and gameplay.rules.pranks_completed_count() == 0, "Retry resets position and pranks")
	_check(is_zero_approx(gameplay.rules.suspicion) and is_zero_approx(gameplay.rules.meltdown), "Retry resets the meters")
	_check(gameplay.meltdown_label.text == "Linda's meltdown 0%" and gameplay.suspicion_label.text == "Suspicion 0%", "Retry resets the labels")
	_check(gameplay.intro_overlay.visible and not gameplay.is_playing, "Retry shows the intro again")

	# Change the manager from the intro panel.
	gameplay.change_manager_button.pressed.emit()
	await _wait_frames(3)
	setup = current_scene
	_check(setup != null and setup.name == "ManagerSetup", "'Change' opens the manager setup")
	_check(setup.cancel_button.visible, "Cancel is offered once a manager exists")
	_check(setup.female_button.button_pressed and setup.name_edit.text == "Linda", "setup remembers Linda")
	setup.male_button.button_pressed = true
	setup.name_edit.text = "Greg"
	setup.confirm_button.pressed.emit()
	await _wait_frames(3)
	gameplay = current_scene
	_check(gameplay != null and gameplay.name == "Gameplay", "back into the level after changing")
	_check(gameplay.intro_body_label.text.contains("Greg") and gameplay.intro_body_label.text.contains("before he spots you"),
		"intro now uses Greg and 'he'")

	# Android back button during play returns to the menu.
	gameplay.start_button.pressed.emit()
	await _wait_seconds(0.2)
	game_state.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait_frames(3)
	menu = current_scene
	_check(menu != null and menu.name == "MainMenu", "back button returns to the main menu")
	_check(menu.manager_label.text == "Your manager: Greg", "menu shows the chosen manager")

	# Menu > Change > Cancel keeps Greg.
	menu.change_manager_button.pressed.emit()
	await _wait_frames(3)
	current_scene.name_edit.text = "Someone Else"
	current_scene.cancel_button.pressed.emit()
	await _wait_frames(3)
	_check(current_scene.name == "MainMenu" and game_state.manager_name == "Greg", "Cancel goes back without changing")

	# The caught ending through the real screen.
	current_scene.play_button.pressed.emit()
	await _wait_frames(3)
	gameplay = current_scene
	_check(gameplay.name == "Gameplay", "Play skips setup once a manager exists")
	gameplay.start_button.pressed.emit()
	gameplay.rules.attention.force_state(LOOKING, 999.0)
	_shuffle_until_finished(gameplay.rules)
	await _wait_frames(2)
	_check(gameplay.banner_label.text == "BUSTED!", "caught banner shows")
	await _wait_seconds(2.2)
	results = current_scene
	_check(results.name == "ResultsScreen" and results.headline_label.text == "BUSTED!", "caught results")
	_check(results.stage.employee_pose == "scared" and results.stage.manager_pose == "point", "characters act out getting caught")

	# MENU during play returns to the main menu.
	results.menu_button.pressed.emit()
	await _wait_frames(3)
	_check(current_scene.name == "MainMenu", "results MAIN MENU button works")

	# Finishing and then leaving before the results delay must not jump to results.
	current_scene.play_button.pressed.emit()
	await _wait_frames(3)
	gameplay = current_scene
	gameplay.start_button.pressed.emit()
	gameplay.rules.attention.force_state(LOOKING, 999.0)
	_shuffle_until_finished(gameplay.rules)
	gameplay.back_to_menu_button.pressed.emit()
	await _wait_seconds(2.2)
	_check(current_scene != null and current_scene.name == "MainMenu", "leaving early cancels the results jump")


# --- Helpers ---

func _new_rules() -> EscapeRules:
	return EscapeRules.new(FridayLevel.create())


func _advance(rules: EscapeRules, seconds: float) -> void:
	var step := 0.05
	for i in roundi(seconds / step):
		rules.advance_time(step)


## Dashes back and forth in plain sight until the level ends (gets caught).
func _shuffle_until_finished(rules: EscapeRules) -> void:
	var safety := 0
	while not rules.is_finished and safety < 400:
		safety += 1
		if not rules.is_dashing():
			rules.request_move(1 if rules.current_spot == 0 else 0)
		rules.advance_time(0.05)


## Sends a real left-mouse press/release through the GUI, like a finger tap.
func _click(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position
	root.push_input(event, true)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  ok   - ", description)
	else:
		_failures += 1
		printerr("  FAIL - ", description)

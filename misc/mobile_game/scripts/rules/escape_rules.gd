class_name EscapeRules
extends RefCounted
## The rules of an escape level, with NO user-interface code.
##
## The player sneaks from hiding spot to hiding spot towards the exit. They
## are only visible while dashing or pranking. If the manager LOOKS while
## they're visible, Suspicion rises; at 100% they're caught. Pranks raise
## the manager's Meltdown meter for bonus points.
##
## The gameplay screen tells these rules what the player wants to do and how
## much time has passed. The rules announce what happened through signals.
## Nothing here touches nodes, so the rules can be tested on their own.

signal time_changed(time_left: float, time_limit: float)
signal suspicion_changed(value: float, max_value: float)
signal meltdown_changed(value: float, max_value: float)
signal attention_changed(state: int)
signal dash_started(from_index: int, to_index: int)
signal arrived(spot_index: int)
signal prank_progressed(spot_index: int, ratio: float)
signal prank_completed(spot_index: int)
## The manager just noticed the player (once per look).
signal player_spotted
signal comment_posted(text: String)
signal manager_restless(message: String)
## Emitted exactly once, when the level ends.
signal level_finished(result: Dictionary)

const OUTCOME_ESCAPED := "escaped"
const OUTCOME_CAUGHT := "caught"
const OUTCOME_TIMEOUT := "timeout"

var level: EscapeLevelDefinition
var attention: ManagerAttention
var time_left: float = 0.0
var elapsed: float = 0.0
var suspicion: float = 0.0
var meltdown: float = 0.0
## Index of the spot the player is at (or dashing away from).
var current_spot: int = 0
## Index of the spot the player is dashing to, or -1 when not dashing.
var target_spot: int = -1
## 0..1 along the current dash.
var dash_progress: float = 0.0
var is_pranking: bool = false
## Per spot: how far its prank has got (0..1) and whether it's done.
var prank_progress: Array[float] = []
var pranks_done: Array[bool] = []
var times_spotted: int = 0
var is_restless: bool = false
var is_finished: bool = false
var outcome: String = ""

var _seen_this_look: bool = false
var _last_comment: String = ""


func _init(level_definition: EscapeLevelDefinition) -> void:
	level = level_definition
	time_left = level.time_limit_seconds
	attention = ManagerAttention.new(level.random_seed)
	attention.first_busy_seconds = level.first_busy_seconds
	attention.busy_seconds = level.busy_seconds
	attention.warning_seconds = level.warning_seconds
	attention.looking_seconds = level.looking_seconds
	attention.state_changed.connect(_on_attention_state_changed)
	for spot in level.spots:
		prank_progress.append(0.0)
		pranks_done.append(false)


## Call AFTER connecting to the signals, so the UI hears the starting values.
func start() -> void:
	attention.start()
	time_changed.emit(time_left, level.time_limit_seconds)
	suspicion_changed.emit(suspicion, level.max_suspicion)
	meltdown_changed.emit(meltdown, level.max_meltdown)
	_post_comment(level.intro_comment)


## Moves the clock forward. The gameplay screen calls this every frame.
func advance_time(delta: float) -> void:
	if is_finished:
		return
	elapsed += delta
	time_left = maxf(time_left - delta, 0.0)
	time_changed.emit(time_left, level.time_limit_seconds)

	if not is_restless and elapsed >= level.restless_time_seconds:
		is_restless = true
		attention.busy_scale = level.restless_busy_scale
		manager_restless.emit(level.restless_message)

	attention.advance(delta)
	_update_dash(delta)
	if is_finished:
		return # Reached the exit.
	_update_prank(delta)
	_update_suspicion(delta)
	if is_finished:
		return # Caught.
	if time_left <= 0.0:
		_finish(OUTCOME_TIMEOUT)


## The player wants to dash to [param spot_index]. Only neighbouring spots
## on the route are allowed, and not while already dashing.
func request_move(spot_index: int) -> bool:
	if is_finished or is_dashing():
		return false
	if spot_index < 0 or spot_index >= level.spots.size():
		return false
	if absi(spot_index - current_spot) != 1:
		return false
	is_pranking = false
	target_spot = spot_index
	dash_progress = 0.0
	dash_started.emit(current_spot, target_spot)
	return true


func can_prank() -> bool:
	if is_finished or is_dashing():
		return false
	return level.spots[current_spot].has_prank() and not pranks_done[current_spot]


## Start working on the prank at the current spot (while a button is held).
func start_prank() -> bool:
	if not can_prank():
		return false
	is_pranking = true
	return true


## Stop pranking. Progress is kept, so the player can finish it later.
func stop_prank() -> void:
	is_pranking = false


func is_dashing() -> bool:
	return target_spot != -1


## Visible to the manager? Only while dashing or pranking.
func is_exposed() -> bool:
	return is_dashing() or is_pranking


func is_seen() -> bool:
	return attention.is_looking() and is_exposed()


func current_prank_ratio() -> float:
	return prank_progress[current_spot]


func pranks_completed_count() -> int:
	return pranks_done.count(true)


func prank_total() -> int:
	var total := 0
	for spot in level.spots:
		if spot.has_prank():
			total += 1
	return total


func calculate_score(escaped: bool) -> int:
	var score := roundi(meltdown / level.max_meltdown * 500.0)
	score += pranks_completed_count() * 100
	if escaped:
		score += 1000 + ceili(time_left) * 10
	score -= times_spotted * 100
	return maxi(score, 0)


# --- Internal helpers ---

func _update_dash(delta: float) -> void:
	if not is_dashing():
		return
	dash_progress += delta / maxf(level.dash_seconds, 0.05)
	if dash_progress < 1.0:
		return
	current_spot = target_spot
	target_spot = -1
	dash_progress = 0.0
	arrived.emit(current_spot)
	if current_spot == level.spots.size() - 1:
		_finish(OUTCOME_ESCAPED)


func _update_prank(delta: float) -> void:
	if not is_pranking:
		return
	var spot := level.spots[current_spot]
	var ratio := minf(prank_progress[current_spot] + delta / maxf(spot.prank_seconds, 0.05), 1.0)
	prank_progress[current_spot] = ratio
	prank_progressed.emit(current_spot, ratio)
	if ratio < 1.0:
		return
	pranks_done[current_spot] = true
	is_pranking = false
	_change_meltdown(spot.prank_meltdown)
	attention.distract(spot.prank_distraction_seconds)
	prank_completed.emit(current_spot)
	_post_comment(spot.prank_reaction)


func _update_suspicion(delta: float) -> void:
	if is_seen():
		if not _seen_this_look:
			_seen_this_look = true
			times_spotted += 1
			player_spotted.emit()
			_post_comment(_pick(level.spotted_comments))
			_change_suspicion(level.suspicion_when_spotted)
			if is_finished:
				return
		_change_suspicion(level.suspicion_per_second_seen * delta)
	elif suspicion > 0.0:
		_change_suspicion(-level.suspicion_decay_per_second * delta)


func _on_attention_state_changed(new_state: int) -> void:
	if new_state != ManagerAttention.State.LOOKING:
		_seen_this_look = false
	attention_changed.emit(new_state)


func _change_suspicion(amount: float) -> void:
	if is_finished:
		return
	var new_value := clampf(suspicion + amount, 0.0, level.max_suspicion)
	if not is_equal_approx(new_value, suspicion):
		suspicion = new_value
		suspicion_changed.emit(suspicion, level.max_suspicion)
	if suspicion >= level.max_suspicion:
		_finish(OUTCOME_CAUGHT)


func _change_meltdown(amount: float) -> void:
	meltdown = clampf(meltdown + amount, 0.0, level.max_meltdown)
	meltdown_changed.emit(meltdown, level.max_meltdown)


func _finish(new_outcome: String) -> void:
	if is_finished:
		return # Guarantees the level can only end once.
	is_finished = true
	is_pranking = false
	outcome = new_outcome
	var escaped := outcome == OUTCOME_ESCAPED
	var headline := level.escaped_headline
	var reason := level.escaped_reason
	if outcome == OUTCOME_CAUGHT:
		headline = level.caught_headline
		reason = level.caught_reason
	elif outcome == OUTCOME_TIMEOUT:
		headline = level.timeout_headline
		reason = level.timeout_reason

	level_finished.emit({
		"level_id": level.level_id,
		"level_title": level.title,
		"outcome": outcome,
		"completed": escaped,
		"headline": headline,
		"reason": reason,
		"rating": _manager_weekend_rating(),
		"score": calculate_score(escaped),
		"time_left": time_left,
		"time_limit": level.time_limit_seconds,
		"suspicion": suspicion,
		"max_suspicion": level.max_suspicion,
		"meltdown": meltdown,
		"max_meltdown": level.max_meltdown,
		"pranks_done": pranks_completed_count(),
		"prank_total": prank_total(),
		"times_spotted": times_spotted,
	})


func _manager_weekend_rating() -> String:
	if outcome == OUTCOME_CAUGHT:
		return "{manager} rates you 'Exceeds Expectations' in weekend availability."
	if outcome == OUTCOME_TIMEOUT:
		return "{manager} is thrilled. {He} loves a team player."
	var ratio := meltdown / level.max_meltdown
	if ratio >= 1.0:
		return "{manager}'s weekend: ruined. Yours: saved."
	if ratio >= 0.5:
		return "{manager} will need a 'wellness day' on Monday."
	if ratio > 0.0:
		return "{manager} is mildly inconvenienced. It's a start."
	return "Clean escape. {manager} never even noticed. Revenge is optional."


func _pick(options: Array[String]) -> String:
	if options.is_empty():
		return ""
	var choice := options[randi() % options.size()]
	# Avoid showing the same joke twice in a row.
	if options.size() > 1 and choice == _last_comment:
		choice = options[(options.find(choice) + 1) % options.size()]
	return choice


func _post_comment(text: String) -> void:
	if text == "":
		return
	_last_comment = text
	comment_posted.emit(text)

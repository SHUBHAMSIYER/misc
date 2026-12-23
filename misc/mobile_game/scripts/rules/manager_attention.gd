class_name ManagerAttention
extends RefCounted
## The manager's attention cycle, reusable by any "sneaky" level:
##
##   BUSY (safe)  ->  WARNING (about to look)  ->  LOOKING (danger)  ->  BUSY ...
##
## WARNING always comes before LOOKING, so a careful player can always react.
## Durations are random within a range, so the rhythm can't be memorised.

signal state_changed(new_state: int)

enum State { BUSY, WARNING, LOOKING }

var state: State = State.BUSY
var time_in_state: float = 0.0
var state_duration: float = 1.0

## Random ranges as Vector2(min, max), in seconds.
var busy_seconds := Vector2(1.8, 3.2)
var warning_seconds: float = 0.75
var looking_seconds := Vector2(1.3, 2.2)
## A longer first busy period, so the player can get their bearings.
var first_busy_seconds: float = 3.5
## Multiplies busy durations. Below 1.0 means the manager looks more often.
var busy_scale: float = 1.0

var _pending_distraction: float = 0.0
var _rng := RandomNumberGenerator.new()


## random_seed = 0 gives a different rhythm every time; any other number
## always gives the same rhythm (useful for tests).
func _init(random_seed: int = 0) -> void:
	if random_seed != 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()


func start() -> void:
	force_state(State.BUSY, first_busy_seconds)


func advance(delta: float) -> void:
	time_in_state += delta
	# "while" instead of "if" in case one big delta skips a whole state.
	while time_in_state >= state_duration:
		time_in_state -= state_duration
		match state:
			State.BUSY:
				_enter(State.WARNING, warning_seconds)
			State.WARNING:
				_enter(State.LOOKING, _random_in(looking_seconds))
			State.LOOKING:
				var busy := _random_in(busy_seconds) * busy_scale + _pending_distraction
				_pending_distraction = 0.0
				_enter(State.BUSY, busy)


## Keeps the manager busy for longer (he's dealing with your prank).
func distract(seconds: float) -> void:
	if state == State.BUSY:
		state_duration += seconds
	else:
		_pending_distraction += seconds


## Jumps straight to a state. Handy for tests and scripted moments.
func force_state(new_state: State, duration: float) -> void:
	time_in_state = 0.0
	_enter(new_state, duration)


func is_looking() -> bool:
	return state == State.LOOKING


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	state_duration = maxf(duration, 0.05)
	state_changed.emit(state)


func _random_in(range_seconds: Vector2) -> float:
	return _rng.randf_range(range_seconds.x, range_seconds.y)

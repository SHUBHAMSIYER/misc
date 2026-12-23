class_name EscapeLevelDefinition
extends Resource
## Everything that makes one escape level different: text, tuning numbers,
## the manager's rhythm, and the route of hiding spots (with pranks).
##
## EscapeRules reads this data and runs the game, so a new escape level is
## mostly new data. Text may use {manager}, {he}, {him}, {his}, {He}, {His}.

@export var level_id: String = ""
@export var title: String = ""
## Instructions on the "ready?" panel before the clock starts.
@export_multiline var intro_text: String = ""
## First line in the speech bubble.
@export var intro_comment: String = ""

@export_group("Tuning")
@export var time_limit_seconds: float = 50.0
@export var max_suspicion: float = 100.0
## Instant suspicion the first moment the manager sees you in a look.
@export var suspicion_when_spotted: float = 20.0
## Extra suspicion per second while he keeps seeing you.
@export var suspicion_per_second_seen: float = 40.0
## Suspicion slowly fades while you stay hidden.
@export var suspicion_decay_per_second: float = 4.0
@export var max_meltdown: float = 100.0
## Seconds to dash from one hiding spot to the next.
@export var dash_seconds: float = 0.55

@export_group("Manager attention")
@export var first_busy_seconds: float = 3.5
@export var busy_seconds: Vector2 = Vector2(1.8, 3.2)
@export var warning_seconds: float = 0.75
@export var looking_seconds: Vector2 = Vector2(1.3, 2.2)
## After this many seconds the manager gets restless and looks more often.
@export var restless_time_seconds: float = 25.0
@export var restless_busy_scale: float = 0.7
@export var restless_message: String = ""
## 0 = a different rhythm every attempt.
@export var random_seed: int = 0

@export_group("Route")
## In order: the first spot is where you start, the last one is the exit.
@export var spots: Array[HidingSpot] = []

@export_group("Comments")
@export var spotted_comments: Array[String] = []

@export_group("Endings")
@export var escaped_headline: String = "YOU ESCAPED!"
@export var escaped_reason: String = ""
@export var caught_headline: String = "BUSTED!"
@export var caught_reason: String = ""
@export var timeout_headline: String = "TOO LATE!"
@export var timeout_reason: String = ""

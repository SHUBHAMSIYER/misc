class_name HidingSpot
extends Resource
## One stop on the escape route: something to hide behind, optionally with
## a prank the player can pull while the manager isn't looking.
##
## Text fields may use {manager}, {he}, {him}, {his}, {He}, {His}; the
## screens replace them with the player's chosen manager name and pronouns.

## What gets drawn at this spot. The rules don't care; the office floor does.
enum Kind { DESK, PLANT, PRINTER, COFFEE, COOLER, EXIT }

@export var spot_id: String = ""
@export var kind: Kind = Kind.PLANT
## Position on the office floor: (0, 0) is top-left, (1, 1) is bottom-right.
@export var position: Vector2 = Vector2.ZERO

@export_group("Prank")
## Leave empty for "no prank here".
@export var prank_label: String = ""
@export var prank_seconds: float = 1.5
@export var prank_meltdown: float = 25.0
## The manager stays busy this many extra seconds afterwards (distracted).
@export var prank_distraction_seconds: float = 2.0
## What the speech bubble says when the prank lands.
@export var prank_reaction: String = ""


static func make(id: String, spot_kind: Kind, floor_position: Vector2) -> HidingSpot:
	var spot := HidingSpot.new()
	spot.spot_id = id
	spot.kind = spot_kind
	spot.position = floor_position
	return spot


## Adds a prank to this spot and returns the spot, so level files can write
## HidingSpot.make(...).with_prank(...) in one go.
func with_prank(label: String, seconds: float, meltdown: float,
		distraction_seconds: float, reaction: String) -> HidingSpot:
	prank_label = label
	prank_seconds = seconds
	prank_meltdown = meltdown
	prank_distraction_seconds = distraction_seconds
	prank_reaction = reaction
	return self


func has_prank() -> bool:
	return prank_label != ""

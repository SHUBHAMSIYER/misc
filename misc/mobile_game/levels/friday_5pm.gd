extends RefCounted
## Level data for "The Friday 5 PM Request".
##
## This file only contains DATA: text, numbers, and the route. All the rules
## live in EscapeRules. {manager}, {he}, {his} etc. are replaced with the
## name and pronouns the player chose for their manager.


static func create() -> EscapeLevelDefinition:
	var level := EscapeLevelDefinition.new()
	level.level_id = "friday_5pm"
	level.title = "The Friday 5 PM Request"
	level.intro_text = (
		"It's Friday, 4:59 PM. {manager} is about to hand you 'one quick thing' "
		+ "that will eat your entire weekend.\n\n"
		+ "Sneak to the EXIT before {he} spots you!\n\n"
		+ "TAP the glowing spot to dash there.\n"
		+ "You're only visible while moving or pranking.\n"
		+ "When {manager} shows a ?, stay put. {He}'s about to look!\n\n"
		+ "Bonus: HOLD the prank button to ruin {his} evening."
	)
	level.intro_comment = "{manager} is busy typing 'per my last email'. Go!"

	level.time_limit_seconds = 50.0
	level.max_suspicion = 100.0
	level.suspicion_when_spotted = 20.0
	level.suspicion_per_second_seen = 40.0
	level.suspicion_decay_per_second = 4.0
	level.max_meltdown = 100.0
	level.dash_seconds = 0.55

	level.first_busy_seconds = 3.5
	level.busy_seconds = Vector2(1.8, 3.2)
	level.warning_seconds = 0.75
	level.looking_seconds = Vector2(1.3, 2.2)
	level.restless_time_seconds = 25.0
	level.restless_busy_scale = 0.7
	level.restless_message = "{manager} is getting restless. {He}'s looking around more often!"

	# --- The route, from your desk (first) to the exit (last) ---
	level.spots.append(HidingSpot.make("desk", HidingSpot.Kind.DESK, Vector2(0.21, 0.9)).with_prank(
		"Decline {his} 'quick sync' invite", 1.2, 20.0, 1.5,
		"Invite declined: 'Per my last email.' {manager} is re-reading it in disbelief."))
	level.spots.append(HidingSpot.make("plant", HidingSpot.Kind.PLANT, Vector2(0.5, 0.76)))
	level.spots.append(HidingSpot.make("printer", HidingSpot.Kind.PRINTER, Vector2(0.19, 0.61)).with_prank(
		"Jam the printer with {his} 80-page deck", 1.8, 25.0, 2.5,
		"{His} 'urgent' deck is now modern art. {manager} is yelling at the printer."))
	level.spots.append(HidingSpot.make("coffee", HidingSpot.Kind.COFFEE, Vector2(0.45, 0.47)).with_prank(
		"Swap {his} espresso for decaf", 1.8, 25.0, 2.0,
		"Decaf deployed. {manager} will be running on vibes all evening."))
	level.spots.append(HidingSpot.make("cooler", HidingSpot.Kind.COOLER, Vector2(0.17, 0.32)).with_prank(
		"Reply-All {his} weekend plan to the whole company", 2.0, 30.0, 2.5,
		"Reply-All sent. 400 people now know {manager} assigns work at 4:59 PM."))
	level.spots.append(HidingSpot.make("exit", HidingSpot.Kind.EXIT, Vector2(0.43, 0.13)))

	level.spotted_comments.append_array([
		"{manager}: \"Is someone... leaving early?\"",
		"{manager} squints. A 'Got a sec?' is loading...",
		"{manager} saw movement. {He}'s opening the team chat...",
		"{manager}: \"Hey! Quick question!\" (It's never quick.)",
	])

	level.escaped_headline = "YOU ESCAPED!"
	level.escaped_reason = "You're out! {manager} is still wandering the office, looking for someone to do 'one quick thing'."
	level.caught_headline = "BUSTED!"
	level.caught_reason = "{manager} caught you sneaking out. \"Oh great, you're still here! Got a sec?\""
	level.timeout_headline = "TOO LATE!"
	level.timeout_reason = "It's 5 PM. {manager} reached your desk: \"Hey, got a sec?\" Your weekend has been 'realigned'."
	return level

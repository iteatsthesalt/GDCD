class_name Interactable
extends Node3D
## Anything the hero can use with the interact button. `hold` > 0 needs the button held.

signal used(hero)

var prompt := "Use"
var reach := 2.4
var hold := 0.0
var enabled := true
var on_use: Callable
var can_use: Callable     # optional: returns "" when usable, otherwise the reason shown to the player


func setup(text: String, callback: Callable, hold_time: float = 0.0, use_reach: float = 2.4) -> Interactable:
	prompt = text
	on_use = callback
	hold = hold_time
	reach = use_reach
	return self


func blocked_reason(hero) -> String:
	if can_use.is_valid():
		return String(can_use.call(hero))
	return ""


func use(hero) -> void:
	if not enabled:
		return
	if on_use.is_valid():
		on_use.call(hero)
	used.emit(hero)

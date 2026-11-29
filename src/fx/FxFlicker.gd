class_name FxFlicker
extends OmniLight3D
## A light that flickers like flame, or breathes slowly like fungus and crystal (`pulse`).

var base := 1.6
var amount := 0.22
var speed := 9.0
var pulse := false
var _t := 0.0
var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 100.0
	light_energy = base


func _process(delta: float) -> void:
	_t += delta
	if pulse:
		light_energy = base * (1.0 + amount * sin(_t * speed + _seed))
		return
	var n := sin(_t * speed + _seed) * 0.5 + sin(_t * speed * 2.3 + _seed * 1.7) * 0.3 + sin(_t * speed * 5.1 + _seed * 0.3) * 0.2
	light_energy = base * (1.0 + amount * n)

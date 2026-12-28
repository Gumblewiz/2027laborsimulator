class_name SeededRandom
extends RefCounted
## A small random generator (mulberry32). The same seed always gives the same planet,
## and the same terrain as the web version of the game.

var _s: int


func _init(seed_value: int) -> void:
	_s = seed_value & 0xFFFFFFFF


func next() -> float:
	_s = (_s + 0x6D2B79F5) & 0xFFFFFFFF
	var t := ((_s ^ (_s >> 15)) * (1 | _s)) & 0xFFFFFFFF
	t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xFFFFFFFF)) & 0xFFFFFFFF) ^ t
	return float(t ^ (t >> 14)) / 4294967296.0


## A whole number from 0 up to, not including, n.
func below(n: int) -> int:
	return int(next() * n)

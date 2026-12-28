extends Node
## Little triangle-wave beeps, made on the fly. Available everywhere as Sound.

const RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _made := {}


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func beep(pitch: float, length: float) -> void:
	if Game.muted:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _wave(pitch, length)
	p.play()


## Several beeps, one every gap seconds.
func tune(pitches: Array, gap: float, length: float) -> void:
	for f: float in pitches:
		beep(f, length)
		await get_tree().create_timer(gap).timeout


func _wave(pitch: float, length: float) -> AudioStreamWAV:
	var key := "%s/%s" % [pitch, length]
	if _made.has(key):
		return _made[key]
	var n := int(RATE * length)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var wave := 4 * absf(fmod(t * pitch, 1.0) - 0.5) - 1
		bytes.encode_s16(i * 2, int(wave * 0.07 * pow(0.001 / 0.07, t / length) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	_made[key] = w
	return w

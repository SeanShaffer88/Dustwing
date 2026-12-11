extends Node
## Procedural audio. Every sound is generated in code at start.
## No audio files ship with the game. One ambient loop plays softly.
## set_enabled(false) silences the bank at once.

const MIX_RATE := 22050
const PLAYER_COUNT := 8

var enabled := true
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var ambient_player: AudioStreamPlayer

func _ready() -> void:
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		players.append(player)
	_build_streams()
	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = streams["ambient"]
	ambient_player.volume_db = -30.0
	add_child(ambient_player)
	if enabled:
		ambient_player.play()

func set_enabled(value: bool) -> void:
	enabled = value
	if not is_inside_tree():
		return
	if enabled:
		if ambient_player != null and not ambient_player.playing:
			ambient_player.play()
	else:
		for player in players:
			player.stop()
		if ambient_player != null:
			ambient_player.stop()

func play(sound_name: String) -> bool:
	if not enabled or not streams.has(sound_name):
		return false
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stream = streams[sound_name]
	player.play()
	return true

func _build_streams() -> void:
	streams["click"] = _render(0.07, func(t: float) -> float:
		return sin(TAU * 660.0 * t) * exp(-t * 40.0))
	streams["takeoff"] = _render(0.28, func(t: float) -> float:
		return sin(TAU * lerpf(280.0, 720.0, t / 0.28) * t) * _envelope(t, 0.28))
	streams["land"] = _render(0.2, func(t: float) -> float:
		return sin(TAU * lerpf(320.0, 130.0, t / 0.2) * t) * _envelope(t, 0.2))
	streams["guide"] = _render(0.3, func(t: float) -> float:
		var freq := 523.25 if t < 0.15 else 783.99
		return sin(TAU * freq * t) * _envelope(t, 0.3) * 0.8)
	streams["collect"] = _render(0.22, func(t: float) -> float:
		return sin(TAU * lerpf(1150.0, 1900.0, t / 0.22) * t) * _envelope(t, 0.22))
	streams["listen"] = _render(0.4, func(t: float) -> float:
		var freq := 392.0 if t < 0.2 else 493.88
		return sin(TAU * freq * t) * _envelope(t, 0.4) * 0.7)
	streams["prop"] = _render(0.16, func(t: float) -> float:
		return sin(TAU * 175.0 * t) * exp(-t * 26.0))
	streams["push"] = _render(0.32, func(t: float) -> float:
		return sin(TAU * 88.0 * t) * exp(-t * 11.0))
	streams["warning"] = _render(0.36, func(t: float) -> float:
		var gate := 1.0 if fmod(t, 0.18) < 0.1 else 0.0
		return sin(TAU * 220.0 * t) * gate * 0.7)
	streams["checkpoint"] = _render(0.3, func(t: float) -> float:
		return sin(TAU * lerpf(420.0, 190.0, t / 0.3) * t) * _envelope(t, 0.3))
	streams["rescue"] = _render(0.55, func(t: float) -> float:
		var notes := [523.25, 659.25, 783.99, 1046.5]
		var index := mini(3, int(t / 0.13))
		return sin(TAU * notes[index] * t) * _envelope(t, 0.55) * 0.85)
	streams["complete"] = _render(0.9, func(t: float) -> float:
		var notes := [523.25, 659.25, 783.99, 1046.5, 1318.5]
		var index := mini(4, int(t / 0.16))
		return sin(TAU * notes[index] * t) * _envelope(t, 0.9) * 0.85)
	var ambient := _render(4.0, func(t: float) -> float:
		var swell := 0.75 + 0.25 * sin(TAU * 0.25 * t)
		return (sin(TAU * 110.0 * t) + 0.6 * sin(TAU * 164.81 * t) + 0.4 * sin(TAU * 220.0 * t)) * 0.3 * swell)
	ambient.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ambient.loop_begin = 0
	ambient.loop_end = int(4.0 * MIX_RATE)
	streams["ambient"] = ambient

func _envelope(t: float, duration: float) -> float:
	var attack := clampf(t / 0.015, 0.0, 1.0)
	var release := clampf((duration - t) / 0.06, 0.0, 1.0)
	return attack * release

func _render(duration: float, wave: Callable) -> AudioStreamWAV:
	var count := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var sample := clampf(float(wave.call(i / float(MIX_RATE))), -1.0, 1.0)
		var value := int(sample * 32767.0)
		if value < 0:
			value += 65536
		data[i * 2] = value & 0xFF
		data[i * 2 + 1] = (value >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	return stream

extends Node
## Six original short synthesized cues. No recordings, downloads or microphone.
var player: AudioStreamPlayer
var sounds := {}
var cooldown := 0.0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	var pitches := {"eat":330.0,"happy":620.0,"surprise":460.0,"sleep":220.0,"play":740.0,"unlock":880.0}
	for kind in pitches:
		var bytes := PackedByteArray()
		var rate := 22050
		var length := 0.24 if kind == "unlock" else 0.15
		for index in range(int(rate * length)):
			var time := index / float(rate)
			var phase: float = pitches[kind] * (1.0 + time * (1.2 if kind in ["unlock","happy"] else -0.5))
			var envelope := sin(PI * time / length) * exp(-time * 10)
			var sample := int(sin(TAU * phase * time) * envelope * 6500)
			bytes.append(sample & 255)
			bytes.append((sample >> 8) & 255)
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = bytes
		sounds[kind] = stream

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)

func cue(kind: String, pet: RefCounted, important: bool = false) -> bool:
	if pet.muted or pet.volume <= 0 or pet.paused or kind not in sounds:
		return false
	if not important and (cooldown > 0 or pet.focus_left > 0):
		return false
	player.volume_db = linear_to_db(pet.volume)
	player.stream = sounds[kind]
	# The headless dummy backend never drains playback; validate cues without
	# creating an unconsumed audio playback object in simulation tests.
	if DisplayServer.get_name() != "headless":
		player.play()
	cooldown = 2.0
	return true

func _exit_tree() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	sounds.clear()

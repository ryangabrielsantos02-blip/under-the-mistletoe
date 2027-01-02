class_name Synth
extends RefCounted
## Stand-in sounds made from code, so the tick and the scares work before real audio is added.

const RATE: int = 22050


## One second with a short click at the start, looping.
static func tick() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE * 2)
	for i in 300:
		data.encode_s16(i * 2, int(sin(i * 1.3) * 9000.0 * (1.0 - i / 300.0)))
	var stream := _wav(data)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE
	return stream


static func sting() -> AudioStreamWAV:
	var count: int = RATE
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t: float = i / float(RATE)
		var wave: float = signf(sin(TAU * 233.0 * t)) + signf(sin(TAU * 247.0 * t)) + randf_range(-1.0, 1.0)
		data.encode_s16(i * 2, int(wave * 5000.0 * (1.0 - t)))
	return _wav(data)


static func tap() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE)
	for knock: int in [0, 4000]:
		for i in 500:
			data.encode_s16((knock + i) * 2, int(sin(i * 0.5) * 12000.0 * (1.0 - i / 500.0)))
	return _wav(data)


static func knock() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE * 4)
	for start: int in [0, RATE * 2 / 3, RATE * 4 / 3]:
		for i in 3000:
			data.encode_s16((start + i) * 2, int(sin(i * 0.04) * 26000.0 * pow(1.0 - i / 3000.0, 2.0)))
	return _wav(data)


## A sound from a function of time (seconds) that returns -1..1.
static func _make(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count: int = int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(wave.call(i / float(RATE)), -1.0, 1.0) * 32000.0))
	return _wav(data)


static func step() -> AudioStreamWAV:
	return _make(0.09, func(t: float) -> float:
		return (randf_range(-0.3, 0.3) + sin(TAU * 90.0 * t) * 0.5) * exp(-t * 45.0))


static func creak() -> AudioStreamWAV:
	return _make(0.7, func(t: float) -> float:
		return signf(sin(TAU * (180.0 * t + 60.0 * t * t))) * 0.12 * sin(PI * t / 0.7) * (0.6 + 0.4 * sin(TAU * 23.0 * t)))


static func slam() -> AudioStreamWAV:
	return _make(0.5, func(t: float) -> float:
		return (randf_range(-0.6, 0.6) + sin(TAU * 60.0 * t)) * exp(-t * 12.0))


static func rattle() -> AudioStreamWAV:
	return _make(0.35, func(t: float) -> float:
		return randf_range(-0.5, 0.5) * exp(-fmod(t, 0.11) * 60.0))


static func click() -> AudioStreamWAV:
	return _make(0.05, func(t: float) -> float:
		return sin(TAU * 1400.0 * t) * 0.6 * exp(-t * 120.0))


static func clink() -> AudioStreamWAV:
	return _make(0.5, func(t: float) -> float:
		var hit: float = fmod(t, 0.22)
		return (sin(TAU * 2300.0 * hit) + sin(TAU * 3100.0 * hit)) * 0.2 * exp(-hit * 25.0))


static func buzz() -> AudioStreamWAV:
	return _make(0.9, func(t: float) -> float:
		return signf(sin(TAU * 150.0 * t)) * (0.25 if fmod(t, 0.5) < 0.35 else 0.0))


static func drone() -> AudioStreamWAV:
	return _make(4.0, func(t: float) -> float:
		return (sin(TAU * 55.0 * t) + sin(TAU * 58.0 * t)) * 0.25 * sin(PI * t / 4.0))


## Blankets moving: soft hiss in a few uneven swells.
static func rustle() -> AudioStreamWAV:
	var last: Array[float] = [0.0]
	return _make(1.3, func(t: float) -> float:
		var noise: float = randf_range(-1.0, 1.0)
		var hiss: float = noise - last[0]
		last[0] = lerpf(last[0], noise, 0.35)
		return hiss * 0.22 * sin(PI * t / 1.3) * (0.35 + 0.65 * absf(sin(TAU * 2.3 * t))))


## A plastic bag being handled: quick dry crackles.
static func crinkle() -> AudioStreamWAV:
	var level: Array[float] = [0.0]
	return _make(1.1, func(_t: float) -> float:
		if randf() < 0.004:
			level[0] = randf_range(0.2, 0.7)
		level[0] *= 0.993
		return randf_range(-1.0, 1.0) * level[0])


## Four seconds of winter wind that loops without a seam.
static func wind() -> AudioStreamWAV:
	var last: Array[float] = [0.0]
	var stream := _make(4.0, func(t: float) -> float:
		last[0] = lerpf(last[0], randf_range(-1.0, 1.0), 0.04)
		return last[0] * (0.7 + 0.3 * sin(TAU * t / 4.0)))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE * 4
	return stream


static func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

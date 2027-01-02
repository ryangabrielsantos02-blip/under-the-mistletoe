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


static func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

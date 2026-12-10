extends RefCounted
## Sons provisórios gerados por código. tone 0 = ruído.


static func make(duration: float, tone: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var wave := randf_range(-1.0, 1.0) if tone <= 0.0 else sin(TAU * tone * i / rate)
		bytes.encode_s16(i * 2, int(wave * pow(1.0 - float(i) / count, 3.0) * 11000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Sequência curta de notas, para avisos e vitória.
static func melody(notes: Array, length := 0.14) -> AudioStreamWAV:
	var wav := make(0.01, 440.0)
	var bytes := PackedByteArray()
	for note in notes:
		bytes.append_array(make(length, note).data)
	wav.data = bytes
	return wav


## Vento em repetição: ruído suavizado.
static func wind() -> AudioStreamWAV:
	var wav := make(2.0, 0.0)
	var count := wav.data.size() >> 1
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var value := 0.0
	for i in count:
		value = lerpf(value, randf_range(-1.0, 1.0), 0.03)
		bytes.encode_s16(i * 2, int(value * 5000.0))
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav

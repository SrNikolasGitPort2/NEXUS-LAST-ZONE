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


## Tiro em camadas: estalo, corpo grave e eco que some.
static func gunshot(power: float, crack: float, tail: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * (0.1 + tail))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		low = lerpf(low, randf_range(-1.0, 1.0), 0.12)
		var sample := randf_range(-1.0, 1.0) * exp(-t * 90.0) * crack
		sample += sin(TAU * 55.0 * t) * exp(-t * 14.0) * power
		sample += low * exp(-t * 4.0 / maxf(tail, 0.1)) * 1.6
		bytes.encode_s16(i * 2, int(tanh(sample) * 14000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Passo: macio na grama, seco no concreto.
static func step(hard: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.1)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var soft := 0.0
	var previous := 0.0
	for i in count:
		var t := float(i) / rate
		var noise := randf_range(-1.0, 1.0)
		var sample := 0.0
		if hard:
			sample = (noise - previous) * exp(-t * 60.0) * 0.5 + sin(TAU * 140.0 * t) * exp(-t * 40.0) * 0.4
		else:
			soft = lerpf(soft, noise, 0.2)
			sample = soft * exp(-t * 35.0) * 1.2
		previous = noise
		bytes.encode_s16(i * 2, int(sample * 12000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Pio de pássaro distante.
static func chirp() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.25)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var envelope := pow(sin(PI * t / 0.25), 2.0) * (0.55 + 0.45 * sin(TAU * 22.0 * t))
		var sample := sin(TAU * (3400.0 * t + 140.0 * sin(TAU * 14.0 * t))) * envelope
		bytes.encode_s16(i * 2, int(sample * 6000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


## Assinatura sonora da abertura: sopro que sobe, impacto grave e acorde brilhante em 1,1 s.
static func sting() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 3.4)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		var sample := 0.0
		var rise := clampf(t / 1.1, 0.0, 1.0)
		low = lerpf(low, randf_range(-1.0, 1.0), 0.03 + 0.4 * rise * rise)
		if t < 1.1:
			sample += low * rise * rise * 1.4
		else:
			var u := t - 1.1
			sample += sin(TAU * 48.0 * u) * exp(-u * 3.0) * 1.3
			sample += randf_range(-1.0, 1.0) * exp(-u * 30.0) * 0.5
			for f in [523.0, 659.0, 784.0, 1046.0]:
				sample += sin(TAU * f * u) * exp(-u * 1.6) * 0.12 * clampf(u / 0.15, 0.0, 1.0)
		bytes.encode_s16(i * 2, int(tanh(sample) * 14000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav

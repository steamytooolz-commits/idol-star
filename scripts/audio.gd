extends Node
## Tiny procedural audio: all sound effects and the looping stage groove are
## synthesised in code, so the APK ships with no licensed audio.

var sfx_on: bool = true
var music_on: bool = true
var music_volume: float = 0.55
var sfx_volume: float = 0.8
var _sfx_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _cache: Dictionary = {}
var _music_made: bool = false
const RATE := 22050


func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_music_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	add_child(_music_player)
	apply_settings()


func apply_settings() -> void:
	sfx_on = bool(Loc.settings.get("sound", true)) and bool(Loc.settings.get("sfx", true))
	music_on = bool(Loc.settings.get("sound", true)) and bool(Loc.settings.get("music", true))
	music_volume = clampf(float(Loc.settings.get("music_volume", 0.55)), 0.0, 1.0)
	sfx_volume = clampf(float(Loc.settings.get("sfx_volume", 0.8)), 0.0, 1.0)
	_music_player.volume_db = linear_to_db(maxf(0.0001, music_volume * 0.35))
	_sfx_player.volume_db = linear_to_db(maxf(0.0001, sfx_volume * 0.55))
	if music_on:
		_ensure_music()
		if not _music_player.playing:
			_music_player.play()
	elif _music_player.playing:
		_music_player.stop()


func play_sfx(name: String) -> void:
	if not sfx_on:
		return
	if not _cache.has(name):
		_cache[name] = _make_sfx(name)
	_sfx_player.stream = _cache[name]
	_sfx_player.play()


func _ensure_music() -> void:
	if _music_made:
		return
	_music_made = true
	_music_player.stream = _make_music()


func _wav_from(samples: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = samples
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size() / 2
	return wav


func _tone_bytes(f0: float, f1: float, dur: float, wave: String, vol: float) -> PackedByteArray:
	var n := int(dur * RATE)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var f := lerpf(f0, f1, t)
		phase += TAU * f / float(RATE)
		var s := sin(phase)
		if wave == "square":
			s = 1.0 if s >= 0.0 else -1.0
		elif wave == "tri":
			s = 2.0 / PI * asin(sin(phase))
		elif wave == "saw":
			s = fmod(phase / PI, 2.0) - 1.0
		var env := minf(1.0, t * 30.0) * minf(1.0, (1.0 - t) * 12.0)
		var val := int(clampf(s * env * vol, -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, val)
	return bytes


func _make_sfx(name: String) -> AudioStreamWAV:
	var b := PackedByteArray()
	match name:
		"tap":
			b = _tone_bytes(700.0, 820.0, 0.05, "sine", 0.5)
		"perfect":
			b = _tone_bytes(880.0, 1320.0, 0.13, "sine", 0.6)
		"good":
			b = _tone_bytes(660.0, 880.0, 0.10, "tri", 0.5)
		"miss":
			b = _tone_bytes(240.0, 130.0, 0.18, "saw", 0.35)
		"click":
			b = _tone_bytes(440.0, 440.0, 0.035, "sine", 0.4)
		"success":
			b = _tone_bytes(523.25, 1046.5, 0.36, "tri", 0.55)
		"fail":
			b = _tone_bytes(330.0, 150.0, 0.42, "saw", 0.35)
		"cash":
			b = _tone_bytes(1100.0, 1700.0, 0.16, "sine", 0.5)
		"vote":
			b = _tone_bytes(600.0, 900.0, 0.2, "tri", 0.5)
		_:
			b = _tone_bytes(500.0, 600.0, 0.08, "sine", 0.4)
	return _wav_from(b, false)


func _add_note(buf: PackedFloat32Array, start_s: float, dur_s: float, freq: float, wave: String, vol: float) -> void:
	var start := int(start_s * RATE)
	var n := int(dur_s * RATE)
	for i in range(n):
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / float(n)
		var phase := TAU * freq * float(i) / float(RATE)
		var s := sin(phase)
		if wave == "saw":
			s = 0.6 * (fmod(phase / PI, 2.0) - 1.0)
		elif wave == "tri":
			s = 0.7 * (2.0 / PI * asin(sin(phase)))
		var env := minf(1.0, t * 25.0) * minf(1.0, (1.0 - t) * 5.0)
		buf[idx] += s * env * vol


func _make_music() -> AudioStreamWAV:
	# A four-bar stage-pop groove in A minor at 100 bpm: kick, shaker, bass and arp.
	var bars := 4
	var beat_s := 0.6
	var total_s := beat_s * 4.0 * float(bars)
	var n := int(total_s * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	buf.fill(0.0)
	var chords := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]]
	for bar in range(bars):
		var chord: Array = chords[bar % chords.size()]
		var t0 := float(bar) * beat_s * 4.0
		# bass
		_add_note(buf, t0, beat_s * 0.9, chord[0] * 0.5, "tri", 0.34)
		_add_note(buf, t0 + beat_s * 2.0, beat_s * 0.9, chord[0] * 0.5, "tri", 0.30)
		_add_note(buf, t0 + beat_s * 3.5, beat_s * 0.45, chord[0] * 0.5 * 1.5, "tri", 0.22)
		for step in range(8):
			var st := t0 + float(step) * beat_s * 0.5
			_add_note(buf, st, beat_s * 0.45, chord[step % 3] * (2.0 if step % 4 == 2 else 1.0), "sine", 0.15)
			# kick on 1 and 3, soft thump
			if step == 0 or step == 4:
				_add_note(buf, st, 0.16, 55.0, "tri", 0.6)
			if step % 2 == 1:
				_add_note(buf, st, 0.04, 6000.0, "sine", 0.04)
	# convert float mix to 16-bit PCM
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 28000.0))
	return _wav_from(bytes, true)

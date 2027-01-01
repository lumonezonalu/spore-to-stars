class_name SoundSynth
extends Node

## Spore to Stars 程序化卡通音效合成器与触觉反馈模块
## 纯 GDScript 预生成 16-bit PCM 22050Hz AudioStreamWAV（零外部音频资产依赖）。
## Headless 安全：headless 模式下跳过播放与振动；_exit_tree() 彻底释放全部流与播放器引用。

const MIX_RATE := 22050
const POOL_SIZE := 6

var _muted: bool = false
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_cursor: int = 0
var _initialized: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_initialized()


func _exit_tree() -> void:
	for player in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_players.clear()
	_streams.clear()
	_initialized = false


func set_muted(muted: bool) -> void:
	_muted = muted
	if _muted:
		for player in _players:
			if is_instance_valid(player):
				player.stop()


func is_muted() -> bool:
	return _muted


# ==============================================================================
# PRD Section 6.2 标准音效触发接口 + 扩展宇宙反馈音效
# ==============================================================================

func play_button() -> void:
	_play_stream("button", 0.04, -5.0)
	_vibrate(10)


func play_error() -> void:
	_play_stream("error", 0.03, -6.0)
	_vibrate(18)


func play_pickup() -> void:
	_play_stream("pickup", 0.08, -4.0)


func play_dna_chime() -> void:
	_play_stream("dna_chime", 0.05, -4.0)
	_vibrate(14)


func play_pulse() -> void:
	_play_stream("pulse", 0.05, -2.0)
	_vibrate(24)


func play_hit() -> void:
	_play_stream("hit", 0.09, -3.5)
	_vibrate(18)


func play_meteor_smash() -> void:
	_play_stream("meteor_smash", 0.08, -3.0)
	_vibrate(26)


func play_build() -> void:
	_play_stream("build", 0.04, -3.5)
	_vibrate(18)


func play_evolve() -> void:
	_play_stream("evolve", 0.02, -1.5)
	_vibrate(38)


func play_stage_zoom() -> void:
	_play_stream("stage_zoom", 0.01, -1.5)
	_vibrate(45)


func play_boss_laser() -> void:
	_play_stream("boss_laser", 0.05, -3.0)


func play_boss_hit() -> void:
	_play_stream("boss_hit", 0.06, -2.5)
	_vibrate(22)


func play_victory() -> void:
	_play_stream("victory", 0.0, -1.0)
	_vibrate(55)


func play_defeat() -> void:
	_play_stream("defeat", 0.0, -2.0)
	_vibrate(40)


func play_sonar() -> void:
	_play_stream("sonar", 0.03, -2.5)
	_vibrate(16)


func play_dash() -> void:
	_play_stream("dash", 0.05, -3.0)
	_vibrate(14)


func play_mutate() -> void:
	_play_stream("mutate", 0.02, -1.5)
	_vibrate(32)


## 通用按名路由（便于 GameManager 直接转发 StageController.sfx_event）
func play_by_name(sfx_name: String) -> void:
	match sfx_name:
		"button":
			play_button()
		"error":
			play_error()
		"pickup":
			play_pickup()
		"dna_chime":
			play_dna_chime()
		"pulse":
			play_pulse()
		"hit":
			play_hit()
		"meteor_smash":
			play_meteor_smash()
		"build":
			play_build()
		"evolve":
			play_evolve()
		"stage_zoom":
			play_stage_zoom()
		"boss_laser":
			play_boss_laser()
		"boss_hit":
			play_boss_hit()
		"victory":
			play_victory()
		"defeat":
			play_defeat()
		"sonar":
			play_sonar()
		"dash":
			play_dash()
		"mutate":
			play_mutate()
		_:
			play_button()


# ==============================================================================
# 内部播放器池、Headless 安全与触觉封装
# ==============================================================================

func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_all_streams()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)


func _play_stream(key: String, pitch_jitter: float = 0.04, volume_db: float = -3.0) -> void:
	if _muted or DisplayServer.get_name() == "headless":
		return
	_ensure_initialized()
	if not _streams.has(key) or _players.is_empty():
		return

	var player: AudioStreamPlayer = _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _players.size()
	if not is_instance_valid(player):
		return

	player.stop()
	player.stream = _streams[key] as AudioStreamWAV
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()


func _vibrate(duration_ms: int) -> void:
	if _muted or DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("ios") or OS.has_feature("android") or OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


# ==============================================================================
# 16-bit PCM 22050Hz 波形合成引擎
# ==============================================================================

func _build_all_streams() -> void:
	_streams["button"] = _synth_chirp(0.065, 520.0, 860.0, 0.42, "sine")
	_streams["error"] = _synth_notes([220.0, 165.0], 0.085, 0.40, "square")
	_streams["pickup"] = _synth_bubble_pop(0.11, 360.0, 980.0, 0.45)
	_streams["dna_chime"] = _synth_notes([587.33, 880.0, 1174.66], 0.075, 0.42, "triangle")
	_streams["pulse"] = _synth_pulse_wave(0.24)
	_streams["hit"] = _synth_impact(0.12, 185.0, 58.0, 0.45)
	_streams["meteor_smash"] = _synth_impact(0.22, 140.0, 38.0, 0.65)
	_streams["build"] = _synth_notes([440.0, 659.25, 880.0], 0.065, 0.42, "triangle")
	_streams["evolve"] = _synth_notes([523.25, 659.25, 783.99, 1046.50, 1318.51], 0.085, 0.48, "sine")
	_streams["stage_zoom"] = _synth_zoom_whoosh(0.55)
	_streams["boss_laser"] = _synth_laser_zap(0.24)
	_streams["boss_hit"] = _synth_impact(0.16, 260.0, 72.0, 0.50)
	_streams["victory"] = _synth_notes([523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98], 0.095, 0.50, "triangle")
	_streams["defeat"] = _synth_notes([392.0, 349.23, 311.13, 233.08], 0.12, 0.44, "triangle")
	_streams["sonar"] = _synth_sonar_ping(0.42)
	_streams["dash"] = _synth_hydro_dash(0.24)
	_streams["mutate"] = _synth_mutate_chord(0.48)


func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = samples
	return wav


func _osc(phase: float, wave_type: String) -> float:
	match wave_type:
		"square":
			return 0.7 if sin(phase) >= 0.0 else -0.7
		"triangle":
			var t := fposmod(phase / TAU, 1.0)
			return 4.0 * absf(t - 0.5) - 1.0
		_:
			return sin(phase)


func _synth_chirp(
	duration: float,
	f_start: float,
	f_end: float,
	amp: float,
	wave_type: String
) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var env := sin(PI * t)
		var sample := clampf(_osc(phase, wave_type) * env * amp, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(sample * 32767.0)))
	return _make_wav(data)


func _synth_bubble_pop(
	duration: float,
	f_start: float,
	f_end: float,
	amp: float
) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var curve := t * t
		var freq := lerpf(f_start, f_end, curve)
		phase += TAU * freq / float(MIX_RATE)
		var env := pow(1.0 - t, 0.7) * minf(1.0, t * 18.0)
		var sample := (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * env * amp
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


func _synth_notes(
	freqs: Array,
	note_dur: float,
	amp: float,
	wave_type: String
) -> AudioStreamWAV:
	var per_note := maxi(1, int(note_dur * float(MIX_RATE)))
	var total := per_note * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var idx := 0
	for f_val in freqs:
		var freq := float(f_val)
		var phase := 0.0
		for i in range(per_note):
			var t := float(i) / float(per_note)
			phase += TAU * freq / float(MIX_RATE)
			var attack := minf(1.0, t * 14.0)
			var decay := pow(1.0 - t, 1.2)
			var harmonic := sin(phase * 2.0) * 0.22
			var sample := (_osc(phase, wave_type) * 0.78 + harmonic) * attack * decay * amp
			data.encode_s16(idx * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
			idx += 1
	return _make_wav(data)


func _synth_pulse_wave(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_a := 0.0
	var phase_b := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(420.0, 110.0, pow(t, 0.75))
		var shimmer := lerpf(840.0, 260.0, t)
		phase_a += TAU * freq / float(MIX_RATE)
		phase_b += TAU * shimmer / float(MIX_RATE)
		var env := minf(1.0, t * 22.0) * pow(1.0 - t, 1.15)
		var sample := (sin(phase_a) * 0.72 + sin(phase_b) * 0.28) * env * 0.56
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


func _synth_impact(
	duration: float,
	f_start: float,
	f_end: float,
	noise_mix: float
) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f_start * 100.0) + count
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f_start, f_end, pow(t, 0.5))
		phase += TAU * freq / float(MIX_RATE)
		var env := pow(1.0 - t, 1.7)
		var tone := sin(phase)
		var noise := rng.randf_range(-1.0, 1.0) * pow(1.0 - t, 2.2)
		var sample := (tone * (1.0 - noise_mix * 0.5) + noise * noise_mix) * env * 0.58
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


func _synth_zoom_whoosh(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_sub := 0.0
	var phase_air := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 48291
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var bell := sin(PI * t)
		var sub_f := lerpf(95.0, 310.0, t * t)
		var air_f := lerpf(280.0, 960.0, t)
		phase_sub += TAU * sub_f / float(MIX_RATE)
		phase_air += TAU * air_f / float(MIX_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.14 + 0.25 * bell)
		var sample := (sin(phase_sub) * 0.48 + sin(phase_air) * 0.24 + lp * 0.35) * bell * 0.55
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


func _synth_laser_zap(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var mod_phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var base_f := lerpf(780.0, 180.0, pow(t, 0.8))
		mod_phase += TAU * 48.0 / float(MIX_RATE)
		var freq := base_f + sin(mod_phase) * 95.0
		phase += TAU * maxf(60.0, freq) / float(MIX_RATE)
		var env := minf(1.0, t * 25.0) * pow(1.0 - t, 1.1)
		var sample := (_osc(phase, "square") * 0.5 + sin(phase) * 0.5) * env * 0.46
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


## 清脆水下双声呐叮咚（双音高晶体泛音 + 柔和深海回响）
func _synth_sonar_ping(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_a := 0.0
	var phase_b := 0.0
	var second_ping_t := 0.34
	for i in range(count):
		var t := float(i) / float(count)
		# 第一声清脆声呐 1244.5Hz (Eb6)
		phase_a += TAU * 1244.51 / float(MIX_RATE)
		var env_a := minf(1.0, t * 55.0) * exp(-t * 8.5)
		var ping_a := (sin(phase_a) * 0.78 + sin(phase_a * 2.0) * 0.16 + sin(phase_a * 3.0) * 0.06) * env_a

		# 第二声高八度回应声呐 1661.2Hz (Ab6)
		var ping_b := 0.0
		if t >= second_ping_t:
			var tb := (t - second_ping_t) / (1.0 - second_ping_t)
			phase_b += TAU * 1661.22 / float(MIX_RATE)
			var env_b := minf(1.0, tb * 48.0) * exp(-tb * 6.5)
			ping_b = (sin(phase_b) * 0.76 + sin(phase_b * 2.0) * 0.18 + sin(phase_b * 3.0) * 0.06) * env_b

		var sample := (ping_a * 0.56 + ping_b * 0.52) * 0.58
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


## 涡流推进水流喷射呼啸音（低通水流噪声 + 流体压强滑音）
func _synth_hydro_dash(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_jet := 0.0
	var phase_bub := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 91337
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var attack := minf(1.0, t * 24.0)
		var decay := pow(1.0 - t, 1.35)
		var env := attack * decay
		var jet_f := lerpf(160.0, 520.0, sin(PI * t * 0.75))
		var bub_f := lerpf(420.0, 180.0, t)
		phase_jet += TAU * jet_f / float(MIX_RATE)
		phase_bub += TAU * bub_f / float(MIX_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.18 + 0.30 * env)
		var sample := (lp * 0.52 + sin(phase_jet) * 0.32 + sin(phase_bub) * 0.16) * env * 0.60
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)


## 基因突变科幻生物闪耀上升和弦（多层微失谐和弦 + 高频光晕扫频）
func _synth_mutate_chord(duration: float) -> AudioStreamWAV:
	var count := maxi(1, int(duration * float(MIX_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	var p_shim := 0.0
	var p_lfo := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var rise := pow(t, 0.85)
		p_lfo += TAU * 14.0 / float(MIX_RATE)
		var vib := 1.0 + sin(p_lfo) * 0.015
		var f1 := lerpf(329.63, 523.25, rise) * vib
		var f2 := lerpf(415.30, 659.25, rise) * vib
		var f3 := lerpf(493.88, 783.99, rise) * vib
		var f_shim := lerpf(659.25, 1567.98, t * t)
		p1 += TAU * f1 / float(MIX_RATE)
		p2 += TAU * f2 / float(MIX_RATE)
		p3 += TAU * f3 / float(MIX_RATE)
		p_shim += TAU * f_shim / float(MIX_RATE)
		var env := minf(1.0, t * 18.0) * pow(1.0 - t, 0.85)
		var chord := (_osc(p1, "triangle") * 0.34 + sin(p2) * 0.30 + sin(p3) * 0.24 + sin(p_shim) * 0.22)
		var sample := chord * env * 0.52
		data.encode_s16(i * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))
	return _make_wav(data)

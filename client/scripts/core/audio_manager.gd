extends Node

## Minimalist dark-metallic procedural audio engine (zero copyrighted external files).
## Generates crisp AudioStreamWAV cues in memory with separate Master, Music, SFX, and UI gains.

const SAMPLE_RATE: int = 22050

var _streams: Dictionary = {}
var _sfx_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer


func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_ui_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	add_child(_ui_player)
	_build_procedural_cues()


func _build_procedural_cues() -> void:
	_streams["ui_click"] = _synth_tone(640.0, 520.0, 0.045, 0.25)
	_streams["ui_hover"] = _synth_tone(480.0, 510.0, 0.025, 0.10)
	_streams["piece_select"] = _synth_tone(420.0, 620.0, 0.075, 0.28)
	_streams["piece_move"] = _synth_tone(240.0, 310.0, 0.11, 0.30)
	_streams["piece_deploy"] = _synth_tone(320.0, 440.0, 0.12, 0.28)
	_streams["piece_capture"] = _synth_chord([185.0, 277.0, 370.0], 0.24, 0.34)
	_streams["essence_gain"] = _synth_tone(587.0, 880.0, 0.14, 0.24)
	_streams["seal_activate"] = _synth_chord([293.66, 440.0, 587.33], 0.32, 0.30)
	_streams["match_start"] = _synth_chord([220.0, 329.63, 440.0], 0.36, 0.28)
	_streams["victory"] = _synth_chord([261.63, 329.63, 392.0, 523.25], 0.65, 0.32)
	_streams["defeat"] = _synth_chord([220.0, 207.65, 164.81], 0.55, 0.30)
	_streams["error"] = _synth_tone(180.0, 140.0, 0.10, 0.22)


func play_ui(cue_name: String) -> void:
	_play(_ui_player, cue_name, true)


func play_sfx(cue_name: String) -> void:
	_play(_sfx_player, cue_name, false)


func _play(player: AudioStreamPlayer, cue_name: String, is_ui: bool) -> void:
	if SettingsManager != null and SettingsManager.muted:
		return
	if not _streams.has(cue_name):
		return
	var master_g: float = SettingsManager.master_volume if SettingsManager != null else 0.85
	var channel_g: float = (SettingsManager.ui_volume if is_ui else SettingsManager.sfx_volume) if SettingsManager != null else 0.8
	var gain: float = clampf(master_g * channel_g, 0.0001, 1.0)
	player.volume_db = linear_to_db(gain)
	player.stream = _streams[cue_name]
	player.play()


func _synth_tone(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var sample_count: int = int(float(SAMPLE_RATE) * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase: float = 0.0
	for i: int in range(sample_count):
		var t: float = float(i) / float(maxi(1, sample_count))
		var freq: float = lerpf(freq_start, freq_end, t)
		var env: float = sin(minf(1.0, t * 12.0) * PI * 0.5) * pow(1.0 - t, 1.8)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample_f: float = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * amp * env
		var s16: int = clampi(int(sample_f * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_chord(freqs: Array[float], duration: float, amp: float) -> AudioStreamWAV:
	var sample_count: int = int(float(SAMPLE_RATE) * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var n: float = float(maxi(1, freqs.size()))
	for i: int in range(sample_count):
		var t: float = float(i) / float(maxi(1, sample_count))
		var env: float = sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.6)
		var sum_s: float = 0.0
		var sec: float = float(i) / float(SAMPLE_RATE)
		for f: float in freqs:
			sum_s += sin(TAU * f * sec)
		var sample_f: float = (sum_s / n) * amp * env
		var s16: int = clampi(int(sample_f * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

extends Node

var _streams: Dictionary = {}
var _players: Array = []
var _player_idx: int = 0

const SOUND_SPECS: Dictionary = {
	"sword": {"dur": 0.17, "layers": [
		{"f0": 480, "f1": 160, "vol": 0.20, "noise": 0.72, "decay": 1.6, "len": 0.55},
		{"f0": 1820, "f1": 940, "vol": 0.14, "noise": 0.12, "decay": 2.4, "delay": 0.18, "len": 0.75},
	]},
	"arrow": {"dur": 0.13, "layers": [
		{"f0": 260, "f1": 140, "vol": 0.18, "noise": 0.10, "decay": 2.2, "len": 0.65},
		{"f0": 1350, "f1": 620, "vol": 0.12, "noise": 0.55, "decay": 2.0, "len": 0.45},
	]},
	"magic": {"dur": 0.28, "layers": [
		{"f0": 330, "f1": 660, "vol": 0.16, "decay": 1.4},
		{"f0": 495, "f1": 990, "vol": 0.14, "decay": 1.5, "delay": 0.08},
		{"f0": 880, "f1": 440, "vol": 0.10, "noise": 0.25, "decay": 1.8, "delay": 0.15},
	]},
	"giant": {"dur": 0.34, "layers": [
		{"f0": 118, "f1": 34, "vol": 0.42, "decay": 1.5},
		{"f0": 220, "f1": 70, "vol": 0.24, "noise": 0.65, "decay": 2.0, "len": 0.70},
	]},
	"mine": {"dur": 0.10, "layers": [
		{"f0": 2100, "f1": 1320, "vol": 0.14, "noise": 0.28, "decay": 3.0, "len": 0.8},
		{"f0": 920, "f1": 410, "vol": 0.12, "noise": 0.50, "decay": 2.8, "len": 0.5},
	]},
	"coin": {"dur": 0.24, "layers": [
		{"f0": 1046, "f1": 1080, "vol": 0.16, "decay": 2.0, "len": 0.55},
		{"f0": 1568, "f1": 1620, "vol": 0.18, "decay": 1.6, "delay": 0.28, "len": 0.72},
	]},
	"drum": {"dur": 0.24, "layers": [
		{"f0": 150, "f1": 62, "vol": 0.36, "decay": 1.6},
		{"f0": 280, "f1": 110, "vol": 0.15, "noise": 0.40, "decay": 2.4, "len": 0.4},
	]},
	"horn": {"dur": 0.28, "layers": [
		{"f0": 294, "f1": 440, "vol": 0.16, "decay": 1.2},
		{"f0": 440, "f1": 587, "vol": 0.12, "decay": 1.3, "delay": 0.15},
	]},
	"win": {"dur": 0.65, "layers": [
		{"f0": 392, "f1": 523, "vol": 0.20, "decay": 1.1, "len": 0.45},
		{"f0": 523, "f1": 659, "vol": 0.20, "decay": 1.1, "delay": 0.28, "len": 0.45},
		{"f0": 659, "f1": 784, "vol": 0.24, "decay": 0.9, "delay": 0.55, "len": 0.45},
	]},
	"lose": {"dur": 0.62, "layers": [
		{"f0": 311, "f1": 233, "vol": 0.22, "decay": 1.2, "len": 0.55},
		{"f0": 233, "f1": 130, "vol": 0.24, "decay": 1.0, "delay": 0.38, "len": 0.62},
	]},
}

func _ready() -> void:
	for i in range(6):
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func _make_layered(layers: Array, dur: float) -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * dur)
	var data = PackedByteArray()
	data.resize(count * 2)
	var phases: Array = []
	for _l in layers:
		phases.append(0.0)
	for i in range(count):
		var t: float = float(i) / float(max(1, count - 1))
		var mixed: float = 0.0
		for li in range(layers.size()):
			var L: Dictionary = layers[li]
			var delay: float = float(L.get("delay", 0.0))
			if t < delay:
				continue
			var lt: float = clampf((t - delay) / maxf(0.01, float(L.get("len", 1.0 - delay))), 0.0, 1.0)
			if lt >= 1.0:
				continue
			var f: float = lerpf(float(L["f0"]), float(L["f1"]), lt)
			phases[li] += TAU * f / float(rate)
			var env: float = pow(1.0 - lt, float(L.get("decay", 1.8)))
			if lt < 0.04:
				env *= (lt / 0.04)
			var s: float = sin(phases[li])
			var nm: float = float(L.get("noise", 0.0))
			if nm > 0.0:
				s = lerpf(s, randf_range(-1.0, 1.0), nm)
			mixed += s * env * float(L.get("vol", 0.25))
		var sample: int = clampi(int(mixed * 32767.0), -32768, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _get_stream(sound_name: String) -> AudioStreamWAV:
	if _streams.has(sound_name):
		return _streams[sound_name]
	if not SOUND_SPECS.has(sound_name):
		return null
	var spec: Dictionary = SOUND_SPECS[sound_name]
	var wav: AudioStreamWAV = _make_layered(spec["layers"], float(spec["dur"]))
	_streams[sound_name] = wav
	return wav

func play(sound_name: String, volume_db: float = 0.0) -> void:
	if _players.size() == 0:
		return
	var stream: AudioStreamWAV = _get_stream(sound_name)
	if not stream:
		return
	var p: AudioStreamPlayer = _players[_player_idx % _players.size()]
	_player_idx += 1
	p.stream = stream
	p.volume_db = volume_db
	p.play()

func play_at(sound_name: String, world_x: float, cam_x: float, view_w: float = 1152.0) -> void:
	var half_w: float = view_w * 0.5
	var dist: float = absf(world_x - cam_x)
	if dist > half_w + 180.0:
		return
	var norm: float = clampf(dist / (half_w + 180.0), 0.0, 1.0)
	var db: float = lerpf(0.0, -24.0, norm * norm)
	play(sound_name, db)

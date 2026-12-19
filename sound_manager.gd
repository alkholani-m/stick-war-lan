extends Node

var _streams: Dictionary = {}
var _players: Array = []
var _player_idx: int = 0

func _ready() -> void:
	for i in range(10):
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_sounds()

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

func _build_sounds() -> void:
	# Sword: fast air whoosh + sharp metallic ring
	_streams["sword"] = _make_layered([
		{"f0": 480, "f1": 160, "vol": 0.20, "noise": 0.72, "decay": 1.6, "len": 0.55},
		{"f0": 1820, "f1": 940, "vol": 0.14, "noise": 0.12, "decay": 2.4, "delay": 0.18, "len": 0.75},
	], 0.17)
	# Arrow: bowstring twang + high snap
	_streams["arrow"] = _make_layered([
		{"f0": 260, "f1": 140, "vol": 0.18, "noise": 0.10, "decay": 2.2, "len": 0.65},
		{"f0": 1350, "f1": 620, "vol": 0.12, "noise": 0.55, "decay": 2.0, "len": 0.45},
	], 0.13)
	# Magic: shimmering harmonic chord swell
	_streams["magic"] = _make_layered([
		{"f0": 330, "f1": 660, "vol": 0.16, "decay": 1.4},
		{"f0": 495, "f1": 990, "vol": 0.14, "decay": 1.5, "delay": 0.08},
		{"f0": 880, "f1": 440, "vol": 0.10, "noise": 0.25, "decay": 1.8, "delay": 0.15},
	], 0.28)
	# Giant slam: deep sub-bass impact + debris rumble
	_streams["giant"] = _make_layered([
		{"f0": 118, "f1": 34, "vol": 0.42, "decay": 1.5},
		{"f0": 220, "f1": 70, "vol": 0.24, "noise": 0.65, "decay": 2.0, "len": 0.70},
	], 0.34)
	# Pickaxe strike on gold rock
	_streams["mine"] = _make_layered([
		{"f0": 2100, "f1": 1320, "vol": 0.14, "noise": 0.28, "decay": 3.0, "len": 0.8},
		{"f0": 920, "f1": 410, "vol": 0.12, "noise": 0.50, "decay": 2.8, "len": 0.5},
	], 0.10)
	# Coin delivery: crisp double gold chime
	_streams["coin"] = _make_layered([
		{"f0": 1046, "f1": 1080, "vol": 0.16, "decay": 2.0, "len": 0.55},
		{"f0": 1568, "f1": 1620, "vol": 0.18, "decay": 1.6, "delay": 0.28, "len": 0.72},
	], 0.24)
	# War drum for army commands
	_streams["drum"] = _make_layered([
		{"f0": 150, "f1": 62, "vol": 0.36, "decay": 1.6},
		{"f0": 280, "f1": 110, "vol": 0.15, "noise": 0.40, "decay": 2.4, "len": 0.4},
	], 0.24)
	# Brass horn for training/selection
	_streams["horn"] = _make_layered([
		{"f0": 294, "f1": 440, "vol": 0.16, "decay": 1.2},
		{"f0": 440, "f1": 587, "vol": 0.12, "decay": 1.3, "delay": 0.15},
	], 0.28)
	_streams["win"] = _make_layered([
		{"f0": 392, "f1": 523, "vol": 0.20, "decay": 1.1, "len": 0.45},
		{"f0": 523, "f1": 659, "vol": 0.20, "decay": 1.1, "delay": 0.28, "len": 0.45},
		{"f0": 659, "f1": 784, "vol": 0.24, "decay": 0.9, "delay": 0.55, "len": 0.45},
	], 0.65)
	_streams["lose"] = _make_layered([
		{"f0": 311, "f1": 233, "vol": 0.22, "decay": 1.2, "len": 0.55},
		{"f0": 233, "f1": 130, "vol": 0.24, "decay": 1.0, "delay": 0.38, "len": 0.62},
	], 0.62)

func play(sound_name: String, volume_db: float = 0.0) -> void:
	if not _streams.has(sound_name) or _players.size() == 0:
		return
	var p: AudioStreamPlayer = _players[_player_idx % _players.size()]
	_player_idx += 1
	p.stream = _streams[sound_name]
	p.volume_db = volume_db
	p.play()

# Camera-based spatial audio: players ONLY hear events inside/near their screen view!
func play_at(sound_name: String, world_x: float, cam_x: float, view_w: float = 1152.0) -> void:
	var half_w: float = view_w * 0.5
	var dist: float = absf(world_x - cam_x)
	if dist > half_w + 180.0:
		return # Completely silent when looking away at another area
	var norm: float = clampf(dist / (half_w + 180.0), 0.0, 1.0)
	var db: float = lerpf(0.0, -24.0, norm * norm)
	play(sound_name, db)

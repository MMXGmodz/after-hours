class_name Sfx
extends RefCounted
## Procedural sound effects (no audio assets needed). Generates short PCM
## blips once and caches them.

static var _cache: Dictionary = {}

static func _make(freqs: Array, dur: float, kind: String = "sine", vol: float = 0.35) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var tt := float(i) / rate
		var seg := mini(int(tt / dur * freqs.size()), freqs.size() - 1)
		var f: float = freqs[seg]
		var env := (1.0 - float(i) / n)
		env = env * env
		var v := 0.0
		match kind:
			"square":
				v = 1.0 if sin(TAU * f * tt) > 0.0 else -1.0
			"noise":
				v = randf_range(-1.0, 1.0)
			_:
				v = sin(TAU * f * tt)
		var s := int(clampf(v * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

static func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		match name:
			"click": _cache[name] = _make([880.0], 0.05, "sine", 0.25)
			"buy": _cache[name] = _make([660.0, 990.0], 0.18, "square", 0.15)
			"cash": _cache[name] = _make([784.0, 1047.0, 1319.0], 0.35, "square", 0.15)
			"error": _cache[name] = _make([220.0, 160.0], 0.25, "square", 0.15)
			"msg": _cache[name] = _make([1200.0, 1600.0], 0.16, "sine", 0.3)
			"done": _cache[name] = _make([523.0, 659.0, 784.0], 0.4, "sine", 0.3)
			"stir": _cache[name] = _make([300.0], 0.12, "noise", 0.2)
			"step": _cache[name] = _make([90.0], 0.06, "noise", 0.12)
			"door": _cache[name] = _make([140.0, 90.0], 0.14, "noise", 0.22)
			"siren": _cache[name] = _make([620.0, 830.0, 620.0, 830.0], 1.6, "sine", 0.12)
			"whoosh": _cache[name] = _make([200.0], 0.16, "noise", 0.1)
			"hit": _cache[name] = _make([170.0, 95.0, 60.0], 0.17, "square", 0.3)
			"shot": _cache[name] = _make([120.0], 0.26, "noise", 0.55)
			"shot_quiet": _cache[name] = _make([300.0], 0.08, "noise", 0.2)
			"glass": _cache[name] = _make([2900.0, 3700.0, 2300.0, 4100.0], 0.3, "sine", 0.25)
			"honk": _cache[name] = _make([392.0, 392.0], 0.32, "square", 0.12)
			"boom": _cache[name] = _rumble(0.9)
			"gulp": _cache[name] = _make([150.0, 220.0, 140.0, 210.0], 0.4, "sine", 0.35)
			"crunch": _cache[name] = _make([260.0], 0.16, "noise", 0.3)
			"lighter": _cache[name] = _make([500.0], 0.1, "noise", 0.3)
			"puff": _cache[name] = _make([200.0], 0.7, "noise", 0.12)
			"spray": _cache[name] = _make([900.0], 0.6, "noise", 0.18)
			"toot": _cache[name] = _make([92.0, 78.0, 86.0, 62.0], 0.55, "square", 0.22)
			"bubble": _cache[name] = _make([190.0, 260.0, 170.0, 290.0, 200.0, 250.0], 0.45, "sine", 0.2)
			"cough": _cache[name] = _make([170.0, 120.0], 0.22, "noise", 0.4)
			"pluck": _cache[name] = _make([523.0], 0.4, "sine", 0.22)
			"thunder": _cache[name] = _rumble(2.6)
			_: _cache[name] = _make([440.0], 0.1)
	return _cache[name]

## Low filtered noise that rolls and fades: thunder.
static func _rumble(dur: float) -> AudioStreamWAV:
	var w := _make([60.0], dur, "noise", 0.0)
	var n := w.data.size() / 2
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	for i in n:
		var t := float(i) / 22050.0
		y += (randf_range(-1.0, 1.0) - y) * 0.035
		var env := minf(1.0, t * 14.0) * exp(-t * 1.5) * (0.7 + 0.3 * sin(t * 17.0))
		data.encode_s16(i * 2, int(clampf(y * env * 5.0, -1.0, 1.0) * 26000.0))
	w.data = data
	return w

## Seamless background loops: "rain" (soft noise) and "crickets".
static func loop(name: String) -> AudioStreamWAV:
	var key := "loop_" + name
	if _cache.has(key):
		return _cache[key]
	var rate := 22050
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	var y := 0.0
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		if name == "rain":
			y += (randf_range(-1.0, 1.0) - y) * 0.45
			v = y * 0.55
		else:
			var chirp := fposmod(t, 0.5)
			v = sin(TAU * 4200.0 * t) * (0.5 + 0.5 * sin(TAU * 55.0 * t)) * (sin(chirp / 0.22 * PI) if chirp < 0.22 else 0.0) * 0.5
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_cache[key] = w
	return w

## Same, but heard from where it happens.
static func play_at(parent: Node3D, name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(name)
	p.pitch_scale = pitch
	p.volume_db = db
	p.unit_size = 6.0
	p.max_distance = 45.0
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

static func play(parent: Node, name: String, pitch: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream(name)
	p.pitch_scale = pitch
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

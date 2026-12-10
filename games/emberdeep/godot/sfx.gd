extends Node
## Claude, 2026-12-10: the game's sounds, made here from sines and noise - no sound files, nothing to license.
## Each sound is built once at start (a short 16-bit mono wave) and played through a small pool of players, so
## several can ring at once. combat.gd asks for them by name (combat.snd); F2 turns sound off and on (play.gd).
##   swing, hit, crit, hurt, kill, coin, pickup, level, cast, boom, parry, dash, potion, menu, gong, warn
## The music is made the same way, in music.gd.

const RATE := 22050
const POOL := 10

var on := true
var volume := 0.55
var _bank := {}
var _players: Array = []
var _next := 0
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()


func play(name: String, pitch := 1.0, db := 0.0) -> void:
	if not on or not _bank.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -1000)) < 45:       # the same sound twice in one breath is only louder
		return
	_last[name] = now
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL
	p.stream = _bank[name]
	p.pitch_scale = clampf(pitch * randf_range(0.95, 1.05), 0.3, 3.0)
	p.volume_db = linear_to_db(maxf(0.001, volume)) + db
	p.play()


## for the tests: name -> [seconds, peak 0..1]
func report() -> Dictionary:
	var out := {}
	for k in _bank:
		var d: PackedByteArray = _bank[k].data
		var peak := 0
		for i in range(0, d.size(), 2):
			peak = maxi(peak, absi(d.decode_s16(i)))
		out[k] = [snappedf(float(d.size() / 2) / RATE, 0.01), snappedf(peak / 32767.0, 0.01)]
	return out


# ------------------------------------------------------------------------------------------------ building them
## level: how loud this one sits beside the others (its peak, 0..1)
func _wave(samples: PackedFloat32Array, level := 0.85) -> AudioStreamWAV:
	var peak := 0.001
	for v in samples:
		peak = maxf(peak, absf(v))
	var gain := level / peak
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## a tone that slides from f0 to f1, fading by exp(-decay * t); soft start so it does not click
func _tone(buf: PackedFloat32Array, at: float, dur: float, f0: float, f1: float, amp: float, decay: float) -> void:
	var i0 := int(at * RATE)
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		if i0 + i >= buf.size():
			break
		var u := float(i) / float(n)
		var t := float(i) / RATE
		ph += TAU * lerpf(f0, f1, u) / RATE
		var env := exp(-decay * t) * minf(1.0, t * 400.0) * minf(1.0, (1.0 - u) * 12.0)
		buf[i0 + i] += sin(ph) * amp * env


## noise through a one-pole filter whose cut slides from c0 to c1 (0..1: dull..bright)
func _noise(buf: PackedFloat32Array, at: float, dur: float, c0: float, c1: float, amp: float, decay: float, rise := 0.0) -> void:
	var i0 := int(at * RATE)
	var n := int(dur * RATE)
	var y := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345 + int(at * 1000.0) + n
	for i in n:
		if i0 + i >= buf.size():
			break
		var u := float(i) / float(n)
		var t := float(i) / RATE
		y += (rng.randf_range(-1.0, 1.0) - y) * lerpf(c0, c1, u)
		var env := exp(-decay * t) * minf(1.0, (1.0 - u) * 10.0)
		if rise > 0.0:
			env *= minf(1.0, t / rise)
		buf[i0 + i] += y * amp * env


func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	b.fill(0.0)
	return b


func _build() -> void:
	var b := _buf(0.17)                              # swing: air cut by a blade
	_noise(b, 0.0, 0.17, 0.08, 0.5, 0.9, 9.0, 0.03)
	_bank["swing"] = _wave(b, 0.5)
	b = _buf(0.12)                                   # hit: a thud with a short crack
	_tone(b, 0.0, 0.12, 170.0, 70.0, 1.0, 26.0)
	_noise(b, 0.0, 0.04, 0.7, 0.3, 0.6, 60.0)
	_bank["hit"] = _wave(b, 0.8)
	b = _buf(0.3)                                    # crit: the thud, and steel ringing after it
	_tone(b, 0.0, 0.14, 190.0, 70.0, 1.0, 22.0)
	_noise(b, 0.0, 0.05, 0.8, 0.3, 0.7, 50.0)
	_tone(b, 0.01, 0.28, 1480.0, 1460.0, 0.35, 12.0)
	_tone(b, 0.01, 0.22, 2230.0, 2210.0, 0.2, 16.0)
	_bank["crit"] = _wave(b, 0.85)
	b = _buf(0.22)                                   # hurt: low, dull
	_tone(b, 0.0, 0.22, 120.0, 55.0, 1.0, 12.0)
	_noise(b, 0.0, 0.1, 0.25, 0.08, 0.5, 20.0)
	_bank["hurt"] = _wave(b, 0.85)
	b = _buf(0.24)                                   # kill: a falling pop
	_tone(b, 0.0, 0.24, 330.0, 90.0, 0.9, 11.0)
	_noise(b, 0.0, 0.08, 0.5, 0.15, 0.4, 30.0)
	_bank["kill"] = _wave(b, 0.75)
	b = _buf(0.2)                                    # coin: two bright notes
	_tone(b, 0.0, 0.09, 1320.0, 1320.0, 0.6, 22.0)
	_tone(b, 0.06, 0.14, 1760.0, 1760.0, 0.6, 16.0)
	_bank["coin"] = _wave(b, 0.6)
	b = _buf(0.16)                                   # pickup: a small rising blip
	_tone(b, 0.0, 0.16, 780.0, 1250.0, 0.7, 14.0)
	_bank["pickup"] = _wave(b, 0.6)
	b = _buf(0.8)                                    # level: three steps up and a held note
	_tone(b, 0.0, 0.16, 523.0, 523.0, 0.6, 9.0)
	_tone(b, 0.12, 0.16, 659.0, 659.0, 0.6, 9.0)
	_tone(b, 0.24, 0.16, 784.0, 784.0, 0.6, 9.0)
	_tone(b, 0.36, 0.44, 1046.0, 1046.0, 0.7, 5.0)
	_tone(b, 0.36, 0.44, 1568.0, 1568.0, 0.25, 6.0)
	_bank["level"] = _wave(b, 0.75)
	b = _buf(0.3)                                    # cast: a rising breath with a shimmer
	_noise(b, 0.0, 0.3, 0.05, 0.4, 0.5, 6.0, 0.05)
	_tone(b, 0.0, 0.3, 320.0, 940.0, 0.5, 7.0)
	_tone(b, 0.05, 0.25, 640.0, 1880.0, 0.2, 9.0)
	_bank["cast"] = _wave(b, 0.6)
	b = _buf(0.55)                                   # boom: a bomb, a slam
	_noise(b, 0.0, 0.55, 0.5, 0.03, 1.0, 7.0)
	_tone(b, 0.0, 0.4, 95.0, 38.0, 1.0, 8.0)
	_bank["boom"] = _wave(b, 0.9)
	b = _buf(0.35)                                   # parry: steel on steel
	_tone(b, 0.0, 0.35, 2100.0, 2090.0, 0.5, 10.0)
	_tone(b, 0.0, 0.3, 3170.0, 3150.0, 0.35, 13.0)
	_tone(b, 0.0, 0.2, 4410.0, 4380.0, 0.2, 18.0)
	_noise(b, 0.0, 0.03, 0.9, 0.6, 0.6, 70.0)
	_bank["parry"] = _wave(b, 0.75)
	b = _buf(0.14)                                   # dash: a quick rush of air
	_noise(b, 0.0, 0.14, 0.3, 0.06, 0.8, 10.0, 0.02)
	_bank["dash"] = _wave(b, 0.5)
	b = _buf(0.4)                                    # potion: three bubbles
	_tone(b, 0.0, 0.1, 420.0, 700.0, 0.6, 14.0)
	_tone(b, 0.11, 0.1, 520.0, 860.0, 0.6, 14.0)
	_tone(b, 0.22, 0.16, 640.0, 1100.0, 0.6, 10.0)
	_bank["potion"] = _wave(b, 0.6)
	b = _buf(0.05)                                   # menu: a soft tick
	_tone(b, 0.0, 0.05, 700.0, 640.0, 0.5, 40.0)
	_bank["menu"] = _wave(b, 0.4)
	b = _buf(1.1)                                    # gong: a banner, a wave, a lord
	_tone(b, 0.0, 1.1, 147.0, 146.0, 0.8, 2.6)
	_tone(b, 0.0, 1.0, 220.5, 220.0, 0.45, 3.2)
	_tone(b, 0.0, 0.8, 371.0, 369.0, 0.25, 4.5)
	_noise(b, 0.0, 0.08, 0.3, 0.1, 0.3, 30.0)
	_bank["gong"] = _wave(b, 0.8)
	b = _buf(0.12)                                   # warn: an elite draws breath
	_tone(b, 0.0, 0.12, 300.0, 240.0, 0.5, 14.0)
	_bank["warn"] = _wave(b, 0.55)

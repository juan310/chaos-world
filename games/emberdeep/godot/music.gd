extends Node
## Claude, 2026-12-10: the game's music, made here from sines and noise like its sounds (sfx.gd): no files, nothing
## to license. Five loops, each written as a short list of notes and rendered once on a worker thread the first
## time it is wanted:
##   day      the road in D minor: a slow pad (Dm Dm F C) and a harp picking above it
##   night    a low drone that beats slowly, and a far bell
##   town     a lute in three-time (F C Dm Bb), with a little tune on top
##   dungeon  a drone with something wrong in it, and water dripping high up
##   battle   a drum on every beat, a running bass, stabs (Dm F Bb C A)
## Which one plays follows where the hero is and whether foes are on them; one fades into the next over two seconds.
## F5 turns the music off and on (play.music_on, saved as "music"); F2 still silences everything.
## main.gd owns it. Nothing is built or played while a film is being shot.

const RATE := 16000
const MOODS := ["day", "night", "town", "dungeon", "battle"]
const LEVEL := {"day": 0.8, "night": 0.75, "town": 0.8, "dungeon": 0.75, "battle": 0.85}
const DB := -17.0                      # how loud music sits under the sounds
const FADE := 2.0
const HEAR := 520.0                    # foes this near, and on you, make it a battle
const HOLD := 5.0                      # seconds the battle loop holds after the last of them lets go
const CALM := ["wander", "return", "down"]
const TOWNS := ["town", "city", "port", "castle", "keep", "village"]

var main
var combat
var play
var mood := ""
var _streams := {}                     # mood -> AudioStreamWAV
var _wait := {}                        # mood -> true while its thread works
var _done := {}                        # mood -> PackedByteArray, handed over by the thread
var _mx := Mutex.new()
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _cur: AudioStreamPlayer
var _tick := 0.0
var _fight := 0.0                      # seconds the battle loop still holds
var _wanted := ""
var film_on := false                   # the "music" film lets it play, and writes what plays on the screen
var _note: Label


func setup(m) -> void:
	main = m
	combat = m.combat
	play = m.play
	process_mode = Node.PROCESS_MODE_ALWAYS
	_a = AudioStreamPlayer.new()
	_b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.volume_db = -60.0
		add_child(p)
	_cur = _a


func _exit_tree() -> void:
	for k in _wait.keys():                           # let the threads finish before the node goes
		WorkerThreadPool.wait_for_task_completion(int(_wait[k]))


func _is_on() -> bool:
	return play != null and play.get("music_on") != false and combat != null and combat.snd != null and combat.snd.on \
		and (film_on or not main.get("_film"))


func _process(delta: float) -> void:
	if main == null:
		return
	_mx.lock()
	for k in _done.keys():                           # a loop came back from its thread
		_streams[k] = _stream(_done[k])
		WorkerThreadPool.wait_for_task_completion(int(_wait[k]))
		_wait.erase(k)
	_done.clear()
	_mx.unlock()
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_wanted = _want(0.5) if _is_on() else ""
		if _wanted != "" and not _streams.has(_wanted) and not _wait.has(_wanted):
			_wait[_wanted] = WorkerThreadPool.add_task(_work.bind(_wanted))
	if _wanted != mood and (_wanted == "" or _streams.has(_wanted)):
		_switch(_wanted)
	var step := delta * (60.0 + DB) / FADE
	_cur.volume_db = move_toward(_cur.volume_db, DB if mood != "" else -60.0, step)
	var other: AudioStreamPlayer = _b if _cur == _a else _a
	if other.playing:
		other.volume_db = move_toward(other.volume_db, -60.0, step)
		if other.volume_db <= -59.0:
			other.stop()
	if mood == "" and _cur.playing and _cur.volume_db <= -59.0:
		_cur.stop()
	if film_on:
		if _note == null:
			var layer := CanvasLayer.new()
			layer.layer = 30
			add_child(layer)
			_note = Label.new()
			_note.position = Vector2(10, 150)
			_note.add_theme_font_size_override("font_size", 22)
			layer.add_child(_note)
		_note.text = "music: %s   %s   %.0f dB   at %.1f s of %.1f   built: %s" % [mood if mood != "" else "none", "playing" if _cur.playing else "stopped",
			_cur.volume_db, _cur.get_playback_position(), _cur.stream.get_length() if _cur.stream != null else 0.0, ", ".join(_streams.keys())]


func _switch(to: String) -> void:
	mood = to
	if to == "":
		return
	_cur = _b if _cur == _a else _a
	_cur.stream = _streams[to]
	_cur.volume_db = -60.0
	_cur.play()


## the loop the moment calls for (asked twice a second; `dt` is the time since it was last asked)
func _want(dt: float) -> String:
	var n := 0
	if combat.hp > 0.0 and combat.hero != null and is_instance_valid(combat.hero):
		var at: Vector2 = combat.hero.global_position
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead and not (str(e.get("state")) in CALM) and e.is_processing() \
					and e.global_position.distance_to(at) < HEAR:
				n += 3 if (e.get("boss") == true or e.has_meta("chief")) else 1
	if n >= 2:                                       # one rat is not a battle; two foes or one lord is
		_fight = HOLD
	else:
		_fight = maxf(0.0, _fight - dt)
	if _fight > 0.0:
		return "battle"
	if main.get("_dun") != null:
		return "dungeon"
	if main.indoors() or _in_town():
		return "town"
	return "night" if main.is_night() else "day"


func _in_town() -> bool:
	if play.get("_places") == null or combat.hero == null:
		return false
	var at: Vector2 = combat.hero.global_position
	for q in play._places:
		if q[1] in TOWNS and at.distance_to(q[2]) < float(q[3]) + 4.0 * float(main.T):
			return true
	return false


func _stream(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = data.size() / 2
	return s


func _work(m: String) -> void:
	var d := render(m)
	_mx.lock()
	_done[m] = d
	_mx.unlock()


# ------------------------------------------------------------------------------------------------ the instruments
## every voice writes round the loop's end back to its start, so the loop has no seam
static func _f(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## a plucked string: quick to speak, its upper partials die first
static func _pluck(buf: PackedFloat32Array, t0: float, midi: float, dur: float, amp: float, bright := 1.0) -> void:
	var n := buf.size()
	var w := TAU * _f(midi) / RATE
	var i0 := int(t0 * RATE)
	var k := 3.2 / dur
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var att := minf(1.0, t * 250.0)
		var s := sin(w * i) * exp(-t * k) + 0.5 * bright * sin(2.0 * w * i) * exp(-t * k * 2.0) + 0.25 * bright * sin(3.0 * w * i) * exp(-t * k * 3.2)
		buf[(i0 + i) % n] += s * amp * att


## a pad: two sines a hair apart and a soft octave, swelling in and out
static func _pad(buf: PackedFloat32Array, t0: float, midi: float, dur: float, amp: float, edge := 0.9) -> void:
	var n := buf.size()
	var f := _f(midi)
	var w1 := TAU * f * 0.997 / RATE
	var w2 := TAU * f * 1.003 / RATE
	var w3 := TAU * f * 2.0 / RATE
	var i0 := int(t0 * RATE)
	var m := int(dur * RATE)
	for i in m:
		var t := float(i) / RATE
		var env := minf(1.0, t / edge) * minf(1.0, (dur - t) / edge)
		buf[(i0 + i) % n] += (sin(w1 * i) + sin(w2 * i) + 0.25 * sin(w3 * i)) * 0.4 * amp * env * env


## a bell: partials that are not whole multiples, a long tail
static func _bell(buf: PackedFloat32Array, t0: float, midi: float, dur: float, amp: float) -> void:
	var n := buf.size()
	var w := TAU * _f(midi) / RATE
	var i0 := int(t0 * RATE)
	var k := 4.0 / dur
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var att := minf(1.0, t * 400.0)
		var s := sin(w * i) * exp(-t * k) + 0.45 * sin(2.76 * w * i) * exp(-t * k * 1.8) + 0.2 * sin(5.4 * w * i) * exp(-t * k * 3.0)
		buf[(i0 + i) % n] += s * amp * att


## a drum: a sine that falls in pitch, and a click of noise
static func _thump(buf: PackedFloat32Array, t0: float, amp: float, rng: RandomNumberGenerator, top := 110.0) -> void:
	var n := buf.size()
	var i0 := int(t0 * RATE)
	var ph := 0.0
	for i in int(0.28 * RATE):
		var t := float(i) / RATE
		var f := 55.0 + (top - 55.0) * exp(-t * 28.0)        # it comes to rest on a low A, which sits in every loop's key
		ph += TAU * f / RATE
		var s := sin(ph) * exp(-t * 13.0)
		if t < 0.012:
			s += rng.randf_range(-0.5, 0.5) * (1.0 - t / 0.012)
		buf[(i0 + i) % n] += s * amp


## a rattle of noise (a snare's wires, a shaker), smoothed a little so it does not hiss
static func _rattle(buf: PackedFloat32Array, t0: float, dur: float, amp: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var i0 := int(t0 * RATE)
	var last := 0.0
	for i in int(dur * RATE):
		var t := float(i) / RATE
		last = last * 0.45 + rng.randf_range(-1.0, 1.0) * 0.55
		buf[(i0 + i) % n] += last * amp * exp(-t * 5.0 / dur)


# ------------------------------------------------------------------------------------------------ the five loops
## the whole loop as 16-bit mono samples (called on a worker thread, and by the tests)
static func render(m: String) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	var buf := PackedFloat32Array()
	match m:
		"day":
			var beat := 60.0 / 66.0
			var bar := beat * 4.0
			buf.resize(int(bar * 4.0 * RATE))
			var chords := [[50, 57, 65], [50, 57, 65], [41, 48, 57], [48, 55, 64]]      # Dm Dm F C
			for b in 4:
				for note in chords[b]:
					_pad(buf, b * bar, note, bar + 0.6, 0.5)
				_pad(buf, b * bar, int(chords[b][0]) - 12, bar + 0.6, 0.35)
			var tune := [[0.0, 69], [1.5, 74], [3.0, 72], [4.0, 69], [5.5, 67], [6.5, 65], [8.0, 69], [9.0, 72], [10.0, 77],
				[11.5, 72], [12.0, 67], [13.5, 64], [14.5, 67], [15.5, 69]]
			for q in tune:
				_pluck(buf, float(q[0]) * beat, q[1], 1.8, 0.55)
		"night":
			var beat := 60.0 / 50.0
			buf.resize(int(beat * 16.0 * RATE))
			var span := beat * 16.0
			_pad(buf, 0.0, 38, span, 0.9, 2.5)           # D and A, low; the two sines of each beat slowly
			_pad(buf, 0.0, 45, span, 0.6, 2.5)
			_pad(buf, span * 0.5, 41, span * 0.5, 0.35, 3.0) # F comes up in the second half
			for q in [[1.0, 74, 0.5], [4.0, 69, 0.4], [10.0, 77, 0.45], [13.0, 76, 0.3], [14.5, 74, 0.4]]:
				_bell(buf, float(q[0]) * beat, q[1], 5.0, q[2])
		"town":
			var beat := 60.0 / 96.0
			var bar := beat * 3.0
			buf.resize(int(bar * 8.0 * RATE))
			var chords := [[53, 57, 60], [52, 55, 60], [50, 53, 57], [50, 53, 58], [53, 57, 60], [52, 55, 60], [50, 53, 57], [52, 55, 60]]
			var tune := [69, 67, 65, 62, 72, 67, 69, 67]
			for b in 8:
				_pluck(buf, b * bar, int(chords[b][0]) - 12, 1.6, 0.6, 0.6)
				for k in 3:
					_pluck(buf, b * bar + k * beat, chords[b][k], 1.1, 0.42)
				_pluck(buf, b * bar, tune[b], 1.7, 0.5, 1.2)
				if b % 2 == 1:
					_pluck(buf, b * bar + 2.0 * beat, int(tune[b]) + 2 if b != 3 else 64, 0.9, 0.35, 1.2)
		"dungeon":
			var span := 16.0
			buf.resize(int(span * RATE))
			_pad(buf, 0.0, 38, span, 0.9, 3.0)
			_pad(buf, 0.0, 45, span, 0.5, 3.0)
			_pad(buf, 5.0, 51, 7.0, 0.22, 3.0)            # an E flat that should not be there, and goes again
			for q in [[2.1, 81, 0.3], [5.3, 86, 0.22], [6.0, 84, 0.18], [9.7, 77, 0.3], [13.4, 81, 0.22], [13.9, 80, 0.16]]:
				_bell(buf, q[0], q[1], 2.2, q[2])
			_thump(buf, 0.0, 0.5, rng, 70.0)             # something heavy, far off
			_thump(buf, 8.0, 0.35, rng, 70.0)
		"battle":
			var beat := 60.0 / 132.0
			var bar := beat * 4.0
			buf.resize(int(bar * 4.0 * RATE))
			var bass := [[38, 38], [38, 41], [34, 34], [36, 33]]                 # D, D F, B flat, C A
			for b in 4:
				for q in 4:
					_thump(buf, b * bar + q * beat, 0.7, rng)
					if q % 2 == 1:
						_rattle(buf, b * bar + q * beat, 0.16, 0.5, rng)
					_rattle(buf, b * bar + (q + 0.5) * beat, 0.05, 0.16, rng)
				for e in 8:
					var note: int = bass[b][0] if e < 4 else bass[b][1]
					_pluck(buf, b * bar + e * beat * 0.5, note, 0.4, 0.75, 1.4)
					_pluck(buf, b * bar + e * beat * 0.5, note + 12, 0.3, 0.45, 1.0)   # the octave is what a phone's speaker carries
			var stabs := [[0.0, [62, 69]], [4.0, [65, 69]], [8.0, [62, 70]], [12.0, [64, 72]], [14.0, [61, 64, 69]]]
			for s in stabs:
				for note in s[1]:
					_pluck(buf, float(s[0]) * beat, note, 1.3, 0.5, 1.6)
					_pad(buf, float(s[0]) * beat, note, beat * 2.0, 0.3, 0.15)
			for q in [[2.5, 74], [3.0, 77], [3.5, 74], [6.5, 72], [7.0, 69], [10.5, 74], [11.0, 77], [11.5, 81], [15.0, 76], [15.5, 73]]:
				_pluck(buf, float(q[0]) * beat, q[1], 0.5, 0.4, 1.6)
		_:
			buf.resize(RATE)
	var peak := 0.001
	for v in buf:
		peak = maxf(peak, absf(v))
	var gain: float = float(LEVEL.get(m, 0.8)) / peak
	var out := PackedByteArray()
	out.resize(buf.size() * 2)
	for i in buf.size():
		out.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32767.0))
	return out

## A node that speaks lines in gibberish with Babble Engine and signals every syllable and mouth shape, for lip sync or text reveals.
##
##   $Speaker.speak("Hi! Do you want an apple?")
##   $Speaker.syllable.connect(func(index, text): $Mouth.flap())
##   $Speaker.mouth.connect(func(shape): $Face.play(shape))   # or let a BabbleMouth node do it
##
## Set Type Label to a Label or RichTextLabel and the line types itself into it, in step with the voice.
##
## It renders on a background thread, so a long line does not stall the game; the line starts when it is ready.
## For the room the web tool adds, put a Reverb effect on the speaker's audio bus.
class_name BabbleSpeaker
extends AudioStreamPlayer

## The line has been rendered and starts playing now.
signal line_started(text: String)
## A syllable starts being heard (corrected for audio latency).
signal syllable(index: int, text: String)
## The first count characters of the line should show now (corrected for audio latency), for a text box that types along.
signal revealed(count: int)
## The mouth shape to show now (corrected for audio latency): A–H and X at rest, the shapes of Rhubarb Lip Sync.
## X again when the line ends or stops.
signal mouth(shape: String)
## The line has played to the end. Not sent after stop_line() or a new speak().
signal line_finished

@export_enum("animal", "sim", "vemmo", "name", "bark", "grumble", "gizmo", "sprite", "ghost", "echo", "radio", "baby", "blip", "droid", "tone", "instr")
var style: String = "animal"
## Voice id of the style (see BabbleEngine.styles()); empty uses the style's first voice.
@export var voice := ""
@export_enum("neutral", "happy", "angry", "sad", "flirty", "surprised") var mood: String = "neutral"
## Same seed, same made-up language and sound. Give each character its own.
@export var babble_seed := 1
## Any other render option: pitch, speed, expression, throat, breath, brightness, hiss, name, intent, length, steady.
@export var options := {}
## A .babble-voice.json from the tool's Export button (Voices & characters). Voice styles only.
@export_file("*.json") var own_voice_file := ""
## A Label or RichTextLabel: speak() puts the line in it and shows it character by character with the voice.
@export var type_label: Control

var _syllables := []
var _next := 0
var _mouth := []
var _cue := 0
var _shape := "X"
var _reveal := PackedFloat64Array()
var _shown := 0
var _text := ""
var _voice := {}
var _voice_path := ""
# renders run one at a time on a worker thread (an own voice keeps a cache that is not safe to share), newest wish first
var _queue := []
var _task := -1
var _busy := ""
var _want := ""
var _cache := {}
const CACHE := 24

func _ready() -> void:
	finished.connect(_on_finished)

## Speak a line. A line that is still playing stops; a call while one is rendering replaces the one waiting.
## A line given to prepare() before starts at once.
func speak(text: String) -> void:
	stop_line()
	var opt := _options()
	var key := _key(text, opt)
	if _cache.has(key):
		_play(_cache[key]); return
	_want = key
	if key == _busy: return
	for i in _queue.size():
		if _queue[i][0] == key: _queue.remove_at(i); break
	_queue.push_front([key, text, opt])
	_next_render()

## Render a line in the background with the current settings, so a later speak() of the same text starts without waiting.
## Keeps the last 24 lines.
func prepare(text: String) -> void:
	var opt := _options()
	var key := _key(text, opt)
	if _cache.has(key) or key == _busy or _queue.any(func(q): return q[0] == key): return
	_queue.append([key, text, opt])
	_next_render()

## Stop the current line; a line still rendering will not start.
func stop_line() -> void:
	_want = ""; _syllables = []; _reveal = PackedFloat64Array(); _mouth = []
	_set_shape("X")
	stop()

## Reveal times of the line now playing: when each character of its text shows, in seconds from the start (BabbleEngine.render's reveal).
func line_reveal() -> PackedFloat64Array:
	return _reveal

func _options() -> Dictionary:
	var opt := options.duplicate()
	opt.style = style; opt.mood = mood; opt.seed = babble_seed
	opt.sample_rate = int(AudioServer.get_mix_rate())
	if voice != "": opt.voice = voice
	if own_voice_file != "":
		if _voice_path != own_voice_file:
			_voice = BabbleEngine.load_voice(FileAccess.get_file_as_string(own_voice_file)); _voice_path = own_voice_file
		if not _voice.is_empty(): opt.own_voice = _voice
	return opt

func _key(text: String, opt: Dictionary) -> String:
	var o := opt.duplicate(); o.erase("own_voice")
	return JSON.stringify([text, o, own_voice_file if opt.has("own_voice") else ""])

func _next_render() -> void:
	if _task != -1 or _queue.is_empty(): return
	var q: Array = _queue.pop_front()
	_busy = q[0]
	var text: String = q[1]; var opt: Dictionary = q[2]
	_task = WorkerThreadPool.add_task(func() -> void:
		var r := BabbleEngine.render(text, opt)
		var line = {"text": text, "syllables": r.syllables, "reveal": r.reveal, "mouth": r.mouth, "wav": _to_wav(r)} if not r.is_empty() else null
		_done.call_deferred(line))

func _done(line) -> void:
	WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	var key := _busy; _busy = ""
	if line != null:
		_cache.erase(key); _cache[key] = line
		while _cache.size() > CACHE: _cache.erase(_cache.keys()[0])
		if key == _want: _want = ""; _play(line)
	elif key == _want: _want = ""
	_next_render()

func _play(line: Dictionary) -> void:
	stream = line.wav; _text = line.text; _syllables = line.syllables; _next = 0
	_reveal = line.reveal; _shown = 0; _mouth = line.mouth; _cue = 0
	if type_label:
		type_label.text = _text; type_label.visible_characters = 0
	play()
	line_started.emit(_text)

func _process(_delta: float) -> void:
	if (_syllables.is_empty() and _reveal.is_empty() and _mouth.is_empty()) or not playing: return
	var t := get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	while _next < _syllables.size() and _syllables[_next].time <= t:
		syllable.emit(_next, _syllables[_next].text); _next += 1
	var n := _shown
	while n < _reveal.size() and _reveal[n] <= t: n += 1
	_show(n)
	while _cue < _mouth.size() and _mouth[_cue].time <= t:
		_set_shape(_mouth[_cue].shape); _cue += 1

## The mouth shape showing now (X at rest).
func current_shape() -> String:
	return _shape

func _set_shape(s: String) -> void:
	if s == _shape: return
	_shape = s; mouth.emit(s)

func _show(n: int) -> void:
	if n == _shown: return
	_shown = n
	if type_label: type_label.visible_characters = n
	revealed.emit(n)

func _on_finished() -> void:
	while _next < _syllables.size():
		syllable.emit(_next, _syllables[_next].text); _next += 1
	_show(_reveal.size())
	_syllables = []; _reveal = PackedFloat64Array(); _mouth = []
	_set_shape("X")
	line_finished.emit()

## 16-bit mono, like the web module's toWav
static func _to_wav(r: Dictionary) -> AudioStreamWAV:
	var pcm: PackedFloat32Array = r.pcm; var data := PackedByteArray(); data.resize(pcm.size() * 2)
	for i in pcm.size():
		var x: float = clamp(pcm[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(x * 32768.0) if x < 0.0 else int(x * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = r.sample_rate; w.stereo = false; w.data = data
	return w

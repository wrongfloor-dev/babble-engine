## Shared part of the dialogue plugin bridges (BabbleDialogueManager, BabbleDialogic): who speaks with which voice.
##
## Every character gets a voice of its own without setup: the name picks a voice of Style and a seed.
## To choose one yourself, add the character's name to Cast with any render options, for example
##   { "Fern": { "style": "sim", "voice": "hank", "mood": "happy", "pitch": 240 }, "Narrator": false }
## false keeps that character silent. "own_voice_file" takes a .babble-voice.json from the tool's Export button.
class_name BabbleDialogue
extends Node

## A character starts speaking a line.
signal speaking(character: String, text: String)
## A syllable of that line is heard, for a mouth per character.
signal syllable(character: String, index: int, text: String)
## The mouth shape of that character changes (A–H, X at rest), for lip sync per character. BabbleMouth listens to this.
signal mouth(character: String, shape: String)
## The line has played to the end.
signal finished_speaking(character: String)

@export_enum("animal", "sim", "vemmo", "name", "bark", "grumble", "gizmo", "sprite", "ghost", "echo", "radio", "baby", "blip", "droid", "tone", "instr")
var style: String = "animal"
@export_enum("neutral", "happy", "angry", "sad", "flirty", "surprised") var mood: String = "neutral"
## Character name → render options (style, voice, mood, seed, pitch, speed, …, own_voice_file), or false for no voice.
@export var cast := {}
## Only characters in Cast speak; everyone else stays silent.
@export var only_cast := false
## Lines without a character (narration) get a voice too.
@export var voice_narrator := false
## The player the lines go through. Empty makes one; set your own for a bus with reverb.
@export var speaker: BabbleSpeaker

var _who := ""

func _ready() -> void:
	if not speaker:
		speaker = BabbleSpeaker.new(); add_child(speaker)
	speaker.line_started.connect(func(text): speaking.emit(_who, text); _voice_ready(text))
	speaker.syllable.connect(func(i, t): syllable.emit(_who, i, t))
	speaker.mouth.connect(func(s): mouth.emit(_who, s))
	speaker.line_finished.connect(func(): finished_speaking.emit(_who))

## The render options for a character, or null when it stays silent. names: the character's name first, then other names to look up in Cast.
func options_for(names: Array, line_mood := "") -> Variant:
	var who: String = names[0] if names.size() else ""
	if who == "" and not voice_narrator: return null
	var entry = null
	for n in names:
		if cast.has(n): entry = cast[n]; break
	if entry == null and only_cast: return null
	if entry is bool and entry == false: return null
	var opt := {"style": style, "mood": mood}
	var h := absi(who.hash())
	opt.seed = h % 99991 + 1
	var voices: Array = []
	for s in BabbleEngine.styles():
		if s.id == style: voices = s.voices
	if voices.size(): opt.voice = voices[h % voices.size()].id
	if entry is Dictionary:
		if entry.has("style") and not entry.has("voice"): opt.erase("voice")
		opt.merge(entry, true)
	if line_mood in BabbleEngine.MOOD_ALIAS: opt.mood = line_mood
	return opt

## Speak text as a character, with options from options_for().
func say(who: String, text: String, opt: Dictionary) -> void:
	speaker.stop_line()  # closes the mouth of whoever spoke before
	_who = who
	_apply(opt)
	speaker.speak(text)

## Render a coming line in the background, so it starts at once when its turn comes.
func prepare(text: String, opt: Dictionary) -> void:
	_apply(opt)
	speaker.prepare(text)

## How many coming lines to render ahead.
const AHEAD := 3
var _tags := RegEx.create_from_string("\\[[^\\]]*\\]")

## A line's text as the label will show it: without [b], [wait=1] and other tags. Empty when it holds a variable.
func _plain(text: String) -> String:
	if "{" in text: return ""
	return _tags.sub(text, "", true)

func _apply(opt: Dictionary) -> void:
	var o := opt.duplicate()
	speaker.style = o.get("style", style); speaker.mood = o.get("mood", mood)
	speaker.voice = o.get("voice", ""); speaker.babble_seed = o.get("seed", 1)
	speaker.own_voice_file = o.get("own_voice_file", "")
	for k in ["style", "mood", "voice", "seed", "own_voice_file"]: o.erase(k)
	speaker.options = o

## Stop the line that is playing or rendering.
func stop() -> void:
	speaker.stop_line()

## Called when a line has rendered and starts playing.
func _voice_ready(_text: String) -> void:
	pass

## Seconds per character so the text finishes when the voice says the last word.
func _step(chars: int) -> float:
	var rv := speaker.line_reveal()
	if chars <= 0 or rv.is_empty(): return 0.02
	return maxf(0.004, rv[rv.size() - 1] / chars)

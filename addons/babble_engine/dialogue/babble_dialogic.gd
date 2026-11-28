## Gives every text event of Dialogic 2 a Babble voice, and reveals the text in step with it.
##
## Add this node once, to the scene that starts the timeline or as an autoload. It finds Dialogic by itself.
## Characters are looked up in Cast by their identifier, then by display name.
## A portrait named after a mood (neutral, happy, angry, sad, flirty, surprised) sets the mood for that line.
## A text event with a voice event before it plays its recorded voice and stays as it is.
## Pauses written in the text ([pause=1]) make the text fall a little behind the voice.
class_name BabbleDialogic
extends BabbleDialogue

var _d = null  # the Dialogic autoload, untyped: this addon must load without Dialogic installed
var _held := ""
var _shown := 0
var _custom := false

func _ready() -> void:
	super()
	_d = get_node_or_null("/root/Dialogic")
	if not _d:
		push_error("BabbleDialogic: Dialogic is not installed or its plugin is off"); return
	_d.Text.text_started.connect(_on_text_started)
	_d.Text.text_finished.connect(func(_info): _restore())
	_d.timeline_ended.connect(func(): stop(); _restore())

func _on_text_started(info: Dictionary) -> void:
	stop()
	var parsed: String = _d.Text.dialog_text_parsed
	var text := parsed.substr(_shown) if info.get("append", false) else parsed
	_shown = parsed.length()
	_held = ""
	if text.strip_edges() == "" or _d.Inputs.auto_skip.enabled: return
	if _d.has_subsystem("Voice") and _d.Voice.is_voiced(_d.current_event_idx): return
	var ch = info.get("character")
	var names := _names(ch)
	var opt = options_for(names, String(info.get("portrait", "")).to_lower())
	if opt == null: return
	# hold the reveal (an hour per letter) until the voice is ready
	_custom = true
	_d.Text.update_text_speed(3600.0, true)
	_held = text
	say(names[0], text, opt)
	_look_ahead()

func _names(ch) -> Array:
	var names := []
	if ch:
		for n in [ch.get_identifier(), ch.display_name]:
			if n != "" and not n in names: names.append(n)
	return names if names.size() else [""]

## Render the next few text events in the background.
func _look_ahead() -> void:
	var evs: Array = _d.current_timeline_events
	var n := 0
	for i in range(_d.current_event_idx + 1, evs.size()):
		if n >= AHEAD: break
		var ev = evs[i]
		if not ev or ev.event_name != "Text": continue
		n += 1
		if _d.has_subsystem("Voice") and _d.Voice.is_voiced(i): continue
		var text := _plain(ev.text)
		var names := _names(ev.character)
		var opt = options_for(names, String(ev.portrait).to_lower())
		if text.strip_edges() != "" and opt != null: prepare(text, opt)

func _voice_ready(text: String) -> void:
	if _held == "" or text != _held: return
	_held = ""
	for node in get_tree().get_nodes_in_group("dialogic_dialog_text"):
		if "speed_counter" in node: node.speed_counter = 0.0
	_d.Text.update_text_speed(_step(text.length() + 1), true)  # Dialogic finishes one step after the last letter

func _restore() -> void:
	if not _custom or not _d: return
	_custom = false
	_d.Text.update_text_speed()

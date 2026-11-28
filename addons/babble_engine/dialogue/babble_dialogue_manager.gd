## Gives every line of Dialogue Manager (Nathan Hoad, version 3 and 4) a Babble voice, and types the text in step with it.
##
## Add this node to your balloon scene and set Dialogue Label to the balloon's DialogueLabel (empty: the first one found
## in the balloon). Nothing else changes: [wait], [speed], inline mutations and skipping keep working.
## In a line, the tag [#mood=happy] sets the mood (neutral, happy, angry, sad, flirty, surprised).
## A line with a [#voice=...] tag plays its recorded voice and stays as it is.
class_name BabbleDialogueManager
extends BabbleDialogue

## The balloon's DialogueLabel.
@export var dialogue_label: RichTextLabel

var _lb = null  # the DialogueLabel, untyped: this addon must load without Dialogue Manager installed
var _line = null
var _res = null  # the DialogueResource that is running, for looking ahead
var _held := false
var _restart := false
var _defaults := []

func _ready() -> void:
	super()
	if not dialogue_label: dialogue_label = _find_label(owner if owner else get_parent())
	_lb = dialogue_label
	if not _lb or not _lb.has_signal("started_typing"):
		push_error("BabbleDialogueManager: set Dialogue Label to the balloon's DialogueLabel"); return
	_lb.started_typing.connect(_on_started_typing)
	_lb.finished_typing.connect(_restore)
	_lb.skipped_typing.connect(_restore)
	var dm = Engine.get_singleton("DialogueManager") if Engine.has_singleton("DialogueManager") else get_node_or_null("/root/DialogueManager")
	if dm:
		dm.dialogue_started.connect(func(r): _res = r)
		dm.dialogue_ended.connect(func(_r): stop(); _restore())

func _find_label(n: Node) -> RichTextLabel:
	if not n: return null
	if n is RichTextLabel and n.has_signal("started_typing") and "dialogue_line" in n: return n
	for c in n.get_children():
		var f := _find_label(c)
		if f: return f
	return null

func _on_started_typing() -> void:
	if _restart:
		_restart = false; return
	stop(); _restore()
	var line = _lb.dialogue_line
	if line == null or line.has_tag("voice"): return
	var text: String = _lb.get_parsed_text()
	if text.strip_edges() == "": return
	var opt = options_for([line.character], line.get_tag_value("mood"))
	if opt == null: return
	# hold the typing until the voice is ready; it starts again in _voice_ready
	_lb.is_typing = false
	_line = line; _held = true
	say(line.character, text, opt)
	_look_ahead(line.next_id)

## Render the next few lines in the background, following the dialogue file from this line on.
func _look_ahead(id: String) -> void:
	# a balloon keeps its resource in dialogue_resource; DialogueManager.show_dialogue_balloon() also sends it in dialogue_started
	var n0 := get_parent()
	while n0:
		if "dialogue_resource" in n0 and n0.dialogue_resource: _res = n0.dialogue_resource; break
		n0 = n0.get_parent()
	if _res == null or not "lines" in _res: return
	var n := 0
	id = id.get_slice("@", id.get_slice_count("@") - 1)  # Dialogue Manager 4 writes ids as file@id
	while n < AHEAD and _res.lines.has(id):
		var d: Dictionary = _res.lines[id]
		if d.get("type") == "dialogue":
			n += 1
			var mood := ""
			var voiced := false
			for t in d.get("tags", []):
				if String(t).begins_with("mood="): mood = String(t).substr(5)
				if String(t).begins_with("voice"): voiced = true
			var text := _plain(d.get("text", ""))
			var opt = options_for([d.get("character", "")], mood)
			if text.strip_edges() != "" and opt != null and not voiced:
				prepare(text, opt)
		elif not d.get("type") in ["mutation", "goto", "cue", "comment"]:
			break
		id = String(d.get("next_id", "")); id = id.get_slice("@", id.get_slice_count("@") - 1)

func _voice_ready(_text: String) -> void:
	if not _held: return
	_held = false
	if _lb.dialogue_line != _line: return
	# DialogueLabel pauses after . ? ! on its own: take those pauses out of the time per letter
	var parsed: String = _lb.get_parsed_text()
	var pauses := 0
	for i in range(1, parsed.length() - 1):
		if parsed[i - 1] in _lb.pause_at_characters and parsed[i] == " ": pauses += 1
	var n: int = _lb.get_total_character_count()
	var rv := speaker.line_reveal()
	var total: float = rv[rv.size() - 1] if rv.size() else 0.0
	_defaults = [_lb.seconds_per_step, _lb.seconds_per_pause_step]
	var pause: float = minf(_lb.seconds_per_pause_step, total * 0.3 / maxi(pauses, 1))
	_lb.seconds_per_pause_step = pause
	_lb.seconds_per_step = maxf(0.004, (total - pause * pauses) / maxi(n, 1))
	_restart = true
	_lb.type_out()

func _restore() -> void:
	if _defaults.is_empty() or not _lb: return
	_lb.seconds_per_step = _defaults[0]; _lb.seconds_per_pause_step = _defaults[1]
	_defaults = []

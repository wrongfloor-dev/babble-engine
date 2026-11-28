# Dialogue Manager + BabbleDialogueManager in the example balloon: each character line is spoken, the text finishes
# typing about when the voice says its last word, a [#mood] tag is used, narration stays silent, the label's speed comes back.
# Run by tests/dialogue.mjs as the main scene of a temporary project; writes out/dm.json.
extends Node

var got := {"lines": [], "ended": false, "errors": []}
var t0 := 0

func _ready() -> void:
	var dm = Engine.get_singleton("DialogueManager") if Engine.has_singleton("DialogueManager") else get_node_or_null("/root/DialogueManager")
	var res = dm.create_resource_from_text("~ start\nFern: Hi there! Do you want an apple?\nBob: [#mood=angry] No. Go away, I am busy.\nThe market closes.\nFern: Oh well, more for me.\n=> END")
	var balloon = load("res://addons/dialogue_manager/example_balloon/example_balloon.tscn").instantiate()
	var b := BabbleDialogueManager.new()
	b.style = "sim"
	b.cast = {"Bob": {"style": "grumble"}}
	balloon.add_child(b)
	add_child(balloon)
	var label = b.dialogue_label
	var cur := {}
	# a mouth per character: each moves only on its own lines and ends at rest. Bob's has Source set, Fern's finds the
	# dialogue node in the balloon itself
	var faces := {}
	for who in ["Fern", "Bob"]:
		var face := Sprite2D.new(); face.hframes = 9; add_child(face)
		var m := BabbleMouth.new(); m.character = who; m.target = face
		if who == "Bob": m.source = b
		add_child(m)
		faces[who] = face
		m.shape_changed.connect(func(_s): cur[who + "_moves"] = cur.get(who + "_moves", 0) + 1)
	b.speaking.connect(func(who, text): cur.who = who; cur.text = text; cur.style = b.speaker.style; cur.mood = b.speaker.mood; cur.voice_at = _now(); cur.length = b.speaker.stream.get_length(); cur.last_reveal = b.speaker.line_reveal()[-1])
	b.finished_speaking.connect(func(_who): cur.voice_end = _now())
	label.started_typing.connect(func(): if not cur.has("start"): cur.start = _now())
	label.finished_typing.connect(func(): cur.typed = _now(); cur.step_after = label.seconds_per_step)
	dm.dialogue_ended.connect(func(_r): got.ended = true)
	t0 = Time.get_ticks_msec()
	balloon.start(res, "start")
	var line_no := 0
	while not got.ended and _now() < 60.0:
		await get_tree().process_frame
		if cur.has("typed") and (cur.has("voice_end") or not cur.has("who")) and _now() - cur.typed > 0.2:
			cur.text_shown = label.get_parsed_text(); cur.character = balloon.dialogue_line.character
			got.lines.append(cur.duplicate()); cur.clear(); line_no += 1
			balloon.next(balloon.dialogue_line.next_id)
	got.end_frames = [faces.Fern.frame, faces.Bob.frame]
	var f := FileAccess.open("res://out/dm.json", FileAccess.WRITE); f.store_string(JSON.stringify(got)); f.close()
	get_tree().quit()

func _now() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0

# Dialogic 2 + BabbleDialogic: each character line is spoken, the text finishes revealing about when the voice says its
# last word, a mood portrait is used, narration stays silent, the letter speed comes back after the line.
# Run by tests/dialogue.mjs as the main scene of a temporary project; writes out/dialogic.json.
extends Node

var got := {"lines": [], "ended": false}
var t0 := 0

func _ready() -> void:
	var D = get_node("/root/Dialogic")
	var fern := DialogicCharacter.new(); fern.display_name = "Fern"
	var bob := DialogicCharacter.new(); bob.display_name = "Bob"
	var tl := DialogicTimeline.new()
	var evs := []
	for l in [[fern, "", "Hi there! Do you want an apple?"], [bob, "angry", "No. Go away, I am busy."], [null, "", "The market closes."], [fern, "", "Oh well, more for me."]]:
		var e := DialogicTextEvent.new(); e.character = l[0]; e.portrait = l[1]; e.text = l[2]; evs.append(e)
	tl.events = evs; tl.events_processed = true
	var b := BabbleDialogic.new()
	b.style = "sim"
	b.cast = {"Bob": {"style": "grumble"}}
	var cur := {}
	# a mouth per character, without Source: each finds the BabbleDialogic added after it, moves only on its own lines
	# and ends at rest
	var faces := {}
	for who in ["Fern", "Bob"]:
		var face := Sprite2D.new(); face.hframes = 9; add_child(face)
		var m := BabbleMouth.new(); m.character = who; m.target = face; add_child(m)
		faces[who] = face
		m.shape_changed.connect(func(_s): cur[who + "_moves"] = cur.get(who + "_moves", 0) + 1)
	add_child(b)
	b.speaking.connect(func(who, text): cur.who = who; cur.text = text; cur.style = b.speaker.style; cur.mood = b.speaker.mood; cur.voice_at = _now(); cur.length = b.speaker.stream.get_length(); cur.last_reveal = b.speaker.line_reveal()[-1])
	b.finished_speaking.connect(func(_who): cur.voice_end = _now())
	D.Text.text_started.connect(func(_i): if not cur.has("start"): cur.start = _now())
	D.Text.text_finished.connect(func(_i): cur.typed = _now(); cur.speed_after = D.Text._pure_letter_speed; cur.text_shown = D.Text.dialog_text_parsed)
	D.timeline_ended.connect(func(): got.ended = true)
	t0 = Time.get_ticks_msec()
	D.start(tl)
	while not got.ended and _now() < 60.0:
		await get_tree().process_frame
		if cur.has("typed") and (cur.has("voice_end") or not cur.has("who")) and _now() - cur.typed > 0.2:
			got.lines.append(cur.duplicate()); cur.clear()
			D.handle_next_event()
	got.end_frames = [faces.Fern.frame, faces.Bob.frame]
	var f := FileAccess.open("res://out/dialogic.json", FileAccess.WRITE); f.store_string(JSON.stringify(got)); f.close()
	get_tree().quit()

func _now() -> float:
	return (Time.get_ticks_msec() - t0) / 1000.0

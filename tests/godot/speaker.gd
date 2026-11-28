# Checks BabbleSpeaker in a running scene: a replaced line never plays, every syllable is signalled in order and near its time,
# the text types into Type Label up to the whole line, the mouth signals the render's shapes and BabbleMouth shows them
# on a sprite sheet, ending at rest, the line finishes. Started by tests/godot.mjs inside a temporary Godot project; writes out/speaker.json.
extends SceneTree

func _init() -> void:
	var sp := BabbleSpeaker.new()
	sp.style = "sim"; sp.voice = "hank"; sp.mood = "happy"; sp.babble_seed = 4
	var label := Label.new(); sp.type_label = label
	var face := Sprite2D.new(); face.hframes = 9
	var mouth := BabbleMouth.new(); mouth.target = face
	root.add_child(sp); root.add_child(label); root.add_child(face); root.add_child(mouth)
	mouth.source = sp
	# a 3D model: one mesh with shape keys A … H, one (the teeth) with the Oculus viseme names; both follow
	var model := Node3D.new(); root.add_child(model)
	var heads: Array[MeshInstance3D] = [_mesh(Array("ABCDEFGH".split(""))), _mesh(["viseme_PP", "viseme_SS", "viseme_E", "viseme_aa", "viseme_O", "viseme_U", "viseme_FF", "viseme_nn", "viseme_sil"])]
	for h in heads: model.add_child(h)
	var mouth3d := BabbleMouth.new(); mouth3d.target = model; mouth3d.blend_time = 0.0; root.add_child(mouth3d)
	mouth3d.source = sp
	var text := "Hi there! Wait, wrong line."
	var ren := BabbleEngine.render(text, {"style": "sim", "voice": "hank", "mood": "happy", "seed": 4, "sample_rate": int(AudioServer.get_mix_rate())})
	var expected: Array = ren.syllables
	var got := {"mouth": [], "frames": [], "blends": [], "cues": ren.mouth, "started": [], "syllables": [], "finished": false, "expected": expected, "revealed": []}
	var t_start := [0]
	sp.line_started.connect(func(t): got.started.append(t); t_start[0] = Time.get_ticks_msec())
	sp.syllable.connect(func(i, t): got.syllables.append([i, t, (Time.get_ticks_msec() - t_start[0]) / 1000.0]))
	sp.revealed.connect(func(n): got.revealed.append(n))
	sp.mouth.connect(func(s): got.mouth.append(s))
	mouth.shape_changed.connect(func(_s): got.frames.append(face.frame))
	mouth3d.shape_changed.connect(func(_s): got.blends.append(heads.map(_on)))
	sp.line_finished.connect(func(): got.finished = true; got.label = [label.text, label.visible_characters]; got.end_frame = face.frame; got.end_blend = heads.map(_on))
	sp.speak("This line is replaced before it plays.")
	sp.speak(text)
	var t0 := Time.get_ticks_msec()
	while not got.finished and Time.get_ticks_msec() - t0 < 20000: await process_frame
	var f := FileAccess.open("res://out/speaker.json", FileAccess.WRITE); f.store_string(JSON.stringify(got)); f.close()
	quit()

## The names of the shape keys that are on (value 1).
func _on(m: MeshInstance3D) -> String:
	var on := ""
	for i in m.get_blend_shape_count():
		if m.get_blend_shape_value(i) > 0.5: on += str(m.mesh.get_blend_shape_name(i))
	return on

func _mesh(keys: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var v := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v
	var shapes := []
	for k in keys:
		mesh.add_blend_shape(k)
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = v; shapes.append(b)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	var m := MeshInstance3D.new(); m.mesh = mesh
	return m

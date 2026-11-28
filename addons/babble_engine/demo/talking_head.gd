## Babble Engine 3D demo: a talking head whose mouth moves with blend shapes.
## The head is built in code here, but it works the same with a model you import from Blender (.glb, .blend, .fbx):
##   1. Give the mouth shape keys named A, B, C, D, E, F, G, H (X, rest, is the model as it is). A model with the Oculus
##      visemes (Ready Player Me, many VRM avatars) already has them: BabbleMouth finds viseme_PP, viseme_aa and so on.
##   2. Add a BabbleSpeaker and a BabbleMouth to the scene.
##   3. BabbleMouth: Source = the BabbleSpeaker, Target = the model. Every mesh inside it with those shape keys moves,
##      so separate teeth or tongue meshes go along.
##   4. Call speak("…") on the speaker.
extends Node3D

const SKIN := Color("#F2B705")
const INK := Color("#231B12")
## Mouth width and height per shape: A closed, B teeth, C open, D wide, E round, F puckered, G f/v, H l
const SIZE := {"A": Vector2(0.17, 0.012), "B": Vector2(0.22, 0.07), "C": Vector2(0.22, 0.12), "D": Vector2(0.25, 0.19),
	"E": Vector2(0.16, 0.15), "F": Vector2(0.09, 0.09), "G": Vector2(0.2, 0.07), "H": Vector2(0.22, 0.13)}
const REST := Vector2(0.2, 0.012)
const RING := 32

var speaker := BabbleSpeaker.new()
var head := Node3D.new()
var line := LineEdit.new()
var shown := Label.new()

func _ready() -> void:
	var cam := Camera3D.new(); cam.position = Vector3(0, 0.1, 3.4); add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#F6EEDD")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.75, 0.72, 0.68)
	add_child(env)
	add_child(head)
	_part(_sphere(1.0), SKIN, Vector3.ZERO, Vector3.ONE)
	for x in [-0.55, 0.55]: _part(_sphere(1.0), SKIN, Vector3(x, 1.0, 0), Vector3(0.22, 0.4, 0.22))  # ears
	for x in [-0.32, 0.32]: _part(_sphere(1.0), INK, Vector3(x, 0.12, 0.9), Vector3(0.11, 0.11, 0.08))  # eyes
	# the mouth and the teeth: two meshes with shape keys, as an imported model would have them
	_part(_mouth_mesh(), Color("#C23B26"), Vector3(0, -0.4, 1.0), Vector3.ONE, true)
	_part(_teeth_mesh(), Color("#FFF8EC"), Vector3(0, -0.4, 1.005), Vector3.ONE, true)

	add_child(speaker)
	speaker.style = "animal"; speaker.voice = "fern"
	var mouth := BabbleMouth.new()
	mouth.source = speaker
	mouth.target = head
	add_child(mouth)
	mouth.shape_changed.connect(func(s): shown.text = "Mouth: " + s)

	var ui := CanvasLayer.new(); add_child(ui)
	var box := HBoxContainer.new(); box.position = Vector2(24, 24); ui.add_child(box)
	line.text = "Hello! I am a head in three dimensions. Wow."; line.custom_minimum_size.x = 420
	line.text_submitted.connect(func(_t): speaker.speak(line.text))
	var go := Button.new(); go.text = "Speak"; go.pressed.connect(func(): speaker.speak(line.text))
	box.add_child(line); box.add_child(go)
	shown.position = Vector2(24, 64); shown.add_theme_color_override("font_color", INK); ui.add_child(shown)

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	head.rotation = Vector3(sin(t * 0.7) * 0.06, sin(t * 0.45) * 0.35, 0)

func _part(mesh: Mesh, color: Color, at: Vector3, scale_by: Vector3, flat := false) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; m.scale = scale_by
	var mat := StandardMaterial3D.new(); mat.albedo_color = color
	if flat: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	head.add_child(m)
	return m

func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2
	return s

## An oval: the centre plus a ring of points. The base is the mouth at rest, every shape key a differently sized oval.
func _oval(size: Vector2, lift := 0.0) -> PackedVector3Array:
	var v := PackedVector3Array([Vector3(0, lift, 0)])
	for i in RING:
		var a := TAU * i / RING
		v.append(Vector3(cos(a) * size.x, sin(a) * size.y + lift, 0))
	return v

func _fan() -> PackedInt32Array:
	var idx := PackedInt32Array()
	for i in RING: idx.append_array([0, 1 + i, 1 + (i + 1) % RING])
	return idx

func _with_keys(base: PackedVector3Array, keys: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var normals := PackedVector3Array(); normals.resize(base.size()); normals.fill(Vector3.BACK)
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = base; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_INDEX] = _fan()
	var shapes := []
	for k in keys:
		mesh.add_blend_shape(k)
		var b := []; b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = keys[k]; b[Mesh.ARRAY_NORMAL] = normals
		shapes.append(b)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	return mesh

func _mouth_mesh() -> ArrayMesh:
	var keys := {}
	for s in SIZE: keys[s] = _oval(SIZE[s])
	return _with_keys(_oval(REST), keys)

## The teeth show only in B and G: a strip along the top of the mouth, hidden (size 0) in the other shapes.
func _teeth_mesh() -> ArrayMesh:
	var keys := {}
	for s in SIZE: keys[s] = _oval(Vector2.ZERO)
	for s in ["B", "G"]: keys[s] = _oval(Vector2(SIZE[s].x * 0.7, SIZE[s].y * 0.35), SIZE[s].y * 0.55)
	return _with_keys(_oval(Vector2.ZERO), keys)

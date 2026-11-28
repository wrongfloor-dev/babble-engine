## Moves a character's mouth with the voice: lip sync with the nine mouth shapes of Rhubarb Lip Sync.
##
##   A  closed: m, b, p              E  round: o
##   B  a little open, teeth: k s t, ee   F  puckered: oo, w
##   C  open: e                       G  teeth on lip: f, v
##   D  wide open: a                  H  tongue up: l
##   X  at rest (silence)
##
## Set Source to a BabbleSpeaker, or to a BabbleDialogueManager / BabbleDialogic with Character set to the name of this
## face. With a dialogue plugin you can leave Source empty and only set Character: the mouth then finds the dialogue node
## itself, also one inside a balloon that only appears when the dialogue starts. Set Target to what shows the mouth:
## - AnimatedSprite2D / AnimatedSprite3D: an animation named after the shape ("A" … "X") plays; without those, the frame
##   with the shape's number in the current animation shows (A = 0 … H = 7, X = 8)
## - Sprite2D / Sprite3D: frame = the shape's number, for a sheet with the nine mouths in a row (hframes = 9)
## - TextureRect, Sprite2D or Sprite3D with Textures filled: that texture
## - MeshInstance3D, or a 3D model (every MeshInstance3D inside it, so teeth and tongue meshes move along): the blend
##   shape named after the shape goes to 1, the others to 0. Models with the Oculus visemes (Ready Player Me, many VRM
##   avatars: viseme_PP, viseme_aa …) work without Shape Names
## Anything else: connect shape_changed and do it yourself. Shape Names maps a shape to your own name ("A": "mbp").
## Only six mouths drawn? Turn off Extended Shapes: G shows as B, H as C, X as A, like Rhubarb's basic set.
class_name BabbleMouth
extends Node

## The mouth shape changed (after Extended Shapes and Shape Names).
signal shape_changed(shape: String)

const SHAPES := "ABCDEFGHX"
## Blend shape names used when a mesh has none named after the shapes: the Oculus visemes.
const VISEMES := {"A": "viseme_PP", "B": "viseme_SS", "C": "viseme_E", "D": "viseme_aa", "E": "viseme_O", "F": "viseme_U", "G": "viseme_FF", "H": "viseme_nn", "X": "viseme_sil"}

## A BabbleSpeaker, or a BabbleDialogueManager / BabbleDialogic. Empty with Character set: every dialogue node in the game.
@export var source: Node:
	set(v):
		_disconnect()
		source = v
		if is_inside_tree(): _connect()
## With a dialogue node: the character this mouth belongs to (as in its dialogue). Empty: everyone.
@export var character := ""
## What shows the mouth: an AnimatedSprite2D/3D, Sprite2D/3D, TextureRect, MeshInstance3D or a 3D model holding meshes.
@export var target: Node
## Optional: a texture per shape ("A" … "X"), for a TextureRect or sprite.
@export var textures: Dictionary = {}
## Optional: your own name per shape, for animations, blend shapes or textures ({"A": "mbp", "X": "rest"}).
@export var shape_names: Dictionary = {}
## G, H and X as their own mouths. Off: G shows as B, H as C, X as A.
@export var extended_shapes := true
## 3D only: seconds a blend shape takes to move to its new value (0 jumps).
@export var blend_time := 0.06

var shape := ""
var _blend := []   # [mesh, blend shape index, value]
var _meshes: Array[MeshInstance3D] = []
var _meshes_of: Node

func _ready() -> void:
	_connect(); _apply_shape("X")
	get_tree().node_added.connect(_on_node_added)
	if not source and character != "": _find_dialogue(get_tree().root)

func _find_dialogue(n: Node) -> void:
	_on_node_added(n)
	for c in n.get_children(): _find_dialogue(c)

## Without a Source, a mouth with a Character listens to every BabbleDialogueManager / BabbleDialogic that turns up.
func _on_node_added(n: Node) -> void:
	if source or character == "" or not n is BabbleDialogue: return
	if not n.mouth.is_connected(_on_dialogue): n.mouth.connect(_on_dialogue)

func _process(delta: float) -> void:
	if _blend.is_empty(): return
	var k := 1.0 if blend_time <= 0.0 else minf(1.0, delta / blend_time)
	for b in _blend:
		if is_instance_valid(b[0]): b[0].set_blend_shape_value(b[1], lerpf(b[0].get_blend_shape_value(b[1]), b[2], k))

func _connect() -> void:
	if not source: return
	if source is BabbleSpeaker: source.mouth.connect(_on_speaker)
	elif source.has_signal("mouth"): source.mouth.connect(_on_dialogue)
	else: push_error("BabbleMouth: Source must be a BabbleSpeaker, BabbleDialogueManager or BabbleDialogic")

func _disconnect() -> void:
	if not source: return
	if source.is_connected("mouth", _on_speaker): source.mouth.disconnect(_on_speaker)
	if source.is_connected("mouth", _on_dialogue): source.mouth.disconnect(_on_dialogue)

func _on_speaker(s: String) -> void:
	_apply_shape(s)

func _on_dialogue(who: String, s: String) -> void:
	if character == "" or who == character: _apply_shape(s)

func _apply_shape(s: String) -> void:
	if not extended_shapes: s = {"G": "B", "H": "C", "X": "A"}.get(s, s)
	var nm: String = shape_names.get(s, s)
	if nm == shape: return
	shape = nm
	_show(s, nm)
	shape_changed.emit(nm)

func _show(s: String, nm: String) -> void:
	if not target: return
	var tex = textures.get(s, textures.get(nm))
	if tex and "texture" in target:
		target.texture = tex; return
	if target is AnimatedSprite2D or target is AnimatedSprite3D:
		if target.sprite_frames and target.sprite_frames.has_animation(nm): target.play(nm)
		else: target.frame = SHAPES.find(s)
	elif target is Sprite2D or target is Sprite3D:
		target.frame = mini(SHAPES.find(s), target.hframes * target.vframes - 1)
	elif target is Node3D:
		_blend = []
		for m in _find_meshes():
			for sh in SHAPES:
				var i := m.find_blend_shape_by_name(shape_names.get(sh, sh))
				if i < 0: i = m.find_blend_shape_by_name(VISEMES[sh])
				if i >= 0: _blend.append([m, i, 1.0 if sh == s else 0.0])
		if blend_time <= 0.0:
			for b in _blend: b[0].set_blend_shape_value(b[1], b[2])

func _find_meshes() -> Array[MeshInstance3D]:
	if _meshes_of != target:
		_meshes_of = target; _meshes = []
		var todo: Array[Node] = [target]
		while todo:
			var n: Node = todo.pop_back()
			if n is MeshInstance3D and n.mesh and n.get_blend_shape_count() > 0: _meshes.append(n)
			todo.append_array(n.get_children())
	return _meshes

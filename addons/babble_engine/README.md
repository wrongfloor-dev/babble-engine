# Babble Engine for Godot 4

Gibberish speech for game characters: critter chatter, made-up languages, robot beeps and soft tones. By [Wrong Floor](https://wrongfloor.studio), MIT license (see `LICENSE`). Audio you make with it is yours to use, also commercially.

No plugin to enable: once this folder is in `addons/`, you get the `BabbleSpeaker` and `BabbleMouth` nodes and `BabbleEngine`.

```gdscript
# BabbleSpeaker is an AudioStreamPlayer: pick style, voice and mood in the Inspector.
# A BabbleMouth with Source = the speaker moves your character's mouth along.
$Speaker.speak("Hi! Do you want an apple?")
```

- Lip sync: a `BabbleMouth` node moves a mouth with the nine Rhubarb Lip Sync shapes (A–H, X at rest) on an AnimatedSprite2D/3D, a Sprite2D/3D sheet, a TextureRect or a 3D model with shape keys named A … H (or the Oculus visemes of Ready Player Me and VRM avatars). Set *Source* to the speaker (or a dialogue node plus *Character*) and *Target* to the mouth or the whole model. Step by step: https://github.com/wrongfloor-dev/babble-engine#-lip-sync-step-by-step
- Typing text box: set *Type Label* to a Label or RichTextLabel and the line types itself into it, in step with the voice
- Signals: `line_started(text)`, `syllable(index, text)`, `mouth(shape)`, `revealed(count)`, `line_finished`
- Renders on a background thread, so long lines don't stall the game; `prepare(text)` renders a coming line ahead so `speak(text)` starts at once
- Dialogue Manager or Dialogic 2: add a `BabbleDialogueManager` node to your balloon, or a `BabbleDialogic` node to your scene, and every character talks with the text typing along. *Cast* sets a voice per character name (everyone gets one of their own without it); a `[#mood=angry]` tag or a mood portrait sets the mood. A `BabbleMouth` with only *Character* set (no *Source*) finds the dialogue node itself and moves when that character talks
- Your own voice: record it at [babble.wrongfloor.studio](https://babble.wrongfloor.studio), click Export, and set *Own Voice File* to the `.babble-voice.json`
- Without the node: `BabbleEngine.render(text, options)` returns `{ pcm, sample_rate, duration, syllables, reveal, mouth }`
- Demo: open `demo/demo.tscn` (2D) or `demo/talking_head.tscn` (3D) and press F6

Styles, voices and every option: https://github.com/wrongfloor-dev/babble-engine#-godot-4

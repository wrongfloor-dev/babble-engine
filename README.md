<p align="center">
  <a href="https://babble.wrongfloor.studio/"><img src="docs/art/banner.svg" alt="Babble Engine: gibberish speech for game characters. Four little critters each say a line in their own made-up language." width="100%"></a>
</p>

<p align="center">
  <a href="https://babble.wrongfloor.studio/"><b>🎙️ Try the tool</b></a> &nbsp;·&nbsp;
  <a href="#-web-module"><b>🧩 Web module</b></a> &nbsp;·&nbsp;
  <a href="#-godot-4"><b>🎮 Godot</b></a> &nbsp;·&nbsp;
  <a href="#-styles-and-voices"><b>🐾 Styles</b></a> &nbsp;·&nbsp;
  <a href="https://wrongfloor.itch.io/babble-engine"><b>🕹️ itch.io</b></a> &nbsp;·&nbsp;
  <a href="#-license"><b>📜 MIT</b></a>
</p>

<p align="center"><a href="https://github.com/wrongfloor-dev/babble-engine/actions/workflows/test.yml"><img src="https://github.com/wrongfloor-dev/babble-engine/actions/workflows/test.yml/badge.svg" alt="Tests: web module and Godot addon, sample for sample"></a></p>

Your characters want to talk. Your budget doesn't include voice actors. **Babble Engine** turns any line of text into gibberish speech: critter chatter, made-up languages, grumbling trolls, beeping robots, whispering fairies and soft musical tones.

🚫 No voice actors &nbsp; 🚫 No server &nbsp; 🚫 No dependencies &nbsp; ✅ Free, also for commercial games

## 🎙️ The tool

**[babble.wrongfloor.studio](https://babble.wrongfloor.studio/)** runs in your browser. Type a line, pick a style and a voice, set the mood, and download a WAV.

<p align="center"><img src="docs/art/tool.png" alt="The Babble Engine tool: style cards at the top, a text box on the left and Fern the critter speaking the line in a speech bubble on the right" width="100%"></p>

- 🐹 **16 styles, 70 voices**, from Critter Chatter to retro text blips and a talking kazoo
- 😄 **6 moods**: neutral, happy, angry, sad, flirty, surprised
- 🎛️ **Tune every voice**: pitch, tempo, expression, throat size, breath, brightness
- 🎤 **Record your own voice** and your characters babble with it: a sound no other game has. The basic round is under 2 minutes of reading and works with all 12 voice styles. Optional short rounds add double consonants (bl, kr), word endings (ahp, ohm) and barks, and you can redo any round. Recordings stay in your browser, nothing is uploaded. Export a voice to use it in your own game
- 🧑‍🤝‍🧑 **Save characters** so Grandpa Hank sounds like Grandpa Hank every time
- 📜 **Script your dialogue**: scenes, characters and lines in one place. Record your lines hands-free with a prompter that follows your voice, let babble characters answer in between, speak one word yourself inside a babble line, and give each character its own sound (radio, robot, fairy, giant). Record as many takes as you like and pick the one that goes in. Export one zip for your game (a WAV per line plus `script.json`, see [lines from a script](#-lines-from-a-script)), or a single line. Import a script from your writer or AI assistant as a file or plain text, and back up your takes
- 💾 **Download WAV**, ready for any engine

## 🧩 Web module

Making a web game? Use the same engine straight from your code. One file, no build step.

```html
<script type="module">
  import { render, play } from 'https://cdn.jsdelivr.net/gh/wrongfloor-dev/babble-engine@1/site/src/babble.mjs';

  const line = render('Hi! Do you want an apple?', { style: 'animal', voice: 'fern', mood: 'happy' });
  document.querySelector('button').onclick = () => play(line);
</script>
```

<p align="center"><img src="docs/art/waveform.svg" alt="A real render of the line in the Babblish style: a green waveform with a dot and a made-up syllable under each syllable start" width="100%"></p>

`@1` follows the newest 1.x release. Pin an exact version (`@1.0.0`) for a game you ship.

- 📜 **Plain script tag:** load `site/src/engine.js` and use the global `Babble` (`Babble.render(...)`)
- 📦 **Node or a bundler:** `npm i github:wrongfloor-dev/babble-engine`, then `import { render, toWav } from 'babble-engine'`
- 🔷 **TypeScript:** types ship in `site/src/engine.d.ts`
- ‹/› **From the tool:** click ‹/› next to Download WAV to get the `render` call for the voice and settings you hear
- 🤖 **With an AI assistant:** [babble.wrongfloor.studio/game](https://babble.wrongfloor.studio/game) has a ready prompt for ChatGPT, Claude, Gemini, Cursor or Copilot, and [llms.txt](https://babble.wrongfloor.studio/llms.txt) lists every option, style and voice id

### `render(text, options)`

Returns `{ pcm, sampleRate, duration, syllables, reveal, mouth, style, voice }`. `pcm` is a mono `Float32Array`, dry (no room).

| Option | Default | |
|---|---|---|
| `style` | `'animal'` | see the styles below |
| `voice` | the style's first voice | |
| `mood` | `'neutral'` | `neutral`, `happy`, `angry`, `sad`, `flirty`, `surprised` |
| `seed` | `1` | 🎲 same text, options and seed give the same sound. Change it for a different take or another made-up language |
| `sampleRate` | `48000` | |
| `pitch`, `speed`, `expression`, `throat`, `breath`, `brightness` | from the voice | override the voice |
| `hiss` | `1` | consonant noise, 0 to 1 |
| `ownVoice`, `steady` | none, `1` | a recorded voice from `loadVoice()`, see below. `steady` 0 follows your recorded pitch, 1 holds each syllable on the melody |
| `name` | the voice's name | Name Talk only: the name the creature keeps saying, like `'Pikachu'` |
| `intent`, `length` | `'tell'`, `'short'` | Bloopa Doopa only: it speaks by intent (`greet`, `ask`, `joy`, `letdown`…) and ignores the text |

👄 `mouth` is lip sync: a list of `{ time, shape }` with the nine mouth shapes of [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync), so a mouth sheet drawn for Rhubarb or the classic Preston Blair set fits. A closed (m b p), B a little open with teeth (most consonants, ee), C open (e), D wide open (a), E round (o), F puckered (oo, w), G f/v, H l, X at rest. The shapes follow the sounds the voice makes (in Babblish the made-up syllables, not your text), and the mouth goes to X wherever the sound is quiet. `play` calls you when the shape changes:

```js
play(line, { onMouth: shape => mouthImg.src = `mouth-${shape}.png` });
```

`syllables` is a list of `{ time, text }`: the start of every syllable in seconds, to bounce a sprite in sync.

⌨️ `reveal` has one time per character of your text: when it should show in a text box that types along. Each word types out while it is spoken and waits through the pauses, so the text never runs ahead of the voice. `play` does the timing for you:

```js
play(line, { onReveal: n => box.textContent = text.slice(0, n) });
```

### 🎤 Your own voice in your game

1. Record your voice in the tool, under **Voices & characters**
2. Click **Export** next to it. You get a `.babble-voice.json` file
3. Load it and babble with it in any voice style:

```js
import { render, play, loadVoice } from 'https://cdn.jsdelivr.net/gh/wrongfloor-dev/babble-engine@1/site/src/babble.mjs';

const me = loadVoice(await (await fetch('me.babble-voice.json')).text());
play(render('Welcome to my game!', { style: 'sim', ownVoice: me }));
```

The file holds every recorded sound as 16-bit audio in JSON, including the extra rounds, so other engines can read it too.

### More

- ▶️ `play(result, { room = true, context, onReveal, onMouth })`: browser only. Plays the line with the style's room, like the tool. `onReveal(n)` is called whenever the first `n` characters should show, `onMouth(shape)` whenever the mouth shape changes (and with `X` at the end). Returns `{ stop(), ended, context }`
- 💾 `toWav(result)`: a 16-bit mono WAV as an `ArrayBuffer`, dry
- 📋 `styles()`: every style with its voices, moods and intents
- 🎤 `loadVoice(file)`: a `.babble-voice.json` from the tool, as text or parsed JSON

### 📜 Lines from a script

The Script tab in the tool exports a zip for your game: one `<line id>.wav` per line and `script.json` (format in [llms.txt](site/llms.txt)). Play a line by its id:

```js
const script = await (await fetch('voice/script.json')).json();
const line = id => new Audio('voice/' + script.lines.find(l => l.id === id).file).play();
```

In Godot 4, put the folder in `res://voice/`:

```gdscript
var script_data = JSON.parse_string(FileAccess.get_file_as_string("res://voice/script.json"))
for line in script_data.lines:
    if line.file:
        $Player.stream = load("res://voice/" + line.file)
```

## 🎮 Godot 4

Babble in your Godot game: a node that speaks any line, a mouth that moves along with it, and one node to make every character in Dialogue Manager or Dialogic talk.

<p align="center"><img src="docs/art/godot.svg" alt="Fern says Hi! Do you want an apple? Next to her, a strip of 18 small Fern faces shows the mouth shape at each moment of the line: D, B, X, B, E and so on, ending at rest (X) after 1.20 seconds." width="100%"></p>

### 📦 Install

1. Get the addon, one of three ways:
   - In the editor: **AssetLib** tab, search "Babble Engine", Download, Install ([Asset Library page](https://godotengine.org/asset-library/asset/5567))
   - **[Download babble-engine-godot.zip](https://github.com/wrongfloor-dev/babble-engine/releases/latest/download/babble-engine-godot.zip)** and unzip it in your project folder
   - Copy `addons/babble_engine` from this repo
2. That's it: there is no plugin to enable. You now have the nodes `BabbleSpeaker` and `BabbleMouth`, and `BabbleEngine` for code

To try it first: open `addons/babble_engine/demo/demo.tscn` (2D) or `talking_head.tscn` (3D) and press F6.

### 🗣️ Make a character talk

1. Add a `BabbleSpeaker` node to your scene. It is an AudioStreamPlayer
2. Pick *Style*, *Voice* and *Mood* in the Inspector
3. Give the scene's top node a script (right-click it › *Attach Script*) and let the speaker say a line:

```gdscript
extends Node2D

func _ready():
	$BabbleSpeaker.speak("Hi! Do you want an apple?")
```

4. Press F6 to play the scene

- ⌨️ **Text that types along:** set *Type Label* to a `Label` or `RichTextLabel`, and the line types itself into it in step with the voice
- 🎤 **Your own voice:** set *Own Voice File* to the `.babble-voice.json` you exported from the tool
- 🏛️ **Room:** add a Reverb effect to the speaker's audio bus
- ⏩ **No wait:** `prepare(text)` renders a coming line in the background, so `speak(text)` starts it at once. The speaker always renders on a background thread, so the game doesn't stutter

### 👄 Lip sync

A `BabbleMouth` node moves a mouth along with the voice. It uses the nine mouth shapes of [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync), so a mouth sheet drawn for Rhubarb or the classic Preston Blair set fits:

| Shape | Mouth | Sounds |
|---|---|---|
| A | closed | m, b, p |
| B | a little open, teeth together | most consonants, ee |
| C | open | e |
| D | wide open | a |
| E | round | o |
| F | puckered | oo, w |
| G | teeth on the lower lip | f, v |
| H | tongue up | l |
| X | at rest | silence |

Only drew six? Turn off *Extended Shapes*: G then shows as B, H as C and X as A.

#### Setup for a 2D character

1. Draw the mouths in one row, in the order A B C D E F G H X (six mouths: A to F, with *Extended Shapes* off)
2. Add a `Sprite2D` for the mouth as a child of your character, place it on the face, and use the image as its texture. Set *Hframes* to the number of mouths (9, or 6)
3. Add a `BabbleMouth` node. Set *Source* to your BabbleSpeaker and *Target* to the mouth sprite
4. Call `speak()` on the speaker: the mouth moves along

Other ways to show the mouth: an `AnimatedSprite2D` with animations named `A` … `X`, or a `TextureRect` as *Target* with a texture per shape in the BabbleMouth's *Textures* (keys `"A"` … `"X"`).

#### Setup for a 3D character

1. In Blender, give the face shape keys named `A` … `H`, each with the mouth in that shape. The face as it is counts as X. Export as .glb (shape keys are included by default)
2. Drag the .glb into your scene and add a `BabbleMouth` node. Set *Source* to your BabbleSpeaker and *Target* to the model
3. Call `speak()` on the speaker: the mouth moves along

- 🧑 **Ready Player Me avatars**, and other models with the Oculus visemes (`viseme_PP`, `viseme_aa` …), work as they are, no renaming. A model with other names, like many VRM avatars: look up its shape key names in the Inspector of its mesh and fill *Shape Names*
- 🦷 **Teeth and tongue** in separate meshes move too: every mesh inside the model with those shape keys follows
- 🏷️ **Other names?** Fill *Shape Names*, for example `{ "A": "mouth_closed", "D": "jaw_open" }`. *Blend Time* sets how smoothly the mouth moves (0.06 s)
- 🦴 **A jaw bone instead of shape keys?** Use the speaker's `mouth(shape)` signal and open the jaw yourself. Change the path to the skeleton and the bone name to those of your model:

```gdscript
const OPEN = { "A": 0.0, "B": 0.1, "C": 0.3, "D": 0.5, "E": 0.35, "F": 0.15, "G": 0.1, "H": 0.25, "X": 0.0 }

func _ready():
	var skel = $Model/Armature/Skeleton3D
	var jaw = skel.find_bone("jaw")
	var rest = skel.get_bone_rest(jaw).basis.get_rotation_quaternion()
	$BabbleSpeaker.mouth.connect(func(shape):
		skel.set_bone_pose_rotation(jaw, rest * Quaternion(Vector3.RIGHT, OPEN[shape])))
```

### 💬 Dialogue Manager and Dialogic

Use [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) or [Dialogic 2](https://github.com/dialogic-godot/dialogic)? Add one node and every character talks in babble, each with a voice of its own, while the text types along with the voice. Your dialogue files stay as they are. You don't need a BabbleSpeaker for this: the node brings its own.

#### Setup with Dialogue Manager

1. Install Babble Engine next to Dialogue Manager
2. Make your own balloon if you haven't yet: *Project › Tools › Dialogue › Create Balloon…*. Dialogue Manager uses it from then on. Open the balloon scene it makes
3. Add a `BabbleDialogueManager` node to the balloon (right-click the top node › *Add Child Node*). It finds the balloon's text box itself
4. Start your dialogue as you always do (`DialogueManager.show_dialogue_balloon(...)`): every character now talks. `[wait]`, `[speed]`, inline mutations and skipping keep working

#### Setup with Dialogic 2

1. Install Babble Engine next to Dialogic
2. Add a `BabbleDialogic` node to the scene that starts the timeline. To have it in every scene, make it an autoload instead: *Project › Project Settings › Globals › Autoload*, path `res://addons/babble_engine/dialogue/babble_dialogic.gd`, name `Babble` (not `BabbleDialogic`: Godot refuses an autoload with the same name as the node type). Keep it below Dialogic in the list
3. Start your timeline as you always do: every character now talks

#### A mouth per character

Give each character a `BabbleMouth` (set up as in [Lip sync](#-lip-sync)), but leave *Source* empty and set *Character* to the character's name: in Dialogue Manager the name before the colon (`Fern: Hi!`), in Dialogic the character's identifier (the name of its .dch file). The mouth finds the Babble node itself, also inside a balloon that only appears when the dialogue starts, and moves only when Fern talks.

#### Voices and moods

Every name gets its own voice and made-up language from *Style*, with no setup. To choose voices yourself, fill *Cast* in the Inspector of the Babble node (name → options), or set it from a script on the same scene:

```gdscript
$BabbleDialogueManager.cast = {
	"Me": { "style": "sim", "own_voice_file": "res://voices/me.babble-voice.json" },
	"Fern": { "style": "sim", "voice": "hank", "pitch": 240 },
	"Bob": { "style": "grumble", "mood": "angry" },
	"Robot": { "style": "droid" },
	"Narrator": false,  # stays silent
}
```

- 😠 **Mood per line:** in Dialogue Manager `Bob: [#mood=angry] Go away.`, in Dialogic a portrait named after a mood (`happy`, `angry`, `sad`, `flirty`, `surprised`)
- 🎙️ **Recorded lines stay:** a line with a Dialogue Manager `[#voice=...]` tag or a Dialogic voice event plays its recording
- ⏩ **Little waiting:** the next lines render while one plays, so usually only the first line of a conversation waits for its voice (about half a second for a long line). A line right after a choice, or with a {{variable}} in it, can wait too

Tested with Dialogue Manager 4.2 and Dialogic 2.0-alpha-20 on every push (`tests/dialogue.mjs`).

### More

- 📣 **BabbleSpeaker signals:** `line_started(text)`, `syllable(index, text)`, `mouth(shape)`, `revealed(count)`, `line_finished`
- 📣 **Dialogue node signals:** `speaking(character, text)`, `syllable(character, index, text)`, `mouth(character, shape)`, `finished_speaking(character)`
- 🔧 **Without the node:** `BabbleEngine.render(text, options)` takes the same options as the web module in snake_case (`sample_rate`, `own_voice`) and returns `{ pcm, sample_rate, duration, syllables, reveal, mouth }`. `BabbleEngine.load_voice(text)` reads a voice file. A bad option prints an error and returns `{}`
- 🎯 **Same sound everywhere:** same text, options and seed give the same sound as the web module, sample for sample (`tests/godot.mjs` checks all 16 styles on every push). GDScript renders about 15 times slower than the browser, which is why the speaker uses a thread

## 🐾 Styles and voices

<p align="center"><img src="docs/art/styles.svg" alt="The 16 styles as cards, each with its critter and what it says for 'Hi! Do you want an apple?'" width="100%"></p>

| | Style | Name | Voices |
|---|---|---|---|
| 🐹 | `animal` | Critter Chatter | `fern`, `burt`, `pip`, `lowell`, `bleep` |
| 🗣️ | `sim` | Babblish | `lottie`, `ben`, `kiki`, `hank`, `whisper`, `bubs` |
| 🎪 | `vemmo` | Bloopa Doopa | `jesse`, `bram`, `mila` |
| 🐾 | `name` | Name Talk | `moki`, `grumbo`, `zee`, `lulu`, `bonk` |
| 🗡️ | `bark` | Grunts & Barks | `hero`, `heroine`, `elder`, `kid`, `brute` |
| 👹 | `grumble` | Grumble | `grok`, `moss`, `burly` |
| 🤖 | `gizmo` | Gizmo | `bolt`, `cog`, `unit9` |
| 🧚 | `sprite` | Sprite | `fae`, `wisp`, `glimmer` |
| 👻 | `ghost` | Spooky Whisper | `whisper`, `wail`, `hollow` |
| 🏘️ | `echo` | Echo Folk | `village`, `crowd`, `kids` |
| 📻 | `radio` | Mumble Radio | `dispatch`, `pilot`, `scout` |
| 👶 | `baby` | Babytalk | `tot`, `bubba`, `mini` |
| 🎐 | `tone` | Soft Tones | `clouds`, `softbubble`, `rain`, `breeze`, `hum`, `purr`, `wood`, `droplet`, `kalimba`, `felt`, `bubble`, `glass` |
| 💬 | `blip` | Text Blips | `pixel`, `tiny`, `boss`, `soft`, `typewriter` |
| 🛰️ | `droid` | Droid Chirps | `beebo`, `rollo`, `zapp`, `mini` |
| 🎺 | `instr` | Talking Instruments | `horn`, `trombone`, `choir`, `kazoo` |

## 🛠️ Repository

- `site/`: the tool as published on babble.wrongfloor.studio. Plain HTML and JavaScript, no build step. `site/src/engine.js` is the engine, shared by the tool and the web module
- `addons/babble_engine/`: the Godot 4 addon
- `tests/`: `node tests/check.mjs` (copy, links, headers) and `node tests/engine.mjs` (every voice renders, seeds repeat, WAV is valid). Or just `npm test`. With Godot installed, `GODOT=<path to the console exe> node tests/godot.mjs` compares the addon with the web module and `node tests/dialogue.mjs` (same `GODOT`, needs git) plays a conversation through Dialogue Manager and Dialogic
- `docs/art/`: the pictures in this README, the Asset Library icon (`icon.svg` → `icon.png`) and the Godot demo screenshot

## 📜 License

Code: **MIT**, see [`LICENSE`](LICENSE). Audio you make with Babble Engine is **yours to use, also commercially**. No credit needed, but a mention is always welcome 💛

<p align="center">Made with 🐹 by <a href="https://wrongfloor.studio"><b>Wrong Floor</b></a></p>
<p align="center">Also by us: <a href="https://chomp.wrongfloor.studio"><b>Chomp</b></a>, trim and split sounds for your game</p>

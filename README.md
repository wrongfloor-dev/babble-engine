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

**[Download babble-engine-godot.zip](https://github.com/wrongfloor-dev/babble-engine/releases/latest/download/babble-engine-godot.zip)** and unzip it in your project folder, or install it from the [Godot Asset Library](https://godotengine.org/asset-library/asset/5567) (AssetLib tab in the editor, search "Babble Engine"), or copy `addons/babble_engine` from this repo. There is no plugin to enable: you get the `BabbleSpeaker` and `BabbleMouth` nodes and `BabbleEngine`.

```gdscript
# BabbleSpeaker is an AudioStreamPlayer: pick style, voice and mood in the Inspector.
# A BabbleMouth with Source = the speaker moves your character's mouth along.
$Speaker.speak("Hi! Do you want an apple?")
```

<p align="center"><img src="docs/art/godot-demo.png" alt="Godot: Fern and Bob talk through Dialogue Manager. Fern's mouth is open in shape C while her line types out in the dialogue box; Bob waits with his mouth at rest." width="100%"></p>

- 👄 **Lip sync:** add a `BabbleMouth` node, set *Source* to the speaker and *Target* to your mouth: an `AnimatedSprite2D`/`3D` (animations named `A` … `H`, `X`, or frames in that order), a `Sprite2D`/`3D` sheet with the nine mouths in a row, a `TextureRect` with a texture per shape, or a 3D model with shape keys named after the shapes. [Step by step](#-lip-sync-step-by-step)
- ⌨️ **Typing text box:** set *Type Label* to a `Label` or `RichTextLabel` and the line types itself into it, in step with the voice
- 📣 **Signals:** `line_started(text)`, `syllable(index, text)`, `mouth(shape)`, `revealed(count)` and `line_finished`
- 🧵 **No stutter:** the speaker renders on a background thread and starts the line when it's ready
- ⏩ **No wait:** `prepare(text)` renders a coming line in the background, so `speak(text)` starts it at once
- 🎤 **Your own voice:** set *Own Voice File* to the `.babble-voice.json` from Export
- 🏛️ **Room:** add a Reverb effect to the speaker's audio bus
- 🧪 **Demo:** open `addons/babble_engine/demo/demo.tscn` and press F6: pick a style, voice and mood, and watch Fern's mouth take the shape of every sound; `talking_head.tscn` is the same in 3D
- 🔧 **Without the node:** `BabbleEngine.render(text, options)` takes the same options in snake_case (`sample_rate`, `own_voice`) and returns `{ pcm, sample_rate, duration, syllables, reveal, mouth }`. `BabbleEngine.load_voice(text)` reads a voice file. A bad option prints an error and returns `{}`

### 👄 Lip sync step by step

The mouth takes nine shapes, the same as [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync): **A** closed (m, b, p), **B** a little open with teeth (most consonants, ee), **C** open (e), **D** wide open (a), **E** round (o), **F** puckered (oo, w), **G** teeth on the lip (f, v), **H** tongue up (l) and **X** at rest. Six mouths are enough: turn off *Extended Shapes* and G shows as B, H as C, X as A.

**A 2D character**

1. Draw the mouths in one row in the order A B C D E F G H X and use the image as the texture of a `Sprite2D` with *Hframes* = 9 (or make an `AnimatedSprite2D` with animations named `A` … `X`)
2. Add a `BabbleSpeaker` and a `BabbleMouth` to the scene
3. Select the BabbleMouth: *Source* = the BabbleSpeaker, *Target* = the sprite
4. `$BabbleSpeaker.speak("Hi there!")`

**A 3D character**

1. In Blender, give the face shape keys named `A`, `B`, `C`, `D`, `E`, `F`, `G`, `H`, each the mouth in that shape. The model as it is counts as X. Export as .glb. Models from Ready Player Me and many VRM avatars already have the Oculus visemes (`viseme_PP`, `viseme_aa` …): BabbleMouth uses those as they are
2. Put the model in your scene, add a `BabbleSpeaker` and a `BabbleMouth`
3. Select the BabbleMouth: *Source* = the BabbleSpeaker, *Target* = the model. Every mesh inside it with those shape keys moves along, so separate teeth and tongue go too. *Blend Time* sets how smoothly it moves (0.06 s)
4. `$BabbleSpeaker.speak("Hi there!")`

Other names? Fill *Shape Names*, for example `{ "A": "mouth_closed", "D": "jaw_open" }`. A mouth that moves with a jaw bone instead of shape keys: connect the speaker's `mouth(shape)` signal and open the jaw yourself:

```gdscript
const OPEN = { "A": 0.0, "B": 0.1, "C": 0.3, "D": 0.5, "E": 0.35, "F": 0.15, "G": 0.1, "H": 0.25, "X": 0.0 }

func _ready():
	$BabbleSpeaker.mouth.connect(func(shape):
		var skel = $Model/Skeleton3D
		skel.set_bone_pose_rotation(skel.find_bone("jaw"), Quaternion(Vector3.RIGHT, OPEN[shape])))
```

To see it work: open `addons/babble_engine/demo/talking_head.tscn` and press F6, a 3D head built the same way.

<p align="center"><img src="docs/art/godot-3d.png" alt="The 3D demo: a yellow head with ears, its mouth wide open in shape D while it speaks" width="70%"></p>

### 💬 Dialogue Manager and Dialogic

Use [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) or [Dialogic 2](https://github.com/dialogic-godot/dialogic)? Add one node and every character talks in babble, with the text typing in step with the voice. Your dialogue files stay as they are.

**Dialogue Manager, step by step**

1. Put `addons/babble_engine` next to `addons/dialogue_manager` in your project
2. Make your own balloon if you haven't yet: *Project › Tools › Dialogue › Create Balloon…*, and open the balloon scene it makes
3. Add a `BabbleDialogueManager` node to the balloon (right-click the top node › *Add Child Node*). It finds the balloon's text box itself
4. Start your dialogue as you always do: every character now talks. `[wait]`, `[speed]`, inline mutations and skipping keep working

**Dialogic 2, step by step**

1. Put `addons/babble_engine` next to `addons/dialogic` in your project
2. Add a `BabbleDialogic` node to the scene that starts the timeline. Or, so it works in every scene: *Project › Project Settings › Globals › Autoload*, path `res://addons/babble_engine/dialogue/babble_dialogic.gd`
3. Start your timeline as you always do: every character now talks

**Mouths that move along:** give each character a `BabbleMouth`, set *Character* to the name as it is in your dialogue (`Fern`) and *Target* to its mouth (see [lip sync step by step](#-lip-sync-step-by-step)). Leave *Source* empty: the mouth finds the Babble node itself, also inside a balloon that only appears when the dialogue starts. Fern's mouth then moves only when Fern talks.

- 🎭 **A voice per character, no setup:** each name picks its own voice and made-up language from *Style*. To choose, fill *Cast* with name → options:

```gdscript
$BabbleDialogueManager.cast = {
	"Fern": { "style": "sim", "voice": "hank", "pitch": 240 },
	"Bob": { "style": "grumble", "mood": "angry" },
	"Robot": { "style": "droid" },
	"Narrator": false,  # stays silent
}
```

- 😠 **Mood per line:** Dialogue Manager `Bob: [#mood=angry] Go away.`; Dialogic: a portrait named after a mood (`happy`, `angry`, `sad`, `flirty`, `surprised`)
- 🎙️ **Recorded lines stay:** a line with a Dialogue Manager `[#voice=...]` tag or a Dialogic voice event plays its recording
- 📣 **Signals:** `mouth(character, shape)`, `syllable(character, index, text)`, `speaking(character, text)`, `finished_speaking(character)`
- ⏩ The next lines render in the background while one plays, so only the first line of a conversation waits for its voice (about half a second for a long line)

Tested with Dialogue Manager 4.2 and Dialogic 2.0-alpha-20 on every push (`tests/dialogue.mjs`).

Same text, options and seed give the same sound as the web module, sample for sample (`tests/godot.mjs` checks all 16 styles on every push). GDScript renders about 15 times slower than the browser, which is why the speaker uses a thread.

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

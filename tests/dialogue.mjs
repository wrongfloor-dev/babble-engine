// The dialogue plugin bridges with the real plugins: Dialogue Manager (BabbleDialogueManager) and Dialogic 2 (BabbleDialogic).
//   GODOT="path/to/Godot_console.exe" node tests/dialogue.mjs
// Clones both plugins at a fixed version into a temporary Godot project next to addons/babble_engine and plays a
// short conversation through each, headless. Needs git and network.
import { spawnSync } from 'child_process';
import fs from 'fs';
import os from 'os';
import path from 'path';
const root = new URL('..', import.meta.url).pathname.replace(/^\/(\w:)/, '$1');
const GODOT = process.env.GODOT || 'godot';
export const PLUGINS = [
  { name: 'Dialogue Manager', repo: 'https://github.com/nathanhoad/godot_dialogue_manager', tag: 'v4.2.0', folder: 'dialogue_manager',
    autoload: 'DialogueManager="*res://addons/dialogue_manager/dialogue_manager.gd"', test: 'dm' },
  { name: 'Dialogic', repo: 'https://github.com/dialogic-godot/dialogic', tag: '2.0-alpha-20', folder: 'dialogic',
    autoload: 'Dialogic="*res://addons/dialogic/Core/DialogicGameHandler.gd"', test: 'dialogic' },
];

let problems = 0;
const fail = (what, msg) => { problems++; console.log(`[${what}] ${msg}`) };
const cache = fs.mkdtempSync(path.join(os.tmpdir(), 'babble-plugins-'));
for (const p of PLUGINS) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), `babble-${p.test}-`));
  const src = path.join(cache, p.test);
  const g = spawnSync('git', ['clone', '-q', '--depth', '1', '--branch', p.tag, p.repo, src], { encoding: 'utf8' });
  if (g.status) { fail(p.test, `git clone: ${g.stderr}`); continue }
  fs.cpSync(path.join(root, 'addons/babble_engine'), path.join(dir, 'addons/babble_engine'), { recursive: true });
  fs.cpSync(path.join(src, 'addons', p.folder), path.join(dir, 'addons', p.folder), { recursive: true });
  fs.copyFileSync(path.join(root, `tests/godot/${p.test}_test.gd`), path.join(dir, 'test.gd'));
  fs.writeFileSync(path.join(dir, 'test.tscn'), '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://test.gd" id="1"]\n\n[node name="Test" type="Node"]\nscript = ExtResource("1")\n');
  fs.writeFileSync(path.join(dir, 'project.godot'), `config_version=5\n\n[application]\nconfig/name="babble-${p.test}"\nrun/main_scene="res://test.tscn"\n\n[autoload]\n${p.autoload}\n\n[editor_plugins]\nenabled=PackedStringArray("res://addons/${p.folder}/plugin.cfg")\n`);
  fs.mkdirSync(path.join(dir, 'out'));
  const run = args => { const r = spawnSync(GODOT, ['--headless', '--path', dir, ...args], { encoding: 'utf8', timeout: 300000 }); if (r.error) throw r.error; return (r.stdout || '') + (r.stderr || '') };
  run(['--import', '--quit-after', '2']);
  const log = run(['res://test.tscn']);
  const out = path.join(dir, `out/${p.test}.json`);
  if (/Parse Error|SCRIPT ERROR|BabbleDialog/.test(log) || !fs.existsSync(out)) { fail(p.test, `run failed (${dir}):\n${log.split('\n').filter(l => /ERROR|Error|at: /.test(l)).slice(0, 30).join('\n')}`); continue }
  const r = JSON.parse(fs.readFileSync(out, 'utf8'));
  const lines = r.lines;
  if (!r.ended) fail(p.test, 'the dialogue never ended');
  if (lines.length !== 4) { fail(p.test, `${lines.length} lines: ${JSON.stringify(lines)}`); continue }
  const who = lines.map(l => l.who ?? null);
  if (JSON.stringify(who) !== JSON.stringify(['Fern', 'Bob', null, 'Fern'])) fail(p.test, `speakers ${JSON.stringify(who)}`);
  if (lines[0].style !== 'sim' || lines[1].style !== 'grumble') fail(p.test, `styles ${lines[0].style}, ${lines[1].style}`);
  if (lines[1].mood !== 'angry' || lines[0].mood !== 'neutral') fail(p.test, `moods ${lines[0].mood}, ${lines[1].mood}`);
  for (const [i, l] of lines.entries()) {
    if (!l.who) continue;
    if (l.text !== l.text_shown) fail(p.test, `line ${i}: spoke "${l.text}", showed "${l.text_shown}"`);
    // the text finishes about when the last word is said (headless audio has no output latency)
    const late = l.typed - (l.voice_at + l.last_reveal);
    if (Math.abs(late) > 0.35) fail(p.test, `line ${i}: text done ${late.toFixed(2)} s after the last word (voice ${l.length.toFixed(2)} s)`);
    // the first line waits for its render; the next ones were rendered ahead while the one before played
    if (l.voice_at - l.start > (i ? 0.15 : 1.0)) fail(p.test, `line ${i}: voice started ${(l.voice_at - l.start).toFixed(2)} s after the line`);
  }
  for (const [i, l] of lines.entries()) for (const w of ['Fern', 'Bob'])
    if ((l[w + '_moves'] || 0) > 0 !== (l.who === w)) fail(p.test, `line ${i} (${l.who || 'narration'}): ${w}'s mouth moved ${l[w + '_moves'] || 0} times`);
  if (JSON.stringify(r.end_frames) !== '[8,8]') fail(p.test, `mouths at the end: frames ${r.end_frames}`);
  if (p.test === 'dm' && lines.some(l => Math.abs(l.step_after - 0.02) > 1e-9)) fail(p.test, `seconds_per_step not restored: ${lines.map(l => l.step_after)}`);
  if (p.test === 'dialogic' && lines.some(l => l.speed_after > 1)) fail(p.test, `letter speed not restored: ${lines.map(l => l.speed_after)}`);
  console.log(`${p.name} ${p.tag}: ` + lines.map(l => l.who ? `${l.who} ${l.length.toFixed(2)} s voice after ${(l.voice_at - l.start).toFixed(2)} s, text done ${(l.typed - l.voice_at - l.last_reveal).toFixed(2)} s after the last word` : 'narration silent').join('; '));
  fs.rmSync(dir, { recursive: true, force: true });
}
fs.rmSync(cache, { recursive: true, force: true });
if (problems) { console.log(`\n${problems} problem(s)`); process.exit(1) }
console.log('dialogue ok: both plugins speak every character line in step with the text');

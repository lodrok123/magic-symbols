#!/usr/bin/env node
// Reads a game's folder and counts what the catalogue can detect. Changes nothing, sends nothing, needs no install.
//   node scan.mjs [game folder] [--json=out.json] [--store=page.txt] [--title="Name of the game"] [--max=1500] [--omit=folder,folder] [--all]
// A hit is a place to look, not a verdict: the counts say how often, never why. What it could not read is printed at the end.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { load, matcher, readJson } from './lib.mjs';
import { audioTags, hue, picture, png, sound, wav } from './media.mjs';

const args = process.argv.slice(2);
const opt = (name, fallback = '') => (args.find(a => a.startsWith(`--${name}=`)) || '').split('=').slice(1).join('=') || fallback;
const root = path.resolve(args.find(a => !a.startsWith('--')) || '.');
if (!fs.existsSync(root)) { console.error(`No such folder: ${root}`); process.exit(1); }
const MAX = Number(opt('max', '1500'));
const catalog = load();

// ---------- files
// Folders of the engine and of other people. When git answers it has already left out what the project ignores.
const THEIRS = /(?:^|\/)(?:\.[^/]+|node_modules|addons|vendor|third[_-]?party|__pycache__)(?:\/|$)/i;
const SKIP = /(?:^|\/)(?:\.[^/]+|node_modules|addons|vendor|third[_-]?party|build|builds|dist|out|bin|obj|exports?|Library|Temp|Logs|Packages|ProjectSettings|Intermediate|Saved|DerivedDataCache|Binaries|target|venv|__pycache__|coverage)(?:\/|$)/i;
const NOT_SHIPPED = /(?:^|\/)(?:docs?|tests?|tools?|scripts\/(?:dev|build|tools)|ci|archive|references?|sources?_art|aseprite|psd|raw|concepts?|probes?|benchmarks?|debug|[\w-]*history|checks)(?:\/|$)|[._-](?:test|spec|probe)\.\w+$|(?:^|[._/-])(?:log|changelog|credits?|manifest|licen[cs]es?)\.(?:csv|tsv|json|txt|ya?ml)$/i;
// Carpetas de trabajo de Magic Symbols, solo en la raiz. --omit=a,b deja fuera otras; --all las incluye todas.
const WORKSHOP = /^(?:herramientas|referencias|laboratorios|respaldos|resultados|output|videos|diario3d|render studio|pruebas)\//i;
const omit = opt('omit').split(',').map(s => s.trim().replace(/[\\/]+$/, '').toLowerCase()).filter(Boolean);
const notShipped = f => NOT_SHIPPED.test(f) || !args.includes('--all') && WORKSHOP.test(f) || omit.some(o => f.toLowerCase().startsWith(o + '/'));
function walk(dir, out = []) {
	for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
		const full = path.join(dir, e.name), rel = path.relative(root, full).replace(/\\/g, '/');
		if (SKIP.test(rel)) continue;
		if (e.isDirectory()) walk(full, out); else if (e.isFile()) out.push(rel);
	}
	return out;
}
let files;
try {
	files = execFileSync('git', ['-C', root, 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], { encoding: 'utf8', maxBuffer: 1e9, stdio: ['ignore', 'pipe', 'ignore'] })
		.split('\0').filter(f => f && !THEIRS.test(f) && fs.existsSync(path.join(root, f)));
	if (!files.length) throw 0;
} catch { files = walk(root); }
files = [...new Set(files)];
const aside = files.filter(notShipped);
files = files.filter(f => !notShipped(f));
const ext = f => path.extname(f).slice(1).toLowerCase();

// ---------- the words of the game
const CODE = { gd: '#', cs: '//', js: '//', mjs: '//', ts: '//', jsx: '//', tsx: '//', lua: '--', py: '#', rpy: '#', rb: '#', rs: '//', cpp: '//', h: '//', hx: '//', gml: '//', kt: '//', java: '//', swift: '//', go: '//', vue: '//', svelte: '//' };
const DATA = new Set(['json', 'json5', 'csv', 'tsv', 'po', 'pot', 'yaml', 'yml', 'toml', 'tscn', 'tres', 'cfg', 'ink', 'yarn', 'dialogue', 'html', 'htm', 'xml', 'strings', 'resx', 'ron', 'twee']);
const lines = [];   // Everything a player may read: { file, line, text, name }
const styles = [];  // Code and style lines, for the measures of the interface.
let unread = 0;
// Is this string for a player, or for the machine? Paths, keys, identifiers and formats are for the machine.
const spoken = s => /\p{L}{2}/u.test(s) && !/^(?:res|user|uid|https?|file|data):|^[#.@/\\]|[\\/][\w-]+\.\w{2,4}$|^[\w-]+\.\w{2,5}$/.test(s) && !/[{};]\s*$|=>|\bfunction\b|^\s*(?:SELECT|INSERT)\b/.test(s)
	&& (/\s/.test(s.trim()) ? !/^[a-z0-9_:. /-]+$/.test(s) || /^[a-z' ]{12,}$/.test(s) : /^\p{Lu}[\p{L}'’-]{2,}[.!?…]?$/u.test(s) || /^\p{Lu}{4,}$/u.test(s));
const put = (file, line, text) => { const t = text.replace(/\\n/g, ' ').replace(/\\(["'])/g, '$1').trim(); if (t.length < 2000 && spoken(t)) lines.push({ file, line, text: t, name: !/\s/.test(t) || t.split(/\s+/).length <= 3 && /^\p{Lu}/u.test(t) && !/[.!?]$/.test(t) }); };
// Fields where a team keeps its own notes: about the asset, never shown to a player.
const NOTES = /^_|^(?:notes?|comments?|source|sources|prompt|licen[cs]e|author|by|made_by|origin|about|usage|url|path|file|generator|tool|todo)$/i;
const STRING = /"((?:[^"\\\n]|\\.)*)"|'((?:[^'\\\n]|\\.)*)'|`((?:[^`\\]|\\.)*)`/g;
function read(file) {
	const kind = ext(file);
	if (!CODE[kind] && !DATA.has(kind) && !['css', 'scss', 'less', 'uss'].includes(kind)) return;
	const full = path.join(root, file);
	if (fs.statSync(full).size > 6e6) { unread++; return; }
	const text = fs.readFileSync(full, 'utf8').replace(/^\uFEFF/, '');
	const rows = text.split(/\r?\n/);
	styles.push({ file, kind, rows });
	if (['css', 'scss', 'less', 'uss'].includes(kind)) return;
	if (kind === 'json') {
		let value; try { value = JSON.parse(text); } catch { value = null; }
		if (value !== null) {
			let from = 0;
			const visit = v => {
				if (typeof v === 'string') { const key = JSON.stringify(v), at = text.indexOf(key, from); if (at >= 0) from = at; put(file, at < 0 ? 1 : text.slice(0, at).split('\n').length, v); }
				else if (v && typeof v === 'object') for (const [k, x] of Object.entries(v)) if (Array.isArray(v) || !NOTES.test(k)) visit(x);
			};
			if (rows.length < 40_000 && text.length < 2e6) visit(value); else unread++;
			return;
		}
	}
	if (['ink', 'yarn', 'dialogue', 'twee'].includes(kind)) return rows.forEach((r, i) => { if (!/^\s*(?:\/\/|#|VAR|===|->|<<|title:|---)/.test(r)) put(file, i + 1, r.replace(/^\s*(?:[*+-]+|\w+:)\s*/, '')); });
	if (['csv', 'tsv'].includes(kind)) return rows.forEach((r, i) => r.split(kind === 'csv' ? /,(?=(?:[^"]*"[^"]*")*[^"]*$)/ : '\t').forEach(c => put(file, i + 1, c.replace(/^"|"$/g, '').replace(/""/g, '"'))));
	const comment = CODE[kind];
	rows.forEach((r, i) => {
		if (/\b(?:print|push_error|push_warning|printerr|assert|console\.\w+|Debug\.Log\w*|logger?\.\w+|throw|raise|import|require|preload|load)\b\s*[( ]/.test(r)) return;   // For the developer, not for the player.
		let code = r;
		if (comment) { let quote = ''; for (let c = 0; c < r.length; c++) { if (quote) { if (r[c] === '\\') c++; else if (r[c] === quote) quote = ''; } else if (/["'`]/.test(r[c])) quote = r[c]; else if (r.startsWith(comment, c)) { code = r.slice(0, c); break; } } }
		for (const m of code.matchAll(STRING)) put(file, i + 1, m[1] ?? m[2] ?? m[3] ?? '');
		if (['html', 'htm', 'jsx', 'tsx', 'vue', 'svelte'].includes(kind)) for (const m of code.matchAll(/>([^<>{}]{2,})</g)) put(file, i + 1, m[1]);
	});
}
for (const f of files) { try { read(f); } catch { unread++; } }
const words = lines.reduce((n, l) => n + l.text.split(/\s+/).length, 0);

// ---------- the words of the catalogue
const project = files.filter(f => /^(?:[^/]+\/)?(?:project\.godot|package\.json)$/.test(f)).sort((a, b) => a.endsWith('.json') - b.endsWith('.json') || a.length - b.length).map(f => path.join(root, f)).map(f => (fs.readFileSync(f, 'utf8').match(/config\/name="([^"]+)"/) || fs.readFileSync(f, 'utf8').match(/"(?:productName|name)":\s*"([^"]+)"/) || [])[1]).find(Boolean);
const title = opt('title', project || path.basename(root));
const store = opt('store') ? fs.readFileSync(opt('store'), 'utf8').split(/\r?\n/).filter(Boolean).map((text, i) => ({ file: path.basename(opt('store')), line: i + 1, text })) : [];
const declaredFile = [path.join(root, '.deslop-game.json')].find(fs.existsSync);
const declared = declaredFile ? readJson(declaredFile).declared || [] : [];
const results = new Map();
const report = (id, part) => { const p = catalog.patterns.find(x => x.id === id); if (p && p.status !== 'retired') results.set(id, { id, area: p.area, title: p.title, status: p.status, fine_when: p.fine_when, ...results.get(id), ...part }); };
for (const p of catalog.patterns) {
	if (!p.detect || p.status === 'retired' || !p.detect.words && !p.detect.regex) continue;
	const test = matcher(p.detect), hits = [], where = new Set(p.detect.in);
	const look = (list, label) => { for (const l of list) { const found = test(l.text); if (found.length) hits.push({ at: l.line ? `${l.file}:${l.line}` : l.file, file: l.file, text: l.text.slice(0, 140), found: found.map(f => f.word), label }); } };
	if (where.has('text')) look(lines, 'text'); else if (where.has('names')) look(lines.filter(l => l.name), 'name');
	if (where.has('files')) look(files.filter(f => !/\.(?:import|uid|meta)$/.test(f)).map(f => ({ file: f, text: path.basename(f) })), 'file name');
	if (where.has('title')) look([{ file: 'the title', text: title }], 'title');
	if (where.has('store')) look(store, 'store page');
	const rules = declared.filter(d => d.id === p.id);
	const isDeclared = h => rules.some(d => (!d.words || h.found.every(w => d.words.some(x => w.startsWith(x.toLowerCase())))) && (!d.where || d.where.some(w => h.file.startsWith(w.replace(/\*+$/, '')))));
	const open = hits.filter(h => !isDeclared(h));
	if (!hits.length) continue;
	const tally = {};
	for (const h of open) for (const w of h.found) tally[w] = (tally[w] || 0) + 1;
	report(p.id, { hits: open.length, declared: hits.length - open.length, because: rules[0]?.because, files: new Set(open.map(h => h.file)).size, tally: Object.entries(tally).sort((a, b) => b[1] - a[1]).slice(0, 8), examples: pick(open), spread: p.detect.spread });
}
// Examples from as many different files as possible.
function pick(hits, n = 6) { const seen = new Map(); for (const h of hits) if (!seen.has(h.file)) seen.set(h.file, h); return [...seen.values(), ...hits.filter(h => seen.get(h.file) !== h)].slice(0, n).map(h => ({ at: h.at, text: h.text })); }

// ---------- the interface, from styles and code
const facts = {};
const tune = (id, hits, examples, note) => { if (hits) report(id, { hits, examples: examples.slice(0, 6), note }); };
{
	const radius = {}, stripes = [], gradients = [], glows = [], glass = [], poor = [], teals = [];
	let tweens = 0, eased = 0, linear = 0, web = 0;
	const rgb = hex => { let h = hex.replace('#', ''); if (h.length === 3 || h.length === 4) h = [...h].map(c => c + c).join(''); return [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16)); };
	const lum = c => { const [r, g, b] = c.map(v => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
	const isTeal = c => { const x = hue(...c); return x.h >= 165 && x.h < 195 && x.s > 0.3 && x.v > 0.2; };
	for (const { file, kind, rows } of styles) {
		let colour = null, back = null, box = null;
		const closeBox = () => { if (box && box.left > 2 && !box.other) stripes.push({ at: `${file}:${box.line}`, text: `border on the left only, ${box.left} px` }); box = null; };
		rows.forEach((r, i) => {
			const at = `${file}:${i + 1}`, note = text => ({ at, text: text.trim().slice(0, 120) });
			for (const m of r.matchAll(/(?:border-radius|borderRadius)["']?\s*[:=]\s*["'{]*\s*([\d.]+)(px|rem|em|%)?|set_corner_radius_all\((\d+)\)|corner_radius_top_left\s*=\s*(\d+)/g)) { const v = m[1] ? m[1] + (m[2] || 'px') : (m[3] || m[4]) + 'px'; if (parseFloat(v)) radius[v] = (radius[v] || 0) + 1; if (m[1]) web++; }
			if (/border-left(?:-width)?\s*:\s*[3-9]px|border-left:\s*(?:[3-9]|1\d)px solid|borderLeft["']?\s*:\s*["'][3-9]px/.test(r)) stripes.push(note(r));
			if (/type="StyleBoxFlat"|StyleBoxFlat\.new/.test(r)) { closeBox(); box = { left: 0, other: 0, line: i + 1 }; }
			else if (box && /^\[/.test(r)) closeBox();
			if (box) { const m = r.match(/border_width_(left|top|right|bottom)\s*=\s*(\d+)/); if (m) m[1] === 'left' ? box.left = +m[2] : box.other += +m[2]; }
			if (/gradient/i.test(r)) { const list = [...r.matchAll(/#[0-9a-f]{6}\b|#[0-9a-f]{3}\b/gi)].map(m => rgb(m[0])); if (list.filter(c => { const x = hue(...c); return x.h >= 225 && x.h < 300 && x.s > 0.3; }).length >= 2 || /from-(?:purple|violet|indigo)-\d+.*to-(?:purple|violet|blue|pink)-\d+/.test(r)) gradients.push(note(r)); if (list.some(isTeal)) teals.push(note(r)); }
			if (/(?:box|text)-shadow\s*:[^;]*\b0 0 (?:[89]|\d\d+)px|filter\s*:\s*drop-shadow|glow_enabled\s*=\s*true|shadowBlur\s*=\s*[1-9]|UnrealBloomPass/.test(r)) glows.push(note(r));
			if (/backdrop-filter\s*:\s*blur|backdrop-blur/.test(r)) glass.push(note(r));
			for (const m of r.matchAll(/#[0-9a-f]{6}\b/gi)) if (isTeal(rgb(m[0]))) teals.push(note(r));
			if (/tween_property\(|\.tween_method\(|gsap\.|new TWEEN|\.DO[A-Z]\w+\(/.test(r)) { tweens++; if (/set_trans|set_ease|\bease\s*:|\.easing\(|SetEase/.test(rows.slice(Math.max(0, i - 6), i + 4).join(' '))) eased++; }
			if (/(?:transition|animation)[^;]*\blinear\b/.test(r)) linear++;
			if (kind === 'css' || kind === 'scss' || kind === 'html' || kind === 'uss') {
				if (/[{}]/.test(r)) colour = back = null;
				const c = r.match(/(?:^|[^-])\bcolor\s*:\s*(#[0-9a-f]{3,6})\b/i), k = r.match(/background(?:-color)?\s*:\s*(#[0-9a-f]{3,6})\b/i);
				if (c) colour = rgb(c[1]); if (k) back = rgb(k[1]);
				if (colour && back && (c || k)) { const [a, b] = [lum(colour), lum(back)].sort((x, y) => y - x), ratio = (a + 0.05) / (b + 0.05); if (ratio < 4.5) poor.push({ at, text: `contrast ${ratio.toFixed(1)}:1` }); }
			}
		});
		closeBox();
	}
	const total = Object.values(radius).reduce((a, b) => a + b, 0), top = Object.entries(radius).sort((a, b) => b[1] - a[1])[0];
	facts.radius = radius; facts.tweens = { tweens, eased };
	if (total >= 6 && top[1] / total > 0.6) tune('one-radius', top[1], [], `${top[0]} on ${top[1]} of ${total} rounded shapes`);
	if (web >= 12 && (stripes.length || glows.length || glass.length || gradients.length)) tune('web-page-in-a-game', web, [], `${web} rounded boxes in web styles, next to ${[stripes.length && 'stripes', glows.length && 'glow', glass.length && 'glass', gradients.length && 'purple gradients'].filter(Boolean).join(', ')}`);
	tune('striped-card', stripes.length, stripes, 'from styles in the files: check that a screen uses them'); tune('purple-gradient', gradients.length, gradients); tune('teal', teals.length, teals, 'teal colours written in code or styles'); tune('glow-and-neon', glows.length, glows); tune('glass-panels', glass.length, glass); tune('grey-on-grey', poor.length, poor, 'colour and background of the same rule only');
	if (tweens + linear >= 6 && (tweens - eased + linear) / (tweens + linear) > 0.6) tune('default-feel', tweens - eased + linear, [], `${tweens - eased + linear} of ${tweens + linear} movements at constant speed`);
	const emoji = lines.filter(l => /[\u{1F300}-\u{1FAFF}\u{2694}\u{2764}\u{26A1}\u{2B50}\u{1F5E1}]/u.test(l.text));
	tune('emoji-icons', emoji.length, pick(emoji.map(l => ({ ...l, at: `${l.file}:${l.line}` }))));
	const temp = files.filter(f => /(?:^|[_\-. /])(?:temp|tmp|temporal|provisional|borrador|relleno|prueba\d*|sin[_-]?titulo|placeholder|dummy|test\d*|untitled|generated|gemini|midjourney|dalle|firefly|chatgpt|final[_-]?\d+)(?:[_\-. ]|$)/i.test(path.basename(f)) && /^(?:png|jpe?g|webp|wav|ogg|mp3|glb|gltf|fbx|obj)$/.test(ext(f)));
	tune('stand-ins-shipped', temp.length, temp.map(f => ({ at: f, text: 'by its file name' })));
}

// ---------- pictures
const sample = list => list.length <= MAX ? list : Array.from({ length: MAX }, (_, i) => list[Math.floor(i * list.length / MAX)]);
const pngs = files.filter(f => ext(f) === 'png'), seen = [];
for (const f of sample(pngs)) { try { const img = png(path.join(root, f)); if (img) seen.push({ file: f, ...picture(img) }); } catch { /* Counted below as not read. */ } }
{
	const drawn = seen.filter(p => p.solid > 16), small = drawn.filter(p => p.w <= 192 && p.h <= 192), pixel = small.filter(p => p.colours <= 64 && p.partial < 0.05);
	facts.pictures = { found: pngs.length, read: seen.length, small: small.length, looks_like_pixel_art: pixel.length };
	if (pixel.length >= 8 && pixel.length > small.length / 2) {
		const scales = {}; for (const p of pixel.filter(p => p.colours > 2)) (scales[p.scale] ||= []).push(p.file);
		const main = Object.entries(scales).sort((a, b) => b[1].length - a[1].length)[0], other = Object.entries(scales).filter(([k]) => k !== main[0]);
		facts.pictures.pixel_sizes = Object.fromEntries(Object.entries(scales).map(([k, v]) => [`${k}x`, v.length]));
		const odd = other.flatMap(([k, v]) => v.map(f => ({ at: f, file: f, text: `drawn at ${k}x, most are at ${main[0]}x` })));
		if (odd.length) tune('mixels', odd.length, pick(odd), 'sprites saved at another pixel size; what the engine scales or rotates has to be looked at on screen');
		const soft = small.filter(p => p.colours > 96 && p.colours > p.solid * 0.12 || p.partial > 0.2 && p.colours > 24);
		tune('soft-pixels', soft.length, soft.map(p => ({ at: p.file, text: `${p.w}x${p.h}, ${p.colours} colours, ${Math.round(p.partial * 100)}% half transparent` })), `of ${small.length} small pictures`);
	}
	const key = drawn.filter(p => p.key > 0.2);
	tune('raw-key-colour', key.length, key.map(p => ({ at: p.file, text: `${Math.round(p.key * 100)}% key colour` })));
	const covers = drawn.filter(p => p.w >= 300 && /title|titulo|portada|cartel|cover|capsule|logo|banner|key[_-]?art|splash|menu/i.test(p.file));
	facts.covers = covers.slice(0, 12).map(p => ({ file: p.file, teal: +p.teal.toFixed(2), orange: +p.orange.toFixed(2), yellow: +p.yellow.toFixed(2), purple: +p.purple.toFixed(2) }));
	const tealCovers = covers.filter(p => p.coloured > 0.1 && (p.teal > 0.4 || p.teal > 0.2 && p.orange > 0.2)), yellow = covers.filter(p => p.coloured > 0.2 && p.yellow > 0.5);
	if (tealCovers.length) report('teal', { hits: (results.get('teal')?.hits || 0) + tealCovers.length, examples: [...tealCovers.map(p => ({ at: p.file, text: `${Math.round(p.teal * 100)}% of its colour is teal, ${Math.round(p.orange * 100)}% orange` })), ...(results.get('teal')?.examples || [])].slice(0, 6) });
	tune('yellow-wash', yellow.length, yellow.map(p => ({ at: p.file, text: `${Math.round(p.yellow * 100)}% of its colour is yellow` })));
}

// ---------- sound
const wavs = files.filter(f => ext(f) === 'wav'), heard = [];
for (const f of sample(wavs)) { try { const c = wav(path.join(root, f)); if (c) heard.push({ file: f, ...sound(c) }); } catch { /* Counted below as not read. */ } }
{
	const audible = heard.filter(h => !h.silent && h.seconds < 6), ring = audible.filter(h => h.ringing);
	const synth = styles.flatMap(({ file, kind, rows }) => CODE[kind] ? rows.flatMap((r, i) => /createOscillator|AudioStreamGenerator\b|new Tone\.|jsfxr|zzfx|AudioStreamWAV\.new\(|AudioClip\.Create\(/.test(r) ? [{ at: `${file}:${i + 1}`, text: r.trim().slice(0, 100) }] : []) : []);
	facts.sounds = { wav: wavs.length, measured: audible.length, ringing: ring.length, not_decoded: files.filter(f => /^(?:ogg|mp3|flac|m4a|opus)$/.test(ext(f))).length, made_in_code: synth.length };
	if (ring.length >= 3 && ring.length / audible.length > 0.08) tune('bell-sounds', ring.length, ring.sort((a, b) => b.tail - a.tail).map(h => ({ at: h.file, text: `clean tone at ${h.tone} Hz that rings for ${h.tail.toFixed(2)} s` })), `${ring.length} of ${audible.length} short sounds ring like a bell`);
	const tonal = audible.filter(h => h.tonal > 0.8);
	const pure = audible.length >= 10 && tonal.length / audible.length > 0.6;
	if (pure || synth.length) tune('one-synth', pure ? tonal.length : synth.length, synth, [pure && `${tonal.length} of ${audible.length} sounds are almost pure tone`, synth.length && `${synth.length} places build sound in code: listen to whether they share a voice`].filter(Boolean).join('; '));
	const tagged = files.filter(f => /^(?:wav|ogg|mp3|flac|m4a|opus)$/.test(ext(f))).flatMap(f => { const t = audioTags(path.join(root, f)); return t ? [{ at: f, text: `its data mentions "${t}"` }] : []; });
	tune('undisclosed-music', tagged.length, tagged);
}

// ---------- meshes
{
	const dense = [];
	for (const f of files.filter(f => ext(f) === 'glb')) { try {
		const b = fs.readFileSync(path.join(root, f)), g = JSON.parse(b.toString('utf8', 20, 20 + b.readUInt32LE(12)));
		const n = (g.meshes || []).flatMap(m => m.primitives).reduce((a, p) => a + (g.accessors[p.indices ?? p.attributes.POSITION]?.count || 0) / 3, 0);
		if (n > 40_000) dense.push({ at: f, text: `${Math.round(n)} triangles, ${(g.skins || []).length ? 'with' : 'no'} skeleton` });
	} catch { unread++; } }
	tune('dense-blob', dense.length, dense, 'only GLB files are read');
}

// ---------- what it says
const longest = [...lines].sort((a, b) => b.text.length - a.text.length).slice(0, 8).map(l => ({ at: `${l.file}:${l.line}`, words: l.text.split(/\s+/).length, text: l.text.slice(0, 160) }));
const repeated = Object.entries(lines.filter(l => l.text.split(/\s+/).length >= 3).reduce((a, l) => { (a[l.text] ||= new Set()).add(l.file); return a; }, {})).filter(([, s]) => s.size >= 3).sort((a, b) => b[1].size - a[1].size).slice(0, 8).map(([text, s]) => ({ text: text.slice(0, 120), files: s.size }));
const all = [...results.values()].sort((a, b) => (b.hits > 0) - (a.hits > 0) || (a.status === 'watch') - (b.status === 'watch') || b.hits - a.hits);
const byEye = catalog.patterns.filter(p => p.status !== 'retired' && !p.detect).map(p => p.id);
const out = { game: title, catalog: { updated: catalog.updated, from: catalog.from }, read: { files: files.length, aside: aside.length, lines: lines.length, words, not_read: unread }, facts, findings: all, longest, repeated, by_eye: byEye };
if (opt('json')) fs.writeFileSync(opt('json'), JSON.stringify(out, null, '\t'));
console.log(`${title}: ${files.length} files, ${lines.length} strings a player may read, ${words} words. Catalogue of ${catalog.updated}.`);
console.log('A hit is a place to look. It does not say that AI made it, nor that it is wrong.\n');
for (const f of all.filter(f => f.hits)) {
	const rate = words && f.tally ? `, ${(f.hits / words * 1000).toFixed(1)} per 1,000 words` : '';
	console.log(`${f.id} [${f.area}${f.status === 'watch' ? ', on watch' : ''}]  ${f.hits} hit${f.hits === 1 ? '' : 's'}${f.files ? ` in ${f.files} file${f.files === 1 ? '' : 's'}${rate}` : ''}${f.declared ? `, and ${f.declared} declared` : ''}`);
	if (f.note) console.log(`    ${f.note}`);
	if (f.tally?.length > 1) console.log(`    ${f.tally.map(([w, n]) => `${w} ${n}`).join(', ')}`);
	for (const e of (f.examples || []).slice(0, 4)) console.log(`    ${e.at}  ${e.text}`);
}
const quiet = all.filter(f => !f.hits && f.declared);
if (quiet.length) console.log(`\nDeclared by the owner and left alone: ${quiet.map(f => `${f.id} (${f.declared}${f.because ? `: ${f.because}` : ''})`).join('; ')}`);
if (repeated.length) { console.log('\nThe same sentence in several files'); for (const r of repeated) console.log(`    ${r.files} files  ${r.text}`); }
console.log('\nThe longest texts'); for (const l of longest.slice(0, 5)) console.log(`    ${l.words} words  ${l.at}  ${l.text}`);
console.log(`\nMeasured: ${JSON.stringify(facts.pictures || {})} ${JSON.stringify(facts.sounds || {})}`);
console.log(`Not read: ${unread} files too large or damaged, ${pngs.length - seen.length} PNG, ${wavs.length - heard.length} WAV, ${facts.sounds?.not_decoded || 0} compressed sounds (only their labels), other picture formats, 3D scenes except GLB. Left out as not shipped: ${aside.length} files: ${[...aside.reduce((m, f) => m.set(f.includes('/') ? f.split('/')[0] : '(root)', (m.get(f.includes('/') ? f.split('/')[0] : '(root)') || 0) + 1), new Map())].map(([d, n]) => `${d} ${n}`).join(', ') || 'none'}.`);
console.log(`\nOnly your eyes and ears can check these: ${byEye.join(', ')}`);

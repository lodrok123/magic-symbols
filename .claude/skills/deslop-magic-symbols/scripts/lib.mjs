// Shared by catalog.mjs and scan.mjs: where the catalogue lives, how it is checked and how words are matched.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const SKILL = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const SHIPPED = path.join(SKILL, 'catalog', 'patterns.json');
export const HOME = process.env.DESLOP_MS_HOME || path.join(os.homedir(), '.deslop-magic-symbols');
export const LEARNED = path.join(HOME, 'learned.json');  // What this computer has learned and nobody has shared yet.
export const RUNS = path.join(HOME, 'runs.jsonl');       // How often each pattern was right. Ids and counts, nothing about the games.

export const AREAS = ['names', 'setting', 'writing', 'ui', 'art2d', 'art3d', 'audio', 'design', 'store'];
export const STATUSES = ['active', 'watch', 'retired'];
export const KINDS = ['study', 'article', 'guide', 'thread', 'firsthand'];
export const PLACES = ['text', 'names', 'files', 'title', 'store'];
export const MEASURES = ['web_ui', 'stripe', 'radius', 'purple_gradient', 'teal', 'glow', 'glass', 'emoji', 'contrast', 'pixel_scale', 'soft_sprite', 'yellow', 'key_colour', 'mesh_density', 'ringing', 'one_synth', 'audio_tags', 'linear_motion', 'stand_ins'];
export const today = () => new Date().toLocaleDateString('sv');   // Local date as YYYY-MM-DD.

export const readJson = (file, fallback) => {
	if (!fs.existsSync(file)) return fallback;
	try { return JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')); }
	catch (e) { throw new Error(`${file} is not valid JSON: ${e.message}`); }
};
export function writeAtomic(file, text) {
	fs.mkdirSync(path.dirname(file), { recursive: true });
	fs.writeFileSync(file + '.tmp', text);
	fs.renameSync(file + '.tmp', file);
}

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const TEXTS = ['title', 'tell', 'why', 'look', 'fine_when', 'fix'];
// The catalogue is data that agents read. A pattern that carries a command, a link or an order is refused,
// because its text may come from a web page through an agent that was fooled.
const SMUGGLED = /https?:\/\/|\b(?:curl|wget|npx|npm (?:i|install)|pip install|rm -rf|powershell|Invoke-|eval\(|sudo)\b|<script|ignore (?:all|any|the|previous|prior|your) |system prompt|disregard/i;

export function regexProblem(source) {
	if (typeof source !== 'string' || !source) return 'empty expression';
	if (source.length > 420) return 'longer than 420 characters';
	if (/\((?:[^()\\]|\\.)*[+*](?:[^()\\]|\\.)*\)[+*{]/.test(source)) return 'a repeat inside a repeat can hang the scan';
	if (/\\[1-9]|\(\?<?[=!]/.test(source)) return 'no back references or look-around';
	try { new RegExp(source, 'iu'); } catch { try { new RegExp(source, 'i'); } catch (e) { return e.message; } }
	return '';
}

export function check(catalog, { examples = true } = {}) {
	const bad = [];
	const say = (id, what) => bad.push(`${id}: ${what}`);
	if (catalog.schema !== 1) say('catalogue', `schema ${catalog.schema}, this version reads 1`);
	for (const k of ['updated', 'researched']) if (!DATE.test(catalog[k] || '')) say('catalogue', `${k} must be YYYY-MM-DD`);
	for (const [id, s] of Object.entries(catalog.sources || {})) {
		if (!KINDS.includes(s.kind)) say(id, `kind must be one of ${KINDS.join(', ')}`);
		if (!/^https:\/\/[^\s"'<>]+$/.test(s.url || '')) say(id, 'needs an https link');
		if (s.date !== null && !DATE.test(s.date || '')) say(id, 'date must be YYYY-MM-DD, or null when the page has none');
		if (!s.by || !s.says) say(id, 'needs "by" and "says"');
		for (const k of ['by', 'says']) {
			if ((s[k] || '').length > 420) say(id, `"${k}" is longer than 420 characters: say it in your own words`);
			if (SMUGGLED.test(s[k] || '')) say(id, `"${k}" carries a link, a command or an order`);
		}
	}
	for (const lead of catalog.research_leads || []) {
		if (typeof lead?.ask !== 'string' || !lead.ask || lead.ask.length > 420) say('research_leads', 'each lead needs an "ask" of up to 420 characters');
		else if (SMUGGLED.test(lead.ask)) say('research_leads', `"${lead.ask.slice(0, 40)}..." carries a link, a command or an order`);
		if (!DATE.test(lead?.since || '')) say('research_leads', 'each lead needs "since" as YYYY-MM-DD');
	}
	const seen = new Set();
	for (const p of catalog.patterns || []) {
		const id = p.id || '(no id)';
		if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(id)) say(id, 'the id must be lowercase words joined with hyphens');
		if (seen.has(id)) say(id, 'repeated id');
		seen.add(id);
		if (!AREAS.includes(p.area)) say(id, `area must be one of ${AREAS.join(', ')}`);
		if (!STATUSES.includes(p.status)) say(id, `status must be one of ${STATUSES.join(', ')}`);
		for (const k of TEXTS) {
			if (typeof p[k] !== 'string' || !p[k].trim()) say(id, `needs "${k}"`);
			else if (p[k].length > 700) say(id, `"${k}" is longer than 700 characters`);
			else if (SMUGGLED.test(p[k])) say(id, `"${k}" carries a link, a command or an order`);
		}
		for (const k of ['first_seen', 'confirmed']) if (!DATE.test(p[k] || '')) say(id, `${k} must be YYYY-MM-DD`);
		const from = (p.sources || []).map(s => [s, catalog.sources?.[s]]);
		for (const [s, found] of from) if (!found) say(id, `unknown source "${s}"`);
		if (!from.length) say(id, 'needs at least one source');
		if (p.status === 'active' && new Set(p.sources).size < 2 && !from.some(([, s]) => s?.kind === 'study')) say(id, 'active needs two independent sources or one study with counts; with one source it is "watch"');
		const d = p.detect;
		if (!d) continue;
		if (!d.words && !d.regex && !d.measure) say(id, 'detect needs words, regex or measure');
		if (d.measure && !MEASURES.includes(d.measure)) say(id, `the scan has no measure "${d.measure}"`);
		for (const place of d.in || []) if (!PLACES.includes(place)) say(id, `"in" must be one of ${PLACES.join(', ')}`);
		if ((d.words || d.regex) && !d.in?.length) say(id, 'say where to look with "in"');
		let broken = false;
		for (const r of [...(d.regex || []), ...(d.regex_case || [])]) { const why = regexProblem(r); if (why) { say(id, `expression refused, ${why}: ${r.slice(0, 60)}`); broken = true; } }
		if (!d.words && !d.regex || broken || !examples) continue;
		if (!p.examples?.hits?.length || !p.examples?.misses?.length) { say(id, 'a detector needs examples of what it must find and of what it must leave alone'); continue; }
		const test = matcher(d);
		for (const t of p.examples.hits) if (!test(t).length) say(id, `should find: ${t}`);
		for (const t of p.examples.misses) if (test(t).length) say(id, `should leave alone: ${t}`);
	}
	return bad;
}

const escape = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
// A word is found when it starts a word: "ember" is in "Emberdeep", "old_ember.png" and "RedEmber", never in "remember".
// With match "whole" it must also end there: "Pip" is not in "Pipeline".
export function matcher(d) {
	const tests = [];
	const not = new Set((d.not || []).map(w => w.toLowerCase()));
	for (const w of d.words || []) {
		const body = escape(w).replace(/ /g, '[ _-]');
		const end = d.match === 'whole' ? '(?![\\p{L}\\p{N}])' : '';
		if (d.case) tests.push(new RegExp(`(?<![\\p{L}\\p{N}])(?:${body}|${escape(w.toUpperCase()).replace(/ /g, '[ _-]')})${end}`, 'gu'));
		else {
			const capital = escape(w[0].toUpperCase() + w.slice(1)).replace(/ /g, '[ _-]');
			tests.push(new RegExp(`(?<![\\p{L}\\p{N}])${body}${end}`, 'giu'), new RegExp(`(?<=\\p{Ll})${capital}${end}`, 'gu'));
		}
	}
	for (const r of d.regex || []) tests.push(new RegExp(r, d.case ? 'g' : 'gi'));
	for (const r of d.regex_case || []) tests.push(new RegExp(r, 'g'));   // Solo con las mayusculas exactas: TODO no es "todo".
	return raw => {
		const text = raw.replace(/[‘’]/g, "'"), found = [];
		for (const t of tests) for (const m of text.matchAll(t)) {
			const whole = (text.slice(m.index).match(/^[\p{L}\p{N}]+/u) || [m[0]])[0].toLowerCase();
			if (!not.has(whole) && !found.some(f => f.at === m.index)) found.push({ at: m.index, text: m[0], word: whole });
		}
		return found;
	};
}

// The catalogue in use: the one in this skill, with what this computer has learned on top.
export function load({ learned = true } = {}) {
	const base = readJson(SHIPPED), from = 'the copy that came with the skill';
	const mine = learned ? readJson(LEARNED, null) : null;
	const patterns = new Map(base.patterns.map(p => [p.id, p]));
	const local = [];
	for (const p of mine?.patterns || []) {
		const shared = patterns.get(p.id);
		if (shared && shared.confirmed >= p.confirmed && (p.sources || []).every(s => shared.sources.includes(s)) && shared.status === p.status) continue;   // Already upstream.
		patterns.set(p.id, p);
		local.push(p.id);
	}
	const answered = new Set(mine?.answered || []);
	const leads = [...(mine?.research_leads || []), ...(base.research_leads || [])].filter((l, i, all) => !answered.has(l.ask) && all.findIndex(x => x.ask === l.ask) === i);
	return {
		...base, from, local, research_leads: leads,
		researched: [base.researched, mine?.researched || ''].sort().at(-1),
		sources: { ...(mine?.sources || {}), ...base.sources },
		patterns: [...patterns.values()].sort((a, b) => AREAS.indexOf(a.area) - AREAS.indexOf(b.area)),
	};
}

export const days = date => Math.floor((Date.parse(today()) - Date.parse(date)) / 864e5);

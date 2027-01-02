#!/usr/bin/env node
// The catalogue of patterns: read it, keep it current. Works offline. No dependencies, Node 18 or newer.
//   node catalog.mjs status               how old it is, what to research now, which patterns to confirm again
//   node catalog.mjs list [--area=ui] [--status=watch] [--full]
//   node catalog.mjs find "Name or text"  which patterns a name, a line or a title falls into
//   node catalog.mjs add <file.json>      learn: new or corrected patterns, sources and leads, checked first
//   node catalog.mjs researched           note that today's research was done, also when nothing new turned up
//   node catalog.mjs verdicts <file.json> note how each pattern did in this game (ids and counts only)
//   node catalog.mjs lessons              which patterns cry wolf and what the scan keeps missing
//   node catalog.mjs check [file]         validate everything, examples included
import fs from 'node:fs';
import { AREAS, HOME, LEARNED, RUNS, check, days, load, matcher, readJson, today, writeAtomic } from './lib.mjs';

const args = process.argv.slice(2);
const command = args[0];
const opt = name => (args.find(a => a.startsWith(`--${name}=`)) || '').split('=').slice(1).join('=');
const flag = name => args.includes(`--${name}`);
const file = args.slice(1).find(a => !a.startsWith('--'));
const stop = message => { console.error(message); process.exit(1); };
const json = value => JSON.stringify(value, null, '\t') + '\n';
const emptyLearned = () => ({ schema: 1, sources: {}, patterns: [], research_leads: [], answered: [] });

function status() {
	const c = load();
	const age = days(c.researched);
	const old = c.patterns.filter(p => p.status !== 'retired').sort((a, b) => a.confirmed.localeCompare(b.confirmed));
	console.log(`${c.patterns.length} patterns from ${c.from}, updated ${c.updated}. Last research: ${c.researched}, ${age} day${age === 1 ? '' : 's'} ago.`);
	if (c.local.length) console.log(`Learned on this computer: ${c.local.join(', ')}`);
	console.log(age < 45 ? '\nThe catalogue is recent: research on the web only if the user asks.' : '\nThe catalogue is over 45 days old: offer a research pass and wait for a yes.');
	console.log('\nOpen questions');
	for (const l of c.research_leads.slice(0, 8)) console.log(`  - ${l.ask}`);
	if (c.research_leads.length > 8) console.log(`  and ${c.research_leads.length - 8} more in patterns.json, under research_leads`);
	console.log('\nOn watch: they need another independent source, or to be retired');
	console.log('  ' + (c.patterns.filter(p => p.status === 'watch').map(p => p.id).join(', ') || 'none'));
	console.log('\nLongest without being confirmed');
	for (const p of old.slice(0, 6)) console.log(`  ${p.confirmed}  ${p.id}`);
	const thin = AREAS.filter(a => c.patterns.filter(p => p.area === a && p.status === 'active').length < 3);
	if (thin.length) console.log(`\nAreas with few patterns: ${thin.join(', ')}`);
}

function list() {
	const c = load();
	const area = opt('area'), wanted = opt('status');
	if (area && !AREAS.includes(area)) stop(`No area "${area}". Areas: ${AREAS.join(', ')}`);
	for (const a of AREAS.filter(x => !area || x === area)) {
		const found = c.patterns.filter(p => p.area === a && (wanted ? p.status === wanted : p.status !== 'retired'));
		if (found.length) console.log(`\n## ${a}`);
		for (const p of found) {
			console.log(`\n${p.id}${p.status === 'watch' ? ' (watch: not confirmed yet)' : ''}: ${p.title}`);
			console.log(`  Tell: ${p.tell}`);
			if (area || flag('full')) for (const [k, label] of [['why', 'Why'], ['look', 'Look'], ['fine_when', 'Fine when'], ['fix', 'Fix']]) console.log(`  ${label}: ${p[k]}`);
		}
	}
}

function find() {
	if (!file) stop('Give it a name, a line or a title: node catalog.mjs find "Lanternrest"');
	let any = false;
	for (const p of load().patterns) {
		if (!p.detect?.words && !p.detect?.regex || p.status === 'retired') continue;
		const found = matcher(p.detect)(file);
		if (found.length) { any = true; console.log(`${p.id}: "${found[0].text}". ${p.title}\n  Fine when: ${p.fine_when}`); }
	}
	if (!any) console.log('Nothing in the catalogue. That is not proof: search it on the web too.');
}

function add() {
	const news = readJson(file || stop('Which file? See references/research.md for the shape.'));
	const mine = { ...emptyLearned(), ...readJson(LEARNED, {}) };
	Object.assign(mine.sources, news.sources || {});
	const known = load();
	for (const p of news.patterns || []) {
		const old = known.patterns.find(x => x.id === p.id);
		// A correction keeps what it does not mention, and adds its sources to the ones already there.
		const merged = old ? { ...old, ...p, sources: [...new Set([...old.sources, ...(p.sources || [])])] } : { first_seen: today(), ...p };
		merged.confirmed = p.confirmed || today();
		mine.patterns = [...mine.patterns.filter(x => x.id !== p.id), merged];
	}
	for (const l of news.research_leads || []) mine.research_leads.push({ since: today(), ...l });
	mine.answered = [...new Set([...mine.answered, ...(news.answered || [])])];
	mine.researched = today();
	const ids = new Set(mine.patterns.map(p => p.id));
	const bad = check({ ...known, sources: { ...known.sources, ...mine.sources }, research_leads: mine.research_leads, patterns: [...known.patterns.filter(p => !ids.has(p.id)), ...mine.patterns] });
	if (bad.length) stop(`Not saved. Fix this first:\n  ${bad.join('\n  ')}`);
	writeAtomic(LEARNED, json(mine));
	console.log(`Saved in ${LEARNED}: ${(news.patterns || []).map(p => p.id).join(', ') || 'no patterns'}; ${(news.research_leads || []).length} new questions.`);
}

function researched() {
	const mine = { ...emptyLearned(), ...readJson(LEARNED, {}), researched: today() };
	writeAtomic(LEARNED, json(mine));
	console.log(`Noted: researched on ${mine.researched}.`);
}

const runs = () => fs.existsSync(RUNS) ? fs.readFileSync(RUNS, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)) : [];

function verdicts() {
	const v = readJson(file || stop('Which file? {"verdicts": {"lanterns": "real"}, "missed": ["ui"]}'));
	const known = new Set(load().patterns.map(p => p.id));
	const out = {};
	for (const [id, what] of Object.entries(v.verdicts || {})) {
		if (!known.has(id)) stop(`Unknown pattern: ${id}`);
		if (!['real', 'chosen', 'wrong', 'asked'].includes(what)) stop(`${id}: the verdict is real, chosen, wrong or asked`);
		out[id] = what;
	}
	const missed = (v.missed || []).map(m => AREAS.includes(m) || known.has(m) ? m : stop(`"missed" takes areas or pattern ids, not text about the game: ${m}`));
	fs.mkdirSync(HOME, { recursive: true });
	fs.appendFileSync(RUNS, JSON.stringify({ date: today(), catalog: load().updated, verdicts: out, missed }) + '\n');
	console.log(`Noted: ${Object.keys(out).length} verdicts, ${missed.length} missed.`);
}

function lessons() {
	const all = runs();
	if (!all.length) return console.log('No runs noted on this computer yet.');
	const score = {}, missed = {};
	for (const r of all) {
		for (const [id, what] of Object.entries(r.verdicts)) (score[id] ||= { real: 0, chosen: 0, wrong: 0, asked: 0 })[what]++;
		for (const m of r.missed) missed[m] = (missed[m] || 0) + 1;
	}
	console.log(`${all.length} run${all.length === 1 ? '' : 's'}, the last on ${all.at(-1).date}.`);
	const loud = Object.entries(score).filter(([, s]) => s.wrong && s.wrong >= s.real);
	console.log('\nWrong at least as often as right: tighten the detector or say it with less confidence');
	console.log(loud.map(([id, s]) => `  ${id}: ${s.real} real, ${s.chosen} chosen, ${s.wrong} wrong`).join('\n') || '  none');
	console.log('\nUsually chosen on purpose: ask before proposing a change');
	console.log(Object.entries(score).filter(([, s]) => s.chosen > s.real).map(([id]) => `  ${id}`).join('\n') || '  none');
	console.log('\nMissed by the scan and seen by eye: a detector could be added');
	console.log(Object.entries(missed).sort((a, b) => b[1] - a[1]).map(([m, n]) => `  ${m}: ${n}`).join('\n') || '  none');
}

function verify() {
	const c = file ? readJson(file) : load();
	const bad = check(c);
	if (bad.length) stop(bad.join('\n'));
	const tried = c.patterns.reduce((n, p) => n + (p.examples?.hits.length || 0) + (p.examples?.misses.length || 0), 0);
	console.log(`Fine: ${c.patterns.length} patterns, ${Object.keys(c.sources).length} sources, ${tried} examples tried.`);
}

const commands = { status, list, find, add, researched, verdicts, lessons, check: verify };
if (!commands[command]) stop(fs.readFileSync(new URL(import.meta.url), 'utf8').split('\n').slice(1, 10).map(l => l.replace(/^\/\/ ?/, '')).join('\n'));
try { await commands[command](); } catch (e) { stop(e.message); }

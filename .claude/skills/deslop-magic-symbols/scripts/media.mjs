// Reads PNG and WAV files with nothing but Node, and measures what the scan needs from them.
import fs from 'node:fs';
import zlib from 'node:zlib';

export function png(file) {
	const b = fs.readFileSync(file);
	if (b.length < 45 || b.readUInt32BE(0) !== 0x89504e47) return null;
	let at = 8, head = null, palette = null, clear = null;
	const data = [];
	while (at + 8 <= b.length) {
		const size = b.readUInt32BE(at), type = b.toString('latin1', at + 4, at + 8), body = b.subarray(at + 8, at + 8 + size);
		if (type === 'IHDR') head = { w: body.readUInt32BE(0), h: body.readUInt32BE(4), depth: body[8], kind: body[9], interlaced: body[12] };
		else if (type === 'PLTE') palette = body;
		else if (type === 'tRNS') clear = body;
		else if (type === 'IDAT') data.push(body);
		else if (type === 'IEND') break;
		at += 12 + size;
	}
	if (!head || head.interlaced || head.w * head.h > 9e6 || !data.length) return null;
	const { w, h, depth, kind } = head;
	const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[kind];
	if (!channels || depth === 16 || depth < 8 && kind !== 3 && kind !== 0) return null;
	const raw = zlib.inflateSync(Buffer.concat(data)), line = Math.ceil(w * channels * depth / 8), step = Math.max(1, channels * depth >> 3);
	const px = new Uint32Array(w * h);
	let before = Buffer.alloc(line), pos = 0;
	for (let y = 0; y < h; y++) {
		const filter = raw[pos++], row = raw.subarray(pos, pos + line);
		pos += line;
		for (let i = 0; i < line; i++) {
			const a = i >= step ? row[i - step] : 0, u = before[i], c = i >= step ? before[i - step] : 0;
			if (filter === 1) row[i] += a;
			else if (filter === 2) row[i] += u;
			else if (filter === 3) row[i] += (a + u) >> 1;
			else if (filter === 4) { const p = a + u - c, pa = Math.abs(p - a), pb = Math.abs(p - u), pc = Math.abs(p - c); row[i] += pa <= pb && pa <= pc ? a : pb <= pc ? u : c; }
		}
		before = row;
		for (let x = 0; x < w; x++) {
			let r, g, bl, al = 255;
			if (channels === 1) {
				const v = depth === 8 ? row[x] : row[x * depth >> 3] >> (8 - depth - (x * depth & 7)) & (1 << depth) - 1;
				if (kind === 3) { r = palette[v * 3]; g = palette[v * 3 + 1]; bl = palette[v * 3 + 2]; if (clear && v < clear.length) al = clear[v]; }
				else r = g = bl = depth === 8 ? v : v * 255 / ((1 << depth) - 1);
			} else if (channels === 2) { r = g = bl = row[x * 2]; al = row[x * 2 + 1]; }
			else { r = row[x * channels]; g = row[x * channels + 1]; bl = row[x * channels + 2]; if (channels === 4) al = row[x * 4 + 3]; }
			px[y * w + x] = (al << 24 | r << 16 | g << 8 | bl) >>> 0;
		}
	}
	return { w, h, px };
}

export function hue(r, g, b) {
	const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
	if (!d) return { h: 0, s: 0, v: max / 255 };
	const h = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
	return { h: h * 60, s: d / max, v: max / 255 };
}

export function picture(img) {
	const { w, h, px } = img;
	const colours = new Set();
	let solid = 0, partial = 0, key = 0, teal = 0, yellow = 0, purple = 0, orange = 0, coloured = 0;
	for (const p of px) {
		const al = p >>> 24;
		if (al < 8) continue;
		if (al < 248) partial++;
		solid++;
		const r = p >> 16 & 255, g = p >> 8 & 255, b = p & 255;
		if (colours.size < 5000) colours.add(p & 0xffffff);
		if (r > 240 && g < 16 && b > 240 || r < 16 && g > 240 && b < 16) key++;
		const c = hue(r, g, b);
		if (c.s < 0.25 || c.v < 0.15) continue;
		coloured++;
		if (c.h >= 165 && c.h < 195) teal++;
		else if (c.h >= 42 && c.h < 62) yellow++;
		else if (c.h >= 240 && c.h < 290) purple++;
		else if (c.h >= 15 && c.h < 42) orange++;
	}
	// The size of a pixel: the largest square that repeats over the whole picture.
	let scale = 1;
	for (let k = Math.min(16, w, h); k > 1; k--) {
		if (w % k || h % k) continue;
		let same = true;
		for (let y = 0; y < h && same; y++) for (let x = 0; x < w; x++) if (px[y * w + x] !== px[(y - y % k) * w + x - x % k]) { same = false; break; }
		if (same) { scale = k; break; }
	}
	const share = n => coloured ? n / coloured : 0;
	return { w, h, solid, scale: colours.size > 1 ? scale : 1, colours: colours.size, partial: solid ? partial / solid : 0, key: solid ? key / solid : 0, coloured: solid ? coloured / solid : 0, teal: share(teal), yellow: share(yellow), purple: share(purple), orange: share(orange) };
}

export function wav(file) {
	const b = fs.readFileSync(file);
	if (b.length < 44 || b.toString('latin1', 0, 4) !== 'RIFF' || b.toString('latin1', 8, 12) !== 'WAVE') return null;
	let at = 12, f = null, body = null;
	while (at + 8 <= b.length) {
		const type = b.toString('latin1', at, at + 4), size = b.readUInt32LE(at + 4);
		if (type === 'fmt ') f = { code: b.readUInt16LE(at + 8), channels: b.readUInt16LE(at + 10), rate: b.readUInt32LE(at + 12), bits: b.readUInt16LE(at + 22) };
		else if (type === 'data') body = b.subarray(at + 8, Math.min(b.length, at + 8 + size));
		at += 8 + size + (size & 1);
	}
	if (!f || !body || !f.channels || ![8, 16, 24, 32].includes(f.bits) || ![1, 3, 0xfffe].includes(f.code)) return null;   // Compressed formats are not read.
	const bytes = f.bits / 8, frames = Math.floor(body.length / bytes / f.channels), keep = Math.min(frames, f.rate * 6);
	const s = new Float32Array(keep), real = f.code === 3 || f.code === 0xfffe && f.bits === 32;
	for (let i = 0; i < keep; i++) for (let c = 0; c < f.channels; c++) {
		const o = (i * f.channels + c) * bytes;
		s[i] += (f.bits === 16 ? body.readInt16LE(o) / 32768 : f.bits === 24 ? body.readIntLE(o, 3) / 8388608 : f.bits === 8 ? (body[o] - 128) / 128 : real ? body.readFloatLE(o) : body.readInt32LE(o) / 2147483648) / f.channels;
	}
	return { rate: f.rate, seconds: frames / f.rate, s };
}

function spectrum(s, from, n) {
	const re = new Float64Array(n), im = new Float64Array(n);
	for (let i = 0; i < n; i++) re[i] = (s[from + i] || 0) * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / (n - 1)));
	for (let i = 1, j = 0; i < n; i++) { let bit = n >> 1; for (; j & bit; bit >>= 1) j ^= bit; j ^= bit; if (i < j) [re[i], re[j]] = [re[j], re[i]]; }
	for (let len = 2; len <= n; len <<= 1) for (let i = 0; i < n; i += len) for (let k = 0; k < len / 2; k++) {
		const a = -2 * Math.PI * k / len, c = Math.cos(a), d = Math.sin(a), x = i + k, y = x + len / 2;
		const tr = re[y] * c - im[y] * d, ti = re[y] * d + im[y] * c;
		re[y] = re[x] - tr; im[y] = im[x] - ti; re[x] += tr; im[x] += ti;
	}
	return Float64Array.from({ length: n / 2 }, (_, i) => re[i] ** 2 + im[i] ** 2);
}

// A bell, a chime or a beep with a tail: starts at once, a few clean tones hold the energy, and it fades slowly.
export function sound(clip) {
	const { s, rate, seconds } = clip, hop = Math.max(1, Math.round(rate * 0.005)), env = [];
	for (let i = 0; i < s.length; i += hop) { let m = 0; for (let j = i; j < Math.min(i + hop, s.length); j++) m = Math.max(m, Math.abs(s[j])); env.push(m); }
	const peak = Math.max(...env);
	if (peak < 0.003) return { seconds, silent: true };
	const top = env.indexOf(peak), start = env.findIndex(v => v > peak * 0.1);
	let end = env.length - 1;
	while (end > top && env[end] < peak * 0.1) end--;
	const attack = (top - start) * 0.005, tail = (end - top) * 0.005;
	const n = 4096, from = Math.min(Math.max(0, s.length - n), Math.round((top * 0.005 + 0.03) * rate)), p = spectrum(s, from, n);
	const low = Math.ceil(60 * n / rate), total = p.reduce((a, v, i) => i >= low ? a + v : a, 0) || 1, left = p.slice();
	let clean = 0, tone = 0;
	for (let k = 0; k < 6; k++) {
		let best = low; for (let i = low; i < left.length; i++) if (left[i] > left[best]) best = i;
		if (!k) tone = best * rate / n;
		for (let i = Math.max(low, best - 2); i <= Math.min(left.length - 1, best + 2); i++) { clean += left[i]; left[i] = 0; }
	}
	const tonal = clean / total;
	return { seconds, attack, tail, tonal, tone: Math.round(tone), ringing: seconds < 6 && tonal > 0.8 && tone > 250 && tone < 6000 && attack < 0.06 && tail > 0.18 };
}

// What generators and editors write about themselves inside audio files.
export function audioTags(file) {
	const size = fs.statSync(file).size, fd = fs.openSync(file, 'r'), n = Math.min(size, 65536), a = Buffer.alloc(n), z = Buffer.alloc(n);
	fs.readSync(fd, a, 0, n, 0); fs.readSync(fd, z, 0, n, Math.max(0, size - n)); fs.closeSync(fd);
	const text = (a.toString('latin1') + z.toString('latin1')).replace(/\0/g, '');
	return (text.match(/\b(?:suno(?:\.com|\.ai| ai)?|udio(?:\.com)|elevenlabs|stable ?audio|musicgen|made with suno|aiva\.ai|soundraw|mubert)\b/i) || [])[0] || '';
}

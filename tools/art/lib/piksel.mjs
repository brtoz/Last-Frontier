// V2 varlık üreteci için ortak çizim araçları.
// Çizim, palet anahtarlı bir piksel ızgarasında yapılır; sonuç Pixelbolt tarifine
// (`grid` işlemi) yazılır. Böylece tarif elle de düzenlenebilir ve Pixelbolt ile
// yeniden işlenir. Rastgelelik tohumludur: aynı kod her zaman aynı pikselleri verir.
import fs from "node:fs";
import path from "node:path";
import { execSync } from "node:child_process";

export const PIXELBOLT = process.env.PIXELBOLT || "npx -y pixelbolt@0.26.0";

// Serbest renkler (KARARLAR 43), Art Bible renk kimlikleriyle: bina tonları sıcak toprak,
// ahşap ve taş; yeşil yok; lamba sarısı yalnızca pencere ve etkileşim vurgusu.
export const PALETTE = {
	k: "#0d0b14", // mürekkep
	n: "#1a1626", // gece gölgesi / karanlık iç
	q: "#2b2438", // alacakaranlık gölgesi
	"1": "#433a52", "2": "#6a5f72", "3": "#9a8f95", "4": "#cfc4b8", // taş
	a: "#2a1f1a", b: "#4a3526", c: "#6e4e34", d: "#9a7448", e: "#c9a46a", // ahşap
	m: "#3b4650", M: "#7f93a0", N: "#b9c6cf", // metal
	r: "#6e3a22", R: "#a85a32", // pas
	y: "#f5c542", Y: "#ffe9a0", // lamba
	F: "#b8401f", f: "#e8742a", // ateş
	o: "#c4622d", O: "#e8923a", // turuncu branda/kumaş
	u: "#2f4f7a", U: "#4f86b8", // mavi boya
	P: "#d8cdb5", p: "#f2ead8", // kâğıt
	X: "#7a1f2b", x: "#b8323c", // kırmızı (haç, tehlike)
	W: "#8a6a2a", w: "#c9a04a", // pirinç
	t: "#7a6a50", T: "#a8946c", // kum torbası / çuval
};
export const RAMPS = [
	["q", "1", "2", "3", "4"],
	["a", "b", "c", "d", "e"],
	["m", "M", "N"],
	["r", "R"],
	["P", "p"],
	["X", "x"],
	["W", "w"],
	["t", "T"],
	["u", "U"],
	["o", "O"],
];
const rampOf = {};
for (const ramp of RAMPS) ramp.forEach((k, i) => (rampOf[k] = [ramp, i]));

export function shiftColor(c, steps) {
	const ri = rampOf[c];
	if (!ri) return c;
	const [ramp, i] = ri;
	return ramp[Math.max(0, Math.min(ramp.length - 1, i + steps))];
}

// mulberry32
export function rng(seed) {
	const s0 = typeof seed === "string" ? hash(seed) : seed >>> 0;
	let s = s0;
	const f = () => {
		s = (s + 0x6d2b79f5) >>> 0;
		let t = s;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
	f.int = (a, b) => a + Math.floor(f() * (b - a + 1));
	f.pick = (arr) => arr[Math.floor(f() * arr.length)];
	f.chance = (p) => f() < p;
	f.fork = (n) => rng((s0 ^ Math.imul(n + 1, 0x9e3779b1)) >>> 0);
	return f;
}
export function hash(str) {
	let h = 2166136261;
	for (let i = 0; i < str.length; i++) {
		h ^= str.charCodeAt(i);
		h = Math.imul(h, 16777619);
	}
	return h >>> 0;
}

// Çizim ölçeği: bina çizim işlevleri eski (1x) koordinatlarla yazılı. setDrawScale(1.5) iken yeni Img
// gerçek boyutu ölçekli açılır ve ilkel işlemler koordinatları ölçekler; malzeme yardımcıları (tahta, taş,
// sac, pencere, kapı, çatı) gerçek piksel üzerinde çalışır, böylece büyüyen yüzeyde doku incelir.
// bake() sonrası görüntü gerçek piksel koordinatlarıyla kullanılır (hasar, yıkım, iskele aşamaları).
let DRAW = 1;
export function setDrawScale(s) { DRAW = s; }
export function drawScale() { return DRAW; }

export class Img {
	constructor(w, h, s = DRAW) {
		this.s = s;
		this.w = Math.round(w * s);
		this.h = Math.round(h * s);
		this.px = new Array(this.w * this.h).fill(".");
	}
	R(v) { return Math.round(v * this.s); }
	bake() { this.s = 1; return this; }
	raw() {
		if (this.s === 1) return this;
		const o = Object.create(Img.prototype);
		o.s = 1; o.w = this.w; o.h = this.h; o.px = this.px;
		return o;
	}
	clone() {
		const o = new Img(this.w, this.h, 1);
		o.s = this.s;
		o.px = this.px.slice();
		return o;
	}
	in(x, y) {
		return x >= 0 && y >= 0 && x < this.w && y < this.h;
	}
	_get(x, y) { return this.in(x, y) ? this.px[y * this.w + x] : "."; }
	_set(x, y, c) { if (this.in(x, y)) this.px[y * this.w + x] = c; }
	get(x, y) {
		if (this.s === 1) return this._get(x, y);
		return this._get(this.R(Math.round(x)), this.R(Math.round(y)));
	}
	set(x, y, c) {
		x = Math.round(x);
		y = Math.round(y);
		if (this.s === 1) return this._set(x, y, c);
		for (let j = this.R(y); j < this.R(y + 1); j++) for (let i = this.R(x); i < this.R(x + 1); i++) this._set(i, j, c);
	}
	// yalnızca dolu piksellerin üstüne
	setOn(x, y, c) {
		if (this.get(x, y) !== ".") this.set(x, y, c);
	}
	rect(x, y, w, h, c) {
		const x0 = this.R(x), y0 = this.R(y), x1 = this.R(x + w), y1 = this.R(y + h);
		for (let j = y0; j < y1; j++) for (let i = x0; i < x1; i++) this._set(i, j, c);
	}
	frame(x, y, w, h, c) {
		this.hline(x, x + w - 1, y, c);
		this.hline(x, x + w - 1, y + h - 1, c);
		this.vline(x, y, y + h - 1, c);
		this.vline(x + w - 1, y, y + h - 1, c);
	}
	clear(x, y, w, h) {
		this.rect(x, y, w, h, ".");
	}
	hline(x0, x1, y, c) {
		this.rect(Math.min(x0, x1), y, Math.abs(x1 - x0) + 1, 1, c);
	}
	vline(x, y0, y1, c) {
		this.rect(x, Math.min(y0, y1), 1, Math.abs(y1 - y0) + 1, c);
	}
	line(x0, y0, x1, y1, c) {
		const k = (v) => (this.s === 1 ? Math.round(v) : Math.floor((Math.round(v) + 0.5) * this.s));
		x0 = k(x0); y0 = k(y0); x1 = k(x1); y1 = k(y1);
		const dx = Math.abs(x1 - x0), sx = x0 < x1 ? 1 : -1;
		const dy = -Math.abs(y1 - y0), sy = y0 < y1 ? 1 : -1;
		let err = dx + dy;
		for (;;) {
			this._set(x0, y0, c);
			if (x0 === x1 && y0 === y1) break;
			const e2 = 2 * err;
			if (e2 >= dy) { err += dy; x0 += sx; }
			if (e2 <= dx) { err += dx; y0 += sy; }
		}
	}
	poly(pts, c) {
		if (this.s !== 1) return this.raw().poly(pts.map(([x, y]) => [x * this.s, y * this.s]), c);
		let minY = Infinity, maxY = -Infinity;
		for (const [, y] of pts) { minY = Math.min(minY, y); maxY = Math.max(maxY, y); }
		for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++) {
			const yc = y + 0.5;
			const xs = [];
			for (let i = 0; i < pts.length; i++) {
				const [x0, y0] = pts[i];
				const [x1, y1] = pts[(i + 1) % pts.length];
				if ((y0 <= yc && y1 > yc) || (y1 <= yc && y0 > yc)) xs.push(x0 + ((yc - y0) / (y1 - y0)) * (x1 - x0));
			}
			xs.sort((p, q) => p - q);
			for (let i = 0; i + 1 < xs.length; i += 2) {
				for (let x = Math.ceil(xs[i] - 0.5); x <= Math.floor(xs[i + 1] - 0.5); x++) this.set(x, y, c);
			}
		}
	}
	disc(cx, cy, r, c) {
		if (this.s !== 1) return this.raw().disc(cx * this.s, cy * this.s, r * this.s, c);
		for (let y = Math.floor(cy - r); y <= Math.ceil(cy + r); y++)
			for (let x = Math.floor(cx - r); x <= Math.ceil(cx + r); x++) {
				const dx = x + 0.5 - cx, dy = y + 0.5 - cy;
				if (dx * dx + dy * dy <= r * r) this.set(x, y, c);
			}
	}
	// bölgedeki dolu pikselleri rampada kaydır (gölge -1, ışık +1)
	shade(x, y, w, h, steps) {
		if (this.s !== 1) return this.raw().shade(this.R(x), this.R(y), this.R(x + w) - this.R(x), this.R(y + h) - this.R(y), steps);
		for (let j = y; j < y + h; j++)
			for (let i = x; i < x + w; i++) {
				const c = this.get(i, j);
				if (c !== ".") this.set(i, j, shiftColor(c, steps));
			}
	}
	replace(from, to) {
		for (let i = 0; i < this.px.length; i++) if (this.px[i] === from) this.px[i] = to;
	}
	blit(src, dx, dy) {
		if (this.s !== 1) return this.raw().blit(src, this.R(dx), this.R(dy));
		for (let y = 0; y < src.h; y++)
			for (let x = 0; x < src.w; x++) {
				const c = src.px[y * src.w + x];
				if (c !== ".") this.set(dx + x, dy + y, c);
			}
	}
	flipX() {
		const o = new Img(this.w, this.h, 1);
		o.s = this.s;
		for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) o.px[y * this.w + x] = this.px[y * this.w + (this.w - 1 - x)];
		return o;
	}
	// 1 px dış kontur (dört komşu); karakter ve toplanabilirlerde
	outline(c = "k") {
		if (this.s !== 1) return this.raw().outline(c);
		const add = [];
		for (let y = 0; y < this.h; y++)
			for (let x = 0; x < this.w; x++) {
				if (this.get(x, y) !== ".") continue;
				if (this.get(x - 1, y) !== "." || this.get(x + 1, y) !== "." || this.get(x, y - 1) !== "." || this.get(x, y + 1) !== ".") add.push([x, y]);
			}
		for (const [x, y] of add) this.set(x, y, c);
	}
	topAt(x) {
		if (this.s !== 1) return Math.floor(this.raw().topAt(this.R(x)) / this.s);
		for (let y = 0; y < this.h; y++) if (this.get(x, y) !== ".") return y;
		return this.h;
	}
	bbox() {
		if (this.s !== 1) { const b = this.raw().bbox(); return { x0: Math.floor(b.x0 / this.s), y0: Math.floor(b.y0 / this.s), x1: Math.floor(b.x1 / this.s), y1: Math.floor(b.y1 / this.s) }; }
		let x0 = this.w, y0 = this.h, x1 = -1, y1 = -1;
		for (let y = 0; y < this.h; y++)
			for (let x = 0; x < this.w; x++)
				if (this.get(x, y) !== ".") { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
		return { x0, y0, x1, y1 };
	}
	rows() {
		const out = [];
		for (let y = 0; y < this.h; y++) out.push(this.px.slice(y * this.w, (y + 1) * this.w).join(""));
		return out;
	}
	sub(x, y, w, h) {
		if (this.s !== 1) { const o = this.raw().sub(this.R(x), this.R(y), this.R(x + w) - this.R(x), this.R(y + h) - this.R(y)); o.s = this.s; return o; }
		const o = new Img(w, h, 1);
		for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) o.px[j * w + i] = this.get(x + i, y + j);
		return o;
	}
	empty() {
		return this.px.every((c) => c === ".");
	}
}

// ---------- malzemeler ----------

// dikey tahtalar: yamalı ahşap
export function planksV(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return planksV(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	const shades = opt.shades || ["c", "c", "d", "c", "b"];
	let i = x;
	while (i < x + w) {
		const pw = Math.min(R.int(3, 5), x + w - i);
		const base = R.pick(shades);
		img.rect(i, y, pw, h, base);
		img.vline(i, y, y + h - 1, shiftColor(base, 1));
		img.vline(i + pw - 1, y, y + h - 1, "b");
		if (pw >= 4) img.vline(i + pw - 1, y, y + h - 1, "a");
		// budak ve çivi
		if (R.chance(0.5)) img.set(i + R.int(1, Math.max(1, pw - 2)), y + R.int(1, Math.max(1, h - 2)), "b");
		if (opt.nails !== false && h > 6) {
			img.set(i + 1, y + 1, "M");
			img.set(i + 1, y + h - 2, "M");
		}
		i += pw;
	}
}

// yatay tahtalar
export function planksH(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return planksH(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	const shades = opt.shades || ["c", "d", "c", "c"];
	const bh = opt.board || 3;
	for (let j = y; j < y + h; j += bh) {
		const hh = Math.min(bh, y + h - j);
		const base = R.pick(shades);
		img.rect(x, j, w, hh, base);
		img.hline(x, x + w - 1, j, shiftColor(base, 1));
		img.hline(x, x + w - 1, j + hh - 1, "b");
		const joint = x + R.int(3, Math.max(3, w - 4));
		if (w > 10) img.vline(joint, j, j + hh - 1, "a");
	}
}

// taş/tuğla örgü
export function stones(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return stones(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	const ch = opt.course || 4;
	const shades = opt.shades || ["2", "3", "2", "2"];
	img.rect(x, y, w, h, "1");
	let row = 0;
	for (let j = y; j < y + h; j += ch) {
		const hh = Math.min(ch - 1, y + h - j);
		let i = x - (row % 2 ? 3 : 0);
		while (i < x + w) {
			const sw = R.int(4, 7);
			const base = R.pick(shades);
			for (let a = Math.max(i, x); a < Math.min(i + sw - 1, x + w); a++)
				for (let b = j; b < j + hh; b++) img.set(a, b, base);
			if (i >= x) img.set(i, j, shiftColor(base, 1));
			i += sw;
		}
		row++;
	}
}

// oluklu metal sac (dikey oluk), pas lekeli
export function corrugated(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return corrugated(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	for (let i = x; i < x + w; i++) {
		const k = (i - x) % 3;
		img.vline(i, y, y + h - 1, k === 0 ? "N" : k === 1 ? "M" : "m");
	}
	const rust = opt.rust ?? 0.25;
	const n = Math.round((w * h * rust) / 12);
	for (let s = 0; s < n; s++) {
		const rx = x + R.int(0, w - 1), ry = y + R.int(0, h - 1);
		img.set(rx, ry, "R");
		if (R.chance(0.6)) img.set(rx, ry + 1, "r");
		if (R.chance(0.4)) img.set(rx + 1, ry, "r");
	}
	if (opt.rivets !== false) {
		for (let i = x + 1; i < x + w - 1; i += 4) {
			img.set(i, y + 1, "k");
			img.set(i, y + h - 2, "k");
		}
	}
}

// yatay oluklu çatı sacı
export function corrugatedH(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return corrugatedH(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	for (let j = y; j < y + h; j++) {
		const k = (j - y) % 3;
		img.hline(x, x + w - 1, j, k === 0 ? "N" : k === 1 ? "M" : "m");
	}
	const n = Math.round((w * h * (opt.rust ?? 0.3)) / 10);
	for (let s = 0; s < n; s++) img.set(x + R.int(0, w - 1), y + R.int(0, h - 1), R.pick(["R", "r", "R"]));
}

// lambalı pencere
export function windowLit(img, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return windowLit(img.raw(), X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	img.rect(x, y, w, h, "b");
	img.rect(x + 1, y + 1, w - 2, h - 2, opt.lit === false ? "n" : "y");
	if (opt.lit !== false) {
		img.set(x + 1, y + 1, "Y");
		img.set(x + 2, y + 1, "Y");
		img.set(x + 1, y + 2, "Y");
	}
	if (w >= 6) img.vline(x + Math.floor(w / 2), y + 1, y + h - 2, "b");
	if (h >= 6) img.hline(x + 1, x + w - 2, y + Math.floor(h / 2), "b");
	img.hline(x - 1, x + w, y + h, "c"); // pervaz
}

// ahşap kapı
export function door(img, R, x, y, w, h, opt = {}) {
	if (img.s !== 1) { const X = img.R(x), Y = img.R(y); return door(img.raw(), R, X, Y, img.R(x + w) - X, img.R(y + h) - Y, opt); }
	img.rect(x, y, w, h, "a");
	planksV(img, R, x + 1, y + 1, w - 2, h - 1, { shades: opt.shades || ["b", "c", "b"], nails: false });
	if (opt.brace !== false) img.line(x + 1, y + h - 2, x + w - 2, y + 2, "a");
	img.set(x + w - 3, y + Math.floor(h / 2), "w");
}

// üçgen çatı (sol eğim ışıkta)
export function gable(img, R, cx, top, base, half, opt = {}) {
	if (img.s !== 1) return gable(img.raw(), R, img.R(cx), img.R(top), img.R(base + 1) - 1, img.R(half), opt);
	const mat = opt.mat || "wood";
	for (let y = top; y <= base; y++) {
		const t = (y - top + 1) / (base - top + 1);
		const hw = Math.round(half * t);
		for (let x = cx - hw; x <= cx + hw - 1; x++) {
			let c;
			if (mat === "metal") c = (y - top) % 3 === 0 ? "N" : (y - top) % 3 === 1 ? "M" : "m";
			else c = (y - top) % 3 === 2 ? "b" : (x + Math.floor((y - top) / 3) * 2) % 5 === 0 ? "b" : "c";
			if (x >= cx) c = shiftColor(c, -1);
			img.set(x, y, c);
		}
		// sol kenar ışık
		img.set(cx - hw, y, mat === "metal" ? "N" : "e");
	}
	img.hline(cx - half, cx + half - 1, base + 1, "a"); // saçak altı
	if (mat === "metal") for (let s = 0; s < (half * (base - top)) / 8; s++) img.setOn(R.int(cx - half, cx + half), R.int(top, base), R.pick(["R", "r"]));
}

// ---------- genel aşamalar ----------

// iskele ve açık karkas: idle görüntüsünün alttan "oran" kadarı görünür.
export function construction(idle, R, stage, opt = {}) {
	const { x0, x1, y0, y1 } = idle.bbox();
	if (stage >= 3) return idle.clone();
	const out = new Img(idle.w, idle.h, 1);
	const bh = y1 - y0 + 1;
	const ratio = [0, 0.33, 0.66][stage];
	const reveal = y1 + 1 - Math.round(bh * ratio);
	// karkas: silüeti izleyen dikmeler
	const step = opt.postStep || 12;
	const posts = [];
	for (let x = x0 + 1; x <= x1 - 1; x += step) posts.push(x);
	if (posts[posts.length - 1] < x1 - 2) posts.push(x1 - 2);
	const frameTop = stage === 0 ? y1 + 1 - Math.round(bh * 0.45) : y0;
	for (const px of posts) {
		const top = Math.max(idle.topAt(px), frameTop);
		if (top >= idle.h) continue;
		out.vline(px, top, y1, "c");
		out.vline(px + 1, top, y1, "b");
	}
	for (let yy = y1 - 10; yy >= frameTop; yy -= 12) {
		let filled = 0;
		for (let x = x0; x <= x1; x++) if (idle.get(x, yy) !== ".") filled++;
		if (filled < (x1 - x0 + 1) * 0.6) continue;
		for (let x = x0; x <= x1; x++) if (idle.get(x, yy) !== "." && idle.get(x, yy - 1) !== ".") out.set(x, yy, "c");
	}
	// görünen duvar bölümü
	for (let y = reveal; y <= y1; y++) for (let x = x0; x <= x1; x++) if (idle.get(x, y) !== ".") out.set(x, y, idle.get(x, y));
	// temel taşı
	const fx0 = x0, fx1 = x1;
	for (let x = fx0; x <= fx1; x++) {
		out.set(x, y1, R.chance(0.3) ? "3" : "2");
		out.set(x, y1 - 1, (x % 5) === 0 ? "1" : R.chance(0.2) ? "3" : "2");
	}
	// iskele
	if (opt.scaffold !== false) {
		const sTop = Math.max(0, (stage === 0 ? y1 + 1 - Math.round(bh * 0.5) : Math.min(reveal, y1 - 8) - 6));
		const left = x0 + (opt.scaffoldInset ?? 1);
		const right = x1 - (opt.scaffoldInset ?? 1);
		out.vline(left, sTop, y1, "d");
		out.vline(right, sTop, y1, "c");
		const span = Math.max(3, Math.min(10, Math.floor((x1 - x0) / 3)));
		for (let yy = y1 - 8; yy >= sTop; yy -= 9) {
			out.hline(left, left + span, yy, "d");
			out.hline(left, left + span, yy + 1, "b");
			out.hline(right - span, right, yy, "d");
			out.hline(right - span, right, yy + 1, "b");
		}
		for (let yy = y1; yy - 8 >= sTop; yy -= 9) {
			out.line(left, yy, left + span, yy - 8, "b");
			out.line(right, yy, right - span, yy - 8, "b");
		}
		// alet ve malzeme yığını
		if (x1 - x0 >= 30) {
			const mx = x0 + Math.floor((x1 - x0) / 2) - 4;
			out.rect(mx, y1 - 2, 8, 2, "d");
			out.hline(mx, mx + 7, y1 - 2, "e");
			out.hline(mx + 1, mx + 6, y1 - 3, "c");
		}
	}
	return out;
}

// hasar: çatlak, delik, kopuk köşe, kırık pencere, is
export function damage(img, R, opt = {}) {
	const out = img.clone();
	const { x0, x1, y0, y1 } = out.bbox();
	const keepBottom = 2;
	// kırık pencere
	for (let i = 0; i < out.px.length; i++) {
		if (out.px[i] === "y" || out.px[i] === "Y") {
			const x = i % out.w;
			out.px[i] = (x + Math.floor(i / out.w)) % 3 === 0 ? "y" : "n";
		}
	}
	// kopuk silüet parçaları
	const notches = opt.notches ?? 3;
	for (let n = 0; n < notches; n++) {
		const nx = R.int(x0, x1);
		const top = out.topAt(nx);
		const sz = R.int(2, Math.max(2, Math.min(6, Math.floor((x1 - x0) / 4))));
		for (let j = 0; j < sz; j++) for (let i = -sz + j; i <= sz - j; i++) if (top + j < y1 - keepBottom) out.set(nx + i, top + j, ".");
	}
	// delikler
	const holes = opt.holes ?? 3;
	for (let n = 0; n < holes; n++) {
		const hx = R.int(x0 + 2, Math.max(x0 + 2, x1 - 4));
		const hy = R.int(y0 + Math.floor((y1 - y0) / 3), y1 - 6);
		const hw = R.int(2, 3), hh = R.int(2, 3);
		if (out.get(hx, hy) === "." || out.get(hx + hw, hy + hh) === ".") continue;
		out.rect(hx, hy, hw, hh, "n");
		out.hline(hx - 1, hx + hw, hy - 1, "a");
		out.set(hx + hw, hy + hh, "a");
	}
	// çatlaklar
	const cracks = opt.cracks ?? 4;
	for (let n = 0; n < cracks; n++) {
		let cx = R.int(x0 + 1, x1 - 1);
		let cy = out.topAt(cx) + R.int(1, 6);
		const len = R.int(5, 12);
		for (let s = 0; s < len && cy < y1 - keepBottom; s++) {
			out.setOn(cx, cy, s % 3 === 0 ? "q" : "k");
			cy += 1;
			cx += R.int(-1, 1);
		}
	}
	// is ve yanık
	const soot = opt.soot ?? 10;
	for (let n = 0; n < soot; n++) {
		const sx = R.int(x0, x1), sy = R.int(y0, y1 - keepBottom);
		for (let j = 0; j < 3; j++) for (let i = 0; i < 3; i++) if (R.chance(0.6)) {
			const c = out.get(sx + i, sy + j);
			if (c !== "." && c !== "k") out.set(sx + i, sy + j, shiftColor(c, -2));
		}
	}
	return out;
}

const CHAR = { o: "r", O: "r", x: "X", p: "3", P: "2", u: "m", U: "m", w: "W", f: "F", T: "t" };
// is/kömür: yıkıntı karelerini koyulaştırır
export function char(img, steps = 1) {
	const out = img.clone();
	for (let i = 0; i < out.px.length; i++) {
		const c = out.px[i];
		if (c === "y" || c === "Y") out.px[i] = "n";
		else if (CHAR[c]) out.px[i] = CHAR[c];
		else if (c !== ".") out.px[i] = shiftColor(c, -steps);
	}
	return out;
}

// ---------- Pixelbolt ----------

export function writeJSON(file, obj) {
	fs.mkdirSync(path.dirname(file), { recursive: true });
	fs.writeFileSync(file, JSON.stringify(obj, null, "\t") + "\n");
}

export function pb(args, opt = {}) {
	return execSync(`${PIXELBOLT} ${args}`, { stdio: ["ignore", "pipe", "pipe"], encoding: "utf8", ...opt });
}

// Pixelbolt bodies kaynağıyla yıkım: görüntü 8x8 parçalara bölünür, parçalar fizikle çöker.
// Derlenen tarifin karelerindeki `grid` işlemleri olduğu gibi döner.
export function collapse(img, R, { name, srcFile, paletteRef, cell = 8, frames = 6, simFrames = 40, tmpDir }) {
	// Pixelbolt en çok 64 cisim alır: gerekirse parçalar büyür
	const count = (c) => {
		let n = 0;
		for (let cy = 0; cy < img.h; cy += c) for (let cx = 0; cx < img.w; cx += c) if (img.sub(cx, cy, c, c).px.filter((v) => v !== ".").length >= 6) n++;
		return n;
	};
	while (count(cell) > 64) cell += 2;
	const symbols = {};
	const bodies = [];
	let idx = 0;
	const { y0, y1 } = img.bbox();
	for (let cy = 0; cy < img.h; cy += cell) {
		for (let cx = 0; cx < img.w; cx += cell) {
			const piece = img.sub(cx, cy, cell, cell);
			if (piece.empty()) continue;
			// çok az dolu parçaları atla (yalnızca kenar kırıntısı)
			const filled = piece.px.filter((c) => c !== ".").length;
			if (filled < 6) continue;
			const sym = `p${idx++}`;
			symbols[sym] = piece.rows();
			const height01 = 1 - (cy - y0) / Math.max(1, y1 - y0); // 1 üstte
			const mid = (cx + cell / 2 - img.w / 2) / (img.w / 2); // -1 sol, 1 sağ
			const dir = mid === 0 ? (R() < 0.5 ? -1 : 1) : Math.sign(mid);
			bodies.push({
				name: sym,
				shape: "box",
				size: [cell - 3, cell - 3],
				at: [cx + cell / 2, cy + cell / 2],
				velocity: [round2((R() - 0.5) * 1.6 + dir * height01 * 0.8), round2(-R() * 0.6 * height01)],
				spin: round2((R() - 0.5) * 24),
				density: 1,
				friction: 0.25,
				bounce: 0.12,
				symbol: sym,
			});
		}
	}
	const src = {
		format: "pixelforge-bodies",
		version: 1,
		name,
		width: img.w,
		height: img.h,
		subpixels: 1,
		palette: { $ref: paletteRef },
		symbols,
		effects: {
			[name]: {
				frames: simFrames,
				duration: 40,
				gravity: [0, 0.45],
				walls: ["left", "right", "bottom"],
				bodies,
			},
		},
	};
	writeJSON(srcFile, src);
	const out = path.join(tmpDir, `${name}.recipe.json`);
	fs.rmSync(out, { force: true });
	pb(`compile "${srcFile}" --out "${out}" --frames ${frames}`);
	const recipe = JSON.parse(fs.readFileSync(out, "utf8"));
	return recipe.frames.map((f) => f.ops);
}

// Bodies sonucunu tek bir Img'e çizer (grid işlemleri)
export function opsToImg(ops, w, h) {
	const img = new Img(w, h, 1);
	for (const op of ops) {
		if (op.op !== "grid") throw new Error("beklenmeyen işlem: " + op.op);
		const s = op.scale || 1;
		op.rows.forEach((row, j) => {
			for (let i = 0; i < row.length; i++) {
				const c = row[i];
				if (c === "." || c === " ") continue;
				for (let a = 0; a < s; a++) for (let b = 0; b < s; b++) img.set(op.x + i * s + a, op.y + j * s + b, c);
			}
		});
	}
	return img;
}

function round2(v) {
	return Math.round(v * 100) / 100;
}

// Tarif: her animasyon sayfada ayrı satır (MIMARI: "her satır bir animasyon").
// anims: [{ name, fps, loop, frames: [Img] }]
export function recipe(name, w, h, anims, paletteRef) {
	const cols = Math.max(...anims.map((a) => a.frames.length));
	const frames = [];
	const animations = {};
	let pad = 0;
	for (const a of anims) {
		const dur = Math.round(1000 / a.fps);
		const names = [];
		a.frames.forEach((img, i) => {
			const fname = `${a.name}-${i}`;
			names.push(fname);
			frames.push({ name: fname, duration: dur, ops: [{ op: "grid", x: 0, y: 0, rows: img.rows() }] });
		});
		for (let i = a.frames.length; i < cols; i++) frames.push({ name: `bos-${pad++}`, duration: 100, ops: [] });
		animations[a.name] = { frames: names, loop: a.loop };
	}
	return {
		version: 1,
		name,
		width: w,
		height: h,
		palette: { $ref: paletteRef },
		ramps: RAMPS,
		sheet: { columns: cols, padding: 0, scale: 1 },
		frames,
		animations,
	};
}

// grid satırlarını kısalt: tamamen boş satırları ve sondaki boşlukları at (tarif okunur kalsın)
export function compactRecipe(r) {
	for (const f of r.frames) {
		const ops = [];
		for (const op of f.ops) {
			if (op.op !== "grid") { ops.push(op); continue; }
			let first = op.rows.findIndex((row) => /[^. ]/.test(row));
			if (first < 0) continue;
			let last = op.rows.length - 1;
			while (!/[^. ]/.test(op.rows[last])) last--;
			const rows = op.rows.slice(first, last + 1);
			let left = Math.min(...rows.map((row) => row.search(/[^. ]/)).filter((v) => v >= 0));
			const trimmed = rows.map((row) => row.slice(left).replace(/[. ]+$/, ""));
			const width = Math.max(...trimmed.map((row) => row.length));
			ops.push({ op: "grid", x: op.x + left, y: op.y + first, rows: trimmed.map((row) => row.padEnd(width, ".")) });
		}
		f.ops = ops;
	}
	return r;
}

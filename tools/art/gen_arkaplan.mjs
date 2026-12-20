#!/usr/bin/env node
// V3: 9 bölgenin parallax katmanları için Pixelbolt tarifleri (recipe JSON) üretir.
// Çıktı: art/pixelbolt/environment/<bölge>_layer_<n>.json (n = 1 uzak, 2 orta-uzak, 3 orta).
// Tarifler deterministiktir (sabit tohum); PNG'yi Pixelbolt çizer (tools/art/build_arkaplan.sh).
// Kurallar (ART-BIBLE 8): 512 px dikişsiz yatay tekrar, alt kenar zemin, uzak katmanlar açık ve
// düşük kontrastlı, yakın katmanlar koyu; alfa yalnızca 0/255 (Pixelbolt şekilleri kenar yumuşatmaz).
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const OUT = join(ROOT, "art", "pixelbolt", "environment");
const W = 512;
const HEIGHTS = { 1: 160, 2: 144, 3: 128 };
const SCALE = 1.5;

// ---------- yardımcılar ----------
function rng(seed) {
	let a = seed >>> 0;
	return () => {
		a = (a + 0x6d2b79f5) >>> 0;
		let t = a;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}
const ri = (r, a, b) => a + Math.floor(r() * (b - a + 1));

class Layer {
	constructor(region, n, palette, seed) {
		this.region = region;
		this.n = n;
		this.h = HEIGHTS[n];
		this.palette = palette;
		this.ops = [];
		this.r = rng(seed);
	}
	// Bir şekli x-512, x, x+512 kopyalarıyla çizer (yalnızca tuvale değenler): tuval kenarında kesilen
	// parça öbür kenarda devam eder, böylece doku 512 px'de dikişsiz tekrar eder.
	wrap(x0, x1, fn) {
		for (const dx of [-W, 0, W]) if (x1 + dx >= 0 && x0 + dx < W) fn(dx);
	}
	rect(x, y, w, h, c) {
		if (w <= 0 || h <= 0) return;
		this.wrap(x, x + w - 1, (dx) => this.ops.push({ op: "rect", x: x + dx, y, w, h, color: c }));
	}
	line(x, y, x2, y2, c) {
		this.wrap(Math.min(x, x2), Math.max(x, x2), (dx) => this.ops.push({ op: "line", x: x + dx, y, x2: x2 + dx, y2, color: c }));
	}
	px(x, y, c) {
		x = ((x % W) + W) % W;
		this.ops.push({ op: "pixel", x, y, color: c });
	}
	poly(points, c) {
		const xs = points.map((p) => p[0]);
		this.wrap(Math.min(...xs), Math.max(...xs), (dx) => this.ops.push({ op: "polygon", points: points.map(([x, y]) => [x + dx, y]), color: c }));
	}
	ellipse(x, y, w, h, c) {
		this.wrap(x, x + w - 1, (dx) => this.ops.push({ op: "ellipse", x: x + dx, y, w, h, color: c }));
	}
	// Zemin y'si: tuvalin alt satırı.
	get g() {
		return this.h - 1;
	}
	// 512'yi tam bölen frekanslarla dikişsiz tepe profili; base = zeminden yükseklik.
	hills(base, amp, c, seed, ks = [1, 2, 3, 5]) {
		const r = rng(seed);
		const waves = ks.map((k) => ({ k, a: amp * (0.4 + r() * 0.6) / ks.length * 2, p: r() * Math.PI * 2 }));
		const pts = [];
		for (let x = 0; x <= W; x += 4) {
			let y = base;
			for (const w of waves) y += w.a * Math.sin((2 * Math.PI * w.k * x) / W + w.p);
			pts.push([x, this.g - Math.max(1, Math.round(y))]);
		}
		pts.push([W, this.g], [0, this.g]);
		this.ops.push({ op: "polygon", points: pts, color: c });
		return (x) => {
			let y = base;
			for (const w of waves) y += w.a * Math.sin((2 * Math.PI * w.k * x) / W + w.p);
			return this.g - Math.max(1, Math.round(y));
		};
	}
	ground(h, c) {
		this.ops.push({ op: "rect", x: 0, y: this.h - h, w: W, h, color: c });
	}
	// Rastgele seyrek pikseller (doku), yalnızca verilen renk üstüne değil: düz koyar.
	speckle(x, y, w, h, n, c) {
		for (let i = 0; i < n; i++) this.px(x + ri(this.r, 0, w - 1), y + ri(this.r, 0, h - 1), c);
	}
	recipe() {
		// Katmanlar 1x koordinatlarla kurulur, tarife yazılırken SCALE ile büyütülür (binalar ve
		// karakterlerle aynı 1,5 kat; şekiller gerçek pikselde çizildiği için kenarlar keskin kalır).
		const k = (v) => Math.round(v * SCALE);
		const ops = this.ops.map((o) => {
			if (o.op === "rect") return { ...o, x: k(o.x), y: k(o.y), w: Math.max(1, k(o.x + o.w) - k(o.x)), h: Math.max(1, k(o.y + o.h) - k(o.y)) };
			if (o.op === "pixel") return { op: "rect", x: k(o.x), y: k(o.y), w: Math.max(1, k(o.x + 1) - k(o.x)), h: Math.max(1, k(o.y + 1) - k(o.y)), color: o.color };
			if (o.op === "line") return { ...o, x: k(o.x), y: k(o.y), x2: k(o.x2), y2: k(o.y2) };
			if (o.op === "polygon") return { ...o, points: o.points.map(([x, y]) => [k(x), k(y)]) };
			if (o.op === "ellipse") return { ...o, x: k(o.x), y: k(o.y), w: Math.max(1, k(o.w)), h: Math.max(1, k(o.h)) };
			throw new Error("ölçeklenmeyen işlem: " + o.op);
		});
		return {
			version: 1,
			name: `${this.region}_layer_${this.n}`,
			width: k(W),
			height: k(this.h),
			palette: this.palette,
			frames: [{ name: "layer", ops }],
			animations: {},
		};
	}
}

// ---------- şekiller ----------
// Ölü ağaç: incelen gövde + özyinelemeli çıplak dallar. opt.depth dal derinliği, opt.snap tepesi kırık.
function deadTree(L, x, h, c, thick = 2, gy = L.g, opt = {}) {
	const r = L.r;
	const maxDepth = opt.depth ?? 3;
	L.rect(x, gy - h, Math.max(1, thick - 1), h + 1, c);
	if (thick > 1) L.rect(x, gy - Math.round(h * 0.7), thick, Math.round(h * 0.7) + 1, c);
	if (thick > 2) L.poly([[x - 3, gy], [x, gy - 6], [x + thick, gy - 6], [x + thick + 3, gy]], c);
	if (opt.snap) {
		L.poly([[x, gy - h], [x + 1, gy - h - 4], [x + thick - 1, gy - h + 1]], c);
		return;
	}
	const bw = thick > 2 ? 2 : 1;
	const seg = (ax, ay, bx, by) => {
		L.line(ax, ay, bx, by, c);
		if (bw > 1) L.line(ax + 1, ay, bx + 1, by, c);
	};
	const branch = (bx, by, ang, len, depth) => {
		if (len < 3 || depth > maxDepth) return;
		const ex = Math.round(bx + Math.cos(ang) * len);
		const ey = Math.round(by - Math.sin(ang) * len);
		if (depth === 1) seg(bx, by, ex, ey);
		else L.line(bx, by, ex, ey, c);
		branch(ex, ey, ang + 0.3 + r() * 0.3, len * 0.6, depth + 1);
		if (r() < 0.6) branch(ex, ey, ang - 0.3 - r() * 0.3, len * 0.5, depth + 1);
	};
	const n = opt.branches ?? ri(r, 2, 3);
	for (let i = 0; i < n; i++) {
		const by = gy - Math.round(h * (0.5 + 0.4 * (i / n)));
		const left = (i + (x & 1)) % 2 === 0;
		branch(x + (left ? 0 : thick - 1), by, left ? 2.0 + r() * 0.5 : 1.15 - r() * 0.5, h * (0.22 + r() * 0.12), 1);
	}
	branch(x, gy - h, 1.4 + r() * 0.3, h * 0.2, 2);
}
// Seyrek iğneli çam silueti (yarı ölü): üst üste üçgenler.
function pine(L, x, h, w, c, gy = L.g) {
	L.rect(x - 1, gy - Math.round(h * 0.3), 2, Math.round(h * 0.3) + 1, c);
	const tiers = Math.max(2, Math.round(h / 10));
	for (let i = 0; i < tiers; i++) {
		const ty = gy - h + Math.round((i * h * 0.7) / tiers);
		const tw = Math.round((w * (i + 1)) / tiers / 2);
		const th = Math.round(h / tiers) + 3;
		L.poly([[x, ty], [x + tw, ty + th], [x - tw, ty + th]], c);
	}
}
// Ev: gövde, üçgen çatı, pencereler; broken = çatısı çökmüş.
function house(L, x, w, h, roofH, cBody, cRoof, cWin, opt = {}) {
	const gy = L.g;
	L.rect(x, gy - h, w, h + 1, cBody);
	if (opt.light) L.rect(x, gy - h, 1, h + 1, opt.light);
	if (opt.broken) {
		const m = x + Math.round(w * 0.55);
		L.poly([[x - 2, gy - h], [x + Math.round(w * 0.3), gy - h - roofH], [m, gy - h - Math.round(roofH * 0.4)], [m + 3, gy - h - roofH + 2], [x + w + 2, gy - h]], cRoof);
	} else {
		L.poly([[x - 2, gy - h], [x + Math.round(w / 2), gy - h - roofH], [x + w + 1, gy - h]], cRoof);
	}
	if (opt.chimney) L.rect(x + w - 6, gy - h - roofH + 2, 3, roofH - 2, cRoof);
	if (cWin) {
		const ws = opt.win || 3;
		const rows = Math.max(1, Math.floor((h - 6) / (ws + 5)));
		for (let ry = 0; ry < rows; ry++)
			for (let wx = x + 3; wx + ws <= x + w - 3; wx += ws + 4) {
				const lit = opt.lit && L.r() < opt.lit;
				L.rect(wx, gy - h + 4 + ry * (ws + 5), ws, ws, lit ? opt.litColor : cWin);
			}
		if (opt.door) L.rect(x + Math.round(w / 2) - 2, gy - 7, 4, 7, cWin);
	}
}
// Kule blok (şehir/hastane): düz ya da kırık tepe, pencere ızgarası.
function block(L, x, w, h, cBody, cWin, opt = {}) {
	const gy = L.g;
	const top = gy - h;
	if (opt.broken) {
		const pts = [[x, gy], [x, top + 4]];
		let cx = x;
		while (cx < x + w) {
			cx = Math.min(x + w, cx + ri(L.r, 2, 6));
			pts.push([cx, top + ri(L.r, 0, 10)]);
		}
		pts.push([x + w, gy]);
		L.poly(pts, cBody);
	} else {
		L.rect(x, top, w, h + 1, cBody);
		if (opt.roof) L.rect(x - 1, top, w + 2, 2, opt.roof);
	}
	if (opt.light) L.rect(x, top + 6, 1, h - 5, opt.light);
	if (opt.antenna) L.line(x + Math.round(w / 2), top, x + Math.round(w / 2), top - opt.antenna, cBody);
	if (cWin) {
		const ws = opt.win || 2;
		const gap = opt.gap || 2;
		for (let wy = top + (opt.broken ? 12 : 4); wy + ws < gy - 3; wy += ws + gap + 1)
			for (let wx = x + 2; wx + ws <= x + w - 2; wx += ws + gap) {
				if (opt.holes && L.r() < opt.holes) continue;
				const lit = opt.lit && L.r() < opt.lit;
				L.rect(wx, wy, ws, ws, lit ? opt.litColor : cWin);
			}
	}
}
// Elektrik direkleri ve sarkık teller.
function powerLine(L, xs, h, c, gy = L.g) {
	for (const x of xs) {
		L.rect(x, gy - h, 1, h + 1, c);
		L.rect(x - 3, gy - h + 2, 7, 1, c);
	}
	const all = [...xs, xs[0] + W];
	for (let i = 0; i < all.length - 1; i++) {
		const a = all[i], b = all[i + 1];
		for (const off of [-3, 3]) {
			const y0 = gy - h + 2;
			const mid = Math.round((a + b) / 2);
			L.line(a + off, y0, mid, y0 + 5, c);
			L.line(mid, y0 + 5, b + off, y0, c);
		}
	}
}
// Tel örgü çit: direkler + iki tel + dikenli tepe.
function fence(L, x0, x1, h, c, gy = L.g) {
	for (let x = x0; x <= x1; x += 10) L.rect(x, gy - h, 1, h + 1, c);
	L.line(x0, gy - h + 1, x1, gy - h + 1, c);
	L.line(x0, gy - Math.round(h / 2), x1, gy - Math.round(h / 2), c);
	for (let x = x0; x <= x1; x += 3) L.px(x, gy - h, c);
}
// Gözetleme kulesi: dört bacak, kabin, çatı.
function tower(L, x, h, c, cDark, gy = L.g) {
	const cab = 10;
	L.line(x, gy, x + 2, gy - h + cab, c);
	L.line(x + 11, gy, x + 9, gy - h + cab, c);
	L.line(x + 1, gy - Math.round(h * 0.3), x + 10, gy - Math.round(h * 0.55), c);
	L.line(x + 10, gy - Math.round(h * 0.3), x + 1, gy - Math.round(h * 0.55), c);
	L.rect(x - 1, gy - h + 2, 14, cab - 2, c);
	if (cDark) L.rect(x + 1, gy - h + 4, 10, 3, cDark);
	L.poly([[x - 3, gy - h + 2], [x + 6, gy - h - 3], [x + 15, gy - h + 2]], c);
}
// Fabrika bacası, üstünde kuşak.
function chimney(L, x, w, h, c, band, gy = L.g) {
	L.poly([[x, gy], [x + 1, gy - h], [x + w - 1, gy - h], [x + w, gy]], c);
	if (band) {
		L.rect(x + 1, gy - h + 3, w - 2, 2, band);
		L.rect(x + 1, gy - h + 9, w - 2, 1, band);
	}
}
// Silindir tank / silo.
function tank(L, x, w, h, c, band, gy = L.g) {
	L.rect(x, gy - h, w, h + 1, c);
	L.ellipse(x, gy - h - 3, w, 7, c);
	if (band) for (let y = gy - h + 5; y < gy - 2; y += 7) L.rect(x, y, w, 1, band);
}
// Yatay boru hattı, mesnetli.
function pipe(L, x0, x1, y, th, c, gy = L.g) {
	L.rect(x0, y, x1 - x0, th, c);
	for (let x = x0 + 4; x < x1; x += 24) {
		L.rect(x, y - 1, 3, th + 2, c);
		L.rect(x + 1, y + th, 1, gy - y - th + 1, c);
	}
}
// Bunker: alçak yamuk beton, mazgal, kum torbaları.
function bunker(L, x, w, h, c, cDark, sand, gy = L.g) {
	L.poly([[x, gy], [x + 5, gy - h], [x + w - 5, gy - h], [x + w, gy]], c);
	L.rect(x + 4, gy - h, w - 8, 2, c);
	if (cDark) L.rect(x + Math.round(w * 0.3), gy - h + 4, Math.round(w * 0.4), 2, cDark);
	if (sand) for (let sx = x - 6; sx < x + w + 6; sx += 5) L.ellipse(sx, gy - 4, 6, 4, sand);
}
// Tünel ağzı (yer altı tesisi): beton çerçeve, karanlık kemer.
function tunnel(L, x, w, h, c, cDark, gy = L.g) {
	L.rect(x - 4, gy - h - 4, w + 8, h + 5, c);
	L.rect(x, gy - h + Math.round(w / 2), w, h - Math.round(w / 2) + 1, cDark);
	L.ellipse(x, gy - h, w, w, cDark);
	for (let i = 0; i < 4; i++) L.rect(x - 4 + i * Math.round((w + 8) / 4), gy - h - 4, 2, 2, cDark);
}

// ---------- bölge tasarımları ----------
// Ortak: her bölgenin her katmanı için renkler. a taban, b ikincil, c ayrıntı (koyu), l ışık kenarı,
// y lamba sarısı (yalnızca yakın katman pencerelerinde, seyrek).
const LAMP = "#f5c542";

const REGIONS = {
	orman: {
		seed: 11,
		pal: {
			1: { a: "#93a8a4", b: "#a5b8b2" },
			2: { a: "#62786c", b: "#71877a", c: "#55695e" },
			3: { a: "#2d3a31", b: "#3b4a3e", c: "#232d26", l: "#4a5a4c" },
		},
		1: (L) => {
			const top = L.hills(46, 14, "b", 101, [1, 2, 4]);
			L.hills(24, 10, "a", 102, [1, 3, 4, 8]);
			for (let x = 0; x < W; x += ri(L.r, 3, 6)) {
				const gy = top(x) + 3;
				if (L.r() < 0.6) pine(L, x, ri(L.r, 10, 22), ri(L.r, 6, 9), "b", gy);
				else deadTree(L, x, ri(L.r, 10, 20), "b", 1, gy);
			}
		},
		2: (L) => {
			// orman kütlesi: sık çam tepeleri, önünde seyrek ölü ağaçlar
			const top = L.hills(34, 8, "b", 201, [2, 4, 8]);
			for (let x = 0; x < W; x += ri(L.r, 5, 9)) pine(L, x, ri(L.r, 22, 40), ri(L.r, 10, 14), "b", top(x) + 6);
			L.hills(14, 5, "a", 202, [2, 4, 8]);
			for (let x = 6; x < W; x += ri(L.r, 22, 40)) {
				if (L.r() < 0.6) deadTree(L, x, ri(L.r, 44, 90), "a", 2, L.g, { depth: 2, snap: L.r() < 0.25 });
				else pine(L, x, ri(L.r, 40, 70), ri(L.r, 14, 20), "a");
			}
			L.speckle(0, L.h - 12, W, 10, 120, "c");
		},
		3: (L) => {
			L.hills(10, 4, "a", 301, [4, 8, 16]);
			const xs = [];
			for (let x = 18; x < W - 30; x += ri(L.r, 70, 120)) xs.push(x);
			xs.forEach((x, i) => {
				const h = ri(L.r, 70, 122);
				deadTree(L, x, h, "a", ri(L.r, 4, 5), L.g, { depth: 2, snap: i % 3 === 2 });
				L.rect(x, L.g - h + 6, 1, h - 12, "l");
			});
			// devrik kütük
			L.poly([[300, L.g - 2], [302, L.g - 9], [360, L.g - 13], [362, L.g - 6]], "b");
			// çalılar ve kökler
			for (let x = 0; x < W; x += ri(L.r, 6, 14)) L.ellipse(x, L.g - ri(L.r, 5, 10), ri(L.r, 6, 14), ri(L.r, 6, 10), L.r() < 0.5 ? "b" : "a");
			for (let x = 0; x < W; x += ri(L.r, 3, 7)) L.line(x, L.g - 4, x + ri(L.r, -2, 2), L.g - ri(L.r, 8, 14), "b");
			L.speckle(0, L.h - 10, W, 9, 160, "c");
		},
	},
	baslangic: {
		seed: 21,
		pal: {
			1: { a: "#8fa3aa", b: "#9fb1b6" },
			2: { a: "#6f6874", b: "#7d7480", c: "#5a5360", y: "#c9a868" },
			3: { a: "#4a3526", b: "#5c4330", c: "#2a1f1a", l: "#6e4e34", y: LAMP },
		},
		1: (L) => {
			L.hills(40, 12, "b", 111, [1, 2, 3]);
			L.hills(20, 6, "a", 112, [2, 5]);
			for (let x = 0; x < W; x += ri(L.r, 30, 60)) house(L, x, ri(L.r, 14, 22), ri(L.r, 10, 16), ri(L.r, 6, 9), "a", "a", null);
		},
		2: (L) => {
			L.ground(6, "a");
			for (let x = 4; x < W - 30; x += ri(L.r, 46, 70)) {
				house(L, x, ri(L.r, 26, 36), ri(L.r, 20, 30), ri(L.r, 10, 14), "a", "b", "c", { broken: L.r() < 0.3, lit: 0.25, litColor: "y", chimney: L.r() < 0.5 });
				if (L.r() < 0.6) pine(L, x + 42, ri(L.r, 24, 40), 12, "b");
			}
			powerLine(L, [20, 148, 276, 404], 56, "c");
		},
		3: (L) => {
			L.ground(5, "a");
			// tahta perde/çit ve barakalar
			for (let x = 0; x < W; x += 4) L.rect(x, L.g - ri(L.r, 22, 26), 3, 30, x % 64 < 4 ? "c" : "b");
			L.rect(0, L.g - 18, W, 2, "c");
			L.rect(0, L.g - 8, W, 2, "c");
			for (let x = 30; x < W; x += ri(L.r, 100, 150)) house(L, x, ri(L.r, 34, 46), ri(L.r, 30, 40), ri(L.r, 12, 16), "a", "c", "c", { light: "l", lit: 0.3, litColor: "y", door: true, win: 4 });
			for (let x = 80; x < W; x += 170) deadTree(L, x, ri(L.r, 70, 100), "c", 3);
		},
	},
	kasaba: {
		seed: 31,
		pal: {
			1: { a: "#94a2ac", b: "#a4b1b9" },
			2: { a: "#6c6476", b: "#7a7283", c: "#4e4858" },
			3: { a: "#3c3448", b: "#4a4157", c: "#211c2a", l: "#5a5068", y: LAMP },
		},
		1: (L) => {
			L.hills(30, 8, "b", 121, [1, 2]);
			for (let x = -9; x < W - 9; x += ri(L.r, 14, 24)) house(L, x, ri(L.r, 14, 20), ri(L.r, 16, 30), ri(L.r, 6, 10), "a", "a", null, { broken: L.r() < 0.4 });
			// cami/kilise kulesi yerine nötr su kulesi
			tank(L, 300, 12, 10, "a", null, L.g - 46);
			L.rect(302, L.g - 46, 1, 46, "a");
			L.rect(309, L.g - 46, 1, 46, "a");
		},
		2: (L) => {
			L.ground(5, "a");
			for (let x = -9; x < W - 9; x += ri(L.r, 30, 44)) house(L, x, ri(L.r, 26, 34), ri(L.r, 26, 48), ri(L.r, 10, 16), "a", "b", "c", { broken: L.r() < 0.45, chimney: L.r() < 0.4, win: 3 });
			powerLine(L, [10, 138, 266, 394], 60, "c");
		},
		3: (L) => {
			L.ground(5, "a");
			for (let x = -9; x < W - 9; x += ri(L.r, 60, 90)) {
				house(L, x, ri(L.r, 40, 54), ri(L.r, 44, 70), ri(L.r, 14, 20), "a", "c", "c", { broken: L.r() < 0.5, light: "l", lit: 0.04, litColor: "y", door: true, win: 4 });
			}
			// devrik araba siluetleri ve moloz
			for (let x = 50; x < W; x += 180) {
				L.rect(x, L.g - 9, 28, 6, "c");
				L.poly([[x + 6, L.g - 9], [x + 10, L.g - 15], [x + 20, L.g - 15], [x + 24, L.g - 9]], "c");
				L.ellipse(x + 3, L.g - 5, 6, 6, "b");
				L.ellipse(x + 19, L.g - 5, 6, 6, "b");
			}
			L.speckle(0, L.h - 6, W, 5, 120, "c");
		},
	},
	askeri: {
		seed: 41,
		pal: {
			1: { a: "#97a28e", b: "#a7b09d" },
			2: { a: "#69705f", b: "#76806b", c: "#545b4c" },
			3: { a: "#3d4238", b: "#4b5244", c: "#23271f", l: "#5d6553", y: LAMP },
		},
		1: (L) => {
			L.hills(36, 14, "b", 131, [1, 2, 3]);
			L.hills(18, 6, "a", 132, [2, 4]);
			for (let x = 40; x < W; x += 128) tower(L, x, 30, "a", null, L.g - 14);
		},
		2: (L) => {
			L.ground(6, "a");
			for (let x = 10; x < W; x += 128) tower(L, x, ri(L.r, 60, 74), "b", "c");
			for (let x = 50; x < W; x += ri(L.r, 60, 80)) {
				// çadır / baraka
				const w = ri(L.r, 28, 40);
				L.poly([[x, L.g], [x + Math.round(w / 2), L.g - ri(L.r, 16, 22)], [x + w, L.g]], "a");
			}
			fence(L, 0, W, 16, "c");
		},
		3: (L) => {
			L.ground(5, "a");
			fence(L, 0, W, 34, "c");
			for (let x = 0; x < W; x += 170) bunker(L, x + 20, 54, 22, "a", "c", "b");
			// beton bariyerler (jersey) ve tank tuzakları
			for (let x = 100; x < W; x += 170) {
				for (let i = 0; i < 3; i++) L.poly([[x + i * 14, L.g], [x + i * 14 + 3, L.g - 10], [x + i * 14 + 9, L.g - 10], [x + i * 14 + 12, L.g]], "b");
				L.line(x + 50, L.g, x + 58, L.g - 10, "c");
				L.line(x + 58, L.g, x + 50, L.g - 10, "c");
			}
			for (let x = 140; x < W; x += 256) {
				L.rect(x, L.g - 70, 2, 70, "c");
				L.rect(x + 2, L.g - 70, 14, 8, "b"); // yırtık sancak (soluk)
			}
		},
	},
	yeralti: {
		seed: 51,
		pal: {
			1: { a: "#8c9aa4", b: "#9caab2" },
			2: { a: "#5d5a6a", b: "#6a6777", c: "#433f4f" },
			3: { a: "#2f2b3a", b: "#3c3848", c: "#15121c", l: "#4c475a", y: LAMP },
		},
		1: (L) => {
			L.hills(56, 18, "b", 141, [1, 2, 3]);
			L.hills(32, 10, "a", 142, [1, 4]);
		},
		2: (L) => {
			const top = L.hills(36, 12, "a", 241, [1, 2, 4]);
			for (let x = 30; x < W; x += 128) {
				const gy = top(x) + 3;
				L.rect(x, gy - 30, 3, 30, "c"); // havalandırma bacası
				L.rect(x - 2, gy - 32, 7, 3, "c");
			}
			pipe(L, 0, W, L.g - 24, 3, "b");
			L.speckle(0, L.h - 30, W, 28, 140, "c");
		},
		3: (L) => {
			L.ground(5, "a");
			// kaya yamacı içine gömülü tesis girişi
			L.poly([[150, L.g], [180, L.g - 90], [330, L.g - 96], [370, L.g]], "b");
			tunnel(L, 228, 44, 58, "a", "c");
			L.rect(236, L.g - 74, 28, 4, "l"); // levha
			L.px(240, L.g - 73, "y");
			L.px(259, L.g - 73, "y");
			pipe(L, 0, 150, L.g - 30, 4, "a");
			pipe(L, 370, W, L.g - 30, 4, "a");
			pipe(L, 380, W - 10, L.g - 48, 3, "b");
			for (let x = 20; x < 140; x += 46) tank(L, x, 18, 24, "a", "c");
			fence(L, 400, W - 4, 22, "c");
		},
	},
	hastane: {
		seed: 61,
		pal: {
			1: { a: "#9eabb4", b: "#adb9c0" },
			2: { a: "#8a8490", b: "#978f9c", c: "#5e5868", r: "#8e4a4e" },
			3: { a: "#5c5466", b: "#6a6174", c: "#2b2438", l: "#7a7086", r: "#9a3a40", y: LAMP },
		},
		1: (L) => {
			L.hills(24, 6, "b", 151, [1, 2]);
			for (let x = -9; x < W - 9; x += ri(L.r, 26, 40)) block(L, x, ri(L.r, 18, 30), ri(L.r, 30, 60), "a", null, { broken: L.r() < 0.3 });
		},
		2: (L) => {
			L.ground(5, "a");
			// ana hastane binası
			block(L, 160, 180, 70, "b", "c", { roof: "a", win: 3, gap: 3, holes: 0.15 });
			block(L, 220, 60, 96, "b", "c", { roof: "a", win: 3, gap: 3, holes: 0.1, antenna: 10 });
			L.rect(244, L.g - 92, 12, 4, "r");
			L.rect(248, L.g - 96, 4, 12, "r");
			for (let x = 360; x < W + 150; x += ri(L.r, 40, 60)) block(L, x % W, ri(L.r, 26, 36), ri(L.r, 30, 50), "a", "c", { broken: L.r() < 0.5 });
		},
		3: (L) => {
			L.ground(5, "a");
			// ambulans girişi saçağı, devrik ambulanslar, sedyeler, çit
			L.rect(40, L.g - 40, 120, 4, "c");
			for (let x = 44; x < 160; x += 38) L.rect(x, L.g - 36, 3, 37, "c");
			for (let x = 200; x < W; x += 220) {
				L.rect(x, L.g - 22, 46, 18, "b");
				L.rect(x + 46, L.g - 14, 10, 10, "b");
				L.rect(x + 2, L.g - 20, 42, 1, "l");
				L.rect(x + 18, L.g - 18, 8, 3, "r");
				L.rect(x + 20, L.g - 20, 4, 7, "r");
				L.ellipse(x + 6, L.g - 6, 7, 7, "c");
				L.ellipse(x + 40, L.g - 6, 7, 7, "c");
			}
			fence(L, 0, W, 26, "c");
			for (let x = 120; x < W; x += 256) deadTree(L, x, 90, "c", 3);
		},
	},
	sanayi: {
		seed: 71,
		pal: {
			1: { a: "#9a9599", b: "#a9a4a6" },
			2: { a: "#6e6062", b: "#7c6e6e", c: "#4e4448" },
			3: { a: "#3b3f46", b: "#4a4e55", c: "#1e2026", l: "#5d6168", y: LAMP },
		},
		1: (L) => {
			L.hills(20, 6, "b", 161, [1, 3]);
			for (let x = -3; x < W - 12; x += ri(L.r, 40, 70)) chimney(L, x, ri(L.r, 5, 8), ri(L.r, 60, 100), "a", null);
			for (let x = 20; x < W; x += ri(L.r, 30, 50)) block(L, x, ri(L.r, 24, 40), ri(L.r, 16, 28), "a", null);
		},
		2: (L) => {
			L.ground(5, "a");
			for (let x = -9; x < W - 9; x += 128) {
				// testere dişi çatılı fabrika
				const w = 90;
				L.rect(x, L.g - 34, w, 35, "a");
				for (let i = 0; i < w; i += 15) L.poly([[x + i, L.g - 34], [x + i, L.g - 46], [x + i + 15, L.g - 34]], "a");
				for (let wx = x + 4; wx < x + w - 4; wx += 8) L.rect(wx, L.g - 24, 4, 6, "c");
				chimney(L, x + 100, 10, ri(L.r, 100, 130), "b", "c");
			}
			tank(L, 220, 26, 34, "b", "c");
		},
		3: (L) => {
			L.ground(5, "a");
			pipe(L, 60, 250, L.g - 40, 5, "b");
			pipe(L, 300, 470, L.g - 64, 3, "a");
			for (let x = 20; x < W; x += 160) {
				tank(L, x, 34, 56, "a", "c");
				L.rect(x, L.g - 56, 1, 56, "l");
				// merdiven
				for (let y = L.g - 54; y < L.g; y += 4) L.rect(x + 36, y, 4, 1, "c");
			}
			for (let x = 100; x < W; x += 160) {
				// vinç kafesi
				L.rect(x, L.g - 110, 3, 111, "c");
				L.rect(x - 20, L.g - 110, 60, 3, "c");
				L.line(x + 3, L.g - 100, x + 40, L.g - 108, "c");
				L.line(x + 30, L.g - 107, x + 30, L.g - 80, "c");
			}
			L.speckle(0, L.h - 6, W, 5, 100, "c");
		},
	},
	sehir: {
		seed: 81,
		pal: {
			1: { a: "#8e9aac", b: "#9ea9b9" },
			2: { a: "#545068", b: "#615c75", c: "#3d3a4e", y: "#c9a868" },
			3: { a: "#1e1a2a", b: "#2a2538", c: "#0d0b14", l: "#3a3448", y: LAMP },
		},
		1: (L) => {
			for (let x = -9; x < W - 9; x += ri(L.r, 14, 26)) block(L, x, ri(L.r, 14, 26), ri(L.r, 50, 140), "a", null, { broken: L.r() < 0.4, antenna: L.r() < 0.2 ? 12 : 0 });
			L.ground(10, "b");
		},
		2: (L) => {
			for (let x = -9; x < W - 9; x += ri(L.r, 26, 40)) block(L, x, ri(L.r, 22, 34), ri(L.r, 50, 130), L.r() < 0.5 ? "a" : "b", "c", { broken: L.r() < 0.5, holes: 0.2, lit: 0.04, litColor: "y" });
		},
		3: (L) => {
			L.ground(5, "a");
			for (let x = -9; x < W - 9; x += ri(L.r, 50, 80)) block(L, x, ri(L.r, 36, 50), ri(L.r, 50, 110), "a", "c", { broken: L.r() < 0.6, light: "l", win: 3, gap: 3, holes: 0.3, lit: 0.05, litColor: "y" });
			// devrik otobüs, trafik lambası direkleri
			L.rect(300, L.g - 18, 64, 16, "b");
			for (let wx = 304; wx < 360; wx += 8) L.rect(wx, L.g - 15, 5, 5, "c");
			for (let x = 60; x < W; x += 200) {
				L.rect(x, L.g - 60, 2, 60, "c");
				L.rect(x, L.g - 60, 14, 2, "c");
				L.rect(x + 12, L.g - 60, 4, 10, "c");
			}
		},
	},
	siginak: {
		seed: 91,
		pal: {
			1: { a: "#94a39c", b: "#a4b2aa" },
			2: { a: "#666a6e", b: "#73777b", c: "#4a4e54", y: "#c9a868" },
			3: { a: "#3a4048", b: "#485058", c: "#1c2026", l: "#5a636c", y: LAMP },
		},
		1: (L) => {
			L.hills(50, 16, "b", 191, [1, 2, 3]);
			L.hills(26, 8, "a", 192, [2, 3, 5]);
			for (let x = 64; x < W; x += 256) {
				L.rect(x, L.g - 70, 1, 50, "a"); // telsiz anteni
				L.line(x - 6, L.g - 22, x, L.g - 70, "a");
				L.line(x + 6, L.g - 22, x, L.g - 70, "a");
			}
		},
		2: (L) => {
			const top = L.hills(30, 8, "a", 291, [1, 2, 4]);
			for (let x = 40; x < W; x += 128) {
				const gy = top(x + 20) + 2;
				bunker(L, x, 50, 18, "b", "c", null, gy);
				L.rect(x + 22, gy - 34, 2, 16, "c");
			}
			fence(L, 0, W, 18, "c");
		},
		3: (L) => {
			L.ground(6, "a");
			// büyük sığınak kapısı: beton kubbe, çelik kapı, kum torbası siperleri, ışıklı mazgallar
			L.ellipse(170, L.g - 80, 172, 160, "b");
			L.rect(166, L.g - 2, 180, 3, "a");
			L.rect(226, L.g - 52, 60, 53, "c");
			L.rect(228, L.g - 50, 56, 50, "a");
			L.rect(255, L.g - 50, 2, 50, "c");
			for (let y = L.g - 44; y < L.g; y += 8) L.rect(230, y, 52, 1, "c");
			L.rect(200, L.g - 64, 10, 3, "y");
			L.rect(302, L.g - 64, 10, 3, "y");
			for (let sx = 0; sx < 160; sx += 6) L.ellipse(sx, L.g - 10 - (sx % 12 ? 0 : 5), 8, 6, "b");
			for (let sx = 352; sx < W; sx += 6) L.ellipse(sx, L.g - 10 - (sx % 12 ? 0 : 5), 8, 6, "b");
			fence(L, 0, 150, 40, "c");
			fence(L, 362, W, 40, "c");
			tower(L, 60, 110, "c", "a");
			L.rect(64, L.g - 104, 4, 2, "y"); // kule feneri
		},
	},
};

mkdirSync(OUT, { recursive: true });
const written = [];
for (const [id, def] of Object.entries(REGIONS)) {
	for (const n of [1, 2, 3]) {
		const L = new Layer(id, n, def.pal[n], def.seed * 10 + n);
		def[n](L);
		// Alt satır zemin: tamamen dolu olsun (katman kendi tabanını taşır).
		L.ops.push({ op: "rect", x: 0, y: L.g, w: W, h: 1, color: "a" });
		if (L.ops.length > 2048) throw new Error(`${id} katman ${n}: ${L.ops.length} işlem (Pixelbolt sınırı 2048)`);
		const file = join(OUT, `${id}_layer_${n}.json`);
		writeFileSync(file, JSON.stringify(L.recipe(), null, "\t") + "\n");
		written.push(file);
	}
}
console.log(`${written.length} tarif yazıldı: ${OUT}`);

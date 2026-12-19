#!/usr/bin/env node
// B2: ara sahne panoları için Pixelbolt tarifleri (recipe JSON) üretir.
// Çıktı: art/pixelbolt/cutscenes/<sahne>_<n>.json; PNG'yi Pixelbolt çizer (build.sh).
// Boyut 704x396: 640x360 görüntünün %10 fazlası, yavaş kaydırma (Ken Burns) payı.
// Tarifler deterministiktir (sabit tohum). Renkler ART-BIBLE renk kimliklerinden (KARARLAR 43).
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const OUT = dirname(fileURLToPath(import.meta.url));
const W = 704;
const H = 396;

// ---------- renkler (ART-BIBLE) ----------
const P = {
	ink: "#0d0b14", night_shadow: "#1a1626", dusk_shadow: "#2b2438", stone_dark: "#433a52", stone_mid: "#6a5f72",
	stone_light: "#9a8f95", bone: "#cfc4b8", paper: "#f2ead8",
	soil0: "#2a1f1a", soil1: "#4a3526", soil2: "#6e4e34", soil3: "#9a7448", soil4: "#c9a46a",
	leaf0: "#1e2b22", leaf1: "#2f4a33", leaf2: "#4f7a44", leaf3: "#86a85a", leaf4: "#b9cf7a",
	z0: "#2c3a36", z1: "#4a5a52", z2: "#6f8574", z3: "#9db0a0", wound0: "#7a1f2b", wound1: "#b8323c",
	skin0: "#6b4430", skin1: "#a56b48", skin2: "#d49a6e", skin3: "#f0c9a0",
	blue0: "#2f4f7a", blue1: "#4f86b8", orange0: "#c4622d", orange1: "#e8923a",
	metal0: "#3b4650", metal1: "#7f93a0",
	lamp: "#f5c542", lamp_light: "#ffe9a0", fire: "#e8742a",
	day0: "#6fa8c8", day1: "#a9d0dc", dusk0: "#d9744a", dusk1: "#8a4a6a",
	night0: "#0f1530", night1: "#1b2550", night2: "#2e3f7a", moon: "#c8d8f0",
	good: "#6fbf73", bad: "#d6453d", warn: "#e8b84a",
	// birkaç ara ton (aynı rampaların arası)
	ember: "#7a2e1c", smoke0: "#241e2c", smoke1: "#3a3242", lab0: "#16241f", lab1: "#2d5a46", lab2: "#5fb58a",
	glass: "#8fb8c0", dawn0: "#f0a860", dawn1: "#f7d08a", red_dim: "#4a1418",
};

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

const KEYS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

class Panel {
	constructor(name, seed) {
		this.name = name;
		this.ops = [];
		this.palette = {};
		this.keyOf = {};
		this.r = rng(seed);
		// Tuval tamamen opak olsun: her pano koyu zeminle başlar (boşluk kalmaz).
		this.rect(0, 0, W, H, "ink");
	}
	c(name) {
		const hex = P[name] || name;
		if (!this.keyOf[hex]) {
			const k = KEYS[Object.keys(this.keyOf).length];
			if (!k) throw new Error("palet doldu: " + this.name);
			this.keyOf[hex] = k;
			this.palette[k] = hex;
		}
		return this.keyOf[hex];
	}
	ri(a, b) {
		return a + Math.floor(this.r() * (b - a + 1));
	}
	rect(x, y, w, h, col) {
		x = Math.round(x); y = Math.round(y); w = Math.round(w); h = Math.round(h);
		if (w <= 0 || h <= 0) return;
		this.ops.push({ op: "rect", x, y, w, h, color: this.c(col) });
	}
	line(x, y, x2, y2, col) {
		this.ops.push({ op: "line", x: Math.round(x), y: Math.round(y), x2: Math.round(x2), y2: Math.round(y2), color: this.c(col) });
	}
	px(x, y, col) {
		this.ops.push({ op: "pixel", x: Math.round(x), y: Math.round(y), color: this.c(col) });
	}
	poly(points, col) {
		this.ops.push({ op: "polygon", points: points.map(([x, y]) => [Math.round(x), Math.round(y)]), color: this.c(col) });
	}
	ell(x, y, w, h, col) {
		if (w <= 0 || h <= 0) return;
		this.ops.push({ op: "ellipse", x: Math.round(x), y: Math.round(y), w: Math.round(w), h: Math.round(h), color: this.c(col) });
	}
	dither(x, y, w, h, col, density, opts = {}) {
		const op = { op: "dither", x: Math.round(x), y: Math.round(y), w: Math.round(w), h: Math.round(h), color: this.c(col), density };
		Object.assign(op, opts);
		if (opts.over) op.over = opts.over.map((n) => this.c(n)).join("");
		this.ops.push(op);
	}
	// Yay: merkez (x, y), yarıçap rx/ry, açı a0..a1 (radyan, 0 = sağ, -PI/2 = yukarı).
	arc(x, y, rx, ry, a0, a1, col) {
		const n = Math.max(6, Math.round((Math.abs(a1 - a0) * Math.max(rx, ry)) / 4));
		let px0 = x + Math.cos(a0) * rx;
		let py0 = y + Math.sin(a0) * ry;
		for (let i = 1; i <= n; i++) {
			const a = a0 + ((a1 - a0) * i) / n;
			const px1 = x + Math.cos(a) * rx;
			const py1 = y + Math.sin(a) * ry;
			this.line(px0, py0, px1, py1, col);
			px0 = px1;
			py0 = py1;
		}
	}
	text(x, y, t, col, scale = 1) {
		this.ops.push({ op: "text", x, y, text: t, color: this.c(col), scale });
	}

	// ---------- sahne parçaları ----------
	// Dikey renk geçişli gökyüzü: bantlar + aralarında dither.
	sky(cols, y0 = 0, y1 = H) {
		const n = cols.length;
		const bh = (y1 - y0) / n;
		for (let i = 0; i < n; i++) this.rect(0, y0 + i * bh, W, Math.ceil(bh) + 1, cols[i]);
		for (let i = 1; i < n; i++) {
			const y = y0 + i * bh;
			this.dither(0, y - 10, W, 10, cols[i], [0, 0.5], { pattern: "bayer4" });
			this.dither(0, y, W, 10, cols[i - 1], [0.5, 0], { pattern: "bayer4" });
		}
	}
	stars(n, ymax, col = "moon") {
		for (let i = 0; i < n; i++) this.px(this.ri(0, W - 1), this.ri(0, ymax), this.r() < 0.7 ? "stone_light" : col);
	}
	moon(x, y, r) {
		this.dither(x - r * 2, y - r * 2, r * 4, r * 4, "night2", [0.45, 0], { direction: "radial", pattern: "bayer4" });
		this.ell(x - r, y - r, r * 2, r * 2, "moon");
		this.ell(x - r + 3, y - r + 2, r * 0.6, r * 0.5, "stone_light");
		this.ell(x + 1, y + 2, r * 0.4, r * 0.35, "stone_light");
	}
	// Dalgalı tepe profili (base: tuval y'si).
	hills(base, amp, col, seed, ks = [1, 2, 3, 5]) {
		const r = rng(seed);
		const waves = ks.map((k) => ({ k, a: amp * (0.4 + r() * 0.6) / ks.length * 2, p: r() * Math.PI * 2 }));
		const pts = [];
		const f = (x) => {
			let y = base;
			for (const w of waves) y -= w.a * Math.sin((2 * Math.PI * w.k * x) / W + w.p);
			return Math.round(y);
		};
		for (let x = 0; x <= W; x += 8) pts.push([x, f(x)]);
		pts.push([W, H], [0, H]);
		this.poly(pts, col);
		return f;
	}
	// Şehir silüeti: yükseklik aralığı, pencere ışıkları oranı.
	skyline(base, hmin, hmax, col, winCol, winRate, seed, wmin = 18, wmax = 46) {
		const r = rng(seed);
		let x = -10;
		while (x < W + 10) {
			const w = wmin + Math.floor(r() * (wmax - wmin));
			const h = hmin + Math.floor(r() * (hmax - hmin));
			this.rect(x, base - h, w, h + 2, col);
			if (r() < 0.3) this.rect(x + w * 0.3, base - h - 10, 3, 10, col); // anten
			if (r() < 0.25) { // yıkık tepe
				this.poly([[x, base - h], [x + w * 0.4, base - h - 8], [x + w * 0.7, base - h]], col);
			}
			if (winCol) {
				for (let wy = base - h + 6; wy < base - 6; wy += 8)
					for (let wx = x + 4; wx < x + w - 4; wx += 6) if (r() < winRate) this.rect(wx, wy, 2, 3, winCol);
			}
			x += w + Math.floor(r() * 6);
		}
	}
	// Alev: alttan üste koyu kırmızı → turuncu → sarı.
	flame(x, y, w, h) {
		this.dither(x - w, y - h * 1.6, w * 3, h * 2.2, "fire", [0.35, 0], { direction: "radial", pattern: "bayer4" });
		const layers = [["ember", 1], ["fire", 0.8], ["orange1", 0.6], ["lamp", 0.38], ["lamp_light", 0.18]];
		for (const [col, k] of layers) {
			const ww = w * k;
			const hh = h * k;
			this.poly([[x + (w - ww) / 2, y], [x + w / 2 - ww * 0.15, y - hh * 0.7], [x + w / 2, y - hh], [x + w / 2 + ww * 0.2, y - hh * 0.6], [x + (w + ww) / 2, y]], col);
		}
	}
	smoke(x, y, n, size, seed, col = "smoke1") {
		const r = rng(seed);
		for (let i = 0; i < n; i++) {
			const s = size * (0.6 + r() * 0.8) * (1 + i * 0.15);
			this.ell(x + i * size * 0.35 + r() * 8 - 4, y - i * size * 0.55, s, s * 0.7, col);
		}
	}
	// İnsan silüeti: ayak (x, y), boy h. pose: "stand" | "walk" | "aim" | "carry".
	person(x, y, h, col, pose = "stand", face = 1, extra = null) {
		const head = Math.max(3, Math.round(h * 0.16));
		const bodyH = Math.round(h * 0.38);
		const legH = h - head - bodyH;
		const bw = Math.max(3, Math.round(h * 0.2));
		const top = y - h;
		this.ell(x - head / 2, top, head, head + 1, col);
		this.rect(x - bw / 2, top + head, bw, bodyH, col);
		if (pose === "walk") {
			this.line(x - 1, top + head + bodyH, x - bw * 0.7, y, col);
			this.line(x, top + head + bodyH, x + bw * 0.8, y, col);
			this.line(x + 1 - bw / 2 + 1, top + head + bodyH, x - bw * 0.7 + 1, y, col);
		} else {
			this.rect(x - bw / 2, top + head + bodyH, Math.max(1, bw / 2 - 0.5), legH, col);
			this.rect(x + 0.5, top + head + bodyH, Math.max(1, bw / 2 - 0.5), legH, col);
		}
		if (pose === "aim") {
			this.rect(x + face * bw / 2, top + head + 2, face * h * 0.45, 2, col);
		}
		if (extra === "antenna") { // sırtta telsiz
			this.rect(x - face * (bw / 2 + 2), top + head + 2, 3, bodyH * 0.6, col);
			this.line(x - face * (bw / 2 + 1), top + head + 2, x - face * (bw / 2 + 4), top - head * 1.2, col);
		}
	}
	// Zombi: kambur, uzanmış kollar.
	zombie(x, y, h, col, face = -1) {
		const head = Math.max(3, Math.round(h * 0.17));
		const bw = Math.max(3, Math.round(h * 0.22));
		const top = y - h;
		this.ell(x + face * 2 - head / 2, top + 2, head, head, col);
		this.poly([[x - bw / 2, top + head + 1], [x + bw / 2, top + head], [x + bw / 2 + face, y - h * 0.42], [x - bw / 2 + face, y - h * 0.42]], col);
		this.line(x + face * bw / 2, top + head + 3, x + face * (bw / 2 + h * 0.35), top + head + 6, col);
		this.line(x + face * bw / 3, top + head + 5, x + face * (bw / 2 + h * 0.3), top + head + 9, col);
		this.line(x - 1, y - h * 0.42, x - bw * 0.6, y, col);
		this.line(x + 1, y - h * 0.42, x + bw * 0.5, y, col);
	}
	brute(x, y, h, col, face = -1) {
		const top = y - h;
		this.ell(x - h * 0.33, top + h * 0.12, h * 0.66, h * 0.55, col); // omuzlar
		this.ell(x + face * h * 0.18 - h * 0.08, top, h * 0.16, h * 0.17, col);
		this.rect(x - h * 0.22, top + h * 0.5, h * 0.44, h * 0.18, col);
		this.rect(x - h * 0.2, top + h * 0.66, h * 0.15, h * 0.34, col);
		this.rect(x + h * 0.05, top + h * 0.66, h * 0.15, h * 0.34, col);
		this.poly([[x + face * h * 0.25, top + h * 0.2], [x + face * h * 0.6, top - h * 0.05], [x + face * h * 0.66, top + h * 0.05], [x + face * h * 0.3, top + h * 0.35]], col);
		this.ell(x + face * h * 0.56, top - h * 0.12, h * 0.16, h * 0.16, col); // yumruk
	}
	// Tahta duvar (çit): x..x+w, alt y, yükseklik h.
	wall(x, y, w, h, cols = ["soil1", "soil2", "soil0"]) {
		for (let px = x; px < x + w; px += 7) {
			const hh = h - ((px * 7) % 5);
			this.rect(px, y - hh, 6, hh, cols[0]);
			this.rect(px + 1, y - hh, 2, hh, cols[1]);
			this.rect(px + 5, y - hh, 1, hh, cols[2]);
			this.poly([[px, y - hh], [px + 3, y - hh - 4], [px + 6, y - hh]], cols[0]);
		}
		this.rect(x, y - h * 0.7, w, 3, cols[2]);
		this.rect(x, y - h * 0.3, w, 3, cols[2]);
	}
	tower(x, y, h, col = "soil1", hi = "soil2") {
		this.line(x, y, x + 6, y - h, col);
		this.line(x + 24, y, x + 18, y - h, col);
		this.line(x + 1, y, x + 23, y - h * 0.5, col);
		this.line(x + 23, y, x + 1, y - h * 0.5, col);
		this.line(x + 3, y - h * 0.5, x + 21, y - h, col);
		this.line(x + 21, y - h * 0.5, x + 3, y - h, col);
		this.rect(x - 2, y - h - 14, 28, 14, col);
		this.rect(x - 2, y - h - 14, 28, 2, hi);
		this.poly([[x - 5, y - h - 14], [x + 12, y - h - 24], [x + 29, y - h - 14]], col);
	}
	ground(y, col, top = null) {
		this.rect(0, y, W, H - y, col);
		if (top) this.rect(0, y, W, 2, top);
	}
	rain(seed, col = "stone_mid", n = 260) {
		const r = rng(seed);
		for (let i = 0; i < n; i++) {
			const x = Math.floor(r() * W);
			const y = Math.floor(r() * H);
			this.line(x, y, x - 3, y + 8, col);
		}
	}
	vignette(col = "ink", strength = 0.55) {
		this.dither(0, 0, 90, H, col, [strength, 0], { direction: "right", pattern: "bayer4" });
		this.dither(W - 90, 0, 90, H, col, [strength, 0], { direction: "left", pattern: "bayer4" });
		this.dither(0, 0, W, 50, col, [strength * 0.8, 0], { direction: "down", pattern: "bayer4" });
	}
	toJSON() {
		return {
			version: 1,
			name: this.name,
			width: W,
			height: H,
			palette: this.palette,
			frames: [{ name: "pano", ops: this.ops }],
		};
	}
}

// ============ AÇILIŞ ============
function acilis1() {
	const p = new Panel("acilis_1", 101);
	p.sky(["night0", "night1", "dusk1", "ember"], 0, 250);
	p.stars(60, 90);
	p.skyline(250, 40, 150, "night_shadow", "fire", 0.05, 11);
	for (const [x, w, h] of [[120, 30, 40], [300, 44, 60], [470, 26, 34], [600, 36, 46]]) {
		p.smoke(x, 160, 7, 34, x, "smoke1");
		p.flame(x - 8, 252 - h * 0.3, w, h);
	}
	p.skyline(270, 20, 70, "ink", null, 0, 12, 30, 70);
	p.ground(270, "ink");
	// otoyol ve kaçan arabaların farları
	p.poly([[0, 330], [W, 290], [W, 300], [0, 346]], "dusk_shadow");
	const r = rng(7);
	for (let i = 0; i < 14; i++) {
		const x = 20 + i * 48 + Math.floor(r() * 20);
		const y = 338 - x * 0.06;
		p.rect(x, y - 6, 22, 7, "night_shadow");
		p.rect(x + 3, y - 10, 13, 5, "night_shadow");
		p.px(x + 21, y - 4, "lamp_light");
		p.px(x, y - 4, "bad");
	}
	p.vignette();
	return p;
}

function acilis2() {
	const p = new Panel("acilis_2", 102);
	p.sky(["dusk1", "dusk0", "orange1", "dawn1"], 0, 260);
	p.ell(470, 210, 70, 70, "dawn1");
	p.ell(480, 220, 50, 50, "lamp_light");
	p.hills(230, 20, "dusk1", 3);
	p.hills(260, 14, "dusk_shadow", 4);
	p.ground(270, "night_shadow");
	p.poly([[0, 300], [W, 280], [W, 296], [0, 322]], "stone_dark");
	for (let x = 20; x < W; x += 60) p.rect(x, 306 - x * 0.03, 22, 2, "stone_mid");
	// grup: önde Lider, yanında telsizli Ece, arkada birkaç kişi
	const ppl = [[230, 300, 46, "walk", null], [262, 299, 40, "walk", "antenna"], [312, 297, 42, "walk", null], [346, 296, 30, "walk", null], [372, 295, 44, "carry", null], [410, 294, 36, "walk", null]];
	for (const [x, y, h, pose, ex] of ppl) p.person(x, y, h, "ink", pose, -1, ex);
	// Lider: sırtta çanta
	p.rect(232, 266, 7, 11, "ink");
	// telefon direkleri
	for (let x = 60; x < W; x += 160) {
		p.rect(x, 190, 3, 100, "ink");
		p.rect(x - 8, 196, 19, 2, "ink");
	}
	p.line(61, 197, 221, 199, "ink");
	p.line(221, 197, 381, 199, "ink");
	p.line(381, 197, 541, 199, "ink");
	p.vignette("dusk_shadow", 0.5);
	return p;
}

function acilis3() {
	const p = new Panel("acilis_3", 103);
	p.sky(["dusk1", "dusk0", "orange0"], 0, 250);
	p.hills(240, 16, "dusk_shadow", 5);
	p.ground(290, "soil0", "soil1");
	// benzin istasyonu: kanopi, pompalar, dükkân
	p.rect(140, 150, 420, 16, "stone_dark");
	p.rect(140, 150, 420, 3, "stone_mid");
	p.rect(140, 160, 420, 3, "bad");
	for (const x of [190, 340, 490]) p.rect(x, 166, 8, 124, "stone_dark");
	for (const x of [250, 410]) {
		p.rect(x, 240, 22, 50, "stone_mid");
		p.rect(x + 3, 246, 16, 10, "night_shadow");
		p.rect(x + 22, 252, 6, 3, "ink");
		p.line(x + 27, 254, x + 30, 280, "ink");
	}
	p.rect(500, 200, 170, 90, "stone_mid");
	p.rect(500, 196, 170, 6, "stone_dark");
	p.rect(520, 226, 40, 30, "night_shadow");
	p.rect(580, 226, 30, 64, "dusk_shadow");
	p.line(520, 226, 559, 255, "stone_light");
	// tabela direği
	p.rect(70, 120, 6, 170, "stone_dark");
	p.rect(40, 90, 66, 40, "stone_dark");
	p.rect(44, 94, 58, 32, "bone");
	p.text(50, 104, "BENZIN", "bad");
	// grup kanopi altında; bir kişi duvara tahta çakıyor
	p.person(300, 290, 40, "ink", "stand", 1);
	p.person(322, 290, 36, "ink", "stand", -1, "antenna");
	p.person(560, 290, 38, "ink", "aim", 1);
	p.rect(600, 260, 4, 30, "soil2");
	p.rect(612, 254, 4, 36, "soil2");
	p.rect(596, 266, 30, 3, "soil1");
	p.dither(0, 250, W, 60, "dusk1", [0, 0.3], { pattern: "bayer4", over: ["soil0"] });
	p.vignette("ink", 0.45);
	return p;
}

function acilis4() {
	const p = new Panel("acilis_4", 104);
	p.sky(["night0", "night1", "night2"], 0, 300);
	p.stars(120, 200);
	p.moon(560, 70, 18);
	p.hills(250, 18, "night_shadow", 6);
	p.ground(300, "ink");
	// kanopinin silüeti
	p.rect(0, 120, 360, 14, "ink");
	p.rect(60, 134, 8, 170, "ink");
	p.rect(260, 134, 8, 170, "ink");
	// kamp ateşi ve ışığı
	p.dither(180, 200, 300, 160, "ember", [0.55, 0], { direction: "radial", pattern: "bayer4" });
	p.flame(320, 302, 26, 38);
	p.rect(312, 300, 44, 5, "soil1");
	// telsiz: ışıklı ekran, anten
	p.rect(392, 282, 46, 22, "metal0");
	p.rect(396, 286, 18, 8, "lamp");
	p.rect(418, 287, 4, 4, "ink");
	p.rect(426, 287, 4, 4, "ink");
	p.line(432, 282, 452, 230, "metal1");
	// telsiz dalgaları
	for (let i = 1; i <= 3; i++) p.arc(452, 230, i * 12, i * 12, -Math.PI * 0.85, -Math.PI * 0.15, "lamp_light");
	// etrafında oturanlar
	p.person(272, 304, 30, "ink", "stand", 1);
	p.person(372, 304, 32, "ink", "stand", 1, "antenna");
	p.person(248, 304, 26, "ink", "stand", 1);
	p.vignette();
	return p;
}

// ============ İLK BÜYÜK SALDIRI ============
function saldiri1() {
	const p = new Panel("buyuk_saldiri_1", 201);
	p.sky(["night0", "night1", "night2"], 0, 230);
	p.stars(70, 120);
	p.moon(120, 60, 14);
	const f = p.hills(230, 40, "night_shadow", 21, [1, 2]);
	p.hills(270, 20, "dusk_shadow", 22);
	// tepeden inen sürü: çok sayıda zombi, gözler
	const r = rng(23);
	for (let i = 0; i < 140; i++) {
		const x = Math.floor(r() * W);
		const depth = r();
		const y = 240 + depth * 120;
		const h = 14 + depth * 26;
		p.zombie(x, y, h, depth < 0.5 ? "z0" : "ink", -1);
		if (r() < 0.25) p.px(x - 2, y - h + 3, "bad");
	}
	// ön planda duvar ve kule silüeti
	p.wall(0, H, 200, 70, ["ink", "night_shadow", "ink"]);
	p.tower(180, H, 120, "ink", "night_shadow");
	p.vignette();
	return p;
}

function saldiri2() {
	const p = new Panel("buyuk_saldiri_2", 202);
	p.sky(["night0", "night1"], 0, 260);
	p.ground(320, "soil0", "soil1");
	p.wall(300, 330, 404, 130);
	// kırık tahtalar
	p.poly([[300, 230], [330, 214], [334, 222], [306, 236]], "soil2");
	p.poly([[280, 300], [296, 286], [302, 292], [286, 306]], "soil2");
	// Brute duvara yumruk atıyor; kıvılcım
	p.brute(230, 330, 150, "z0", 1);
	p.ell(312, 190, 40, 40, "lamp_light");
	p.dither(290, 170, 90, 90, "lamp", [0.6, 0], { direction: "radial", pattern: "bayer4" });
	for (let i = 0; i < 10; i++) p.line(330, 210, 330 + Math.cos(i * 0.7) * 40, 210 + Math.sin(i * 0.7) * 40, "lamp");
	// arka planda diğer zombiler
	for (let i = 0; i < 9; i++) p.zombie(20 + i * 30, 320 - (i % 3) * 4, 40 + (i % 3) * 6, "z1", 1);
	p.brute(230, 330, 150, "z0", 1);
	p.ell(170, 220, 6, 4, "bad");
	p.vignette();
	return p;
}

function saldiri3() {
	const p = new Panel("buyuk_saldiri_3", 203);
	p.sky(["night0", "night1", "night2"], 0, H);
	p.stars(50, 200);
	// kule yakın plan
	p.tower(250, H + 20, 230, "soil1", "soil2");
	// kulede asker, namlu alevi
	p.person(272, 168, 40, "ink", "aim", 1);
	p.person(256, 168, 36, "ink", "aim", 1);
	p.ell(296, 148, 22, 14, "lamp_light");
	p.ell(300, 151, 10, 8, "paper");
	p.dither(270, 120, 100, 70, "lamp", [0.5, 0], { direction: "radial", pattern: "bayer4" });
	// mermi izleri
	for (let i = 0; i < 6; i++) p.line(330 + i * 40, 152 + i * 18, 360 + i * 40, 164 + i * 18, "lamp");
	// aşağıda sürü
	const r = rng(31);
	for (let i = 0; i < 40; i++) {
		const x = 380 + Math.floor(r() * 330);
		p.zombie(x, 380 - Math.floor(r() * 30), 24 + Math.floor(r() * 10), "z0", -1);
	}
	p.vignette();
	return p;
}

function saldiri4() {
	const p = new Panel("buyuk_saldiri_4", 204);
	p.sky(["stone_light", "bone", "dawn1", "dawn0"], 0, 270);
	p.ell(320, 236, 60, 60, "lamp_light");
	p.hills(250, 14, "stone_mid", 41);
	p.ground(280, "soil1", "soil2");
	// duman sütunları
	p.smoke(150, 240, 6, 30, 3, "stone_mid");
	p.smoke(540, 250, 5, 26, 5, "stone_mid");
	// hasarlı duvar, ayakta kalanlar
	p.wall(0, 320, 704, 90);
	p.rect(260, 230, 60, 90, "dawn0");
	p.dither(260, 230, 60, 90, "dawn1", 0.5);
	p.rect(258, 300, 64, 20, "soil2");
	for (const [x, h] of [[200, 44], [236, 40], [342, 42], [380, 38], [420, 46]]) p.person(x, 320, h, "ink", "stand", 1);
	// düşmüş zombiler
	for (const x of [90, 500, 610]) p.rect(x, 330, 30, 6, "z1");
	p.ground(320, "soil0", "soil1");
	for (const x of [90, 500, 610]) p.rect(x, 324, 30, 6, "z1");
	return p;
}

// ============ YER ALTI ============
function yeralti1() {
	const p = new Panel("yeralti_1", 301);
	p.rect(0, 0, W, H, "night_shadow");
	// koridor perspektifi
	p.poly([[0, 0], [W, 0], [460, 140], [244, 140]], "dusk_shadow");
	p.poly([[0, H], [W, H], [460, 260], [244, 260]], "stone_dark");
	p.poly([[0, 0], [244, 140], [244, 260], [0, H]], "stone_dark");
	p.poly([[W, 0], [460, 140], [460, 260], [W, H]], "stone_dark");
	// tavan lambaları (yanmış)
	p.rect(244, 140, 216, 120, "dusk_shadow");
	p.dither(244, 140, 216, 120, "lamp_light", [0.5, 0], { direction: "radial", pattern: "bayer4" });
	for (const [y, w] of [[18, 120], [60, 80], [96, 50], [122, 30]]) {
		p.dither(352 - w, y - w * 0.3, w * 2, w * 0.9, "lamp", [0.5, 0], { direction: "radial", pattern: "bayer4" });
		p.rect(352 - w / 2, y, w, 4, "lamp_light");
	}
	// duvarda ATLAS logosu
	p.ell(70, 150, 70, 70, "metal0");
	p.ell(80, 160, 50, 50, "stone_dark");
	p.poly([[105, 162], [124, 205], [86, 205]], "metal1");
	p.text(58, 230, "ATLAS", "metal1", 2);
	// zemin çizgileri
	for (let i = 0; i < 6; i++) p.line(352, 260, i * 140, H, "dusk_shadow");
	p.person(352, 250, 34, "ink", "stand", 1);
	p.vignette("ink", 0.6);
	return p;
}

function yeralti2() {
	const p = new Panel("yeralti_2", 302);
	p.rect(0, 0, W, H, "lab0");
	p.rect(0, 300, W, 96, "night_shadow");
	p.rect(0, 296, W, 4, "lab1");
	// cam tüpler
	const tubes = [[60, false], [180, false], [300, true], [420, false], [540, false]];
	for (const [x, broken] of tubes) {
		p.rect(x, 60, 90, 20, "metal0");
		p.rect(x, 280, 90, 22, "metal0");
		p.rect(x + 6, 80, 78, 200, "lab1");
		p.dither(x + 6, 80, 78, 200, "glass", 0.12, { pattern: "bayer4" });
		p.rect(x + 12, 90, 4, 180, "glass");
		if (!broken) {
			p.rect(x + 6, 200 + (x % 40), 78, 80 - (x % 40), "lab2");
			p.dither(x + 6, 190 + (x % 40), 78, 12, "lab2", [0, 0.8]);
		} else {
			p.rect(x + 6, 80, 78, 200, "night_shadow");
			p.poly([[x + 6, 140], [x + 30, 170], [x + 20, 210], [x + 6, 230]], "glass");
			p.poly([[x + 84, 120], [x + 60, 160], [x + 84, 190]], "glass");
			p.poly([[x + 30, 280], [x + 60, 280], [x + 70, 274], [x + 20, 274]], "lab2");
			// cam kırıkları yerde, sıvı birikintisi
			p.ell(x - 30, 320, 150, 18, "lab1");
			for (let i = 0; i < 12; i++) p.px(x - 20 + i * 11, 318 + (i % 3) * 4, "glass");
		}
	}
	p.dither(0, 0, W, H, "lab2", [0, 0.15], { pattern: "bayer4" });
	p.vignette("ink", 0.6);
	return p;
}

function yeralti3() {
	const p = new Panel("yeralti_3", 303);
	p.rect(0, 0, W, H, "ink");
	// monitör
	p.rect(150, 50, 404, 260, "metal0");
	p.rect(166, 64, 372, 220, "lab0");
	p.dither(166, 64, 372, 220, "lab1", 0.25, { pattern: [[0], [1]] });
	p.text(196, 90, "ATLAS BIYOTEKNIK", "lab2", 1);
	p.text(196, 116, "PROJE:", "lab2", 2);
	p.text(296, 112, "SINIR-7", "bad", 3);
	p.text(196, 160, "DOZ: TAM", "lab2", 1);
	p.text(196, 176, "DENEK SAYISI: 31", "lab2", 1);
	p.text(196, 192, "SONUC: HUCRE YENILENMESI DURMUYOR", "lab2", 1);
	p.rect(196, 220, 200, 10, "bad");
	p.text(200, 222, "GIZLI - ASKERI SOZLESME", "paper", 1);
	p.rect(196, 248, 6, 10, "lab2");
	// masa ve klavye
	p.rect(0, 330, W, 66, "night_shadow");
	p.rect(210, 340, 280, 18, "stone_dark");
	for (let i = 0; i < 20; i++) p.rect(216 + i * 13, 344, 10, 4, "stone_mid");
	p.rect(250, 310, 200, 20, "metal0");
	p.dither(100, 0, 500, 340, "lab2", [0.12, 0], { direction: "radial", pattern: "bayer4" });
	p.vignette("ink", 0.5);
	return p;
}

function yeralti4() {
	const p = new Panel("yeralti_4", 304);
	p.rect(0, 0, W, H, "night_shadow");
	p.rect(0, 320, W, 76, "ink");
	// kırmızı alarm ışığı
	p.dither(0, 0, W, H, "red_dim", [0.5, 0.1], { pattern: "bayer4" });
	p.ell(340, 20, 30, 16, "bad");
	// ağır kapı, içeriden dışa bükülmüş
	p.rect(220, 60, 270, 262, "metal0");
	p.rect(232, 72, 246, 250, "ink");
	p.poly([[240, 80], [350, 70], [380, 200], [330, 322], [250, 322]], "metal0");
	p.poly([[372, 70], [470, 80], [470, 322], [400, 322], [430, 200]], "metal0");
	p.poly([[350, 70], [372, 70], [430, 200], [400, 322], [330, 322], [380, 200]], "ink");
	// pençe izleri
	for (let i = 0; i < 4; i++) p.line(270 + i * 9, 130, 300 + i * 9, 210, "stone_light");
	for (let i = 0; i < 3; i++) p.line(420 + i * 9, 140, 440 + i * 9, 230, "stone_light");
	// "0" levhası
	p.rect(318, 30, 70, 30, "bone");
	p.text(332, 36, "HUCRE", "ink", 1);
	p.text(346, 46, "0", "bad", 1);
	// yerde kopmuş kayışlar
	p.rect(260, 334, 60, 4, "soil2");
	p.rect(400, 340, 40, 4, "soil2");
	p.vignette("ink", 0.6);
	return p;
}

// ============ YENİ ŞAFAK ============
function safak1() {
	const p = new Panel("yeni_safak_1", 401);
	p.sky(["night0", "night1", "night2"], 0, 330);
	p.stars(110, 260);
	// yayın direği ve dalgalar
	const top = 130;
	for (let i = 1; i <= 7; i++) p.arc(352, top, i * 44, i * 24, -Math.PI * 0.95, -Math.PI * 0.05, i % 2 ? "lamp" : "lamp_light");
	p.line(352, 330, 340, top, "metal1");
	p.line(352, 330, 364, top, "metal1");
	for (let y = top + 10; y < 330; y += 20) {
		p.line(342, y, 362, y + 20, "metal0");
		p.line(362, y, 342, y + 20, "metal0");
	}
	p.ell(347, top - 8, 10, 10, "bad");
	// ufukta binlerce göz
	const r = rng(41);
	p.hills(322, 10, "night_shadow", 42);
	for (let i = 0; i < 110; i++) p.px(Math.floor(r() * W), 306 + Math.floor(r() * 18), "bad");
	p.ground(332, "ink");
	p.rect(300, 300, 104, 32, "stone_dark");
	p.rect(306, 306, 20, 10, "lamp");
	p.vignette();
	return p;
}

function safak2() {
	const p = new Panel("yeni_safak_2", 402);
	p.sky(["night1", "night2", "dusk1"], 0, 260);
	p.ground(300, "soil0", "soil1");
	// her yerde ateş ve duman
	for (const x of [80, 260, 520, 640]) {
		p.smoke(x, 220, 6, 28, x);
		p.flame(x - 10, 300, 24, 40);
	}
	// sürü dalga dalga
	const r = rng(51);
	for (let i = 0; i < 70; i++) p.zombie(330 + Math.floor(r() * 380), 300 + Math.floor(r() * 50), 26 + Math.floor(r() * 16), "z0", -1);
	p.brute(560, 330, 90, "z0", -1);
	// duvar ve savunanlar
	p.wall(250, 340, 40, 140);
	for (const [x, y] of [[180, 350], [210, 354], [140, 352], [100, 356]]) p.person(x, y, 44, "ink", "aim", 1);
	p.tower(200, 340, 150, "soil1", "soil2");
	p.person(214, 176, 34, "ink", "aim", 1);
	p.vignette();
	return p;
}

function safak3() {
	const p = new Panel("yeni_safak_3", 403);
	p.sky(["blue1", "day1", "dawn1", "dawn0"], 0, 270);
	p.ell(310, 210, 90, 90, "lamp_light");
	p.dither(220, 120, 270, 270, "lamp_light", [0.5, 0], { direction: "radial", pattern: "bayer4" });
	p.hills(250, 20, "dusk1", 61);
	p.hills(270, 12, "stone_mid", 62);
	p.ground(290, "soil1", "soil2");
	// telsiz başında Ece, gün doğumu
	p.rect(420, 270, 60, 26, "metal0");
	p.rect(426, 276, 22, 8, "good");
	p.line(470, 270, 500, 200, "metal1");
	p.person(400, 300, 44, "ink", "stand", 1, "antenna");
	p.person(360, 300, 46, "ink", "stand", 1);
	// uzaktan cevap veren ışıklar (kuzey, liman, dağ)
	for (const [x, y] of [[90, 230], [560, 236], [640, 250]]) {
		p.rect(x, y, 2, 22, "ink");
		p.px(x, y - 2, "bad");
		for (let i = 1; i <= 2; i++) p.arc(x, y - 2, i * 6, i * 6, -Math.PI * 0.85, -Math.PI * 0.15, "paper");
	}
	p.dither(0, 300, W, 96, "soil0", [0, 0.6]);
	return p;
}

function safak4() {
	const p = new Panel("yeni_safak_4", 404);
	p.sky(["day0", "day1"], 0, 220);
	for (const [x, y] of [[100, 50], [400, 30], [580, 70]]) {
		p.ell(x, y, 70, 18, "paper");
		p.ell(x + 20, y - 8, 40, 18, "paper");
	}
	p.hills(200, 18, "leaf1", 71);
	p.ground(220, "leaf2", "leaf3");
	// tarlalar (sıra sıra)
	for (let y = 230; y < H; y += 12) {
		p.rect(0, y, W, 5, y % 24 ? "leaf3" : "leaf4");
		p.dither(0, y + 5, W, 7, "soil2", 0.3);
	}
	// duvarlar, binalar, kule, bayrak
	p.wall(0, 240, 704, 40, ["soil2", "soil3", "soil1"]);
	for (const [x, w, h] of [[120, 60, 50], [200, 80, 60], [320, 50, 44], [420, 90, 70], [540, 70, 52]]) {
		p.rect(x, 200 - h, w, h + 2, "soil2");
		p.poly([[x - 6, 200 - h], [x + w / 2, 200 - h - 20], [x + w + 6, 200 - h]], "bad");
		p.rect(x + w / 2 - 5, 186, 10, 16, "soil0");
		p.rect(x + 8, 200 - h + 10, 8, 8, "lamp_light");
	}
	p.tower(640, 202, 90, "soil1", "soil3");
	p.rect(652, 80, 2, 30, "ink");
	p.rect(654, 80, 20, 12, "blue1");
	// tarlada insanlar ve çocuklar
	for (const [x, h] of [[90, 40], [130, 26], [300, 42], [340, 24], [470, 40], [600, 44]]) p.person(x, 330 + (x % 3) * 10, h, "dusk_shadow", "stand", 1);
	return p;
}

// ============ KAPALI KAPILAR ============
function kapali1() {
	const p = new Panel("kapali_kapilar_1", 501);
	p.sky(["night0", "night1"], 0, 260);
	p.ground(300, "ink", "night_shadow");
	// askerî kamyonlar, farlar
	for (const x of [80, 320]) {
		p.rect(x, 210, 170, 70, "metal0");
		p.rect(x + 170, 236, 60, 44, "metal0");
		p.rect(x + 178, 242, 30, 16, "night1");
		for (const wx of [x + 20, x + 120, x + 190]) {
			p.ell(wx, 270, 30, 30, "ink");
			p.ell(wx + 9, 279, 12, 12, "metal0");
		}
		p.poly([[x + 230, 248], [x + 400, 220], [x + 400, 300], [x + 230, 262]], "night2");
		p.dither(x + 230, 220, 170, 80, "lamp_light", [0.6, 0], { direction: "right", pattern: "bayer4", over: ["night2"] });
		p.rect(x + 226, 248, 6, 8, "lamp_light");
	}
	// kasa: asker taşıyor
	p.rect(270, 262, 44, 26, "stone_mid");
	p.rect(270, 262, 44, 4, "bad");
	p.rect(288, 270, 8, 8, "lamp");
	p.person(256, 300, 46, "night_shadow", "stand", 1);
	p.person(330, 300, 46, "night_shadow", "stand", -1);
	// Erdem: önde, kepli
	p.person(470, 320, 70, "ink", "stand", -1);
	p.rect(458, 248, 24, 5, "ink");
	p.vignette();
	return p;
}

function kapali2() {
	const p = new Panel("kapali_kapilar_2", 502);
	p.sky(["night0", "night1"], 0, H);
	// ışıldak huzmeleri
	for (const [x, ang] of [[120, -0.5], [580, 0.45]]) {
		p.poly([[x, 260], [x + 400 * ang - 40, 0], [x + 400 * ang + 40, 0]], "night2");
		p.dither(x - 200, 0, 400, 260, "moon", [0, 0.35], { direction: "up", pattern: "bayer4", over: ["night2"] });
	}
	p.ground(320, "stone_dark", "stone_mid");
	// yüksek beton duvar, tel
	p.rect(0, 180, W, 150, "stone_mid");
	for (let x = 0; x < W; x += 44) p.rect(x, 180, 2, 150, "stone_dark");
	p.rect(0, 176, W, 6, "stone_light");
	for (let x = 0; x < W; x += 12) p.ell(x, 164, 12, 12, "metal0");
	p.ell(0, 164, W, 1, "metal0");
	// gözetleme kuleleri ve lambalar
	for (const x of [100, 560]) {
		p.rect(x, 120, 40, 60, "stone_dark");
		p.rect(x - 4, 110, 48, 12, "metal0");
		p.ell(x + 12, 112, 16, 10, "lamp_light");
	}
	// büyük kapı kapanıyor
	p.rect(280, 200, 144, 130, "metal0");
	p.rect(350, 200, 4, 130, "ink");
	for (let y = 210; y < 330; y += 16) p.rect(284, y, 136, 2, "metal1");
	p.text(304, 216, "HAT 1", "warn", 2);
	p.vignette();
	return p;
}

function kapali3() {
	const p = new Panel("kapali_kapilar_3", 503);
	p.sky(["night0", "night1", "night2"], 0, H);
	p.ground(320, "ink", "dusk_shadow");
	// tel örgü
	for (let x = 0; x < W; x += 10) {
		p.line(x, 120, x + 10, 320, "metal0");
		p.line(x + 10, 120, x, 320, "metal0");
	}
	for (let x = 0; x < W; x += 90) p.rect(x, 100, 4, 220, "metal1");
	for (let x = 0; x < W; x += 9) p.ell(x, 90, 10, 10, "metal0");
	p.rect(0, 92, W, 2, "metal0");
	// telin öbür yanında bekleyen insanlar (arkada)
	const r = rng(81);
	for (let i = 0; i < 18; i++) {
		const x = 20 + i * 38 + Math.floor(r() * 12);
		p.person(x, 318, 40 + Math.floor(r() * 16), "stone_dark", "stand", -1);
	}
	// teli tutan eller (öndekiler)
	for (const x of [160, 380, 540]) {
		p.person(x, 340, 70, "ink", "stand", 1);
		p.rect(x - 6, 240, 4, 18, "ink");
		p.rect(x + 4, 238, 4, 18, "ink");
	}
	p.rain(83, "stone_mid", 320);
	p.vignette();
	return p;
}

function kapali4() {
	const p = new Panel("kapali_kapilar_4", 504);
	p.rect(0, 0, W, H, "night_shadow");
	// iç oda: pencere, dışarıda ışıldak
	p.rect(400, 60, 220, 160, "night0");
	p.dither(400, 60, 220, 160, "night1", [0.6, 0]);
	p.poly([[420, 220], [500, 60], [530, 60]], "night2");
	p.rect(400, 60, 220, 6, "stone_dark");
	p.rect(400, 214, 220, 8, "stone_dark");
	p.rect(506, 60, 6, 160, "stone_dark");
	for (let x = 410; x < 620; x += 14) p.rect(x, 66, 2, 148, "metal0");
	// masada sessiz telsiz, kapalı ekran
	p.rect(0, 280, W, 116, "dusk_shadow");
	p.rect(0, 276, W, 6, "soil1");
	p.rect(140, 230, 110, 50, "metal0");
	p.rect(150, 240, 50, 18, "ink");
	p.rect(212, 244, 8, 8, "stone_dark");
	p.rect(228, 244, 8, 8, "stone_dark");
	p.line(240, 230, 260, 150, "metal1");
	// kulaklık masada, sönük lamba
	p.ell(270, 262, 30, 18, "ink");
	p.rect(60, 200, 10, 80, "stone_dark");
	p.ell(46, 186, 38, 22, "stone_mid");
	p.person(330, 330, 90, "ink", "stand", 1);
	p.vignette("ink", 0.6);
	return p;
}

const PANELS = [acilis1, acilis2, acilis3, acilis4, saldiri1, saldiri2, saldiri3, saldiri4,
	yeralti1, yeralti2, yeralti3, yeralti4, safak1, safak2, safak3, safak4, kapali1, kapali2, kapali3, kapali4];

mkdirSync(OUT, { recursive: true });
for (const fn of PANELS) {
	const p = fn();
	writeFileSync(join(OUT, p.name + ".json"), JSON.stringify(p.toJSON(), null, "\t") + "\n");
	console.log(`${p.name}: ${p.ops.length} işlem, ${Object.keys(p.palette).length} renk`);
}

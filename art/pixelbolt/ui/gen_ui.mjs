// X1: arayüz görsellerinin Pixelbolt tariflerini yazar (çizimi Pixelbolt yapar; bu betik yalnızca
// işlem listelerini üretir, belirlenimci). Çalıştırma: tools/art/build_ui.sh
//   art/pixelbolt/ui/portraits.json   diyalog portreleri, 48x48
//   art/pixelbolt/ui/icons_x1.json    rol ve bina ikonları, 16x16
//   art/pixelbolt/ui/menu_bg.json     ana menü sahnesi, 640x360
//   art/pixelbolt/ui/title.json       oyun adı başlığı (piksel yazı)
//   art/pixelbolt/ui/panel.json       ayarlar/duraklatma paneli çerçevesi (9 dilim), 24x24
import { writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const OUT = dirname(fileURLToPath(import.meta.url));

// Ortak palet (Art Bible renk kimlikleri + serbest ara tonlar, KARARLAR 43).
const PAL = {
	k: "#0d0b14", n1: "#1a1626", n2: "#2b2438", s1: "#433a52", s2: "#6a5f72", s3: "#9a8f95", bo: "#cfc4b8", pa: "#f2ead8",
	t0: "#6b4430", t1: "#a56b48", t2: "#d49a6e", t3: "#f0c9a0",
	o0: "#8a3f1e", o1: "#c4622d", o2: "#e8923a", o3: "#f5b56a",
	b0: "#1f3550", b1: "#2f4f7a", b2: "#4f86b8", b3: "#8ab8dc",
	m0: "#3b4650", m1: "#7f93a0", m2: "#c4ced6",
	e0: "#2a1f1a", e1: "#4a3526", e2: "#6e4e34", e3: "#9a7448", e4: "#c9a46a",
	y: "#f5c542", Y: "#ffe9a0", f: "#e8742a",
	r: "#d6453d", R: "#8e2a34",
	h0: "#1c1410", h1: "#3a2618", h2: "#5a3a22", h3: "#7a5232",
	g0: "#5e5a5c", g1: "#8a8484", g2: "#b8b2ac", g3: "#dcd8d2",
	v0: "#33362a", v1: "#4f5240", v2: "#727660",
	c0: "#2a3440", c1: "#3e4e5e", c2: "#5e7286", c3: "#8698aa",
	gr: "#6fbf73", gd: "#3f7a4a",
	sky0: "#0f1530", sky1: "#1b2550", sky2: "#2e3f7a", dusk0: "#8a4a6a", dusk1: "#d9744a", dusk2: "#f0a060", moon: "#c8d8f0",
};

// --- Küçük çizim yardımcısı: işlem listesi biriktirir ---
class L {
	constructor(name) { this.name = name; this.ops = []; }
	rect(x, y, w, h, c, filled = true) { this.ops.push({ op: "rect", x, y, w, h, color: c, ...(filled ? {} : { filled: false }) }); return this; }
	px(x, y, c) { this.ops.push({ op: "pixel", x, y, color: c }); return this; }
	pxs(list, c) { for (const [x, y] of list) this.px(x, y, c); return this; }
	ell(x, y, w, h, c, filled = true) { this.ops.push({ op: "ellipse", x, y, w, h, color: c, ...(filled ? {} : { filled: false }) }); return this; }
	poly(points, c) { this.ops.push({ op: "polygon", points, color: c }); return this; }
	line(x, y, x2, y2, c) { this.ops.push({ op: "line", x, y, x2, y2, color: c }); return this; }
	clear(x, y, w, h) { this.ops.push({ op: "clear", x, y, w, h }); return this; }
	text(x, y, text, c, extra = {}) { this.ops.push({ op: "text", x, y, text, color: c, ...extra }); return this; }
	dither(x, y, w, h, c, density, direction = "down", pattern = "bayer4") {
		const o = { op: "dither", x, y, w, h, color: c, density, pattern };
		if (Array.isArray(density)) o.direction = direction;
		this.ops.push(o); return this;
	}
	grid(x, y, rows) { this.ops.push({ op: "grid", x, y, rows }); return this; }
	outline(c = "k", extra = {}) { this.ops.push({ op: "outline", color: c, ...extra }); return this; }
	json() { return { name: this.name, ops: this.ops }; }
}

function write(file, obj) {
	writeFileSync(join(OUT, file), JSON.stringify(obj, null, 1) + "\n");
}

// =====================================================================================
// PORTRELER (48x48): arka plan + büst (dış kontur ink) + çerçeve
// =====================================================================================
const PW = 48;

function background(top, bottom) {
	const b = new L("bg");
	b.rect(0, 0, PW, PW, bottom);
	b.dither(1, 1, PW - 2, 30, top, [0.85, 0.0], "down");
	return b;
}

function frame() {
	const f = new L("frame");
	f.rect(0, 0, PW, PW, "k", false);
	f.rect(1, 1, PW - 2, PW - 2, "s1", false);
	f.px(1, 1, "s2").px(2, 1, "s2").px(1, 2, "s2");
	return f;
}

// Ortak yüz: baş elipsi, sağ yan gölge, kulaklar, boyun, göz, kaş, burun, ağız.
// o: { cx, top, w, h, brow, eyesY, mouth, skin: [gölge, ana, ışık], browColor, browTilt }
function face(c, o = {}) {
	const cx = o.cx ?? 24, top = o.top ?? 9, w = o.w ?? 18, h = o.h ?? 21;
	const [sd, sm, sl] = o.skin ?? ["t1", "t2", "t3"];
	const x0 = cx - w / 2;
	// boyun
	c.rect(cx - 3, top + h - 4, 6, 9, sd);
	c.rect(cx - 3, top + h - 4, 3, 7, sm);
	// kulaklar
	const ey = o.eyesY ?? top + 10;
	c.rect(x0 - 1, ey - 1, 2, 5, sm).px(x0 - 1, ey + 1, sd);
	c.rect(x0 + w - 1, ey - 1, 2, 5, sd);
	// baş: gölge tonu, üstüne sola kaymış ana ton
	c.ell(x0, top, w, h, sd);
	c.ell(x0, top, w - 3, h - 1, sm);
	// alın/yanak ışığı (sol üst)
	c.pxs([[x0 + 3, top + 4], [x0 + 4, top + 3], [x0 + 3, top + 5], [x0 + 3, ey + 4], [x0 + 4, ey + 5]], sl);
	// çene altı gölgesi
	c.rect(cx - 4, top + h - 1, 8, 1, sd);
	// gözler (sağa bakar: göz bebeği sağda)
	const lx = cx - 5, rx = cx + 2;
	c.px(lx, ey, "pa").px(lx + 1, ey, "k").px(lx, ey + 1, sm).px(lx + 1, ey + 1, "k");
	c.px(rx, ey, "pa").px(rx + 1, ey, "k").px(rx, ey + 1, sd).px(rx + 1, ey + 1, "k");
	// kaşlar
	const bc = o.browColor ?? "h1";
	const tilt = o.browTilt ?? 0; // 1: çatık
	c.line(lx - 1, ey - 2 - (tilt ? 1 : 0), lx + 2, ey - 2, bc);
	c.line(rx - 1, ey - 2, rx + 2, ey - 2 - (tilt ? 1 : 0), bc);
	// burun
	c.px(cx, ey + 3, sl).px(cx, ey + 4, sd).px(cx + 1, ey + 5, sd).px(cx - 1, ey + 5, sd);
	// ağız
	const my = o.mouth ?? ey + 8;
	c.line(cx - 2, my, cx + 2, my, o.mouthColor ?? "t0");
	if (o.smile) c.px(cx - 3, my - 1, "t0").px(cx + 3, my - 1, "t0");
	return { cx, top, w, h, x0, ey, lx, rx, my };
}

// Omuz/gövde: kıyafet (gölge sağda).
function torso(c, dark, mid, light, opts = {}) {
	const top = opts.top ?? 35;
	c.poly([[3, 47], [6, top + 4], [13, top], [35, top], [42, top + 4], [45, 47]], dark);
	c.poly([[3, 47], [6, top + 4], [13, top], [27, top], [30, 47]], mid);
	if (light) c.line(7, top + 4, 12, top + 1, light).px(5, top + 8, light).px(6, top + 6, light);
}

const portraits = [];

// Lider (oyuncu): turuncu atkı, koyu ceket, sırt çantası askısı, kısa dağınık saç (cinsiyetsiz).
{
	const c = new L("char");
	torso(c, "k", "n2", "s1");
	// çanta askısı
	c.poly([[33, 36], [37, 36], [40, 47], [36, 47]], "e1").line(34, 37, 37, 46, "e2");
	const f = face(c, { browColor: "h1" });
	// saç
	c.ell(14, 6, 20, 11, "h1");
	c.rect(14, 10, 3, 8, "h1").rect(31, 10, 3, 7, "h0");
	c.ell(15, 6, 14, 7, "h2");
	c.pxs([[16, 5], [19, 4], [22, 5], [25, 4], [28, 5], [31, 7], [15, 8]], "h1");
	c.pxs([[17, 7], [20, 6], [23, 7]], "h3");
	c.rect(17, 12, 6, 2, "h1").px(23, 12, "h1").px(26, 12, "h2").rect(27, 12, 4, 1, "h1");
	// atkı: boynu sarar, sol omuzdan sarkar
	c.poly([[15, 30], [33, 30], [35, 34], [33, 39], [15, 39], [13, 34]], "o1");
	c.poly([[15, 30], [27, 30], [28, 34], [26, 38], [15, 38], [13, 34]], "o2");
	c.line(15, 31, 24, 31, "o3").line(14, 34, 20, 34, "o3");
	c.line(17, 35, 30, 35, "o1").line(16, 37, 28, 37, "o0");
	c.poly([[14, 38], [20, 38], [19, 47], [13, 47]], "o1");
	c.line(15, 39, 15, 46, "o2").line(17, 40, 17, 46, "o0");
	c.outline("k");
	portraits.push({ id: "lider", bg: ["s1", "n2"], char: c, palette: {} });
}

// Ece: genç telsizci; kulaklık ve mikrofon, omuz hizasında koyu saç, mavi ceket.
{
	const c = new L("char");
	// arka saç
	c.ell(12, 7, 24, 30, "h1");
	torso(c, "b0", "b1", "b2");
	// yaka ve içlik
	c.poly([[20, 35], [28, 35], [24, 41]], "bo").line(24, 36, 24, 40, "s3");
	c.poly([[17, 35], [21, 35], [24, 42], [20, 44]], "b2").poly([[31, 35], [27, 35], [24, 42], [28, 44]], "b0");
	const f = face(c, { browColor: "h0", smile: true });
	// ön saç (kâkül)
	c.ell(15, 6, 19, 11, "h1");
	c.poly([[15, 11], [24, 8], [33, 11], [33, 13], [27, 12], [22, 14], [15, 15]], "h1");
	c.pxs([[17, 9], [19, 8], [21, 8]], "h2").line(14, 13, 14, 30, "h1").line(34, 13, 34, 28, "h0");
	c.outline("k");
	// kulaklık bandı ve kapaklar (ayrı katman: clear yalnız bandı kırpar)
	const hp = new L("headset");
	hp.ell(12, 3, 24, 22, "m0", false).ell(13, 4, 22, 20, "m0", false);
	hp.clear(10, 14, 28, 12);
	hp.rect(11, 14, 4, 9, "m0").rect(11, 15, 2, 6, "m1");
	hp.rect(33, 14, 4, 9, "m0").rect(34, 15, 2, 6, "m1");
	hp.px(17, 4, "m1").px(20, 3, "m1");
	hp.line(34, 23, 29, 27, "m0").px(28, 27, "k").px(28, 28, "k");
	hp.outline("k");
	portraits.push({ id: "ece", bg: ["b0", "n2"], char: c, extra: [hp] });
}

// Usta Kemal: emekli makine ustası; kır saç, kalın bıyık, alında gözlük, turuncu tulum.
{
	const c = new L("char");
	torso(c, "e1", "e2", "e3"); // gömlek
	// tulum gövdesi ve askılar
	c.poly([[11, 47], [12, 40], [36, 40], [37, 47]], "o1").poly([[11, 47], [12, 40], [27, 40], [28, 47]], "o2");
	c.rect(14, 35, 4, 6, "o2").rect(30, 35, 4, 6, "o1").px(15, 40, "y").px(31, 40, "y");
	c.rect(20, 43, 8, 4, "o1").line(20, 43, 27, 43, "o0");
	const f = face(c, { w: 20, h: 21, browColor: "g2", mouth: 27 });
	// kır saç: yanlar ve seyrek tepe
	c.rect(14, 12, 3, 8, "g1").rect(31, 12, 3, 8, "g0").px(14, 11, "g2").px(16, 10, "g2");
	c.pxs([[19, 9], [22, 8], [26, 8], [29, 9]], "g2");
	// alın kırışıkları
	c.line(19, 14, 23, 14, "t1").line(25, 14, 28, 14, "t1");
	// gözlük alında
	c.rect(14, 11, 20, 1, "k");
	c.ell(17, 9, 6, 5, "m0").ell(25, 9, 6, 5, "m0");
	c.rect(18, 10, 4, 3, "y").rect(26, 10, 4, 3, "y").px(18, 10, "Y").px(26, 10, "Y");
	// bıyık
	c.poly([[18, 25], [24, 23], [30, 25], [29, 27], [24, 25], [19, 27]], "g2");
	c.line(20, 24, 23, 24, "g3");
	c.outline("k");
	portraits.push({ id: "kemal", bg: ["e1", "e0"], char: c });
}

// Dr. Leyla Kaya: virolog; topuz saç, gözlük, beyaz önlük, göğüste küçük kırmızı haç.
{
	const c = new L("char");
	torso(c, "s3", "pa", null);
	c.line(7, 39, 12, 36, "pa");
	// iç bluz ve önlük yakaları
	c.poly([[19, 35], [29, 35], [24, 44]], "b1");
	c.poly([[16, 35], [20, 35], [24, 45], [21, 47], [17, 47]], "bo");
	c.poly([[32, 35], [28, 35], [24, 45], [27, 47], [31, 47]], "s3");
	// steteskop
	c.line(19, 35, 18, 41, "m0").line(29, 35, 30, 41, "m0").px(30, 42, "m1");
	// haç
	c.rect(10, 41, 3, 1, "r").rect(11, 40, 1, 3, "r");
	const f = face(c, { browColor: "h0", mouth: 26 });
	// saç: ortadan ayrık, topuz
	c.ell(20, 2, 9, 7, "h0").px(22, 3, "h1").px(23, 3, "h1");
	c.ell(15, 7, 19, 10, "h0");
	c.poly([[15, 12], [23, 8], [24, 9], [18, 14], [15, 18]], "h0").poly([[33, 12], [25, 8], [24, 9], [30, 14], [33, 18]], "h0");
	c.pxs([[18, 9], [20, 8]], "h1");
	// gözlük
	c.rect(17, 17, 5, 4, "m0", false).rect(25, 17, 5, 4, "m0", false).line(22, 18, 24, 18, "m0");
	c.px(18, 18, "m2").px(26, 18, "m2");
	c.outline("k");
	portraits.push({ id: "leyla", bg: ["c1", "c0"], char: c });
}

// Selim: Sanayi topluluğunun lideri; sakal, kısa siyah saç, kahve deri ceket, zeytin boyunluk, kaşta yara izi.
{
	const c = new L("char");
	torso(c, "e1", "e2", "e3");
	c.poly([[13, 35], [19, 35], [23, 44], [17, 45]], "e3").poly([[35, 35], [29, 35], [25, 44], [31, 45]], "e1");
	c.poly([[16, 31], [32, 31], [33, 36], [15, 36]], "v1").line(16, 34, 31, 34, "v0").line(17, 32, 24, 32, "v2");
	const f = face(c, { browColor: "h0", browTilt: 1, mouth: 27 });
	// sakal
	c.poly([[15, 20], [17, 27], [21, 31], [27, 31], [31, 27], [33, 20], [32, 26], [28, 29], [20, 29], [16, 26]], "h0");
	c.poly([[19, 25], [24, 24], [29, 25], [28, 27], [20, 27]], "h1");
	c.line(22, 27, 26, 27, "t0");
	// saç
	c.ell(15, 6, 18, 9, "h0").rect(15, 10, 2, 6, "h0").rect(31, 10, 2, 5, "h0");
	c.pxs([[18, 7], [21, 6], [24, 6]], "h1");
	// yara izi (sol kaş)
	c.line(18, 15, 20, 19, "t3").px(19, 17, "t0");
	c.outline("k");
	portraits.push({ id: "selim", bg: ["v1", "v0"], char: c });
}

// Yüzbaşı Murat Erdem: karantina hattının komutanı; bere, mavi-gri üniforma, apolet, sert bakış, hafif sakal.
{
	const c = new L("char");
	torso(c, "c0", "c1", "c2");
	// yaka, kravat yok: kapalı üniforma yakası
	c.poly([[18, 33], [30, 33], [31, 37], [24, 40], [17, 37]], "c2").line(24, 35, 24, 46, "c0");
	c.px(26, 41, "m2").px(26, 44, "m2");
	// apoletler ve rütbe
	c.rect(6, 37, 9, 2, "c2").rect(33, 37, 9, 2, "c1");
	c.px(9, 37, "y").px(12, 37, "y").px(36, 37, "y").px(39, 37, "y");
	const f = face(c, { browColor: "h0", browTilt: 1, mouth: 27 });
	// hafif sakal
	c.dither(17, 23, 14, 8, "t1", 0.5, "down", "bayer2");
	c.line(22, 27, 26, 27, "t0");
	// kulak üstü kısa saç
	c.rect(15, 11, 2, 5, "h0").rect(31, 11, 2, 4, "h0");
	// bere (sağa yatık) ve arma
	c.poly([[13, 12], [16, 6], [24, 3], [33, 4], [37, 8], [35, 12]], "R");
	c.poly([[13, 12], [16, 6], [24, 3], [27, 4], [24, 12]], "r");
	c.rect(13, 11, 22, 2, "k");
	c.rect(17, 7, 3, 3, "y").px(18, 8, "Y");
	c.outline("k");
	portraits.push({ id: "erdem", bg: ["c1", "n2"], char: c });
}

// Telsiz: el telsizi ve yayılan dalgalar (telsiz yayınları ve sesi bilinmeyen konuşmalar).
{
	const c = new L("char");
	c.line(20, 4, 20, 14, "m0").rect(19, 3, 3, 2, "k");
	c.rect(15, 13, 17, 31, "s1").rect(15, 13, 12, 31, "s2");
	c.rect(18, 17, 11, 6, "k").rect(19, 18, 9, 4, "gd").pxs([[20, 19], [22, 19], [23, 20], [25, 19]], "gr");
	for (let i = 0; i < 4; i++) c.line(18, 26 + i * 2, 28, 26 + i * 2, "n1");
	c.rect(18, 36, 3, 3, "y").rect(22, 36, 3, 3, "m1").rect(26, 36, 3, 3, "m1");
	c.rect(32, 20, 2, 8, "s1");
	c.outline("k");
	const w = new L("waves");
	w.ell(28, 8, 12, 14, "b3", false).clear(28, 8, 6, 14);
	w.ell(30, 4, 16, 22, "b2", false).clear(30, 4, 8, 22);
	w.clear(36, 8, 12, 1).clear(38, 18, 10, 1);
	portraits.push({ id: "telsiz", bg: ["sky1", "sky0"], char: c, extra: [w] });
}

// Genel: bilinmeyen konuşan; koyu siluet ve soru işareti.
{
	const c = new L("char");
	torso(c, "n1", "s1", null);
	c.rect(21, 27, 6, 9, "s1");
	c.ell(15, 8, 18, 21, "s1").ell(15, 8, 15, 20, "s2");
	c.text(24, 13, "?", "bo", { align: "center" });
	c.outline("k");
	portraits.push({ id: "genel", bg: ["s1", "n1"], char: c });
}

// Leyla'nın Notları: kareli defter sayfası, el yazısı satırlar, kırmızı haç damgası ve kalem.
{
	const c = new L("char");
	// defter (hafif eğik dikdörtgen)
	c.poly([[9, 8], [37, 5], [40, 42], [12, 45]], "bo");
	c.poly([[9, 8], [35, 5], [37, 40], [11, 43]], "pa");
	// spiral
	for (let i = 0; i < 7; i++) c.px(10 + Math.round(i * 0.06), 11 + i * 5, "s2");
	// satırlar
	for (let i = 0; i < 6; i++) {
		const y = 15 + i * 4;
		c.line(15, y + 1, 33, y - 1, "s3");
		c.line(15, y, 15 + (i % 3 === 2 ? 9 : 15), y - 1, i === 0 ? "b1" : "b0");
	}
	// damga
	c.rect(26, 33, 7, 7, "R", false).rect(28, 35, 3, 1, "r").rect(29, 34, 1, 3, "r");
	c.outline("k");
	const p = new L("pen");
	p.line(31, 43, 43, 27, "b1").line(32, 43, 44, 27, "b2").px(30, 44, "k").px(44, 26, "m1").px(45, 25, "m1");
	p.outline("k");
	portraits.push({ id: "leyla_notlari", bg: ["e1", "e0"], char: c, extra: [p] });
}

write("portraits.json", {
	version: 1,
	name: "portraits",
	width: PW,
	height: PW,
	palette: PAL,
	animations: {},
	frames: portraits.map((p) => ({
		name: p.id,
		layers: [background(p.bg[0], p.bg[1]).json(), p.char.json(), ...(p.extra ?? []).map((l) => l.json()), frame().json()],
	})),
});

export const PORTRAIT_IDS = portraits.map((p) => p.id);
console.log("portreler: " + PORTRAIT_IDS.join(" "));

// =====================================================================================
// İKONLAR (16x16): rol ve bina. V3 ikonlarıyla aynı dil: 1 px ink kontur, şeffaf zemin.
// =====================================================================================
const ICON_PAL = {
	k: "#0d0b14", a: "#4a3526", b: "#6e4e34", c: "#9a7448", d: "#c9a46a",
	m: "#3b4650", n: "#7f93a0", o: "#c4ced6", y: "#f5c542", Y: "#ffe9a0",
	r: "#d6453d", R: "#8e2a34", p: "#f2ead8", P: "#cfc4b8", B: "#4f86b8", i: "#2f4f7a",
	g: "#6fbf73", G: "#3f7a4a", f: "#e8742a", e: "#e8923a", F: "#a8421e", s: "#433a52", t: "#6a5f72",
	w: "#e4c060", W: "#b08a30",
};
const ICONS = {
	role_worker: [ // sarı baret
		"................",
		"................",
		"................",
		"......kkkk......",
		"....kkYyyykk....",
		"...kYyykkyyyk...",
		"...kYyykyyyyk...",
		"..kYyyykyyyyWk..",
		"..kyyyykyyyyWk..",
		"..kyyyykyyyWWk..",
		"kkkkkkkkkkkkkkkk",
		"kYyyyyyyyyyyyWWk",
		"kkkkkkkkkkkkkkkk",
		"................",
		"................",
		"................",
	],
	role_soldier: [ // kask ve tüfek
		"................",
		"...........kk...",
		"..........knk...",
		".....kkkkknk....",
		"...kkoonnkk.....",
		"..konnnnkmk.....",
		"..knnnnkmmmk....",
		".knnnnkmmmmmk...",
		".knnnmmmmmmmk...",
		"kkkkkkkkkkkkkk..",
		"knnnnnnnnnmmmk..",
		"kkkkkkkkkkkkkk..",
		".....kak........",
		"....kbak........",
		"....kkk.........",
		"................",
	],
	role_doctor: [ // steteskop
		"................",
		"..kk......kk....",
		"..kok....kok....",
		"..kmk....kmk....",
		"..kmk....kmk....",
		"..kmk....kmk....",
		"...kmk..kmk.....",
		"....kmkkmk......",
		".....kmmk.......",
		"......kmk.......",
		"......kmk...kkk.",
		"......kmkkkkonok",
		".......kmmmmkonk",
		"........kkkk.kk.",
		"................",
		"................",
	],
	role_engineer: [ // turuncu saplı anahtar
		"................",
		"...........kkk..",
		"..........konk..",
		"..........kok.k.",
		".........knnkknk",
		"........knnnnnnk",
		".......knnnnmmk.",
		"......kenkkkkk..",
		".....keFk.......",
		"....keFk........",
		"...keFk.........",
		"..keFk..........",
		".keFk...........",
		".kFk............",
		"..k.............",
		"................",
	],
	bld_wall: [ // ahşap kazık duvar
		"................",
		"..k...k...k...k.",
		".kdk.kdk.kdk.kdk",
		".kdk.kdk.kdk.kdk",
		".kdbkkdbkkdbkkdb",
		".kdbkkdbkkdbkkdb",
		"kkkkkkkkkkkkkkkk",
		"knnnnnnnnnnnnnmk",
		"kkkkkkkkkkkkkkkk",
		".kdbkkdbkkdbkkdb",
		".kdbkkdbkkdbkkdb",
		".kcbkkcbkkcbkkcb",
		".kcbkkcbkkcbkkcb",
		".kkkkkkkkkkkkkkk",
		"................",
		"................",
	],
	bld_watchtower: [ // gözetleme kulesi
		"......kkkk......",
		"....kkbbbbkk....",
		"...kbbbbbbbbk...",
		"..kkkkkkkkkkkk..",
		"...kdk.yy.kdk...",
		"...kdk.yy.kdk...",
		"..kkkkkkkkkkkk..",
		"...kdcbk.kdcbk..",
		"....kdk...kdk...",
		"....kdkkkkkdk...",
		"....kdk.k.kdk...",
		"....kdkk.kkdk...",
		"...kdk.k.k.kdk..",
		"...kdkk...kkdk..",
		"..kdk.......kdk.",
		"..kkk.......kkk.",
	],
	bld_storage: [ // sandık
		"................",
		"................",
		"..kkkkkkkkkkkk..",
		"..kddddddddcck..",
		"..kkkkkkkkkkkk..",
		"..kdckddddkcbk..",
		"..kdcckddkccbk..",
		"..kdcddkkdccbk..",
		"..kdcdkkkkccbk..",
		"..kdckddddkcbk..",
		"..kdkcccccckbk..",
		"..kkkkkkkkkkkk..",
		"..kddddddddcck..",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
	],
	bld_farm: [ // buğday demeti
		"................",
		"....kk.kk.kk....",
		"...kwkkwkkwk....",
		"...kwYkwYkwYk...",
		"....kwkwkkwk....",
		"....kWkwkwWk....",
		".....kWkWkWk....",
		"......kWWWk.....",
		"......kkkkk.....",
		"......kbebk.....",
		"......kkkkk.....",
		".....kWkWkWk....",
		"....kWk.W.kWk...",
		"....kk..W..kk...",
		"........k.......",
		"................",
	],
	bld_engineering_workshop: [ // dişli
		"................",
		"......kkkk......",
		"..kk..konk..kk..",
		".konkkonnkkonk..",
		".knnnnnnnnnnnk..",
		"..knnnkkkknnk...",
		".kknnkk..kknnkk.",
		"konnnk....knnnmk",
		"knnnnk....knnmmk",
		".kknnkk..kknmkk.",
		"..knnnkkkknnmk..",
		".knnnnnnnnnmmmk.",
		".knmkknnmmkkmk..",
		"..kk..kmmk..kk..",
		"......kkkk......",
		"................",
	],
	bld_ammo_workshop: [ // örs ve mermi
		"................",
		"...........k....",
		"..........kok...",
		"..........knk...",
		".........kyyyk..",
		".........kYyyk..",
		".........kYyyk..",
		"..kkkkkkkkddkk..",
		".kooonnnnnnnnmk.",
		"..kknnnnnnnmmk..",
		"....kknnnnmkk...",
		".....knnnnmk....",
		"....kknnnnmkk...",
		"...knnnnnnnmmk..",
		"...kkkkkkkkkkk..",
		"................",
	],
	bld_hospital: [ // kırmızı haçlı bina
		"................",
		".......kk.......",
		".....kkPPkk.....",
		"...kkPPPPPPkk...",
		".kkpppppppppPkk.",
		"kkkkkkkkkkkkkkkk",
		".kpppppppppppPk.",
		".kpppprrrppppPk.",
		".kppprrrrrpppPk.",
		".kpppprrrppppPk.",
		".kpppppppppppPk.",
		".kpkkkpppkkkpPk.",
		".kpkykpakkykpPk.",
		".kpkkkpakkkkpPk.",
		".kkkkkkkkkkkkkk.",
		"................",
	],
	bld_research_desk: [ // deney şişesi
		"................",
		"......kkkk......",
		"......kppk......",
		".......kpk......",
		".......kpk......",
		"......kpPk......",
		"......kpPk......",
		".....kpppPk.....",
		"....kpppppPk....",
		"...kpgggggPPk...",
		"...kgGgggggGk...",
		"..kggggYggggGk..",
		"..kgggggggYgGk..",
		"..kGGGGGGGGGGk..",
		"...kkkkkkkkkk...",
		"................",
	],
	bld_site: [ // inşa noktası: kazık ve sarı bayrak (bilinmeyen bina için genel)
		"................",
		"....kkkkkk......",
		"....kbkyyyk.....",
		"....kbkyYyyk....",
		"....kbkyyyyyk...",
		"....kbkyyyk.....",
		"....kbkkkk......",
		"....kbk.........",
		"....kbk.........",
		"....kbk.........",
		"....kbk.........",
		"....kbk.........",
		".kkkkbkkkkkkkk..",
		"kcccccccccccbbk.",
		".kkkkkkkkkkkkk..",
		"................",
	],
};
for (const [n, rows] of Object.entries(ICONS)) {
	if (rows.length !== 16 || rows.some((r) => r.length !== 16)) throw new Error(`ikon boyutu yanlış: ${n}`);
	for (const ch of rows.join("")) if (ch !== "." && !(ch in ICON_PAL)) throw new Error(`ikon ${n}: renk yok '${ch}'`);
}
write("icons_x1.json", {
	version: 1, name: "icons_x1", width: 16, height: 16, palette: ICON_PAL, animations: {},
	frames: Object.entries(ICONS).map(([name, rows]) => ({ name, ops: [{ op: "grid", x: 0, y: 0, rows }] })),
});
console.log("ikonlar: " + Object.keys(ICONS).join(" "));

// =====================================================================================
// ANA MENÜ SAHNESİ (640x360): alacakaranlıkta duvarlı yerleşim, kule, barakalar, kamp ateşi.
// Üst orta boş bırakılır (başlık ve düğmeler).
// =====================================================================================
{
	const W = 640, H = 360, G = 300;
	const sky = new L("sky");
	const bands = [["sky0", 0], ["sky1", 70], ["sky2", 140], ["dusk0", 200], ["dusk1", 250], ["dusk2", 284]];
	for (let i = 0; i < bands.length; i++) {
		const [c, y] = bands[i];
		const y2 = i + 1 < bands.length ? bands[i + 1][1] : G;
		sky.rect(0, y, W, y2 - y, c);
		if (i + 1 < bands.length) sky.dither(0, y2 - 14, W, 14, bands[i + 1][0], [0.0, 0.85], "down");
	}
	// yıldızlar (belirlenimci dağılım)
	let s = 7;
	const rnd = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;
	for (let i = 0; i < 70; i++) {
		const x = Math.floor(rnd() * W), y = Math.floor(rnd() * 120);
		sky.px(x, y, rnd() < 0.2 ? "pa" : "c3");
	}
	// ay
	sky.ell(524, 34, 24, 24, "moon").ell(530, 34, 20, 22, "sky1").ell(531, 35, 18, 20, "sky0");
	sky.ell(524, 34, 24, 24, "moon", false);
	sky.clear(0, 0, 1, 1);
	const moonFix = new L("moon");
	moonFix.ell(522, 32, 26, 26, "moon").ell(530, 30, 22, 24, "sky0");

	// uzak tepeler ve yıkık şehir silueti
	const far = new L("far");
	far.poly([[0, 262], [60, 250], [130, 258], [210, 244], [300, 256], [380, 246], [470, 255], [560, 240], [640, 252], [640, G], [0, G]], "#5a3a5a");
	const city = [[20, 40, 30], [70, 28, 22], [470, 46, 26], [505, 30, 18], [535, 58, 22], [570, 36, 30], [610, 24, 20]];
	for (const [x, h, w] of city) far.rect(x, 262 - h + 20, w, h, "#4a3050");
	far.pxs([[478, 252], [480, 244], [541, 240], [546, 256], [580, 250], [26, 256], [33, 248]], "#a0606a");
	const mid = new L("mid");
	mid.poly([[0, 276], [90, 268], [170, 278], [260, 270], [360, 280], [450, 268], [540, 276], [640, 270], [640, G], [0, G]], "#3a2440");
	// ölü ağaçlar
	for (const x of [40, 96, 560, 606]) {
		mid.line(x, 276, x, 236, "#2a1a30").line(x, 252, x - 8, 242, "#2a1a30").line(x, 246, x + 7, 236, "#2a1a30").line(x, 262, x + 9, 254, "#2a1a30");
	}

	// yerleşim: barakalar (duvarın arkasında), kule, duvar
	const set = new L("settlement");
	const huts = [[200, 60, 60], [356, 70, 72], [440, 54, 56]];
	for (const [x, w, h] of huts) {
		set.rect(x, G - h, w, h, "e1");
		set.poly([[x - 6, G - h], [x + w / 2, G - h - 20], [x + w + 6, G - h]], "e0");
		set.line(x - 6, G - h, x + w / 2, G - h - 20, "e2");
		set.rect(x + 8, G - h + 8, 6, 6, "y").px(x + 9, G - h + 9, "Y");
		set.rect(x + w - 16, G - h + 8, 6, 6, "y");
	}
	// baca dumanı
	// kule (sol)
	const tx = 160;
	set.line(tx, G, tx + 6, 200, "e0").line(tx + 1, G, tx + 7, 200, "e0");
	set.line(tx + 30, G, tx + 24, 200, "e0").line(tx + 29, G, tx + 23, 200, "e0");
	set.line(tx + 4, 270, tx + 27, 240, "e1").line(tx + 26, 270, tx + 4, 240, "e1");
	set.rect(tx - 4, 194, 40, 8, "e1").rect(tx - 4, 194, 40, 2, "e2");
	set.rect(tx - 2, 178, 2, 16, "e0").rect(tx + 32, 178, 2, 16, "e0");
	set.poly([[tx - 8, 178], [tx + 15, 164], [tx + 38, 178]], "e0").line(tx - 8, 178, tx + 15, 164, "e2");
	set.rect(tx + 12, 184, 6, 6, "y").px(tx + 13, 185, "Y");
	// duvar (kazıklar)
	for (let x = 120; x < 520; x += 8) {
		const h = 38 + ((x * 7) % 5);
		set.rect(x, G - h, 7, h, "e1").rect(x, G - h, 2, h, "e2");
		set.poly([[x, G - h], [x + 3, G - h - 4], [x + 6, G - h]], "e1");
	}
	set.rect(120, G - 24, 400, 3, "e0").rect(120, G - 12, 400, 2, "e0");
	// kapı (ortada açık)
	set.clear(312, G - 44, 24, 44);
	set.rect(312, G - 44, 24, 4, "e0");
	set.rect(316, G - 40, 16, 40, "#2a1a1c");

	// zemin
	const gr = new L("ground");
	gr.rect(0, G, W, H - G, "e0");
	gr.rect(0, G, W, 2, "e1");
	gr.dither(0, G + 2, W, 58, "k", [0.0, 0.7], "down");
	// ateşin ışık halkası
	gr.ell(250, G + 4, 140, 34, "e1").ell(266, G + 8, 108, 26, "#5a2e1c");
	gr.ell(292, G + 12, 60, 16, "o0");

	// kamp ateşi ve figürler
	const fire = new L("fire");
	const fx = 320, fy = G + 26;
	fire.line(fx - 12, fy, fx + 12, fy - 4, "e2").line(fx - 12, fy - 4, fx + 12, fy, "e1");
	fire.poly([[fx - 9, fy - 3], [fx - 5, fy - 16], [fx - 1, fy - 10], [fx + 2, fy - 22], [fx + 6, fy - 11], [fx + 9, fy - 3]], "f");
	fire.poly([[fx - 5, fy - 3], [fx - 2, fy - 11], [fx + 1, fy - 8], [fx + 3, fy - 15], [fx + 6, fy - 3]], "y");
	fire.poly([[fx - 2, fy - 3], [fx + 1, fy - 8], [fx + 3, fy - 3]], "Y");
	fire.pxs([[fx - 3, fy - 26], [fx + 5, fy - 30], [fx + 1, fy - 34]], "y");
	// Lider (ayakta, sağa bakar, turuncu atkı)
	const fig = new L("figures");
	const lx = 286, ly = G + 22;
	fig.rect(lx, ly - 12, 3, 12, "n1").rect(lx + 4, ly - 12, 3, 12, "n1");
	fig.rect(lx - 1, ly - 25, 9, 14, "n2").rect(lx - 4, ly - 24, 4, 9, "e1");
	fig.rect(lx, ly - 33, 8, 8, "t1").rect(lx, ly - 34, 8, 3, "h1").px(lx + 7, ly - 30, "t2");
	fig.rect(lx - 1, ly - 26, 10, 3, "o2").rect(lx - 2, ly - 24, 3, 8, "o1");
	fig.rect(lx + 8, ly - 22, 4, 3, "n2");
	// oturan iki kişi
	const sitter = (x, flip, cloth) => {
		const d = flip ? -1 : 1;
		fig.rect(x, G + 14, 8, 12, cloth).rect(x + 1, G + 6, 7, 7, "t1").rect(x + 1, G + 5, 7, 2, "h0");
		fig.rect(x + (flip ? -6 : 6), G + 22, 8, 4, "n1");
		fig.px(x + (flip ? 1 : 6), G + 9, "t2");
		return d;
	};
	sitter(352, true, "b1");
	sitter(248, false, "e2");
	fig.rect(340, G + 22, 14, 4, "e1").rect(244, G + 24, 16, 3, "e1");
	fig.outline("k");

	write("menu_bg.json", {
		version: 1, name: "menu_bg", width: W, height: H, palette: PAL, animations: {},
		frames: [{ name: "menu", layers: [sky.json(), moonFix.json(), far.json(), mid.json(), set.json(), gr.json(), fire.json(), fig.json()] }],
	});
}

// Başlık: "SON SINIR" piksel yazı, 3x, turuncu-lamba renk, kalın kontur ve gölge.
{
	const t = new L("title");
	t.text(2, 4, "SON SINIR", "o2", { scale: 3, spacing: 1 });
	t.text(2, 4, "SON SINIR", "y", { scale: 3, spacing: 1 });
	const sh = new L("hi");
	// Alt yarıyı turuncuya çeviren bant: yazının üstünden kırpılmış kopya yerine basit gölge katmanı
	const glow = new L("shade");
	glow.text(2, 4, "SON SINIR", "o1", { scale: 3, spacing: 1 });
	glow.clear(0, 0, 200, 15);
	const top = new L("top");
	top.text(2, 4, "SON SINIR", "y", { scale: 3, spacing: 1 });
	top.clear(0, 15, 200, 20);
	const all = new L("outline");
	all.text(2, 4, "SON SINIR", "k", { scale: 3, spacing: 1 });
	all.outline("k", { width: 1 }).outline("R", { directions: ["...", "...", ".x."] });
	write("title.json", {
		version: 1, name: "title", width: 146, height: 30, palette: PAL, animations: {},
		frames: [{ name: "title", layers: [all.json(), glow.json(), top.json()] }],
	});
}

// Panel çerçevesi (9 dilim, 24x24, köşe 8): koyu taş zemin, ink dış hat, perçinli köşeler.
{
	const p = new L("panel");
	p.rect(0, 0, 24, 24, "k");
	p.rect(1, 1, 22, 22, "s2");
	p.rect(2, 2, 20, 20, "n2");
	p.rect(1, 1, 22, 1, "s3").rect(1, 1, 1, 22, "s3");
	p.rect(2, 22, 21, 1, "s1").rect(22, 2, 1, 21, "s1");
	for (const [x, y] of [[3, 3], [19, 3], [3, 19], [19, 19]]) p.rect(x, y, 2, 2, "y").px(x, y, "Y");
	write("panel.json", {
		version: 1, name: "panel", width: 24, height: 24, palette: PAL, animations: {},
		frames: [{ name: "panel", ops: p.ops }],
	});
}

// =====================================================================================
// ANDROID UYGULAMA SİMGESİ: 32x32 piksel tasarım (kazık duvar + kamp ateşi), grid ölçeğiyle büyütülür.
//   icon_192.png     : arka plan + ön plan, 6x (192)
//   icon_fg_432.png  : yalnız ön plan, 8x = 256 px, 432 tuvalin ortasında (264 güvenli alan içinde)
//   icon_bg_432.png  : alacakaranlık gökyüzü + ay, 432x432
// =====================================================================================
{
	const N = 32;
	const cv = Array.from({ length: N }, () => Array(N).fill("."));
	const set = (x, y, c) => { if (x >= 0 && y >= 0 && x < N && y < N) cv[y][x] = c; };
	const rect = (x, y, w, h, c) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) set(x + i, y + j, c); };
	// kazıklar (ateşin arkasında)
	for (let x = 1; x <= 29; x += 4) {
		const top = 10 + ((x * 3) % 3);
		rect(x, top + 1, 3, 23 - top, "b");
		rect(x, top + 1, 1, 23 - top, "c");
		set(x + 1, top, "b");
	}
	rect(1, 15, 30, 1, "a");
	rect(1, 20, 30, 1, "a");
	// ateş ışığının zemine vurduğu yer
	rect(6, 24, 20, 3, "F");
	rect(4, 25, 24, 1, "F");
	// alev
	const flame = [
		"......f.........",
		".....ff.....f...",
		"....fff....ff...",
		"....ffff..fff...",
		"...fffyf.ffff...",
		"...ffyyffffff...",
		"..fffyyyfyyff...",
		"..ffyyyyyyyfff..",
		"..ffyyYYyyyyff..",
		".fffyyYYYyyyff..",
		".ffyyYYYYYyyfff.",
		".ffyyYYYYYYyyff.",
		".ffyyYYYYYYyyff.",
		"..ffyyYYYYyyff..",
		"...ffyyyyyyff...",
	];
	flame.forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== ".") set(8 + i, 8 + j, ch); }));
	// kütükler
	for (let i = 0; i < 16; i++) { set(8 + i, 24 + Math.floor(i / 8), "c"); set(8 + i, 25 + Math.floor(i / 8), "b"); }
	for (let i = 0; i < 16; i++) { set(23 - i, 24 + Math.floor(i / 8), "d"); set(23 - i, 25 + Math.floor(i / 8), "a"); }
	// kıvılcımlar
	set(10, 5, "y"); set(20, 3, "Y"); set(16, 1, "y");
	// dış kontur
	const filled = (x, y) => x >= 0 && y >= 0 && x < N && y < N && cv[y][x] !== "." && cv[y][x] !== "k";
	const out = cv.map((r) => r.slice());
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		if (cv[y][x] === "." && (filled(x - 1, y) || filled(x + 1, y) || filled(x, y - 1) || filled(x, y + 1))) out[y][x] = "k";
	}
	const rows = out.map((r) => r.join(""));
	const IPAL = { ...ICON_PAL };
	const fg = (scale, off) => ({ op: "grid", x: off, y: off, rows, scale });
	const bg = (size, scale) => {
		const b = new L("bg");
		const u = scale; // tasarım pikseli
		b.rect(0, 0, size, size, "#0f1530");
		b.rect(0, Math.round(size * 0.35), size, size, "#1b2550");
		b.rect(0, Math.round(size * 0.55), size, size, "#2e3f7a");
		b.rect(0, Math.round(size * 0.70), size, size, "#8a4a6a");
		b.rect(0, Math.round(size * 0.80), size, size, "#d9744a");
		// ay (hilal)
		const mx = Math.round(size * 0.70), my = Math.round(size * 0.12), mr = 4 * u;
		b.ell(mx, my, mr * 2, mr * 2, "#c8d8f0").ell(mx + u * 2, my - u, mr * 2, mr * 2, "#0f1530");
		// yıldızlar
		for (const [x, y] of [[0.12, 0.10], [0.30, 0.22], [0.50, 0.08], [0.88, 0.32], [0.20, 0.40], [0.62, 0.30]]) {
			b.rect(Math.round(size * x), Math.round(size * y), u, u, "#c8d8f0");
		}
		return b;
	};
	write("app_icon_192.json", {
		version: 1, name: "app_icon_192", width: 192, height: 192, palette: IPAL, animations: {},
		frames: [{ name: "icon", layers: [bg(192, 6).json(), { name: "fg", ops: [fg(6, 0)] }] }],
	});
	write("app_icon_fg_432.json", {
		version: 1, name: "app_icon_fg_432", width: 432, height: 432, palette: IPAL, animations: {},
		frames: [{ name: "icon", ops: [fg(8, 88)] }],
	});
	write("app_icon_bg_432.json", {
		version: 1, name: "app_icon_bg_432", width: 432, height: 432, palette: IPAL, animations: {},
		frames: [{ name: "icon", ops: bg(432, 8).ops }],
	});
}

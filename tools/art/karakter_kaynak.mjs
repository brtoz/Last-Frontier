#!/usr/bin/env node
// V1 karakter kaynakları: Pixelbolt "pixelforge-poses" JSON'larını üretir.
// Tek doğruluk kaynağı bu dosyadır; çıktılar art/pixelbolt/<kat>/<id>.json altına yazılır
// (elle düzenleme yerine burayı değiştirip tools/art/build_karakter.sh çalıştırın).
// Ortak iskelet: Pixelbolt "hero" pozu (examples/hero.poses.json) büyütülüp 48x48 / 64x64 kareye taşındı.
// Kare sayısı, FPS ve döngü Art Bible 5'ten (aşağıdaki ANIM tabloları).
import { writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");

// ---------------------------------------------------------------- Art Bible 5
// [kare, fps, döngü]
export const ANIM = {
	player: { idle: [4, 5, true], walk: [6, 10, true], run: [6, 14, true], interact: [4, 8, false], injured: [2, 6, false], death: [6, 10, false] },
	unit: { idle: [4, 5, true], walk: [6, 10, true], work: [6, 8, true], attack: [6, 12, false], defend: [3, 6, true], injured: [2, 6, false], death: [6, 10, false] },
	walker: { idle: [4, 5, true], walk: [6, 6, true], attack: [6, 10, false], hit: [2, 10, false], death: [6, 10, false] },
	runner: { idle: [4, 6, true], walk: [6, 8, true], run: [6, 14, true], attack: [6, 14, false], hit: [2, 12, false], death: [6, 12, false] },
	brute: { idle: [4, 4, true], walk: [6, 6, true], run: [6, 10, true], attack: [8, 10, false], hit: [2, 8, false], death: [8, 8, false] },
	spitter: { idle: [4, 5, true], walk: [6, 7, true], attack: [6, 10, false], hit: [2, 10, false], death: [6, 10, false] },
	// Denek 0: Art Bible'da satırı yok (Special Infected, 64x64). Brute ile aynı ritim, run daha hızlı.
	denek0: { idle: [4, 5, true], walk: [6, 7, true], run: [6, 12, true], attack: [8, 10, false], hit: [2, 10, false], death: [8, 8, false] },
};
const ms = (fps) => Math.round(1000 / fps);
export const PAD = 12;

// ---------------------------------------------------------------- yardımcılar
const clone = (o) => JSON.parse(JSON.stringify(o));

/** Bir iskeletten poz üretir. base: [{name, part, attach:[parent, point], angle, at}] (çizim sırası).
 *  o: { parça: açı | {angle, at, part, hide} }, opt: { dx, dy, palette, add:[instances], order:fn } */
function makePose(rig, name, duration, o = {}, opt = {}) {
	const parts = [];
	for (const b of rig.base) {
		const ov = o[b.name];
		if (ov && typeof ov === "object" && ov.hide) continue;
		if (rig.optional && rig.optional.includes(b.name) && !(ov && ov.show)) {
			continue;
		}
		const p = { name: b.name, part: b.part };
		if (b.attach) p.attach = { part: b.attach[0], point: b.attach[1] };
		let angle = b.angle;
		let at = b.at;
		if (typeof ov === "number") angle = ov;
		else if (ov && typeof ov === "object") {
			if (ov.angle !== undefined) angle = ov.angle;
			if (ov.at !== undefined) at = ov.at;
			if (ov.part !== undefined) p.part = ov.part;
		}
		if (at !== undefined) p.at = at;
		if (angle !== undefined) p.angle = angle;
		parts.push(p);
	}
	const pose = { name, duration, origin: [rig.origin[0] + (opt.dx || 0), rig.origin[1] + (opt.dy || 0)], parts };
	if (opt.palette) pose.palette = opt.palette;
	return pose;
}

/** Animasyonu pozlardan kurar: frames = [[ad, override, opt], ...] */
function authored(src, rig, anim, spec, frames) {
	const [count, fps, loop] = spec;
	if (frames.length !== count) throw new Error(`${src.name}.${anim}: ${frames.length} kare, beklenen ${count}`);
	const names = [];
	frames.forEach(([o, opt], i) => {
		const n = `${anim}-${i + 1}`;
		src.poses.push(makePose(rig, n, ms(fps), o, opt));
		names.push(n);
	});
	src.animations[anim] = { frames: names, loop };
}

function motion(src, anim, spec, def) {
	const [count, fps] = spec;
	const m = { ...def, duration: count * ms(fps) };
	if (def.template === "walk" || def.template === "run" || def.template === "idle") m.frames = count;
	src.motions[anim] = m;
}

// ---------------------------------------------------------------- insan iskeleti
// Ölçüler (32 px gövde): uyluk 6, baldır 6, gövde 7, kafa 10 satır.
function humanParts(c) {
	const L = c.legs || 6; // uyluk = baldır
	const T = c.torso || 7;
	const parts = {
		hips: { mass: { size: [c.hipW || 7, 4], ramp: c.hipRamp ?? 2, base: 1, outline: "k" }, points: { hip: [0, 1], waist: [0, -1] } },
		chest: {
			bone: { length: T, width: c.chestW || [6, 7], ramp: 1, base: 1, outline: "k", caps: ["flat", "round"] },
			points: { end: "end", shoulder: [T - 2, 0], neck: [T, 0], nape: [T - 1, -2], back: [T - 4, -3], front: [T - 3, 2] },
		},
		head: { rows: c.head, anchor: c.headAnchor || [4, c.head.length - 1] },
		thigh: { bone: { length: L, width: c.legW || [3, 3], ramp: 2, base: 2, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		shin: { bone: { length: c.shinL || L, width: c.shinW || [3, 2], ramp: c.shinRamp ?? 2, base: 2, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		farThigh: { bone: { length: L, width: c.legW || [3, 3], ramp: 2, base: 1, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		farShin: { bone: { length: c.shinL || L, width: c.shinW || [3, 2], ramp: c.shinRamp ?? 2, base: 1, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		upper: { bone: { length: c.armL || 5, width: c.armW || [2, 2], ramp: c.upperRamp ?? 1, base: 2, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		fore: { bone: { length: c.foreL || c.armL || 5, width: c.foreW || c.armW || [2, 2], ramp: c.foreRamp ?? 1, base: 2, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		farUpper: { bone: { length: c.armL || 5, width: c.armW || [2, 2], ramp: c.upperRamp ?? 1, base: 1, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		farFore: { bone: { length: c.farForeL || c.foreL || c.armL || 5, width: c.farForeW || c.foreW || c.armW || [2, 2], ramp: c.foreRamp ?? 1, base: 1, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		hand: { rows: c.handRows || [".kk.", "kzzk", "kyyk", ".kk."], anchor: [1, 1] },
		farHand: { rows: c.farHandRows || [".kk.", "kyyk", "kxxk", ".kk."], anchor: [1, 1] },
		boot: { rows: c.bootRows || ["kcck..", "kccwck", "kkkkkk"], anchor: c.bootAnchor || [1, 1] },
		farBoot: { rows: c.farBootRows || ["kbbk..", "kbbcbk", "kkkkkk"], anchor: c.bootAnchor || [1, 1] },
	};
	Object.assign(parts, c.extraParts || {});
	return parts;
}

// Ayakta duruş: kök kalça; ızgara parçalara (kafa, bot) yatırılabilmeleri için karşılayıcı açı verilir.
function humanRig(c) {
	const L = c.legs || 6;
	const base = [];
	const push = (b) => base.push(b);
	if (c.scarf) {
		push({ name: "tail", part: "tail", attach: ["chest", "nape"], angle: -145 });
		push({ name: "tip", part: "tip", attach: ["tail", "end"], angle: 15 });
	}
	for (const b of c.behind || []) push(b);
	push({ name: "farUpper", part: "farUpper", attach: ["chest", "shoulder"], angle: (c.upperAngle ?? -175) + (c.farArmOffset ?? 0) });
	push({ name: "farFore", part: "farFore", attach: ["farUpper", "end"], angle: c.foreAngle ?? -15 });
	for (const b of c.farHeld || []) push(b);
	push({ name: "farHand", part: "farHand", attach: ["farFore", "end"] });
	for (const b of c.farHandProps || []) push(b);
	push({ name: "farThigh", part: "farThigh", attach: ["hips", "hip"], angle: c.farThighAngle ?? 90 });
	push({ name: "farShin", part: "farShin", attach: ["farThigh", "end"], angle: c.farShinAngle ?? 0 });
	push({ name: "farBoot", part: "farBoot", attach: ["farShin", "end"], angle: -90 });
	push({ name: "hips", part: "hips", at: [0, -(c.hipY || 2 * L + 3)], angle: 0 });
	push({ name: "chest", part: "chest", attach: ["hips", "waist"], angle: c.chestAngle || 270 });
	for (const b of c.onChest || []) push(b);
	push({ name: "nearThigh", part: "thigh", attach: ["hips", "hip"], angle: c.thighAngle ?? 90 });
	push({ name: "nearShin", part: "shin", attach: ["nearThigh", "end"], angle: c.shinAngle ?? 0 });
	push({ name: "nearBoot", part: "boot", attach: ["nearShin", "end"], angle: -90 });
	push({ name: "head", part: "head", attach: ["chest", "neck"], angle: c.headAngle ?? 90 });
	for (const b of c.overHead || []) push(b);
	push({ name: "nearUpper", part: "upper", attach: ["chest", "shoulder"], angle: c.upperAngle ?? -175 });
	push({ name: "nearFore", part: "fore", attach: ["nearUpper", "end"], angle: c.foreAngle ?? -15 });
	for (const b of c.nearHeld || []) push(b);
	push({ name: "nearHand", part: "hand", attach: ["nearFore", "end"] });
	for (const b of c.nearHandProps || []) push(b);
	return { base, origin: c.origin || [23, 48], optional: c.optional || [] };
}

function source(name, size, palette, ramps, parts, rig, rigInfo) {
	return {
		format: "pixelforge-poses",
		version: 1,
		name,
		width: size,
		// Altta PAD satır boşluk: yere yatan/çöken pozlar kırpılmasın. Paketleyici her kareyi
		// en alttaki dolu satır karenin son satırı olacak biçimde size x size pencereye kırpar.
		height: size + PAD,
		palette,
		ramps,
		light: 225,
		parts,
		poses: [makePose(rig, "stand", 200)],
		rig: rigInfo,
		motions: {},
		animations: {},
		sheet: { columns: 8 },
	};
}

// Ortak ölüm (insan): sarsıl, diz bük, diz çök, öne devril, yere yat (yüzüstü, baş sağda).
// Bacak açıları kalçaya görelidir; diz çökmüş bacak dünyada sabit kalsın diye kalça açısı düşülür.
function humanDeath(src, rig, spec, L, extra = {}) {
	const arms = (u, f) => ({ nearUpper: u, nearFore: f, farUpper: u + 10, farFore: f });
	const kneel = (h) => ({ hips: h, nearThigh: -5 - h, nearShin: 95, farThigh: 5 - h, farShin: 85, nearBoot: -180, farBoot: -180 });
	const ex = (i) => extra[i] || {};
	authored(src, rig, "death", spec, [
		[{ hips: -14, ...arms(-140, -30), ...ex(0) }, {}],
		[{ hips: -6, nearThigh: 60, nearShin: 50, farThigh: 70, farShin: 40, nearBoot: -200, farBoot: -200, ...arms(-160, -40), ...ex(1) }, { dy: 1 }],
		[{ ...kneel(8), ...arms(-190, -20), ...ex(2) }, { dy: L - 1 }],
		[{ ...kneel(45), ...arms(-225, -10), tail: -120, ...ex(3) }, { dy: L - 1 }],
		[{ hips: 78, nearThigh: 92, nearShin: 15, farThigh: 97, farShin: 10, ...arms(-205, 0), tail: 150, tip: 10, ...ex(4) }, { dy: 2 * L - 6 }],
		[{ hips: 90, nearThigh: 90, nearShin: 0, farThigh: 90, farShin: 0, ...arms(-185, 0), tail: 170, tip: 0, ...ex(5) }, { dy: 2 * L - 3 }],
	]);
}

// ---------------------------------------------------------------- OYUNCU
function player() {
	const palette = {
		k: "#1a1420",
		x: "#8a5236", y: "#c98a5e", z: "#f0c39a", // ten
		i: "#2f2840", j: "#4d4262", l: "#706284", // koyu ceket
		p: "#1f2433", q: "#343d55", o: "#4f5b76", // pantolon
		r: "#8a3a1a", s: "#c4622d", t: "#e8923a", u: "#f7b867", // turuncu atkı
		b: "#2a1c16", c: "#4e3424", w: "#7a5636", // bot
		d: "#2a1c18", e: "#4a3226", f: "#6e4a32", // saç
		g: "#4f3e2a", h: "#7d6442", n: "#a88a5c", // sırt çantası
	};
	const ramps = [["x", "y", "z"], ["i", "j", "l"], ["p", "q", "o"], ["r", "s", "t", "u"], ["b", "c", "w"], ["d", "e", "f"], ["g", "h", "n"]];
	const c = {
		scarf: true,
		head: [
			"...kkkk...",
			"..keeffk..",
			".keddeefk.",
			"keddddeefk",
			"kddddyzzzk",
			"kdddyzzkzk",
			"kddxyzzzzk",
			".kdxyzzzyk",
			"..kyyyyyk.",
			"...kkkkk..",
		],
		behind: [{ name: "pack", part: "pack", attach: ["chest", "back"] }],
		overHead: [{ name: "scarf", part: "scarf", attach: ["chest", "neck"] }],
		extraParts: {
			scarf: { rows: [".kkkkkk.", "ksttttsk", "krssssrk", ".kkkkkk."], anchor: [3, 1] },
			tail: { bone: { length: 5, width: [3, 2], ramp: 3, base: 2, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
			tip: { bone: { length: 4, width: [2, 1], ramp: 3, base: 1, outline: "k", caps: ["socket", "point"] }, points: { end: "end" } },
			pack: { rows: [".kkkk", "khnnk", "khhnk", "kghhk", "kghhk", "kgggk", ".kkkk"], anchor: [4, 2] },
		},
	};
	const parts = humanParts(c);
	const rig = humanRig(c);
	const src = source("player", 48, palette, ramps, parts, rig, {
		body: "hips", head: "head", ground: 46, rest: "stand",
		legs: [["nearThigh", "nearShin"], ["farThigh", "farShin"]],
		arms: [["nearUpper", "nearFore"], ["farUpper", "farFore"]],
		tail: ["tail", "tip"],
	});
	const A = ANIM.player;
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 24, stride: 12, lift: 2, bob: 1 });
	motion(src, "run", A.run, { template: "run", speed: 56, stride: 13, lift: 4, bob: 1, lean: 10 });
	motion(src, "injured", A.injured, { template: "hurt" });
	authored(src, rig, "interact", A.interact, [
		[{ nearUpper: -215, nearFore: -30 }, {}],
		[{ chest: 278, nearUpper: -255, nearFore: -10 }, {}],
		[{ chest: 280, nearUpper: -262, nearFore: 0, farUpper: -195 }, {}],
		[{ chest: 274, nearUpper: -205, nearFore: -25 }, {}],
	]);
	humanDeath(src, rig, A.death, 6);
	return { cat: "characters", src };
}

// ---------------------------------------------------------------- BİRLİKLER
// Ortak: ten, bot, dış çizgi. Rol başına giysi rampaları, kafa, eldeki alet.
const HUMAN_BASE = {
	k: "#1a1420",
	x: "#8a5236", y: "#c98a5e", z: "#f0c39a",
	b: "#2a1c16", c: "#4e3424", w: "#7a5636",
	d: "#2a1c18", e: "#4a3226", f: "#6e4a32",
};
const AXE = { rows: [".......kkk.", "......kmmMk", "kkkkkkkmmMk", "khhhhhhmmk.", "kkkkkkkkk.."], anchor: [1, 3] };
const RIFLE = { rows: ["............k.", ".kkkkkkkkkkkkk", "kwwwwwmmmmmmmk", "kwwwkkkmkkkkk.", "kwwk..kk......", "kkk..........."], anchor: [5, 3] };
const WRENCH = { rows: ["......k.k.", "kkkkkkMkMk", "kmmmmmmmMk", "kkkkkkkkkk"], anchor: [1, 2] };
const BAG = { rows: ["..kkkk..", "..k..k..", "kkkkkkkk", "kwcccc.k", "kccccbck", "kcbbbbck", "kkkkkkkk"].map((r) => r.replace(".k", "ck")), anchor: [3, 1] };

const UNIT_ROLES = {
	worker: {
		pal: { i: "#4a3526", j: "#6e4e34", l: "#9a7448", p: "#3a3230", q: "#554840", o: "#736358", v: "#b8861e", a: "#f5c542", A: "#ffe9a0", h: "#7a5636", m: "#4b5560", M: "#9aacb8" },
		extraRamps: [["v", "a", "A"], ["m", "M"]],
		head: [
			"...kkkk...",
			"..kvaaAk..",
			".kvaaaaAk.",
			"kkkkkkkkkk",
			"kddyzzzzk.",
			"kdyyzzkzk.",
			"kdxyzzzzk.",
			".kxyyyyyk.",
			"..kkkkkk..",
		],
		tool: AXE,
		height: 30,
	},
	soldier: {
		pal: { i: "#2f3f55", j: "#4a6078", l: "#6d849a", p: "#28323f", q: "#3c4a5a", o: "#566676", g: "#3b4650", h: "#5d6f7c", n: "#8fa3b0", m: "#3b4650", M: "#7f93a0" },
		extraRamps: [["g", "h", "n"]],
		head: [
			"...kkkk...",
			"..kghhhk..",
			".kghhhnnk.",
			"kgghhhhhnk",
			"kkkkkkkkkk",
			".kdyzzzzk.",
			".kdyzzkzk.",
			".kxyzzzzk.",
			"..kxyyyk..",
			"...kkkk...",
		],
		tool: RIFLE,
		height: 32,
	},
	doctor: {
		pal: { i: "#8f877a", j: "#c9c1b0", l: "#e8e0cc", p: "#2f2c33", q: "#45414a", o: "#5e5964", s: "#b8323c", t: "#d6453d" },
		extraRamps: [["s", "t"]],
		hipRamp: 1,
		head: [
			"...kkkk...",
			"..kdeeek..",
			".kdeeefek.",
			"kddeeeefk.",
			"kddyzzzzk.",
			"kdyyzzkzk.",
			"kdxyzzzzk.",
			".kxyyyyyk.",
			"..kkkkkk..",
		],
		tool: null,
		height: 30,
	},
	engineer: {
		pal: { i: "#8a4422", j: "#b8642e", l: "#d88848", p: "#7a3c1e", q: "#a2582a", o: "#c47640", a: "#f5c542", A: "#ffe9a0", m: "#4b5560", M: "#9aacb8", g: "#3b4650", h: "#5d6f7c", n: "#8fa3b0" },
		extraRamps: [["a", "A"], ["m", "M"], ["g", "h", "n"]],
		head: [
			"...kkkk...",
			"..keeffk..",
			".kkkkkkkk.",
			"kkAakAakk.",
			"kddyzzzzk.",
			"kdyyzzkzk.",
			"kdxyzzzzk.",
			".kxyyyyyk.",
			"..kkkkkk..",
		],
		tool: WRENCH,
		height: 30,
	},
};

function unit(id) {
	const R = UNIT_ROLES[id];
	const palette = { ...HUMAN_BASE, ...R.pal };
	const ramps = [["x", "y", "z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e", "f"], ...R.extraRamps];
	const tall = R.height === 32;
	const c = {
		head: R.head,
		torso: tall ? 7 : 6,
		legs: 6,
		hipRamp: R.hipRamp,
		chestW: id === "soldier" ? [7, 7] : [6, 7],
		extraParts: {},
		behind: [], onChest: [], nearHeld: [], farHeld: [],
	};
	if (R.tool) {
		c.extraParts.tool = R.tool;
		c.nearHeld.push({ name: "tool", part: "tool", attach: ["nearFore", "end"], angle: -110 });
	}
	if (id === "doctor") {
		c.extraParts.bag = BAG;
		c.farHeld.push({ name: "bag", part: "bag", attach: ["farFore", "end"] });
		c.extraParts.cross = { rows: [".s.", "sts", ".s."], anchor: [1, 1] };
		c.onChest.push({ name: "cross", part: "cross", attach: ["chest", "front"] });
	}
	if (id === "engineer") {
		c.extraParts.pack = { rows: [".kkkk", "khnnk", "kgMhk", "kghhk", "kgmhk", "kgggk", ".kkkk"], anchor: [4, 2] };
		c.behind.push({ name: "pack", part: "pack", attach: ["chest", "back"] });
	}
	if (id === "soldier") {
		// tüfek iki elle: uzak kol da öne
		c.extraParts.pouch = { rows: ["kkk", "kjk", "kkk"], anchor: [1, 1] };
	}
	const parts = humanParts(c);
	const rig = humanRig(c);
	const src = source(id, 48, palette, ramps, parts, rig, {
		body: "hips", head: "head", ground: 46, rest: "stand",
		legs: [["nearThigh", "nearShin"], ["farThigh", "farShin"]],
		arms: [["nearUpper", "nearFore"], ["farUpper", "farFore"]],
	});
	const A = ANIM.unit;
	const crouch = { nearThigh: 60, nearShin: 45, farThigh: 100, farShin: 35, nearBoot: -195, farBoot: -225 };
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 22, stride: 11, lift: 2, bob: 1 });
	motion(src, "injured", A.injured, { template: "hurt" });
	const P = (o, opt = {}) => [o, opt];
	if (id === "soldier") {
		const aim = (u = -258, f = -8, t = -2, ch = 270) => ({ chest: ch, nearUpper: u, nearFore: f, tool: t, farUpper: u - 12, farFore: f - 30 });
		// work: tüfeği temizleme/doldurma (eğik tutuş, el şarjöre gider)
		authored(src, rig, "work", A.work, [
			P({ nearUpper: -215, nearFore: -40, tool: -60, farUpper: -200, farFore: -50 }),
			P({ nearUpper: -215, nearFore: -40, tool: -60, farUpper: -215, farFore: -60 }),
			P({ nearUpper: -215, nearFore: -40, tool: -60, farUpper: -225, farFore: -70 }),
			P({ nearUpper: -218, nearFore: -42, tool: -58, farUpper: -225, farFore: -75 }),
			P({ nearUpper: -218, nearFore: -42, tool: -58, farUpper: -215, farFore: -60 }),
			P({ nearUpper: -215, nearFore: -40, tool: -60, farUpper: -200, farFore: -50 }),
		]);
		// attack: kaldır, nişan, nişan, ATEŞ (4. kare, geri tepme), toparlan, nişan
		authored(src, rig, "attack", A.attack, [
			P(aim(-225, -20, -40)),
			P(aim()),
			P(aim()),
			P({ ...aim(-262, -6, -8, 266) }, { dx: -1 }),
			P(aim(-260, -8, -4, 268)),
			P(aim()),
		]);
		authored(src, rig, "defend", A.defend, [
			P({ ...crouch, ...aim(-256, -8, -2, 275) }, { dy: 1 }),
			P({ ...crouch, ...aim(-256, -8, -2, 276) }, { dy: 1 }),
			P({ ...crouch, ...aim(-255, -8, -3, 275) }, { dy: 1 }),
		]);
	} else {
		// yakın dövüş: kaldır, geril, savur, VURUŞ (4. kare), takip, toparlan
		const tool = R.tool ? (a) => ({ tool: a }) : () => ({});
		authored(src, rig, "attack", A.attack, [
			P({ nearUpper: -260, nearFore: -40, ...tool(-40), chest: 268 }),
			P({ nearUpper: -330, nearFore: -50, ...tool(-20), chest: 264 }, { dx: -1 }),
			P({ nearUpper: -300, nearFore: -20, ...tool(-10), chest: 272 }),
			P({ nearUpper: -240, nearFore: -5, ...tool(-10), chest: 284 }, { dx: 1 }),
			P({ nearUpper: -205, nearFore: -15, ...tool(-30), chest: 280 }, { dx: 1 }),
			P({ nearUpper: -195, nearFore: -15, ...tool(-80), chest: 272 }),
		]);
		const guard = (d) => ({ ...crouch, chest: 276, nearUpper: -250 + d, nearFore: -60, ...tool(-70), farUpper: -230 + d, farFore: -70 });
		authored(src, rig, "defend", A.defend, [P(guard(0), { dy: 1 }), P(guard(-3), { dy: 1 }), P(guard(-1), { dy: 1 })]);
		if (id === "worker") {
			// balta: kaldır, tepe, in, vur, sars, dön (döngü)
			authored(src, rig, "work", A.work, [
				P({ nearUpper: -280, nearFore: -40, tool: -30, farUpper: -270, farFore: -40, chest: 268 }),
				P({ nearUpper: -335, nearFore: -45, tool: -15, farUpper: -320, farFore: -45, chest: 262 }, { dx: -1 }),
				P({ nearUpper: -290, nearFore: -20, tool: -5, farUpper: -280, farFore: -20, chest: 274 }),
				P({ nearUpper: -228, nearFore: -5, tool: -15, farUpper: -222, farFore: -10, chest: 290 }, { dx: 1 }),
				P({ nearUpper: -222, nearFore: -5, tool: -18, farUpper: -218, farFore: -10, chest: 292 }, { dx: 1 }),
				P({ nearUpper: -245, nearFore: -25, tool: -25, farUpper: -240, farFore: -25, chest: 280 }),
			]);
		} else if (id === "doctor") {
			// diz çökmüş tedavi: eğil, iki el yere, bastır, bırak
			const kneel = { nearThigh: -5, nearShin: 95, farThigh: 5, farShin: 85, nearBoot: -180, farBoot: -180 };
			const heal = (u, f, ch) => ({ ...kneel, chest: ch, nearUpper: u, nearFore: f, farUpper: u - 8, farFore: f });
			authored(src, rig, "work", A.work, [
				P(heal(-215, -20, 292), { dy: 5 }),
				P(heal(-210, -10, 296), { dy: 5 }),
				P(heal(-205, -5, 300), { dy: 5 }),
				P(heal(-205, -5, 300), { dy: 5 }),
				P(heal(-210, -10, 296), { dy: 5 }),
				P(heal(-218, -25, 290), { dy: 5 }),
			]);
		} else {
			// mühendis: eğilip anahtarı çevirme
			const turn = (t, u) => ({ chest: 292, nearUpper: u, nearFore: -30, tool: t, farUpper: -230, farFore: -40, ...crouch });
			authored(src, rig, "work", A.work, [
				P(turn(-60, -240), { dy: 2 }),
				P(turn(-30, -245), { dy: 2 }),
				P(turn(0, -250), { dy: 2 }),
				P(turn(30, -252), { dy: 2 }),
				P(turn(0, -250), { dy: 2 }),
				P(turn(-30, -245), { dy: 2 }),
			]);
		}
	}
	humanDeath(src, rig, A.death, 6, {});
	return { cat: "units", src };
}
// ---------------------------------------------------------------- ZOMBİLER
// Soğuk, soluk gri-yeşil ten + kırmızı yara; giysiler yalnızca taş/toprak tonları (Art Bible 3.3).
const ZSKIN = { x: "#2c3a36", y: "#4a5a52", z: "#6f8574", Z: "#9db0a0" };
const ZRED = { r: "#b8323c", R: "#7a1f2b" };

/** Ortak zombi ölümü: N = 6 ya da 8 (8'de başta sendeleme, sonda seğirme eklenir). */
function zombieDeath(src, rig, spec, L, o = {}) {
	const n = spec[0];
	const arms = (u, f) => ({ nearUpper: u, nearFore: f, farUpper: u + 12, farFore: f });
	const kneel = (h) => ({ hips: h, nearThigh: -5 - h, nearShin: 95, farThigh: 5 - h, farShin: 85, nearBoot: -180, farBoot: -180 });
	const head = o.head || 90;
	const frames = [
		[{ hips: -16, chest: 270, head, ...arms(-130, -30) }, {}],
		[{ hips: -8, chest: 275, head, nearThigh: 60, nearShin: 50, farThigh: 70, farShin: 40, nearBoot: -200, farBoot: -200, ...arms(-160, -40) }, {}],
		[{ ...kneel(8), chest: 280, head, ...arms(-195, -20) }, { dy: L - 1 }],
		[{ ...kneel(45), chest: 270, head, ...arms(-225, -10) }, { dy: L - 1 }],
		[{ hips: 78, chest: 270, head, nearThigh: 92, nearShin: 15, farThigh: 97, farShin: 10, ...arms(-205, 0) }, { dy: 2 * L - 6 }],
		[{ hips: 90, chest: 270, head, nearThigh: 90, nearShin: 0, farThigh: 90, farShin: 0, ...arms(-185, 0) }, { dy: 2 * L - 3 }],
	];
	if (n === 8) {
		frames.splice(1, 0, [{ hips: -22, chest: 265, head, ...arms(-120, -40) }, { dx: -1 }]);
		frames.push([{ hips: 90, chest: 270, head, nearThigh: 90, nearShin: 5, farThigh: 90, farShin: 0, ...arms(-180, -10) }, { dy: 2 * L - 3 }]);
	}
	authored(src, rig, "death", spec, frames);
}

function zombieSource(id, size, palette, ramps, c) {
	const parts = humanParts(c);
	const rig = humanRig(c);
	const src = source(id, size, palette, ramps, parts, rig, {
		body: "hips", head: "head", ground: size - 2, rest: "stand",
		legs: [["nearThigh", "nearShin"], ["farThigh", "farShin"]],
		arms: [["nearUpper", "nearFore"], ["farUpper", "farFore"]],
	});
	return { src, rig };
}

// Sallanan bekleme: gövde ve kollar ileri geri.
function sway(src, rig, spec, ch, up, amp = 3, extra = {}) {
	const f = (k) => [{ chest: ch + k * amp, nearUpper: up - k * amp * 2, farUpper: up + 8 - k * amp, ...extra }, {}];
	authored(src, rig, "idle", spec, [f(0), f(1), f(0), f(-1)]);
}

function walker() {
	const palette = { k: "#141a18", ...ZSKIN, ...ZRED,
		i: "#3e3a34", j: "#5a5248", l: "#7a705f", // yırtık gömlek
		p: "#2e3238", q: "#454a52", o: "#5f646b", // pantolon
		b: "#1e2220", c: "#33302c", w: "#4c4740", d: "#2a2a26", e: "#45443d" };
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"]];
	const CH = 295, UP = -212;
	const c = {
		head: [
			"...kkkk..",
			"..kdedyk.",
			".kddyzzzk",
			"kdyzzZzzk",
			"kyzzzzrzk",
			"kyyzzzzzk",
			".kyzzkRRk",
			"..kyzRkk.",
			"...kkk...",
		],
		torso: 6, legs: 6, chestAngle: CH, headAngle: 85, upperAngle: UP, foreAngle: -25, farArmOffset: 8,
		thighAngle: 82, shinAngle: 14, farThighAngle: 96, farShinAngle: 6,
		foreRamp: 0, handRows: [".kk.", "kzZk", "kyzk", ".kk."], farHandRows: [".kk.", "kyzk", "kxyk", ".kk."],
		extraParts: { rip: { rows: ["R.", "rR"], anchor: [0, 0] } },
		onChest: [{ name: "rip", part: "rip", attach: ["chest", "front"] }],
		bootRows: ["kcck..", "kccwck", "kkkkkk"],
	};
	const { src, rig } = zombieSource("walker", 48, palette, ramps, c);
	const A = ANIM.walker;
	sway(src, rig, A.idle, CH, UP);
	motion(src, "walk", A.walk, { template: "walk", speed: 10, stride: 7, lift: 1, bob: 1 });
	motion(src, "hit", A.hit, { template: "hurt" });
	// iki kolla çökme: kaldır, geril, atıl, VURUŞ (4), çek, toparlan
	const both = (u, f, ch, hd = 85) => ({ chest: ch, head: hd, nearUpper: u, nearFore: f, farUpper: u + 10, farFore: f });
	authored(src, rig, "attack", A.attack, [
		[both(-250, -30, 288), {}],
		[both(-300, -40, 280, 95), { dx: -1 }],
		[both(-290, -20, 300), {}],
		[both(-235, -5, 318, 75), { dx: 2 }],
		[both(-215, -10, 312, 78), { dx: 2 }],
		[both(-215, -25, 298), { dx: 1 }],
	]);
	zombieDeath(src, rig, A.death, 6);
	return { cat: "zombies", src };
}

function runner() {
	const palette = { k: "#141a18", ...ZSKIN, ...ZRED,
		i: "#4a5a52", j: "#6f8574", l: "#9db0a0", // çıplak gövde (ten)
		p: "#2a2a2c", q: "#403e3c", o: "#5a5650", // yırtık şort
		b: "#2c3a36", c: "#4a5a52", w: "#6f8574", d: "#26302c", e: "#3a4640" };
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"]];
	const CH = 305, UP = -235;
	const c = {
		head: [
			"..kkkk..",
			".kdyzzk.",
			"kdyzzZzk",
			"kyzzzrzk",
			"kyyzzzzk",
			".kyzkRRk",
			"..kkRkk.",
			"...kk...",
		],
		torso: 6, legs: 6, shinL: 5, hipW: 5, chestW: [4, 5], chestAngle: CH, headAngle: 70, upperAngle: UP, foreAngle: -20, farArmOffset: 20,
		thighAngle: 78, shinAngle: 18, farThighAngle: 100, farShinAngle: 8,
		upperRamp: 0, foreRamp: 0, armL: 6, handRows: [".kk.", "kzZk", "kyzk", ".kk."], farHandRows: [".kk.", "kyzk", "kxyk", ".kk."],
		shinRamp: 0, bootRows: ["kyyk..", "kyzzzk", "kkkkkk"], farBootRows: ["kxxk..", "kxyyyk", "kkkkkk"],
		extraParts: { ribs: { rows: ["x.", ".x", "x.", ".x"], anchor: [0, 0] }, gash: { rows: ["Rr", "rR"], anchor: [0, 0] } },
		onChest: [{ name: "ribs", part: "ribs", attach: ["chest", "front"] }, { name: "gash", part: "gash", attach: ["chest", "back"] }],
	};
	const { src, rig } = zombieSource("runner", 48, palette, ramps, c);
	const A = ANIM.runner;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 16, stride: 10, lift: 2, bob: 1 });
	motion(src, "run", A.run, { template: "run", speed: 56, stride: 11, lift: 3, bob: 1, lean: 10 });
	motion(src, "hit", A.hit, { template: "hurt" });
	// sıçrayan pençe: çömel, sıçra, uzan, VURUŞ (4), in, toparlan
	const sw = (u, f, fu, ch, hd = 70) => ({ chest: ch, head: hd, nearUpper: u, nearFore: f, farUpper: fu, farFore: -20 });
	const crouch = { nearThigh: 50, nearShin: 60, farThigh: 95, farShin: 50, nearBoot: -200, farBoot: -235 };
	authored(src, rig, "attack", A.attack, [
		[{ ...sw(-200, -30, -190, 315), ...crouch }, { dy: 2 }],
		[sw(-290, -40, -250, 300, 80), { dy: -2 }],
		[sw(-275, -10, -235, 310), { dx: 2, dy: -1 }],
		[sw(-215, 0, -260, 325, 60), { dx: 4 }],
		[sw(-200, -15, -240, 318), { dx: 3 }],
		[sw(-225, -20, -215, 308), { dx: 1 }],
	]);
	zombieDeath(src, rig, A.death, 6, { head: 70 });
	return { cat: "zombies", src };
}

function spitter() {
	const palette = { k: "#141a18", ...ZSKIN, ...ZRED,
		i: "#433a52", j: "#6a5f72", l: "#9a8f95", // soluk taş tonu kumaş
		p: "#2b2438", q: "#433a52", o: "#5a5066",
		b: "#1e2220", c: "#33302c", w: "#4c4740", d: "#26302c", e: "#3a4640",
		g: "#4f7a44", G: "#86a85a", m: "#b9cf7a" }; // şişkin kese (moss tonları, lamp sarısı değil)
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"], ["g", "G", "m"]];
	const CH = 294, UP = -207;
	const c = {
		head: [
			"...kkkk..",
			"..kddyzk.",
			".kdyzzzzk",
			"kyzzzZzzk",
			"kyzzzzrzk",
			"kyyzzzzzk",
			".kyzzzzGk",
			"..kkkkmk.",
			"....kkk..",
		],
		torso: 6, legs: 6, hipW: 8, chestW: [7, 8], chestAngle: CH, headAngle: 88, upperAngle: UP, foreAngle: -20, farArmOffset: 8,
		thighAngle: 84, shinAngle: 10, farThighAngle: 96, farShinAngle: 4,
		foreRamp: 0, handRows: [".kk.", "kzZk", "kyzk", ".kk."], farHandRows: [".kk.", "kyzk", "kxyk", ".kk."],
		extraParts: {
			sac: { rows: [".kkkk.", "kGGmmk", "kgGGmk", "kgGGGk", ".kgGk.", "..kk.."], anchor: [1, 1] },
			sacSmall: { rows: [".kkk.", "kgGmk", ".kgk.", "..k.."], anchor: [1, 1] },
		},
		overHead: [{ name: "sac", part: "sac", attach: ["chest", "neck"] }],
	};
	const { src, rig } = zombieSource("spitter", 48, palette, ramps, c);
	const A = ANIM.spitter;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 11, stride: 7, lift: 1, bob: 1 });
	motion(src, "hit", A.hit, { template: "hurt" });
	// tükürme: kese şişer, baş geri, baş ileri, TÜKÜR (4, kese küçülür), bekle, toparlan
	const sp = (ch, hd, sac = "sac") => ({ chest: ch, head: hd, sac: { part: sac }, nearUpper: -195, farUpper: -185 });
	authored(src, rig, "attack", A.attack, [
		[sp(282, 95), {}],
		[sp(270, 110), { dx: -1 }],
		[sp(266, 115), { dx: -1 }],
		[sp(302, 70, "sacSmall"), { dx: 1 }],
		[sp(298, 75, "sacSmall"), { dx: 1 }],
		[sp(290, 85, "sacSmall"), {}],
	]);
	zombieDeath(src, rig, A.death, 6, { head: 88 });
	return { cat: "zombies", src };
}

function brute() {
	const palette = { k: "#121614", ...ZSKIN, ...ZRED,
		i: "#3a4842", j: "#55665c", l: "#7a8e80", // kalın ten (gövde)
		p: "#2a2826", q: "#3e3a36", o: "#56504a", // yırtık iş pantolonu
		b: "#1c1e1c", c: "#302e2a", w: "#48443e", d: "#26302c", e: "#3a4640",
		s: "#8a8478", S: "#b5ab98" }; // kabuk/kemik plakalar
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"], ["s", "S"]];
	const CH = 290, UP = -200;
	const c = {
		head: [
			"...kkkkk...",
			"..kdyyzzk..",
			".kdyzzzZzk.",
			"kdyzzzzzzk.",
			"kyzzzzzrzk.",
			"kyyzzzzzzk.",
			"kxyzzzkkkk.",
			".kyzzRrRk..",
			".kkyzzzzk..",
			"...kkkkk...",
		],
		headAnchor: [4, 9],
		torso: 13, legs: 10, shinL: 8, hipY: 21, hipW: 14, chestW: [13, 15], legW: [6, 5], shinW: [5, 5],
		chestAngle: CH, headAngle: 84, upperAngle: UP, foreAngle: -25, farArmOffset: 6,
		thighAngle: 84, shinAngle: 8, farThighAngle: 96, farShinAngle: 4,
		armL: 9, armW: [5, 5], foreW: [6, 5], upperRamp: 0, foreRamp: 0,
		handRows: ["..kkk.", ".kzZZk", "kyzzZk", "kyyzzk", ".kyyk.", "..kk.."], farHandRows: ["..kkk.", ".kyzzk", "kxyyzk", "kxxyyk", ".kxxk.", "..kk.."],
		bootRows: ["kccck...", "kcccwcck", "kcccccwk", "kkkkkkkk"], farBootRows: ["kbbbk...", "kbbbcbbk", "kbbbbbck", "kkkkkkkk"], bootAnchor: [2, 1],
		extraParts: {
			plates: { rows: [".kkk.", "ksSSk", "kssSk", ".kkk.", "kSSk.", "kssk.", ".kk.."], anchor: [2, 3] },
			gash: { rows: ["RrR", ".Rr"], anchor: [0, 0] },
		},
		onChest: [{ name: "plates", part: "plates", attach: ["chest", "back"] }, { name: "gash", part: "gash", attach: ["chest", "front"] }],
		origin: [31, 64],
	};
	c.extraParts.chestPts = null;
	delete c.extraParts.chestPts;
	const { src, rig } = zombieSource("brute", 64, palette, ramps, c);
	src.parts.chest.points = { end: "end", shoulder: [10, 0], neck: [12, 1], nape: [11, -3], back: [7, -5], front: [6, 4] };
	const A = ANIM.brute;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 10, stride: 10, lift: 1, bob: 1 });
	motion(src, "run", A.run, { template: "run", speed: 30, stride: 12, lift: 2, bob: 1, lean: 8 });
	motion(src, "hit", A.hit, { template: "hurt" });
	// çift yumruk indirme: kaldır, tepe, bekle, in, VURUŞ (5), sars, çek, toparlan
	const both = (u, f, ch, hd = 84) => ({ chest: ch, head: hd, nearUpper: u, nearFore: f, farUpper: u + 8, farFore: f });
	authored(src, rig, "attack", A.attack, [
		[both(-240, -40, 284), {}],
		[both(-320, -40, 270, 98), { dx: -1 }],
		[both(-345, -30, 262, 104), { dx: -2 }],
		[both(-300, -10, 285), {}],
		[both(-215, -5, 318, 70), { dx: 2 }],
		[both(-205, -5, 320, 68), { dx: 2 }],
		[both(-210, -20, 305), { dx: 1 }],
		[both(-205, -25, 294), {}],
	]);
	zombieDeath(src, rig, A.death, 9, { head: 84 });
	return { cat: "zombies", src };
}

function denek0() {
	// Denek 0: laboratuvar deneyi. Soluk mavimsi-beyaz ten, yırtık hasta önlüğü, metal kelepçe,
	// devasa mutant sağ kol (pençe), parlak kırmızı gözler. Dik ve uzun (46 px).
	const palette = { k: "#10121a",
		x: "#3c4852", y: "#62747e", z: "#8ea2aa", Z: "#bccbcc", // soluk ten
		r: "#ff3b30", R: "#8a1622", // göz, yara
		i: "#4a5358", j: "#6e787a", l: "#959e9c", // hasta önlüğü (soluk)
		p: "#2a2e36", q: "#3c424c", o: "#545a64",
		b: "#2a3238", c: "#3c4852", w: "#62747e", d: "#2a3038", e: "#3f4752",
		g: "#3b4650", h: "#7f93a0", n: "#b4c4cc", // metal kelepçe/boru
		v: "#5a1a2a", V: "#9a2a3a" }; // açık doku
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"], ["g", "h", "n"], ["v", "V"]];
	const CH = 280, UP = -195;
	const c = {
		head: [
			"..kkkkkk..",
			".kgzzzZZk.",
			"kghzzzZZZk",
			"kgyzzzzZZk",
			"kyyzzzrrzk",
			"kyyzzzzzzk",
			"kxyzzkkkkk",
			".kyzkVnVnk",
			".kkyzkkkk.",
			"...kkkk...",
		],
		torso: 11, legs: 10, shinL: 10, hipY: 23, hipW: 9, chestW: [9, 11],
		chestAngle: CH, headAngle: 85, upperAngle: UP, foreAngle: -25, farArmOffset: 10,
		thighAngle: 86, shinAngle: 6, farThighAngle: 94, farShinAngle: 2,
		legW: [4, 4], shinW: [4, 3], armL: 8, armW: [3, 3], upperRamp: 0, foreRamp: 0,
		foreL: 10, foreW: [6, 5], farForeL: 8, farForeW: [3, 3],
		handRows: ["...kkk..", "..kZZzk.", ".kzzZZzk", "kzzzzzzk", "kZkZkZk.", "kk.k.k..", "k......."].map((r) => r),
		farHandRows: [".kk.", "kyzk", "kxyk", ".kk."],
		bootRows: ["kyyk...", "kyzzzk.", "kZkZkZk", "kkkkkkk"], farBootRows: ["kxxk...", "kxyyyk.", "kykyky.", "kkkkkkk"], bootAnchor: [1, 1],
		extraParts: {
			brace: { rows: ["kkkkk", "khnhk", "kgggk", "kkkkk"], anchor: [2, 1] },
			tube: { rows: ["kk..", "khk.", ".khk", "..kk"], anchor: [0, 0] },
			flesh: { rows: [".vV", "vVv", "Vv."], anchor: [1, 1] },
			spine: { rows: ["kn", "kh", "kn", "kh", "kn"], anchor: [1, 2] },
		},
		behind: [{ name: "spine", part: "spine", attach: ["chest", "back"] }],
		onChest: [{ name: "flesh", part: "flesh", attach: ["chest", "front"] }, { name: "tube", part: "tube", attach: ["chest", "nape"] }],
		nearHandProps: [{ name: "brace", part: "brace", attach: ["nearUpper", "end"] }],
		origin: [31, 64],
	};
	const { src, rig } = zombieSource("denek0", 64, palette, ramps, c);
	src.parts.chest.points = { end: "end", shoulder: [9, 0], neck: [11, 0], nape: [10, -3], back: [6, -4], front: [6, 3] };
	src.parts.hand.anchor = [3, 1];
	const A = ANIM.denek0;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 14, stride: 12, lift: 2, bob: 1 });
	motion(src, "run", A.run, { template: "run", speed: 44, stride: 14, lift: 3, bob: 2, lean: 12 });
	motion(src, "hit", A.hit, { template: "hurt" });
	// pençe savurma / kükreme: geril (baş geri), kükre, pençe yukarı, savur, VURUŞ (5), takip, çek, toparlan
	const cl = (u, f, ch, hd, fu = -185) => ({ chest: ch, head: hd, nearUpper: u, nearFore: f, farUpper: fu, farFore: -30 });
	authored(src, rig, "attack", A.attack, [
		[cl(-210, -30, 275, 95), {}],
		[cl(-250, -50, 262, 110, -230), { dx: -1 }],
		[cl(-320, -60, 258, 112, -240), { dx: -2 }],
		[cl(-340, -20, 270, 95), { dx: -1 }],
		[cl(-235, 0, 305, 72), { dx: 3 }],
		[cl(-200, 10, 310, 70), { dx: 3 }],
		[cl(-195, -10, 298, 80), { dx: 1 }],
		[cl(-200, -25, 285, 85), {}],
	]);
	zombieDeath(src, rig, A.death, 9, { head: 85 });
	return { cat: "zombies", src };
}

const BUILDERS = { player, worker: () => unit("worker"), soldier: () => unit("soldier"), doctor: () => unit("doctor"), engineer: () => unit("engineer"), walker, runner, brute, spitter, denek0 };

export function buildAll(only) {
	const out = [];
	for (const [id, fn] of Object.entries(BUILDERS)) {
		if (only && !only.includes(id)) continue;
		const { cat, src } = fn();
		const file = join(ROOT, "art", "pixelbolt", cat, `${id}.json`);
		mkdirSync(dirname(file), { recursive: true });
		writeFileSync(file, JSON.stringify(src, null, "\t") + "\n");
		out.push({ id, cat, file });
	}
	return out;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
	const only = process.argv.slice(2);
	for (const r of buildAll(only.length ? only : null)) console.log(`${r.cat}/${r.id}`);
}

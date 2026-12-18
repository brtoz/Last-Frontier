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
		hips: { mass: { size: [c.hipW || 7, 4], ramp: 2, base: 1, outline: "k" }, points: { hip: [0, 1], waist: [0, -1] } },
		chest: {
			bone: { length: T, width: c.chestW || [6, 7], ramp: 1, base: 1, outline: "k", caps: ["flat", "round"] },
			points: { end: "end", shoulder: [T - 2, 0], neck: [T, 0], nape: [T - 1, -2], back: [T - 4, -3], front: [T - 3, 2] },
		},
		head: { rows: c.head, anchor: c.headAnchor || [4, c.head.length - 1] },
		thigh: { bone: { length: L, width: [3, 3], ramp: 2, base: 2, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		shin: { bone: { length: L, width: [3, 2], ramp: 2, base: 2, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		farThigh: { bone: { length: L, width: [3, 3], ramp: 2, base: 1, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		farShin: { bone: { length: L, width: [3, 2], ramp: 2, base: 1, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		upper: { bone: { length: 5, width: [2, 2], ramp: 1, base: 2, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		fore: { bone: { length: 5, width: [2, 2], ramp: c.foreRamp ?? 1, base: 2, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		farUpper: { bone: { length: 5, width: [2, 2], ramp: 1, base: 1, outline: "k", caps: ["round", "round"] }, points: { end: "end" } },
		farFore: { bone: { length: 5, width: [2, 2], ramp: c.foreRamp ?? 1, base: 1, outline: "k", caps: ["socket", "round"] }, points: { end: "end" } },
		hand: { rows: [".kk.", "kzzk", "kyyk", ".kk."], anchor: [1, 1] },
		farHand: { rows: [".kk.", "kyyk", "kxxk", ".kk."], anchor: [1, 1] },
		boot: { rows: ["kcck..", "kccwck", "kkkkkk"], anchor: [1, 1] },
		farBoot: { rows: ["kbbk..", "kbbcbk", "kkkkkk"], anchor: [1, 1] },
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
	push({ name: "farUpper", part: "farUpper", attach: ["chest", "shoulder"], angle: -175 });
	push({ name: "farFore", part: "farFore", attach: ["farUpper", "end"], angle: -15 });
	push({ name: "farHand", part: "farHand", attach: ["farFore", "end"] });
	for (const b of c.farHandProps || []) push(b);
	push({ name: "farThigh", part: "farThigh", attach: ["hips", "hip"], angle: 90 });
	push({ name: "farShin", part: "farShin", attach: ["farThigh", "end"], angle: 0 });
	push({ name: "farBoot", part: "farBoot", attach: ["farShin", "end"], angle: -90 });
	push({ name: "hips", part: "hips", at: [0, -(2 * L + 3)], angle: 0 });
	push({ name: "chest", part: "chest", attach: ["hips", "waist"], angle: 270 });
	for (const b of c.onChest || []) push(b);
	push({ name: "nearThigh", part: "thigh", attach: ["hips", "hip"], angle: 90 });
	push({ name: "nearShin", part: "shin", attach: ["nearThigh", "end"], angle: 0 });
	push({ name: "nearBoot", part: "boot", attach: ["nearShin", "end"], angle: -90 });
	push({ name: "head", part: "head", attach: ["chest", "neck"], angle: 90 });
	for (const b of c.overHead || []) push(b);
	push({ name: "nearUpper", part: "upper", attach: ["chest", "shoulder"], angle: -175 });
	push({ name: "nearFore", part: "fore", attach: ["nearUpper", "end"], angle: -15 });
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
		height: size,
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

const BUILDERS = { player };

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

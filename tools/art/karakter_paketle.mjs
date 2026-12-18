#!/usr/bin/env node
// Pixelbolt çıktısını oyuna paketler (bağımlılıksız; Node 22).
// Kullanım: node tools/art/karakter_paketle.mjs <kat> <id> <tarif.json> <kare_klasörü>
//   <kare_klasörü>: `pixelbolt render <tarif> --out <dir>` çıktısındaki frames/ klasörü.
// Yazar:
//   assets/<kat>/<id>/<id>_<anim>.png  tek şerit, soldan sağa, boşluksuz (Art Bible 6)
//   assets/<kat>/<id>/<id>_frames.tres SpriteFrames (FPS ve döngü Art Bible 5)
//   art/onizleme/<kat>/<id>.png        8x, koyu gri zemin, her satır bir animasyon
//   art/onizleme/<kat>/<id>_<anim>.gif 8x animasyon (pixelbolt gif-frames ile)
// Her kare, en alttaki dolu satır karenin son satırına gelecek şekilde aşağı kaydırılır (ayak hizası).
import { readFileSync, writeFileSync, mkdirSync, rmSync, readdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateSync, deflateSync } from "node:zlib";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { ANIM } from "./karakter_kaynak.mjs";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const PIXELBOLT = process.env.PIXELBOLT || "pixelbolt@0.26.0";
const PREVIEW_SCALE = 8;
const PREVIEW_BG = [0x33, 0x33, 0x38, 255];

// Hangi animasyon tablosu (Art Bible 5)
export const KIND = {
	player: "player",
	worker: "unit", soldier: "unit", doctor: "unit", engineer: "unit",
	walker: "walker", runner: "runner", brute: "brute", spitter: "spitter", denek0: "denek0",
};

// ---------------------------------------------------------------- PNG
const CRC = (() => {
	const t = new Uint32Array(256);
	for (let n = 0; n < 256; n++) {
		let c = n;
		for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
		t[n] = c >>> 0;
	}
	return t;
})();
function crc32(buf) {
	let c = 0xffffffff;
	for (const b of buf) c = CRC[(c ^ b) & 0xff] ^ (c >>> 8);
	return (c ^ 0xffffffff) >>> 0;
}

export function readPng(file) {
	const buf = readFileSync(file);
	let pos = 8;
	let w = 0, h = 0, depth = 0, type = 0, plte = null, trns = null;
	const idat = [];
	while (pos < buf.length) {
		const len = buf.readUInt32BE(pos);
		const kind = buf.toString("ascii", pos + 4, pos + 8);
		const data = buf.subarray(pos + 8, pos + 8 + len);
		if (kind === "IHDR") {
			w = data.readUInt32BE(0); h = data.readUInt32BE(4); depth = data[8]; type = data[9];
			if (data[12] !== 0) throw new Error(`${file}: interlaced PNG desteklenmiyor`);
		} else if (kind === "PLTE") plte = data;
		else if (kind === "tRNS") trns = data;
		else if (kind === "IDAT") idat.push(data);
		pos += 12 + len;
	}
	if (depth !== 8) throw new Error(`${file}: yalnızca 8 bit PNG`);
	const bpp = { 6: 4, 2: 3, 3: 1, 0: 1, 4: 2 }[type];
	const raw = inflateSync(Buffer.concat(idat));
	const stride = w * bpp;
	const px = Buffer.alloc(stride * h);
	for (let y = 0; y < h; y++) {
		const f = raw[y * (stride + 1)];
		const line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
		for (let x = 0; x < stride; x++) {
			const a = x >= bpp ? px[y * stride + x - bpp] : 0;
			const b = y > 0 ? px[(y - 1) * stride + x] : 0;
			const c = x >= bpp && y > 0 ? px[(y - 1) * stride + x - bpp] : 0;
			let v = line[x];
			if (f === 1) v += a;
			else if (f === 2) v += b;
			else if (f === 3) v += (a + b) >> 1;
			else if (f === 4) {
				const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
				v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
			}
			px[y * stride + x] = v & 0xff;
		}
	}
	const rgba = Buffer.alloc(w * h * 4);
	for (let i = 0; i < w * h; i++) {
		if (type === 6) px.copy(rgba, i * 4, i * 4, i * 4 + 4);
		else if (type === 2) { px.copy(rgba, i * 4, i * 3, i * 3 + 3); rgba[i * 4 + 3] = 255; }
		else if (type === 3) {
			const k = px[i];
			plte.copy(rgba, i * 4, k * 3, k * 3 + 3);
			rgba[i * 4 + 3] = trns && k < trns.length ? trns[k] : 255;
		} else if (type === 0) { rgba.fill(px[i], i * 4, i * 4 + 3); rgba[i * 4 + 3] = 255; }
		else if (type === 4) { rgba.fill(px[i * 2], i * 4, i * 4 + 3); rgba[i * 4 + 3] = px[i * 2 + 1]; }
	}
	return { w, h, data: rgba };
}

export function writePng(file, img) {
	const { w, h, data } = img;
	const raw = Buffer.alloc((w * 4 + 1) * h);
	for (let y = 0; y < h; y++) data.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
	const chunk = (kind, body) => {
		const len = Buffer.alloc(4);
		len.writeUInt32BE(body.length);
		const kb = Buffer.concat([Buffer.from(kind, "ascii"), body]);
		const crc = Buffer.alloc(4);
		crc.writeUInt32BE(crc32(kb));
		return Buffer.concat([len, kb, crc]);
	};
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4);
	ihdr[8] = 8; ihdr[9] = 6;
	mkdirSync(dirname(file), { recursive: true });
	writeFileSync(file, Buffer.concat([
		Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
		chunk("IHDR", ihdr), chunk("IDAT", deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0)),
	]));
}

const blank = (w, h, fill = [0, 0, 0, 0]) => {
	const data = Buffer.alloc(w * h * 4);
	for (let i = 0; i < w * h; i++) data.set(fill, i * 4);
	return { w, h, data };
};

// alfa 0/255; ayak hizası: en alttaki dolu satır son satır olacak biçimde size x size pencereye kırpılır.
function normalizeFrame(img, size) {
	const { w, h, data } = img;
	let lowest = -1, highest = h;
	for (let i = 0; i < w * h; i++) {
		data[i * 4 + 3] = data[i * 4 + 3] >= 128 ? 255 : 0;
		if (data[i * 4 + 3] === 0) data.fill(0, i * 4, i * 4 + 3);
		else {
			lowest = Math.max(lowest, Math.floor(i / w));
			highest = Math.min(highest, Math.floor(i / w));
		}
	}
	if (lowest < 0) throw new Error("boş kare");
	const top = lowest - size + 1;
	if (highest < top) throw new Error(`kare ${size} px yüksekliğe sığmıyor (${lowest - highest + 1} satır)`);
	const out = blank(w, size);
	for (let y = Math.max(0, top); y <= lowest; y++) data.copy(out.data, (y - top) * w * 4, y * w * 4, (y + 1) * w * 4);
	return { img: out, shift: lowest };
}

function blit(dst, src, ox, oy, scale = 1, bg = null) {
	for (let y = 0; y < src.h; y++)
		for (let x = 0; x < src.w; x++) {
			const i = (y * src.w + x) * 4;
			const a = src.data[i + 3];
			const col = a ? src.data.subarray(i, i + 4) : bg;
			if (!col) continue;
			for (let sy = 0; sy < scale; sy++)
				for (let sx = 0; sx < scale; sx++) {
					const dx = ox + x * scale + sx, dy = oy + y * scale + sy;
					if (dx < 0 || dy < 0 || dx >= dst.w || dy >= dst.h) continue;
					dst.data.set(col, (dy * dst.w + dx) * 4);
				}
		}
}

// ---------------------------------------------------------------- SpriteFrames (.tres)
function spriteFramesTres(cat, id, size, anims) {
	const ext = [];
	const subs = [];
	const animText = [];
	anims.forEach(({ name, count, fps, loop }, ai) => {
		const extId = `${ai + 1}_${name}`;
		ext.push(`[ext_resource type="Texture2D" path="res://assets/${cat}/${id}/${id}_${name}.png" id="${extId}"]`);
		const frames = [];
		for (let f = 0; f < count; f++) {
			const sid = `${name}_${f}`;
			subs.push(`[sub_resource type="AtlasTexture" id="${sid}"]\natlas = ExtResource("${extId}")\nregion = Rect2(${f * size}, 0, ${size}, ${size})\nfilter_clip = true`);
			frames.push(`{\n"duration": 1.0,\n"texture": SubResource("${sid}")\n}`);
		}
		animText.push(`{\n"frames": [${frames.join(", ")}],\n"loop": ${loop},\n"name": &"${name}",\n"speed": ${fps.toFixed(1)}\n}`);
	});
	return `[gd_resource type="SpriteFrames" load_steps=${ext.length + subs.length + 1} format=3]\n\n` +
		ext.join("\n") + "\n\n" + subs.join("\n\n") + "\n\n[resource]\nanimations = [" + animText.join(", ") + "]\n";
}

// ---------------------------------------------------------------- ana
export function pack(cat, id, recipeFile, framesDir) {
	const recipe = JSON.parse(readFileSync(recipeFile, "utf8"));
	const spec = ANIM[KIND[id]];
	const size = recipe.width; // tarifin yüksekliği size + PAD; kare size x size
	const outDir = join(ROOT, "assets", cat, id);
	mkdirSync(outDir, { recursive: true });
	for (const f of readdirSync(outDir)) if (f.endsWith(".png") || f.endsWith(".tres")) rmSync(join(outDir, f));
	const anims = [];
	const rows = [];
	const report = [];
	for (const [name, [count, fps, loop]] of Object.entries(spec)) {
		const a = recipe.animations[name];
		if (!a) throw new Error(`${id}: tarifte '${name}' animasyonu yok`);
		if (a.frames.length !== count) throw new Error(`${id}.${name}: ${a.frames.length} kare, Art Bible ${count}`);
		const strip = blank(size * count, size);
		const frames = [];
		const shifts = [];
		a.frames.forEach((fname, i) => {
			const { img, shift } = normalizeFrame(readPng(join(framesDir, `${fname}.png`)), size);
			if (img.w !== size || img.h !== size) throw new Error(`${id}.${name}: kare boyutu ${img.w}x${img.h}`);
			blit(strip, img, i * size, 0);
			frames.push(img);
			shifts.push(shift);
		});
		writePng(join(outDir, `${id}_${name}.png`), strip);
		anims.push({ name, count, fps, loop });
		rows.push({ name, frames, fps, loop });
		report.push(`${name}:${count}@${fps}`);
	}
	writeFileSync(join(outDir, `${id}_frames.tres`), spriteFramesTres(cat, id, size, anims));

	// önizleme
	const S = PREVIEW_SCALE, gap = 2 * S;
	const cols = Math.max(...rows.map((r) => r.frames.length));
	const cell = size * S;
	const sheet = blank(gap + cols * (cell + gap), gap + rows.length * (cell + gap), [0x22, 0x22, 0x26, 255]);
	rows.forEach((r, ri) => r.frames.forEach((f, ci) => blit(sheet, f, gap + ci * (cell + gap), gap + ri * (cell + gap), S, PREVIEW_BG)));
	const pdir = join(ROOT, "art", "onizleme", cat);
	mkdirSync(pdir, { recursive: true });
	for (const f of readdirSync(pdir)) if (f.startsWith(`${id}.`) || f.startsWith(`${id}_`)) rmSync(join(pdir, f));
	writePng(join(pdir, `${id}.png`), sheet);
	for (const r of rows) {
		const tmp = join(tmpdir(), `v1_gif_${id}_${r.name}_${process.pid}`);
		rmSync(tmp, { recursive: true, force: true });
		mkdirSync(tmp, { recursive: true });
		// döngüsüz animasyonun son karesi bir süre kalsın
		const seq = r.loop ? r.frames : [...r.frames, ...Array(Math.max(2, Math.round(r.fps / 2))).fill(r.frames[r.frames.length - 1])];
		seq.forEach((f, i) => {
			const img = blank(cell, cell, PREVIEW_BG);
			blit(img, f, 0, 0, S);
			writePng(join(tmp, `f_${String(i + 1).padStart(4, "0")}.png`), img);
		});
		execFileSync("npx", ["-y", PIXELBOLT, "gif-frames", tmp, "--fps", String(r.fps), "--out", join(pdir, `${id}_${r.name}.gif`), "--prefix", "f_"], { stdio: "pipe" });
		rmSync(tmp, { recursive: true, force: true });
	}
	return report;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
	const [cat, id, recipe, frames] = process.argv.slice(2);
	console.log(`${cat}/${id}: ${pack(cat, id, recipe, frames).join(" ")}`);
}

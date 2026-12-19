#!/usr/bin/env node
// V2 tarif üreteci: bina ve nesne görüntülerini çizer, Pixelbolt tariflerini
// (art/pixelbolt/<kat>/<id>.json) ve yıkım için bodies kaynaklarını yazar.
// Kullanım: node tools/art/bina_tarif.mjs [id ...]   (boşsa hepsi)
// Ardından tools/art/build_bina.sh tarifleri işler. İkisini birden: tools/art/build_bina.sh --tarif
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { setDrawScale, PALETTE, RAMPS, rng, construction, damage, char, collapse, opsToImg, recipe, compactRecipe, writeJSON } from "./lib/piksel.mjs";
import { BUILDINGS } from "./bina_binalar.mjs";
import { BUILDINGS2 } from "./bina_binalar2.mjs"; // A2 (Aşama 9)
import { OBJECTS } from "./bina_nesneler.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const ART = path.join(ROOT, "art/pixelbolt");
const only = new Set(process.argv.slice(2));
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "v2tarif-"));

writeJSON(path.join(ART, "palette.json"), { palette: PALETTE, ramps: RAMPS });

function building(def) {
	const R = rng("bina:" + def.id);
	// Binalar 1,5 kat ölçekte çizilir (karakterlerin tıknaz oranıyla uyum); sonrası gerçek pikselde işlenir.
	const S = 1.5, W = Math.round(def.w * S), H = Math.round(def.h * S);
	const lv = (level) => Array.from({ length: def.idleFrames }, (_, i) => {
		setDrawScale(S);
		const img = def.draw(level, R.fork(1000 + level), i).bake();
		setDrawScale(1);
		return img;
	});
	const idle1 = lv(1);
	const anims = [];
	anims.push({ name: "construction", fps: 4, loop: false, frames: [0, 1, 2, 3].map((s) => construction(idle1[0], R.fork(200 + s), s, def.construction || {})) });
	anims.push({ name: "idle", fps: def.idleFps, loop: true, frames: idle1 });
	// Seviye görünümleri: idle_2, idle_3 (A2: 2 seviyeli binalarda yalnız idle_2).
	for (let level = 2; level <= def.levels; level++) {
		anims.push({ name: `idle_${level}`, fps: def.idleFps, loop: true, frames: lv(level) });
	}
	const dmg = damage(idle1[0], R.fork(300), def.damage || {});
	anims.push({ name: "damaged", fps: 1, loop: true, frames: [dmg] });
	const ops = collapse(dmg, R.fork(400), {
		name: `${def.id}-yikim`,
		srcFile: path.join(ART, "buildings", `${def.id}.yikim.bodies.json`),
		paletteRef: "../palette.json",
		cell: Math.round((def.cell || 8) * S),
		frames: 6,
		simFrames: def.simFrames || 26,
		tmpDir: tmp,
	});
	const wreck = ops.map((o, i) => {
		let img = opsToImg(o, W, H);
		// Enkaz tabana otursun: alttaki boş satırlar kadar aşağı kaydır (ölçekli hücrede yıkım havada kalabiliyor).
		const bb = img.bbox();
		if (i >= 1 && bb.y1 >= 0 && bb.y1 < H - 1) { const moved = opsToImg([], W, H); moved.blit(img, 0, H - 1 - bb.y1); img = moved; }
		return i >= 2 ? char(img, i >= 4 ? 2 : 1) : img;
	});
	anims.push({ name: "destroyed", fps: 12, loop: false, frames: wreck });
	const r = compactRecipe(recipe(def.id, W, H, anims, "../palette.json"));
	writeJSON(path.join(ART, "buildings", `${def.id}.json`), r);
	console.log(`buildings/${def.id}: ${anims.map((a) => `${a.name}×${a.frames.length}`).join(" ")}`);
}

function object(def) {
	const R = rng("nesne:" + def.id);
	// Nesneler de binalarla aynı 1,5 kat ölçekte çizilir.
	const S = 1.5;
	setDrawScale(S);
	const anims = def.anims(R, tmp, ART);
	setDrawScale(1);
	for (const a of anims) for (const f of a.frames) if (f && f.bake) f.bake();
	const r = compactRecipe(recipe(def.id, Math.round(def.w * S), Math.round(def.h * S), anims, "../palette.json"));
	writeJSON(path.join(ART, "environment", `${def.id}.json`), r);
	console.log(`environment/${def.id}: ${anims.map((a) => `${a.name}×${a.frames.length}`).join(" ")}`);
}

for (const def of [...BUILDINGS, ...BUILDINGS2]) if (!only.size || only.has(def.id)) building(def);
for (const def of OBJECTS) if (!only.size || only.has(def.id)) object(def);
fs.rmSync(tmp, { recursive: true, force: true });

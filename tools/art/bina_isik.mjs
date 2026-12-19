#!/usr/bin/env node
// X2 pencere ışığı katmanı: bina tariflerinden (art/pixelbolt/buildings/<id>.json) yalnız lamba sarısı
// pikselleri (palet "y", "Y") alır ve <id>_light.json tarifini yazar. Animasyonlar binanınkiyle aynı
// adda ve kare sayısında: idle, idle_2, idle_3, damaged (construction ve destroyed'de ışık yok; hasarlı
// karede V2'nin kırık pencereleri zaten çoğunlukla sönük). Işıklı pikseli olmayan bina atlanır.
// Kullanım: node tools/art/bina_isik.mjs [id ...]   (build_bina.sh kendisi çağırır)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const DIR = path.join(ROOT, "art/pixelbolt/buildings");
const ANIMS = ["idle", "idle_2", "idle_3", "damaged"];
const LIT = new Set(["y", "Y"]);
const only = new Set(process.argv.slice(2));

function litOps(ops) {
	const out = [];
	for (const op of ops) {
		if (op.op !== "grid") continue;
		const rows = op.rows.map((row) => [...row].map((c) => (LIT.has(c) ? c : ".")).join(""));
		if (rows.some((r) => /[^.]/.test(r))) out.push({ op: "grid", x: op.x, y: op.y, scale: op.scale, rows });
	}
	return out.map((o) => (o.scale ? o : (delete o.scale, o)));
}

for (const file of fs.readdirSync(DIR).sort()) {
	if (!file.endsWith(".json") || file.includes(".") && file.split(".").length > 2) continue;
	const id = path.basename(file, ".json");
	if (id.endsWith("_light")) continue;
	if (only.size && !only.has(id) && !only.has(id + "_light")) continue;
	const src = JSON.parse(fs.readFileSync(path.join(DIR, file), "utf8"));
	const byName = new Map(src.frames.map((f) => [f.name, f]));
	const anims = ANIMS.filter((a) => src.animations[a]);
	const cols = Math.max(...anims.map((a) => src.animations[a].frames.length));
	const frames = [];
	const animations = {};
	let pad = 0;
	let lit = 0;
	for (const a of anims) {
		const names = [];
		for (const fname of src.animations[a].frames) {
			const f = byName.get(fname);
			const ops = litOps(f.ops);
			lit += ops.length;
			// Pixelbolt boş kareyi kabul eder; sayfadaki yer korunur.
			frames.push({ name: fname, duration: f.duration, ops });
			names.push(fname);
		}
		for (let i = names.length; i < cols; i++) frames.push({ name: `bos-${pad++}`, duration: 100, ops: [] });
		animations[a] = { frames: names, loop: src.animations[a].loop };
	}
	const out = path.join(DIR, `${id}_light.json`);
	if (!lit) {
		if (fs.existsSync(out)) fs.rmSync(out);
		console.log(`buildings/${id}_light: ışıklı piksel yok, atlandı`);
		continue;
	}
	const r = { version: 1, name: `${id}_light`, width: src.width, height: src.height, palette: src.palette,
		ramps: src.ramps, sheet: { columns: cols, padding: 0, scale: 1 }, frames, animations };
	fs.writeFileSync(out, JSON.stringify(r, null, "\t") + "\n");
	console.log(`buildings/${id}_light: ${anims.join(" ")}`);
}

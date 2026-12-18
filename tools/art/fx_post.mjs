#!/usr/bin/env node
// V3 efekt yardımcıları (Pixelbolt tarifi ve Godot SpriteFrames üzerinde küçük, deterministik düzeltmeler).
//   fx_post.mjs recipe <tarif.json> [--strip-stamps] [--ground]
//       --strip-stamps: stamp işlemlerini siler (torch ön ayarının sopası; yalnızca alev kalsın)
//       --ground:       bütün kareleri birlikte aşağı kaydırır, en alt dolu satır tuvalin son satırı olur
//   fx_post.mjs tres <pixelbolt.tres> <res://yol/png> <fps> <loop: true|false>
//       Pixelbolt'un SpriteFrames dosyasını sözleşmeye uydurur: doku yolu res://, tek animasyon
//       "default", FPS ve döngü Art Bible 5'e göre, kare süreleri 1.0.
import { readFileSync, writeFileSync } from "node:fs";

const [, , mode, file, ...rest] = process.argv;

function gridBottom(op) {
	for (let i = op.rows.length - 1; i >= 0; i--) if (/[^. ]/.test(op.rows[i])) return op.y + i;
	return -1;
}

if (mode === "recipe") {
	const r = JSON.parse(readFileSync(file, "utf8"));
	if (rest.includes("--strip-stamps")) for (const f of r.frames) f.ops = (f.ops || []).filter((o) => o.op !== "stamp");
	if (rest.includes("--ground")) {
		let bottom = -1;
		for (const f of r.frames)
			for (const o of f.ops || []) {
				if (o.op !== "grid") throw new Error(`--ground yalnızca grid işlemlerini kaydırır (bulunan: ${o.op})`);
				bottom = Math.max(bottom, gridBottom(o));
			}
		const dy = r.height - 1 - bottom;
		for (const f of r.frames) for (const o of f.ops || []) o.y += dy;
	}
	writeFileSync(file, JSON.stringify(r, null, "\t") + "\n");
} else if (mode === "tres") {
	const [resPath, fps, loop] = rest;
	let t = readFileSync(file, "utf8");
	t = t.replace(/(\[ext_resource type="Texture2D" path=")[^"]*(")/, `$1${resPath}$2`);
	t = t.replace(/"name": &"[^"]*"/g, '"name": &"default"');
	t = t.replace(/"speed": [0-9.e+-]+/g, `"speed": ${Number(fps).toFixed(1)}`);
	t = t.replace(/"loop": (true|false)/g, `"loop": ${loop}`);
	t = t.replace(/"duration": [0-9.e+-]+/g, '"duration": 1.0');
	if ((t.match(/"name": &"/g) || []).length !== 1) throw new Error(`${file}: tek animasyon bekleniyordu`);
	writeFileSync(file, t);
} else {
	console.error("kullanım: fx_post.mjs recipe|tres ...");
	process.exit(2);
}

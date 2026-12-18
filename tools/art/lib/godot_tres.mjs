#!/usr/bin/env node
// Pixelbolt'un SpriteFrames çıktısını proje sözleşmesine uyarlar:
// doku yolu res://assets/<kat>/<id>/<id>.png, hız Art Bible'daki tam sayı FPS'e yuvarlanır
// (Pixelbolt kare süresini ms'ye yuvarladığı için 12 FPS 12.048 olarak gelir).
// Kullanım: node godot_tres.mjs <girdi.tres> <çıktı.tres> <res://yol.png>
import fs from "node:fs";

const [, , input, output, texPath] = process.argv;
let s = fs.readFileSync(input, "utf8");
s = s.replace(/(\[ext_resource type="Texture2D" path=")[^"]*(")/, `$1${texPath}$2`);
s = s.replace(/"speed": ([0-9.]+)/g, (_, v) => `"speed": ${Math.round(parseFloat(v)).toFixed(1)}`);
fs.writeFileSync(output, s);

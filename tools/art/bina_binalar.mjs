// V2 bina çizimleri: her bina için seviye görüntüsü (1-3) ve isteğe bağlı döngülü idle kareleri.
// Koordinatlar: sol üst (0,0); karenin son satırı zemin (taban).
import { Img, planksV, planksH, stones, corrugated, corrugatedH, windowLit, door, gable, shiftColor } from "./lib/piksel.mjs";

// duman: bacadan yükselen gri puflar (4 kare döngü)
function smoke(img, R, x, y, phase) {
	const puffs = [
		[0, 0, 1.6],
		[1, -4, 2.0],
		[-1, -8, 2.3],
		[1, -12, 2.6],
	];
	for (let i = 0; i < puffs.length; i++) {
		const k = (i + phase) % 4;
		const [dx, dy, r] = puffs[k];
		const px = x + dx + (k > 1 ? 1 : 0);
		const py = y + dy;
		if (py - r < 0) continue;
		img.disc(px, py, r, k > 2 ? "4" : "3");
		img.set(Math.round(px + r - 1), Math.round(py), "2");
	}
}

// ---------------- Savunma Duvarı 16x48 ----------------
function wall(level, R) {
	const img = new Img(16, 48);
	const logs = [[0, 5], [5, 6], [11, 5]];
	for (const [x, w] of logs) {
		const top = 5 + R.int(0, 2);
		img.rect(x, top + 2, w, 48 - top - 2, "c");
		img.vline(x, top + 2, 47, "d");
		img.vline(x + w - 1, top + 2, 47, "b");
		// sivri uç
		const mid = x + Math.floor(w / 2);
		img.poly([[x, top + 3], [mid + 0.5, top - 1], [x + w, top + 3]], "c");
		img.set(mid, top, "e");
		img.set(mid - 1, top + 1, "d");
		// damar
		for (let j = top + 6; j < 46; j += R.int(4, 7)) img.set(x + R.int(1, w - 2), j, "b");
	}
	// bağlama kayışları
	for (const by of [14, 34]) {
		img.hline(0, 15, by, "b");
		img.hline(0, 15, by + 1, "a");
		img.set(2, by, "M");
		img.set(8, by, "M");
		img.set(13, by, "M");
	}
	if (level >= 2) {
		stones(img, R, 0, 26, 16, 22);
		img.hline(0, 15, 26, "3");
	}
	if (level >= 3) {
		corrugated(img, R, 0, 10, 16, 16, { rust: 0.3 });
		img.hline(0, 15, 10, "m");
		img.hline(0, 15, 25, "k");
		// dikenli tel ve demir sivriler
		img.clear(0, 0, 16, 10);
		for (let x = 1; x < 16; x += 5) {
			img.poly([[x - 1, 10], [x + 0.5, 3], [x + 2, 10]], "M");
			img.set(x, 4, "N");
		}
		for (let x = 0; x < 16; x++) img.set(x, 6 + ((x % 4) < 2 ? 0 : 1), "m");
		for (let x = 1; x < 16; x += 4) img.set(x, 5, "N");
	}
	img.shade(13, 0, 3, 48, -1);
	return img;
}

// ---------------- Gözetleme Kulesi 32x112 ----------------
function watchtower(level, R) {
	const img = new Img(32, 112);
	// bacaklar (hafif açılı)
	const legL = [[7, 44], [3, 111]], legR = [[24, 44], [28, 111]];
	for (let k = 0; k < 2; k++) {
		img.line(legL[0][0] + k, legL[0][1], legL[1][0] + k, legL[1][1], k ? "c" : "d");
		img.line(legR[0][0] + k, legR[0][1], legR[1][0] + k, legR[1][1], k ? "b" : "c");
	}
	// çapraz destekler
	for (let y = 48; y + 20 <= 111; y += 21) {
		const xl = (yy) => Math.round(7 - ((yy - 44) * 4) / 67) + 1;
		const xr = (yy) => Math.round(24 + ((yy - 44) * 4) / 67);
		img.line(xl(y), y, xr(y + 20), y + 20, "b");
		img.line(xr(y), y, xl(y + 20), y + 20, "b");
		img.hline(xl(y), xr(y), y, "c");
	}
	// merdiven
	img.vline(13, 44, 111, "c");
	img.vline(18, 44, 111, "b");
	for (let y = 46; y <= 110; y += 4) img.hline(14, 17, y, "d");
	// platform
	img.rect(0, 40, 32, 4, "d");
	img.hline(0, 31, 40, "e");
	img.hline(0, 31, 43, "b");
	img.hline(2, 29, 44, "a");
	for (let x = 2; x < 32; x += 5) img.set(x, 41, "b");
	if (level === 1) {
		// açık korkuluk ve direkler
		for (const x of [2, 15, 28]) img.rect(x, 20, 2, 20, x > 20 ? "b" : "c");
		img.hline(2, 29, 30, "d");
		img.hline(2, 29, 31, "b");
		img.hline(2, 29, 35, "d");
		img.hline(2, 29, 36, "b");
		// asılı fener
		img.vline(22, 21, 24, "a");
		img.rect(21, 25, 3, 4, "b");
		img.rect(22, 26, 1, 2, "y");
		img.set(21, 26, "Y");
		gable(img, R, 16, 12, 20, 16);
	} else {
		// dolu korkuluk
		for (const x of [2, 28]) img.rect(x, 18, 2, 22, "c");
		if (level === 2) {
			planksV(img, R, 2, 30, 28, 10, { nails: true });
			img.hline(1, 30, 29, "e");
		} else {
			corrugated(img, R, 2, 29, 28, 11, { rust: 0.3 });
			img.hline(1, 30, 28, "N");
			// projektör
			img.rect(20, 23, 7, 5, "m");
			img.rect(26, 24, 2, 3, "Y");
			img.set(21, 23, "M");
			img.vline(23, 28, 28, "a");
		}
		// pencere boşluğu iç gölge, fener
		img.rect(4, 19, 24, 10, "q");
		img.rect(4, 19, 24, 1, "n");
		img.rect(8, 22, 3, 4, "y");
		img.set(8, 22, "Y");
		img.rect(7, 21, 5, 1, "b");
		if (level === 3) {
			img.rect(20, 23, 7, 5, "m");
			img.rect(26, 24, 2, 3, "Y");
			img.set(21, 23, "M");
		}
		gable(img, R, 16, level === 3 ? 9 : 11, 18, 17, { mat: level === 3 ? "metal" : "wood" });
		// metal bantlar bacaklarda
		for (let y = 60; y < 111; y += 24) {
			img.hline(Math.round(7 - ((y - 44) * 4) / 67), Math.round(8 - ((y - 44) * 4) / 67), y, "M");
			img.hline(Math.round(24 + ((y - 44) * 4) / 67), Math.round(25 + ((y - 44) * 4) / 67), y, "M");
		}
	}
	// sancak / anten
	if (level < 3) {
		img.vline(16, 2, 12 - (level === 2 ? 1 : 0), "b");
		img.rect(17, 3, 6, 4, "o");
		img.hline(17, 22, 3, "O");
		img.set(22, 6, ".");
	} else {
		img.vline(16, 0, 9, "M");
		img.hline(14, 18, 2, "M");
		img.hline(15, 17, 5, "m");
	}
	return img;
}

// ---------------- Depo 64x56 ----------------
function storage(level, R) {
	const img = new Img(64, 56);
	planksV(img, R, 4, 22, 56, 34);
	// çatı
	gable(img, R, 32, 4, 22, 32, { mat: level === 3 ? "metal" : "wood" });
	// büyük çift kanat kapı
	img.rect(21, 31, 22, 25, "a");
	door(img, R, 22, 32, 10, 24, { brace: true });
	door(img, R, 32, 32, 10, 24, { brace: false });
	img.line(33, 34, 40, 54, "a");
	img.hline(21, 42, 31, "c");
	// tabela: sandık simgesi
	img.rect(26, 25, 12, 5, "e");
	img.frame(26, 25, 12, 5, "c");
	img.rect(30, 26, 4, 3, "c");
	img.hline(30, 33, 27, "b");
	// pencere
	windowLit(img, 48, 28, 7, 7);
	windowLit(img, 9, 28, 7, 7);
	if (level >= 2) {
		stones(img, R, 4, 47, 56, 9);
		img.hline(4, 59, 47, "3");
		// çatı penceresi
		windowLit(img, 29, 13, 6, 6);
		// önde sandıklar
		for (const [cx, cy] of [[45, 48], [52, 48], [48, 42]]) {
			img.rect(cx, cy, 7, 8 - (cy === 42 ? 2 : 0), "c");
			img.frame(cx, cy, 7, 8 - (cy === 42 ? 2 : 0), "a");
			img.line(cx, cy, cx + 6, cy + (cy === 42 ? 5 : 7), "b");
			img.set(cx + 1, cy + 1, "d");
		}
	}
	if (level >= 3) {
		// metal yamalar ve kapı bantları
		corrugated(img, R, 5, 36, 12, 11, { rust: 0.4 });
		for (const y of [36, 46]) img.hline(22, 41, y, "M");
		img.hline(22, 41, 37, "m");
		img.hline(22, 41, 47, "m");
		// baca borusu
		img.rect(50, 4, 3, 10, "m");
		img.vline(50, 4, 13, "M");
		img.hline(49, 53, 4, "N");
	} else {
		// branda yaması
		img.rect(5, 38, 9, 7, "o");
		img.hline(5, 13, 38, "O");
		img.set(5, 44, "c");
		img.set(13, 38, "c");
	}
	img.shade(56, 22, 4, 34, -1);
	return img;
}

// ---------------- Gıda Üretim Alanı 80x48 ----------------
function farm(level, R, phase) {
	const img = new Img(80, 48);
	const r2 = R.fork(level * 31); // her karede aynı yerleşim
	// arka yapılar
	if (level >= 2) {
		// sundurma
		planksV(img, r2, 3, 22, 18, 20);
		img.poly([[1, 22], [22, 17], [22, 20], [1, 25]], "c");
		img.line(1, 21, 22, 16, "e");
		img.rect(8, 30, 6, 12, "n");
		img.rect(9, 31, 4, 3, "y");
		img.set(9, 31, "Y");
	}
	if (level >= 3) {
		// su kulesi
		for (const x of [64, 75]) img.rect(x, 20, 2, 26, x > 70 ? "b" : "c");
		img.line(66, 22, 74, 40, "b");
		img.line(74, 22, 66, 40, "b");
		img.rect(61, 6, 18, 14, "M");
		corrugated(img, r2, 61, 6, 18, 14, { rust: 0.35, rivets: true });
		img.hline(60, 79, 5, "m");
		img.hline(61, 78, 20, "m");
		img.shade(74, 6, 5, 14, -1);
		// sulama borusu
		img.hline(8, 66, 41, "m");
		img.hline(8, 66, 40, "M");
		img.vline(66, 30, 41, "m");
	}
	// toprak
	img.rect(2, 42, 76, 6, "b");
	img.hline(2, 77, 42, "c");
	for (let x = 3; x < 78; x += r2.int(3, 6)) img.set(x, 43 + r2.int(0, 3), "a");
	for (let x = 4; x < 78; x += 7) img.set(x, 44, "d");
	// ekinler (altın buğday, yeşil yok)
	const step = level >= 3 ? 3 : 4;
	const right = level >= 3 ? 58 : 66;
	for (let x = level >= 2 ? 24 : 6; x <= right; x += step) {
		const h = r2.int(8, 12);
		const sway = (phase + Math.floor(x / step)) % 2 === 0 ? 0 : 1;
		img.line(x, 41, x + sway, 41 - h, "d");
		img.rect(x + sway - 1, 41 - h - 3, 2, 4, "e");
		img.set(x + sway, 41 - h - 3, "Y");
		img.set(x + sway, 41 - h, "d");
		if (r2.chance(0.5)) img.set(x + sway + 1, 41 - h + 2, "d");
	}
	// balkabakları
	if (level >= 2) {
		for (const x of [27, 40, 52]) {
			img.disc(x, 40, 2.6, "o");
			img.set(x - 1, 38, "O");
			img.set(x, 37, "c");
		}
	}
	// korkuluk
	for (const x of [0, 78]) img.rect(x, 33, 2, 15, "c");
	img.hline(0, 79, 36, "d");
	img.hline(0, 79, 37, "b");
	img.hline(0, 79, 40, "d");
	// korkuluk ara dikmeleri
	for (let x = 16; x < 78; x += 16) img.rect(x, 35, 1, 13, "b");
	// korkuluk sağı gölge
	// bostan korkuluğu (level 1): korkuluk ve fıçı
	if (level === 1) {
		img.vline(42, 18, 41, "c");
		img.hline(37, 47, 24, "c");
		img.rect(40, 16, 5, 5, "T");
		img.hline(39, 45, 15, "b");
		img.hline(40, 44, 14, "b");
		img.set(41, 18, "k");
		img.set(43, 18, "k");
		// atkı (turuncu kumaş)
		img.rect(40, 21, 5, 2, "o");
		img.set(37 + (phase % 2), 25, "T");
		img.set(47 - (phase % 2), 25, "T");
	}
	// su fıçısı
	img.rect(68, 37, 7, 10, "c");
	img.vline(68, 37, 46, "d");
	img.vline(74, 37, 46, "b");
	img.hline(68, 74, 39, "M");
	img.hline(68, 74, 44, "M");
	img.hline(68, 74, 37, "a");
	img.rect(69, 47, 5, 1, "a");
	return img;
}

// ---------------- Mühendislik Atölyesi 80x64 ----------------
function engineering_workshop(level, R, phase) {
	const img = new Img(80, 64);
	const r2 = R.fork(7);
	// gövde: sol ahşap, sağ metal yamalı
	planksV(img, r2, 4, 22, 40, 42);
	corrugated(img, r2, 44, 22, 32, 42, { rust: 0.3 });
	img.vline(44, 22, 63, "a");
	// tek eğimli çatı (sol yüksek)
	img.poly([[0, 13], [80, 21], [80, 25], [0, 17]], "M");
	corrugatedH(img, r2, 0, 13, 80, 12, { rust: 0.3 });
	img.clear(0, 0, 80, 13);
	for (let x = 0; x < 80; x++) {
		const top = 13 + Math.round((x * 8) / 80);
		img.clear(x, 0, 1, top);
		img.clear(x, top + 5, 1, Math.max(0, 22 - (top + 5)));
		img.set(x, top, "N");
		img.set(x, top + 4, "a");
	}
	// garaj açıklığı ve iç
	img.rect(30, 33, 28, 31, "n");
	img.rect(29, 32, 30, 1, "c");
	img.vline(29, 32, 63, "c");
	img.vline(58, 32, 63, "b");
	// tezgâh
	img.rect(33, 50, 22, 2, "d");
	img.hline(33, 54, 50, "e");
	img.vline(34, 52, 63, "b");
	img.vline(53, 52, 63, "b");
	// alet duvarı
	for (const [x, h] of [[35, 5], [38, 4], [41, 6], [45, 3], [49, 5]]) {
		img.vline(x, 38, 38 + h, "M");
		img.set(x, 38, "N");
	}
	// tezgâh üstü
	img.rect(36, 47, 4, 3, "m");
	img.rect(46, 48, 6, 2, "R");
	// iç lamba
	img.vline(44, 33, 35, "a");
	img.rect(43, 36, 3, 2, "y");
	img.set(43, 36, "Y");
	// dişli tabela
	img.disc(44, 27, 4.2, "M");
	for (let a = 0; a < 8; a++) {
		const ang = (a * Math.PI) / 4;
		img.set(44 + Math.round(Math.cos(ang) * 4.6) - 0.5, 27 + Math.round(Math.sin(ang) * 4.6) - 0.5, "M");
	}
	img.disc(44, 27, 1.6, "m");
	img.set(42, 25, "N");
	// pencere
	windowLit(img, 10, 32, 8, 8);
	// baca borusu ve duman
	img.rect(66, 6, 4, 14, "m");
	img.vline(66, 6, 19, "M");
	img.hline(65, 70, 6, "N");
	smoke(img, r2, 67, 3, phase);
	// sandık ve varil
	img.rect(6, 56, 8, 8, "c");
	img.frame(6, 56, 8, 8, "a");
	img.line(6, 56, 13, 63, "b");
	img.rect(62, 52, 7, 12, "u");
	img.vline(62, 52, 63, "U");
	img.hline(62, 68, 55, "m");
	img.hline(62, 68, 60, "m");
	img.vline(68, 52, 63, "m");
	img.shade(72, 22, 4, 42, -1);
	return img;
}

// ---------------- Mühimmat Atölyesi 64x64 ----------------
function ammo_workshop(level, R, phase) {
	const img = new Img(64, 64);
	const r2 = R.fork(level * 13);
	stones(img, r2, 4, 24, 56, 40, { shades: ["2", "3", "2", "1"] });
	// baca
	stones(img, r2, 46, 4, 8, 20, { course: 3 });
	img.rect(45, 3, 10, 2, "1");
	img.hline(45, 54, 3, "3");
	smoke(img, r2, 50, 0, phase);
	// çatı
	if (level >= 2) {
		corrugatedH(img, r2, 2, 19, 60, 5, { rust: 0.35 });
	} else {
		planksH(img, r2, 2, 19, 60, 5, { board: 3 });
	}
	img.hline(2, 61, 24, "a");
	// demirci ocağı penceresi (alevli)
	img.rect(9, 38, 14, 15, "1");
	img.rect(10, 41, 12, 12, "n");
	img.hline(11, 20, 39, "1");
	img.hline(10, 21, 40, "n");
	const fr = R.fork(phase * 101 + 1);
	for (let x = 11; x <= 20; x++) {
		const h = fr.int(3, 8);
		for (let j = 0; j < h; j++) img.set(x, 52 - j, j < 2 ? "Y" : j < h - 2 ? "f" : "F");
	}
	img.hline(10, 21, 53, "1");
	// kapı
	img.rect(29, 40, 12, 24, "a");
	door(img, r2, 30, 41, 10, 23, { brace: false });
	img.hline(30, 39, 46, "M");
	img.hline(30, 39, 57, "M");
	// tabela: mermi simgesi
	img.rect(27, 29, 16, 7, "e");
	img.frame(27, 29, 16, 7, "c");
	for (const x of [31, 34, 37]) {
		img.rect(x, 31, 2, 4, "w");
		img.set(x, 31, "W");
		img.set(x + 1, 31, "W");
		img.set(x + 1, 34, "W");
	}
	// mühimmat sandıkları
	for (const [cx, cy, w, h] of [[45, 56, 13, 8], [47, 50, 9, 6]]) {
		img.rect(cx, cy, w, h, "b");
		img.frame(cx, cy, w, h, "a");
		img.hline(cx + 2, cx + w - 3, cy + Math.floor(h / 2), "w");
		img.set(cx + 1, cy + 1, "c");
	}
	if (level >= 2) {
		// kum torbaları
		for (let row = 0; row < 2; row++)
			for (let x = 2 + row * 3; x < 26 - row * 3; x += 6) {
				const y = 58 - row * 5;
				img.rect(x, y, 6, 5, "T");
				img.hline(x, x + 5, y, "T");
				img.hline(x + 1, x + 4, y + 4, "t");
				img.vline(x + 5, y, y + 4, "t");
				img.set(x + 1, y + 1, "p");
			}
	}
	if (level >= 3) {
		corrugated(img, r2, 4, 25, 56, 4, { rust: 0.4, rivets: false });
		for (let x = 6; x < 60; x += 6) img.set(x, 26, "k");
		// ikinci baca borusu
		img.rect(12, 8, 3, 11, "m");
		img.vline(12, 8, 18, "M");
		img.hline(11, 15, 8, "N");
		// kapı lambası
		img.rect(34, 37, 3, 2, "y");
		img.set(34, 37, "Y");
		img.hline(33, 37, 36, "m");
	}
	img.shade(56, 24, 4, 40, -1);
	return img;
}

// ---------------- Hastane 96x72 ----------------
function hospital(level, R) {
	const img = new Img(96, 72);
	// zemin kat taş, üst kat tahta
	stones(img, R, 4, 44, 88, 28);
	planksH(img, R, 6, 18, 84, 26, { shades: ["P", "4", "P", "3"] });
	img.hline(4, 91, 44, "3");
	img.hline(4, 91, 43, "1");
	// düz çatı ve korkuluk
	img.rect(2, 14, 92, 4, "1");
	img.hline(2, 93, 14, "3");
	img.hline(2, 93, 17, "q");
	// çatıda branda
	img.rect(60, 9, 22, 5, "o");
	img.hline(60, 81, 9, "O");
	img.line(60, 13, 66, 9, "c");
	img.vline(70, 4, 13, "b");
	// haç tabelası
	img.rect(40, 21, 16, 13, "p");
	img.frame(40, 21, 16, 13, "P");
	img.rect(46, 23, 4, 9, "x");
	img.rect(43, 26, 10, 3, "x");
	img.set(46, 23, "x");
	img.hline(46, 49, 31, "X");
	// üst pencereler
	for (const x of [12, 24, 64, 76]) windowLit(img, x, 25, 8, 8);
	// tahtayla kapatılmış pencere
	img.rect(24, 25, 8, 8, "n");
	for (let j = 0; j < 3; j++) img.line(23, 26 + j * 3, 32, 25 + j * 3, j % 2 ? "c" : "d");
	// alt pencereler
	for (const x of [12, 76]) windowLit(img, x, 52, 8, 8);
	// sundurma ve kapı
	for (let x = 37; x <= 58; x++) {
		img.vline(x, 46, 48, Math.floor((x - 37) / 3) % 2 ? "x" : "p");
	}
	img.hline(37, 58, 49, "X");
	img.rect(41, 50, 14, 22, "a");
	door(img, R, 42, 51, 6, 21, { brace: false, shades: ["c", "d"] });
	door(img, R, 48, 51, 6, 21, { brace: false, shades: ["c", "d"] });
	img.rect(44, 53, 2, 3, "y");
	img.rect(50, 53, 2, 3, "y");
	// yama
	img.rect(70, 36, 8, 6, "o");
	img.hline(70, 77, 36, "O");
	// sedye / sandık
	img.rect(64, 64, 10, 3, "p");
	img.vline(65, 67, 71, "M");
	img.vline(72, 67, 71, "M");
	img.hline(64, 73, 64, "P");
	img.shade(87, 14, 5, 58, -1);
	return img;
}

// ---------------- Araştırma Masası 48x48 ----------------
function research_desk(level, R) {
	const img = new Img(48, 48);
	// arka duvar (iç gölge)
	planksV(img, R, 5, 15, 38, 33, { shades: ["b", "b", "c"] });
	img.shade(5, 15, 38, 33, -1);
	// çatı
	img.poly([[1, 10], [47, 15], [47, 18], [1, 13]], "c");
	for (let x = 1; x < 47; x++) {
		const t = 10 + Math.round((x * 5) / 46);
		img.set(x, t, "e");
		img.set(x, t + 3, "a");
		if (x % 6 === 0) img.vline(x, t + 1, t + 2, "b");
	}
	// direkler
	img.rect(3, 13, 2, 35, "d");
	img.rect(43, 17, 2, 31, "b");
	// pano: harita ve notlar
	img.rect(10, 20, 20, 11, "c");
	img.frame(10, 20, 20, 11, "b");
	img.rect(12, 22, 9, 7, "P");
	img.line(13, 27, 19, 23, "X");
	img.rect(22, 22, 5, 4, "p");
	img.rect(23, 27, 5, 3, "p");
	img.set(14, 22, "x");
	img.set(24, 22, "x");
	// masa
	img.rect(9, 34, 30, 2, "d");
	img.hline(9, 38, 34, "e");
	img.vline(10, 36, 47, "b");
	img.vline(37, 36, 47, "b");
	img.hline(10, 37, 41, "b");
	// kâğıtlar ve lamba
	img.rect(13, 32, 6, 2, "p");
	img.set(17, 31, "p");
	img.rect(20, 33, 4, 1, "P");
	img.vline(32, 29, 33, "m");
	img.rect(31, 28, 4, 2, "m");
	img.rect(31, 30, 3, 1, "Y");
	img.rect(30, 31, 5, 2, "y");
	// telsiz ve anten
	img.rect(24, 30, 6, 4, "m");
	img.set(25, 31, "N");
	img.set(28, 31, "x");
	img.line(29, 29, 34, 1, "M");
	// tabure
	img.rect(18, 40, 6, 1, "c");
	img.vline(19, 41, 47, "b");
	img.vline(22, 41, 47, "b");
	// kitap yığını
	img.rect(38, 44, 4, 4, "u");
	img.hline(38, 41, 45, "x");
	img.hline(38, 41, 47, "P");
	return img;
}

// id, boyut, seviye sayısı, idle kare/fps
export const BUILDINGS = [
	{ id: "storage", w: 64, h: 56, levels: 3, idleFrames: 1, idleFps: 1, draw: storage },
	{ id: "wall", w: 16, h: 48, levels: 3, idleFrames: 1, idleFps: 1, draw: wall, cell: 8 },
	{ id: "watchtower", w: 32, h: 112, levels: 3, idleFrames: 1, idleFps: 1, draw: watchtower },
	{ id: "farm", w: 80, h: 48, levels: 3, idleFrames: 2, idleFps: 3, draw: farm },
	{ id: "engineering_workshop", w: 80, h: 64, levels: 1, idleFrames: 4, idleFps: 6, draw: engineering_workshop },
	{ id: "ammo_workshop", w: 64, h: 64, levels: 3, idleFrames: 4, idleFps: 6, draw: ammo_workshop },
	{ id: "hospital", w: 96, h: 72, levels: 1, idleFrames: 1, idleFps: 1, draw: hospital },
	{ id: "research_desk", w: 48, h: 48, levels: 1, idleFrames: 1, idleFps: 1, draw: research_desk },
];

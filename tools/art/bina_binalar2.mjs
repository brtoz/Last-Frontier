// A2 (Aşama 9) bina çizimleri: Kışla, Odun Atölyesi, Metal Atölyesi, İlaç Deposu, Tamir İstasyonu,
// Jeneratör, Karargâh. V2'nin araç zinciriyle aynı düzen (bina_binalar.mjs): her bina için seviye
// görüntüsü ve isteğe bağlı döngülü idle kareleri. Koordinatlar: sol üst (0,0); son satır zemin.
// Işık katmanı (X2): lamba sarısı pikseller ("y", "Y") bina_isik.mjs ile ayrıca çıkarılır.
import { Img, planksV, planksH, stones, corrugated, corrugatedH, windowLit, door, gable } from "./lib/piksel.mjs";

// bacadan yükselen gri puflar (4 kare döngü)
function smoke(img, x, y, phase) {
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

// kum torbası sırası
function sandbags(img, x0, x1, y, rows = 2) {
	for (let row = 0; row < rows; row++)
		for (let x = x0 + row * 3; x + 6 <= x1 - row * 3; x += 6) {
			const yy = y - row * 5;
			img.rect(x, yy, 6, 5, "T");
			img.hline(x + 1, x + 4, yy + 4, "t");
			img.vline(x + 5, yy, yy + 4, "t");
			img.set(x + 1, yy + 1, "p");
		}
}

// ---------------- Kışla 80x56 ----------------
function barracks(level, R) {
	const img = new Img(80, 56);
	const r2 = R.fork(level * 17);
	// gövde: taş taban, ahşap duvar
	stones(img, r2, 4, 44, 72, 12);
	planksH(img, r2, 4, 24, 72, 20, { board: 4 });
	img.hline(4, 75, 44, "3");
	// alçak beşik çatı (iki kanat)
	for (let x = 0; x < 80; x++) {
		const top = 14 + Math.round(Math.abs(x - 40) / 6);
		const band = level >= 2 ? ["N", "M", "M", "m", "a"] : ["e", "d", "c", "c", "a"];
		for (let j = 0; j < band.length; j++) img.set(x, top + j, band[j]);
		for (let j = top + band.length; j < 24; j++) img.set(x, j, "b");
		if (level >= 2 && r2.chance(0.1)) img.set(x, top + r2.int(1, 3), r2.pick(["R", "r"]));
	}
	// kapı ve basamak
	img.rect(33, 30, 14, 26, "a");
	door(img, r2, 34, 31, 6, 25, { brace: false });
	door(img, r2, 40, 31, 6, 25, { brace: false });
	img.hline(32, 47, 55, "2");
	// kapı üstü sancak/amblem: çapraz tüfekler
	img.rect(34, 24, 12, 5, "u");
	img.hline(34, 45, 24, "U");
	img.line(35, 28, 44, 25, "w");
	img.line(35, 25, 44, 28, "w");
	// pencereler
	windowLit(img, 10, 30, 8, 8);
	windowLit(img, 62, 30, 8, 8);
	img.rect(20, 32, 8, 6, "n");
	for (let j = 0; j < 2; j++) img.line(19, 33 + j * 3, 28, 32 + j * 3, "c");
	// sancak direği
	img.vline(74, 2, 22, "M");
	img.rect(75, 3, 4, 3, "x");
	img.hline(75, 78, 3, "X");
	if (level >= 2) {
		// kum torbası siperi ve nöbet lambası
		sandbags(img, 2, 32, 51);
		sandbags(img, 48, 78, 51);
		img.rect(51, 28, 3, 2, "y");
		img.set(51, 28, "Y");
		img.hline(50, 54, 27, "m");
		// metal kaplı kapı bantları
		for (const y of [36, 48]) img.hline(34, 45, y, "M");
	} else {
		// silah askısı
		for (const x of [52, 55, 58]) {
			img.vline(x, 41, 50, "m");
			img.set(x, 40, "M");
		}
		img.hline(51, 59, 49, "b");
	}
	img.shade(72, 24, 4, 32, -1);
	return img;
}

// ---------------- Odun Atölyesi 64x48 ----------------
function wood_workshop(level, R, phase) {
	const img = new Img(64, 48);
	const r2 = R.fork(level * 19);
	// açık sundurma: direkler ve tek eğimli çatı
	planksV(img, r2, 4, 20, 30, 28);
	for (const x of [36, 60]) img.rect(x, 18, 2, 30, x > 50 ? "b" : "c");
	for (let x = 0; x < 64; x++) {
		const top = 10 + Math.round((x * 6) / 64);
		const band = level >= 3 ? ["N", "M", "m", "a"] : ["e", "d", "c", "a"];
		band.forEach((c, j) => img.set(x, top + j, c));
	}
	// içeride testere tezgâhı
	img.rect(38, 34, 20, 3, "d");
	img.hline(38, 57, 34, "e");
	img.vline(40, 37, 47, "b");
	img.vline(55, 37, 47, "b");
	// dairesel testere (kare kare döner)
	img.disc(47, 32, 3.6, "M");
	img.disc(47, 32, 1.2, "m");
	const teeth = [[0, -4], [3, -3], [4, 0], [3, 3], [0, 4], [-3, 3], [-4, 0], [-3, -3]];
	teeth.forEach(([dx, dy], i) => {
		if ((i + phase) % 2 === 0) img.set(47 + dx, 32 + dy, "N");
	});
	// talaş
	for (let i = 0; i < 5; i++) img.set(50 + ((i * 3 + phase) % 7), 37 + (i % 3), i % 2 ? "e" : "d");
	// tomruk yığını
	for (const [x, y] of [[6, 41], [14, 41], [22, 41], [10, 35], [18, 35]]) {
		img.disc(x + 3, y + 3, 3.4, "c");
		img.disc(x + 3, y + 3, 2.1, "e");
		img.set(x + 3, y + 3, "d");
	}
	// lamba
	img.vline(47, 14, 17, "a");
	img.rect(46, 18, 3, 2, "y");
	img.set(46, 18, "Y");
	if (level >= 2) {
		// ikinci tezgâh ve balta
		img.rect(26, 26, 7, 2, "d");
		img.line(28, 22, 31, 26, "b");
		img.rect(27, 21, 3, 2, "M");
		// pencere
		windowLit(img, 10, 23, 7, 7);
	}
	if (level >= 3) {
		corrugated(img, r2, 4, 20, 30, 6, { rust: 0.3, rivets: false });
		img.rect(58, 40, 5, 8, "u");
		img.vline(58, 40, 47, "U");
	}
	img.shade(30, 20, 4, 28, -1);
	return img;
}

// ---------------- Metal Atölyesi 64x56 ----------------
function metal_workshop(level, R, phase) {
	const img = new Img(64, 56);
	const r2 = R.fork(level * 23);
	corrugated(img, r2, 4, 22, 56, 34, { rust: 0.35 });
	// çatı
	corrugatedH(img, r2, 2, 17, 60, 5, { rust: 0.3 });
	img.hline(2, 61, 22, "a");
	// baca
	img.rect(48, 6, 5, 11, "m");
	img.vline(48, 6, 16, "M");
	img.hline(47, 53, 6, "N");
	smoke(img, 50, 4, phase);
	// ocak (eritme) açıklığı
	img.rect(9, 34, 16, 18, "1");
	img.rect(10, 37, 14, 15, "n");
	const fr = R.fork(phase * 37 + 3);
	for (let x = 11; x <= 22; x++) {
		const h = fr.int(2, 6);
		for (let j = 0; j < h; j++) img.set(x, 51 - j, j < 2 ? "Y" : j < h - 1 ? "f" : "F");
	}
	// örs
	img.rect(32, 46, 10, 3, "m");
	img.rect(34, 49, 6, 7, "m");
	img.hline(31, 42, 46, "M");
	// kapı
	img.rect(44, 36, 12, 20, "a");
	img.rect(45, 37, 10, 19, "m");
	for (let y = 39; y < 56; y += 3) img.hline(45, 54, y, "M");
	// hurda yığını
	for (const [x, y, c] of [[28, 53, "R"], [30, 51, "M"], [33, 53, "r"], [26, 54, "m"]]) img.rect(x, y, 4, 3, c);
	// tabela: dişli
	img.disc(32, 30, 3.2, "M");
	img.disc(32, 30, 1.2, "m");
	if (level >= 2) {
		windowLit(img, 28, 25, 7, 6);
		// ikinci ocak borusu
		img.rect(12, 9, 3, 8, "m");
		img.hline(11, 15, 9, "N");
	}
	if (level >= 3) {
		stones(img, r2, 4, 50, 22, 6);
		img.rect(57, 30, 3, 2, "y");
		img.set(57, 30, "Y");
	}
	img.shade(56, 22, 4, 34, -1);
	return img;
}

// ---------------- İlaç Deposu 48x48 ----------------
function medicine_depot(level, R) {
	const img = new Img(48, 48);
	const r2 = R.fork(level * 29);
	// beyaz boyalı tahta kulübe
	planksV(img, r2, 4, 18, 40, 30, { shades: ["P", "4", "P", "p"] });
	gable(img, r2, 24, 4, 18, 23, { mat: level >= 2 ? "metal" : "wood" });
	// kırmızı haç
	img.rect(19, 21, 10, 10, "p");
	img.frame(19, 21, 10, 10, "P");
	img.rect(22, 22, 4, 8, "x");
	img.rect(20, 24, 8, 4, "x");
	img.hline(22, 25, 29, "X");
	// kapı
	img.rect(18, 33, 12, 15, "a");
	door(img, r2, 19, 34, 10, 14, { brace: false, shades: ["c", "d"] });
	// pencere
	windowLit(img, 7, 24, 7, 7);
	windowLit(img, 34, 24, 7, 7);
	// ilaç sandıkları
	img.rect(34, 41, 9, 7, "p");
	img.frame(34, 41, 9, 7, "P");
	img.rect(37, 43, 3, 3, "x");
	if (level >= 2) {
		// soğutucu kutu ve ikinci sandık yığını
		img.rect(5, 37, 10, 11, "M");
		img.frame(5, 37, 10, 11, "m");
		img.hline(6, 13, 40, "N");
		img.rect(7, 42, 2, 3, "u");
		img.rect(35, 35, 7, 6, "p");
		img.frame(35, 35, 7, 6, "P");
		img.set(38, 37, "x");
	}
	img.shade(40, 18, 4, 30, -1);
	return img;
}

// ---------------- Tamir İstasyonu 64x48 ----------------
function repair_station(level, R, phase) {
	const img = new Img(64, 48);
	const r2 = R.fork(level * 31);
	// tezgâhlı sundurma + alet dolabı
	planksV(img, r2, 4, 20, 24, 28);
	for (let x = 0; x < 64; x++) {
		const top = 12 + Math.round(((63 - x) * 5) / 64);
		const band = ["M", "M", "m", "a"];
		band.forEach((c, j) => img.set(x, top + j, c));
	}
	for (const x of [30, 60]) img.rect(x, 16, 2, 32, x > 50 ? "b" : "c");
	// alet duvarı
	img.rect(6, 23, 20, 12, "b");
	for (const [x, h] of [[8, 6], [11, 5], [14, 7], [18, 4], [22, 6]]) {
		img.vline(x, 25, 25 + h, "M");
		img.set(x, 25, "N");
	}
	// iş tezgâhı ve mengene
	img.rect(32, 36, 26, 3, "d");
	img.hline(32, 57, 36, "e");
	img.vline(34, 39, 47, "b");
	img.vline(55, 39, 47, "b");
	img.rect(36, 32, 5, 4, "m");
	img.hline(35, 41, 32, "M");
	// kaynak kıvılcımı (2 kare)
	if (phase % 2 === 0) {
		img.set(47, 33, "Y");
		img.set(46, 32, "y");
		img.set(49, 31, "y");
	} else {
		img.set(48, 34, "Y");
		img.set(50, 33, "y");
		img.set(45, 31, "y");
	}
	img.rect(44, 34, 6, 2, "M");
	// anahtar tabelası
	img.rect(36, 22, 14, 7, "e");
	img.frame(36, 22, 14, 7, "c");
	img.line(39, 27, 46, 24, "m");
	img.disc(46, 24, 1.4, "m");
	img.set(46, 24, "e");
	// kalas ve sac levhalar
	img.rect(6, 41, 16, 3, "c");
	img.rect(8, 38, 12, 3, "d");
	img.rect(24, 40, 5, 8, "M");
	img.vline(24, 40, 47, "N");
	if (level >= 2) {
		// vinç kolu ve kanca
		img.vline(52, 4, 15, "m");
		img.hline(40, 58, 4, "m");
		img.vline(42, 5, 10, "a");
		img.rect(41, 10, 3, 2, "M");
		img.rect(10, 36, 2, 2, "y");
		img.set(10, 36, "Y");
	}
	img.shade(26, 20, 2, 28, -1);
	return img;
}

// ---------------- Jeneratör 48x40 ----------------
function generator(level, R, phase) {
	const img = new Img(48, 40);
	const r2 = R.fork(level * 37);
	// beton kaide
	stones(img, r2, 2, 34, 44, 6, { shades: ["2", "3", "2", "1"] });
	// motor gövdesi
	img.rect(6, 18, 30, 16, "u");
	img.frame(6, 18, 30, 16, "a");
	img.hline(7, 34, 19, "U");
	for (let x = 9; x < 33; x += 3) img.vline(x, 22, 30, "m");
	img.rect(22, 21, 11, 6, "m");
	img.rect(23, 22, 9, 4, "n");
	// gösterge: yeşil yok; çalışırken sarı yanıp söner
	img.rect(24, 23, 2, 2, phase % 2 ? "Y" : "y");
	img.rect(28, 23, 2, 2, "x");
	// yakıt tankı
	img.rect(36, 22, 9, 12, "R");
	img.frame(36, 22, 9, 12, "r");
	img.hline(37, 43, 23, "o");
	img.rect(39, 19, 3, 3, "m");
	// egzoz borusu ve duman
	img.rect(10, 9, 3, 9, "m");
	img.vline(10, 9, 17, "M");
	img.hline(9, 13, 9, "N");
	smoke(img, 11, 7, phase * 2);
	// projektör direği
	img.vline(41, 4, 18, "M");
	img.rect(38, 2, 7, 4, "m");
	img.rect(39, 3, 5, 2, "Y");
	img.set(38, 3, "y");
	// kablo
	img.line(36, 28, 30, 36, "a");
	img.line(30, 36, 4, 36, "a");
	if (level >= 2) {
		// ikinci projektör ve koruma kafesi
		img.vline(3, 8, 33, "M");
		img.rect(1, 6, 6, 4, "m");
		img.rect(2, 7, 4, 2, "Y");
		for (let x = 6; x <= 36; x += 5) img.vline(x, 14, 17, "M");
		img.hline(6, 36, 14, "M");
	}
	img.shade(32, 18, 4, 16, -1);
	return img;
}

// ---------------- Karargâh 96x72 ----------------
function headquarters(level, R) {
	const img = new Img(96, 72);
	const r2 = R.fork(level * 41);
	// zemin kat taş, (seviye 2+) üst kat tahta
	const top = level >= 2 ? 20 : 34;
	stones(img, r2, 6, 44, 84, 28);
	img.hline(6, 89, 44, "3");
	if (level >= 2) {
		planksH(img, r2, 8, top, 80, 24, { board: 4 });
		img.hline(6, 89, 43, "1");
		windowLit(img, 16, 28, 8, 8);
		windowLit(img, 72, 28, 8, 8);
		windowLit(img, 44, 26, 8, 8);
	} else {
		planksH(img, r2, 8, top, 80, 10, { board: 3 });
	}
	// çatı: düz, korkuluklu; seviye 3'te metal ve gözetleme kulübesi
	const roof = top - 4;
	img.rect(4, roof, 88, 4, level >= 3 ? "m" : "b");
	img.hline(4, 91, roof, level >= 3 ? "N" : "d");
	img.hline(4, 91, roof + 3, "a");
	for (let x = 6; x < 92; x += 6) img.vline(x, roof - 3, roof - 1, level >= 3 ? "M" : "c");
	img.hline(4, 91, roof - 3, level >= 3 ? "M" : "c");
	// giriş: geniş kapı, sundurma ve harita masası tabelası
	img.rect(38, 50, 20, 22, "a");
	door(img, r2, 39, 51, 9, 21, { brace: false });
	door(img, r2, 48, 51, 9, 21, { brace: false });
	for (let x = 34; x <= 61; x++) img.vline(x, 46, 48, Math.floor((x - 34) / 4) % 2 ? "o" : "O");
	img.hline(34, 61, 49, "r");
	// zemin kat pencereleri
	windowLit(img, 14, 54, 9, 8);
	windowLit(img, 73, 54, 9, 8);
	// telsiz anteni
	img.vline(80, roof - 18, roof - 1, "M");
	img.line(80, roof - 18, 86, roof - 8, "m");
	img.set(80, roof - 18, "x");
	// bayrak
	img.vline(14, roof - 16, roof - 1, "b");
	img.rect(15, roof - 15, 8, 5, "u");
	img.hline(15, 22, roof - 15, "U");
	img.rect(17, roof - 14, 3, 3, "w");
	// kum torbaları
	sandbags(img, 4, 34, 67);
	if (level >= 3) {
		// gözetleme kulübesi ve projektör
		img.rect(40, roof - 14, 16, 11, "b");
		corrugated(img, r2, 40, roof - 14, 16, 4, { rust: 0.3, rivets: false });
		img.rect(43, roof - 9, 10, 5, "y");
		img.set(43, roof - 9, "Y");
		img.vline(48, roof - 9, roof - 5, "b");
		sandbags(img, 62, 92, 67);
		corrugated(img, r2, 8, 44, 12, 8, { rust: 0.4, rivets: true });
	}
	img.shade(86, roof, 4, 72 - roof, -1);
	return img;
}

// id, boyut, seviye sayısı, idle kare/fps
export const BUILDINGS2 = [
	{ id: "barracks", w: 80, h: 56, levels: 2, idleFrames: 1, idleFps: 1, draw: barracks },
	{ id: "wood_workshop", w: 64, h: 48, levels: 3, idleFrames: 2, idleFps: 6, draw: wood_workshop },
	{ id: "metal_workshop", w: 64, h: 56, levels: 3, idleFrames: 4, idleFps: 6, draw: metal_workshop },
	{ id: "medicine_depot", w: 48, h: 48, levels: 2, idleFrames: 1, idleFps: 1, draw: medicine_depot },
	{ id: "repair_station", w: 64, h: 48, levels: 2, idleFrames: 2, idleFps: 4, draw: repair_station },
	{ id: "generator", w: 48, h: 40, levels: 2, idleFrames: 2, idleFps: 4, draw: generator },
	{ id: "headquarters", w: 96, h: 72, levels: 3, idleFrames: 1, idleFps: 1, draw: headquarters },
];

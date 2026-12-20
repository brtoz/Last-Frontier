// V2 nesne çizimleri (environment/<id>): toplanabilirler, depo, engeller, araç, belge, hikâye noktası.
// Toplanabilir ve belgede 1 px kontur (Art Bible 4); çevre nesnelerinde kontur yok.
import { Img, planksH, stones, corrugated, windowLit } from "./lib/piksel.mjs";

// parıltı karesi: lamba sarısı 1 px vurgu + küçük yıldız (etkileşim vurgusu, Art Bible 3.3)
function glint(img) {
	const out = img.clone();
	const { x0, y0 } = out.bbox();
	// sol üst kontura en yakın dolu iç piksel
	for (let y = y0; y < out.h; y++) {
		let done = false;
		for (let x = x0; x < out.w; x++) {
			const c = out.get(x, y);
			if (c !== "." && c !== "k") {
				out.set(x, y, "Y");
				if (out.get(x + 1, y) !== "." && out.get(x + 1, y) !== "k") out.set(x + 1, y, "y");
				done = true;
				break;
			}
		}
		if (done) break;
	}
	// yıldız: sağ üst köşede boş yerde
	const sx = out.w - 3, sy = 2;
	for (const [dx, dy] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) if (out.get(sx + dx, sy + dy) === ".") out.set(sx + dx, sy + dy, dx === 0 && dy === 0 ? "Y" : "y");
	return out;
}

function pickup(drawInner) {
	return (R) => {
		const img = new Img(16, 16);
		drawInner(img, R);
		img.outline("k");
		return [{ name: "idle", fps: 3, loop: true, frames: [img, glint(img)] }];
	};
}

// ---------------- toplanabilirler 16x16 ----------------
const wood = pickup((img) => {
	const log = (x0, x1, y) => {
		img.rect(x0, y, x1 - x0 + 1, 3, "c");
		img.hline(x0, x1, y, "d");
		img.hline(x0, x1, y + 2, "b");
		img.set(x0 + 3, y + 1, "b");
		// kesik uç
		img.rect(x1 - 1, y, 2, 3, "e");
		img.set(x1, y + 1, "d");
	};
	log(1, 13, 12);
	log(2, 12, 9);
	log(4, 10, 6);
	img.set(13, 12, "d");
});

const metal = pickup((img, R) => {
	img.rect(1, 11, 14, 4, "M");
	img.hline(1, 14, 11, "N");
	img.hline(1, 14, 14, "m");
	for (const x of [3, 7, 12]) img.set(x, 12, "k");
	img.set(9, 13, "R");
	img.set(10, 13, "r");
	// dişli
	img.disc(6, 7.5, 3.3, "M");
	for (const [x, y] of [[6, 3], [2, 7], [9, 7], [3, 4], [9, 4]]) img.set(x, y, "M");
	img.disc(6, 7.5, 1.2, "m");
	img.set(4, 5, "N");
	// boru
	img.rect(11, 5, 2, 6, "m");
	img.vline(11, 5, 10, "N");
	img.hline(10, 13, 5, "M");
});

const food = pickup((img) => {
	// çuval
	img.poly([[1, 15], [2, 7], [4, 5], [7, 5], [9, 7], [10, 15]], "T");
	img.vline(2, 8, 14, "T");
	img.vline(9, 8, 14, "t");
	img.hline(4, 7, 5, "t");
	img.rect(4, 4, 4, 1, "t");
	img.set(5, 3, "T");
	img.set(6, 3, "T");
	img.set(5, 10, "t");
	img.set(7, 12, "t");
	img.clear(0, 15, 16, 1);
	// konserve
	img.rect(9, 8, 5, 7, "M");
	img.vline(9, 8, 14, "N");
	img.vline(13, 8, 14, "m");
	img.rect(9, 10, 5, 3, "o");
	img.hline(9, 13, 10, "O");
	img.hline(9, 13, 8, "N");
});

const ammo = pickup((img) => {
	// mühimmat kutusu
	img.rect(1, 9, 12, 6, "m");
	img.hline(1, 12, 9, "M");
	img.vline(1, 9, 14, "M");
	img.rect(4, 11, 6, 2, "w");
	img.hline(4, 9, 11, "W");
	img.hline(5, 8, 8, "m");
	// mermiler
	for (const x of [3, 6, 9]) {
		img.rect(x, 4, 2, 5, "w");
		img.set(x, 4, "W");
		img.set(x + 1, 4, "W");
		img.set(x, 3, "R");
		img.set(x + 1, 3, "R");
	}
	img.rect(13, 12, 1, 3, "m");
});

const medicine = pickup((img) => {
	img.rect(1, 7, 14, 8, "p");
	img.hline(1, 14, 7, "p");
	img.vline(14, 7, 14, "P");
	img.hline(1, 14, 14, "P");
	img.rect(6, 8, 4, 6, "x");
	img.rect(4, 10, 8, 2, "x");
	img.hline(6, 9, 13, "X");
	// kulp
	img.hline(5, 10, 4, "P");
	img.vline(5, 4, 6, "P");
	img.vline(10, 4, 6, "P");
});

const fuel = pickup((img) => {
	// bidon
	img.rect(2, 5, 11, 10, "R");
	img.vline(2, 5, 14, "O");
	img.vline(12, 5, 14, "r");
	img.line(4, 7, 10, 13, "r");
	img.line(10, 7, 4, 13, "r");
	// kulp ve kapak
	img.rect(4, 3, 5, 2, "r");
	img.rect(5, 3, 3, 1, ".");
	img.rect(10, 2, 2, 3, "m");
	img.set(10, 2, "M");
});

// ---------------- Terk edilmiş depo 32x32 ----------------
function supplyCache(R) {
	const box = () => {
		const img = new Img(32, 32);
		planksH(img, R.fork(1), 1, 15, 30, 17, { board: 4, shades: ["c", "d", "c"] });
		img.frame(1, 15, 30, 17, "a");
		for (const x of [5, 26]) {
			img.vline(x, 15, 31, "M");
			img.vline(x + 1, 15, 31, "m");
		}
		img.shade(27, 15, 3, 16, -1);
		return img;
	};
	const closed = box();
	closed.rect(0, 11, 32, 4, "d");
	closed.hline(0, 31, 11, "e");
	closed.hline(0, 31, 14, "a");
	// kilit ve lamba vurgusu
	closed.rect(14, 15, 4, 4, "w");
	closed.set(15, 16, "k");
	closed.hline(14, 17, 15, "Y");
	closed.set(16, 9, "y");
	closed.set(16, 8, "Y");
	closed.set(15, 9, "y");
	closed.set(17, 9, "y");
	const open = box();
	// iç karanlık ve devrilmiş kapak
	open.rect(2, 15, 28, 2, "n");
	open.hline(1, 30, 14, "a");
	open.poly([[0, 14], [3, 14], [7, 2], [4, 1]], "d");
	open.line(0, 14, 4, 1, "e");
	open.line(3, 14, 7, 2, "b");
	open.set(14, 17, "w");
	open.set(15, 17, "w");
	return [
		{ name: "idle", fps: 1, loop: true, frames: [closed] },
		{ name: "open", fps: 1, loop: true, frames: [open] },
	];
}

// ---------------- Enkaz 48x40 ----------------
function debris(R) {
	const img = new Img(48, 40);
	// arkada çapraz kirişler
	img.line(6, 36, 40, 10, "b");
	img.line(7, 36, 41, 10, "c");
	img.line(8, 36, 42, 11, "a");
	img.line(30, 38, 14, 16, "c");
	img.line(31, 38, 15, 16, "d");
	// moloz tümseği
	img.poly([[1, 40], [6, 30], [14, 24], [22, 20], [30, 22], [38, 28], [44, 34], [47, 40]], "1");
	for (let i = 0; i < 70; i++) {
		const x = R.int(2, 45), y = R.int(20, 38);
		if (img.get(x, y) === ".") continue;
		const w = R.int(3, 6), h = R.int(2, 4);
		const c = R.pick(["2", "3", "2", "1"]);
		for (let j = 0; j < h; j++) for (let k = 0; k < w; k++) img.setOn(x + k, y + j, c);
		img.setOn(x, y, "4");
		img.setOn(x + w - 1, y + h - 1, "q");
	}
	// tahtalar ve sac
	img.rect(8, 28, 14, 3, "c");
	img.hline(8, 21, 28, "d");
	img.hline(8, 21, 30, "b");
	img.set(12, 29, "M");
	img.line(26, 31, 38, 25, "d");
	img.line(26, 32, 38, 26, "b");
	corrugated(img, R, 30, 32, 10, 5, { rust: 0.4, rivets: false });
	// tuğla parçası
	stones(img, R, 16, 33, 9, 7, { course: 3 });
	img.shade(40, 20, 8, 20, -1);
	return [{ name: "idle", fps: 1, loop: true, frames: [img] }];
}

// ---------------- Barikat 64x56 ----------------
function barricade(R) {
	const img = new Img(64, 56);
	// direkler ve dikenli tel
	for (const x of [5, 57]) {
		img.rect(x, 4, 2, 52, x > 30 ? "b" : "c");
		img.set(x, 4, "d");
	}
	for (let row = 0; row < 2; row++)
		for (let x = 5; x <= 58; x++) {
			const yy = 7 + row * 5 + ((x >> 1) % 2);
			img.set(x, yy, "m");
			if (x % 4 === 0) { img.set(x, yy - 1, "N"); img.set(x, yy + 1, "M"); }
		}
	// çapraz kalaslar
	img.line(8, 52, 40, 16, "c");
	img.line(9, 52, 41, 16, "d");
	img.line(56, 52, 24, 18, "b");
	img.line(55, 52, 23, 18, "c");
	// araba kapısı parçası
	img.rect(30, 26, 18, 14, "u");
	img.hline(30, 47, 26, "U");
	img.rect(33, 28, 9, 5, "n");
	img.set(34, 28, "U");
	for (let i = 0; i < 10; i++) img.set(R.int(30, 47), R.int(33, 39), R.pick(["R", "r"]));
	img.vline(47, 26, 39, "m");
	// kum torbaları
	const bag = (x, y) => {
		img.rect(x, y, 9, 5, "T");
		img.hline(x + 1, x + 7, y, "T");
		img.set(x, y, ".");
		img.set(x + 8, y, ".");
		img.hline(x + 1, x + 7, y + 4, "t");
		img.vline(x + 8, y + 1, y + 4, "t");
		img.set(x + 2, y + 1, "p");
		img.set(x + 4, y + 2, "t");
	};
	for (let x = 0; x < 64; x += 9) bag(Math.min(x, 55), 51);
	for (let x = 4; x < 58; x += 9) bag(x, 46);
	for (let x = 9; x < 52; x += 9) bag(x, 41);
	// uyarı tabelası
	img.rect(12, 30, 10, 7, "w");
	img.frame(12, 30, 10, 7, "W");
	img.line(14, 35, 19, 31, "k");
	img.line(14, 31, 19, 35, "k");
	return [{ name: "idle", fps: 1, loop: true, frames: [img] }];
}

// ---------------- Yıkık köprü 80x32 ----------------
function brokenBridge(R) {
	const img = new Img(80, 32);
	const deck = (x0, x1, flip) => {
		img.rect(x0, 24, x1 - x0 + 1, 4, "d");
		img.hline(x0, x1, 24, "e");
		img.hline(x0, x1, 27, "b");
		for (let x = x0 + 2; x <= x1; x += 4) img.vline(x, 25, 26, "c");
		// kazıklar
		for (const x of [x0 + 2, x0 + 12]) img.rect(flip ? 79 - (x - x0) - (79 - x1) - 1 : x, 28, 3, 4, "b");
		// korkuluk
		for (let x = x0 + 1; x <= x1 - 2; x += 10) img.rect(x, 12, 2, 12, "c");
		img.hline(x0, x1 - 2, 12, "d");
		img.hline(x0, x1 - 2, 13, "b");
		img.hline(x0, x1 - 2, 18, "c");
	};
	deck(0, 27, false);
	deck(52, 79, true);
	// kırık uçlar
	img.clear(24, 24, 4, 1);
	img.clear(26, 25, 2, 1);
	img.clear(52, 24, 3, 1);
	img.clear(52, 25, 1, 2);
	// sarkan tahtalar
	img.line(27, 25, 33, 31, "d");
	img.line(28, 25, 34, 31, "c");
	img.line(52, 26, 48, 30, "c");
	img.line(53, 26, 49, 30, "b");
	// kopuk korkuluk ve ip
	img.clear(24, 12, 4, 2);
	img.line(51, 13, 47, 21, "T");
	img.line(25, 18, 29, 23, "T");
	// sağ kazık düzeltmesi: tabanda iki kazık
	for (const x of [55, 70]) img.rect(x, 28, 3, 4, "b");
	for (const x of [2, 13]) img.rect(x, 28, 3, 4, "b");
	return [{ name: "idle", fps: 1, loop: true, frames: [img] }];
}

// ---------------- Kontrol noktası kapısı 64x64 ----------------
function checkpointGate(R) {
	const img = new Img(64, 64);
	// çit (arkada)
	for (let y = 14; y < 64; y++) for (let x = 40; x < 64; x++) if ((x + y) % 4 === 0 || (x - y + 64) % 4 === 0) img.set(x, y, "m");
	for (const x of [40, 52, 63]) img.vline(x, 10, 63, "M");
	for (let x = 40; x < 64; x++) {
		img.set(x, 11 + ((x >> 1) % 2), "m");
		if (x % 3 === 0) img.set(x, 10, "N");
	}
	// kulübe
	stones(img, R, 2, 20, 20, 44, { course: 5, shades: ["3", "2", "3"] });
	img.rect(0, 15, 24, 5, "m");
	img.hline(0, 23, 15, "M");
	img.hline(0, 23, 19, "k");
	windowLit(img, 6, 26, 12, 8);
	img.rect(8, 42, 8, 22, "u");
	img.vline(8, 42, 63, "U");
	img.set(14, 52, "w");
	img.shade(19, 20, 3, 44, -1);
	// bariyer direği ve kolu
	img.rect(24, 30, 4, 34, "m");
	img.vline(24, 30, 63, "M");
	img.rect(23, 28, 6, 3, "m");
	for (let x = 28; x < 62; x++) {
		const c = Math.floor((x - 28) / 5) % 2 ? "x" : "p";
		img.vline(x, 30, 33, c);
	}
	img.hline(28, 61, 34, "q");
	// kum torbaları
	for (let x = 29; x < 60; x += 8) {
		img.rect(x, 59, 8, 5, "T");
		img.hline(x + 1, x + 6, 63, "t");
		img.vline(x + 7, 59, 63, "t");
	}
	for (let x = 33; x < 56; x += 8) {
		img.rect(x, 54, 8, 5, "T");
		img.hline(x + 1, x + 6, 58, "t");
		img.vline(x + 7, 54, 58, "t");
	}
	return [{ name: "idle", fps: 1, loop: true, frames: [img] }];
}

// ---------------- Kilitli kapı 48x72 ----------------
function lockedDoor(R) {
	const img = new Img(48, 72);
	stones(img, R, 4, 2, 40, 70, { course: 6, shades: ["2", "3", "2"] });
	img.rect(2, 2, 44, 6, "3");
	img.hline(2, 45, 2, "4");
	img.hline(2, 45, 7, "1");
	// kapı
	img.rect(10, 8, 28, 64, "m");
	for (const [y, h] of [[10, 24], [38, 32]]) {
		img.rect(12, y, 24, h, "M");
		img.hline(12, 35, y, "N");
		img.vline(12, y, y + h - 1, "N");
		img.vline(35, y, y + h - 1, "m");
		img.hline(12, 35, y + h - 1, "m");
		for (let x = 14; x < 35; x += 5) { img.set(x, y + 2, "k"); img.set(x, y + h - 3, "k"); }
	}
	for (let i = 0; i < 18; i++) img.setOn(R.int(12, 35), R.int(10, 70), R.pick(["R", "r"]));
	// uyarı levhası
	img.rect(16, 14, 16, 6, "w");
	for (let x = 16; x < 32; x++) if ((x >> 1) % 2) img.vline(x, 14, 19, "k");
	// sürgü ve asma kilit
	img.rect(6, 36, 36, 3, "m");
	img.hline(6, 41, 36, "N");
	img.rect(28, 41, 5, 4, "w");
	img.hline(28, 32, 41, "Y");
	img.rect(29, 38, 3, 3, ".");
	img.set(29, 39, "N");
	img.set(31, 39, "N");
	img.set(30, 38, "N");
	img.set(30, 43, "k");
	img.shade(41, 2, 3, 70, -1);
	return [{ name: "idle", fps: 1, loop: true, frames: [img] }];
}

// ---------------- Araç 64x28 ----------------
function truck(R, repaired) {
	const img = new Img(64, 28);
	const body = repaired ? "U" : "u";
	// kasa, kabin, kaput
	img.rect(2, 12, 28, 10, body);
	img.hline(2, 29, 12, repaired ? "N" : "U");
	img.rect(30, 4, 20, 18, body);
	img.hline(31, 49, 4, repaired ? "N" : "U");
	img.rect(50, 11, 12, 11, body);
	img.hline(50, 61, 11, repaired ? "N" : "U");
	img.rect(2, 20, 60, 2, "m");
	// cam
	img.poly([[33, 6], [47, 6], [49, 12], [33, 12]], "n");
	if (repaired) {
		img.line(35, 7, 38, 7, "U");
		img.set(35, 8, "U");
	} else {
		img.line(36, 6, 40, 12, "q");
		img.line(42, 6, 39, 10, "q");
	}
	img.vline(41, 6, 21, "m"); // kapı çizgisi
	img.set(44, 14, "M");
	if (repaired) {
		// turuncu şerit, yama, far
		img.hline(2, 61, 16, "O");
		img.hline(2, 61, 17, "o");
		corrugated(img, R, 14, 13, 8, 3, { rust: 0.1, rivets: false });
		img.rect(60, 13, 2, 2, "Y");
		img.set(61, 13, "y");
		img.rect(61, 19, 3, 2, "M");
		// tekerlekler
		for (const cx of [12, 53]) {
			img.disc(cx, 23.5, 4.3, "k");
			img.disc(cx, 23.5, 2.9, "q");
			img.disc(cx, 23.5, 1.4, "M");
			img.set(cx - 1, 22, "N");
		}
	} else {
		for (let i = 0; i < 40; i++) {
			const x = R.int(2, 61), y = R.int(5, 21);
			img.setOn(x, y, R.pick(["R", "r", "R"]));
		}
		img.rect(52, 13, 6, 3, "r");
		img.rect(60, 13, 2, 2, "n");
		// tuğla takozlar (arka tekerlek yok)
		stones(img, R, 7, 22, 10, 6, { course: 3 });
		// patlak ön tekerlek
		img.rect(48, 22, 10, 6, "k");
		img.rect(49, 22, 8, 1, "q");
		img.rect(51, 23, 4, 3, "q");
		img.rect(52, 24, 2, 1, "m");
		// kopuk kapak
		img.clear(56, 11, 6, 2);
	}
	img.shade(58, 4, 6, 18, -1);
	return img;
}

function vehicleSign() {
	const img = new Img(16, 32);
	img.rect(7, 10, 2, 22, "c");
	img.vline(8, 10, 31, "b");
	img.rect(1, 3, 14, 9, "e");
	img.frame(1, 3, 14, 9, "c");
	img.hline(1, 14, 3, "y"); // etkileşim vurgusu
	// kamyon simgesi ve ok
	img.rect(3, 6, 5, 3, "b");
	img.rect(8, 7, 2, 2, "b");
	img.set(4, 9, "a");
	img.set(8, 9, "a");
	img.hline(10, 12, 5, "X");
	img.set(12, 4, "X");
	img.set(12, 6, "X");
	img.set(13, 5, "X");
	return img;
}

function documentPickup(R) {
	const img = new Img(16, 16);
	img.rect(2, 7, 12, 8, "e");
	img.hline(2, 13, 7, "d");
	img.rect(3, 5, 9, 9, "p");
	img.rect(5, 4, 8, 9, "P");
	img.rect(4, 5, 8, 9, "p");
	for (const y of [7, 9, 11]) img.hline(5, 10, y, "3");
	img.rect(2, 10, 12, 5, "e");
	img.hline(2, 13, 10, "d");
	img.rect(7, 3, 2, 3, "M");
	img.outline("k");
	return [{ name: "idle", fps: 3, loop: true, frames: [img, glint(img)] }];
}

function storyPoint() {
	const img = new Img(16, 32);
	img.rect(7, 8, 2, 24, "c");
	img.vline(8, 8, 31, "b");
	img.poly([[6, 8], [7.5, 5], [10, 8]], "c");
	// çivilenmiş not
	img.rect(2, 10, 12, 10, "p");
	img.vline(13, 10, 19, "P");
	img.hline(2, 13, 19, "P");
	for (const y of [12, 14, 16]) img.hline(4, 11, y, "q");
	img.hline(4, 8, 18, "q");
	img.set(7, 10, "M");
	// lamba sarısı kurdele
	img.rect(6, 22, 4, 2, "y");
	img.set(5, 24, "y");
	img.set(10, 24, "y");
	img.set(6, 22, "Y");
	return img;
}

// ---------------- Hayatta kalan kampı (çadır) 48x36 ----------------
function survivorCamp() {
	const img = new Img(48, 36);
	// gergi ipleri
	img.line(3, 35, 15, 12, "b");
	img.line(45, 35, 33, 12, "b");
	// çadır bezi: sol yüz ışıkta, sağ yüz gölgede
	img.poly([[24, 6], [43, 36], [5, 36]], "T");
	img.poly([[24, 6], [43, 36], [27, 36]], "t");
	// giriş ve içerisi
	img.poly([[24, 15], [31, 36], [17, 36]], "n");
	img.line(24, 15, 17, 35, "t");
	img.line(24, 15, 31, 35, "b");
	// dikiş ve yamalar
	img.line(24, 6, 6, 35, "P");
	img.line(14, 22, 20, 24, "t");
	img.rect(10, 27, 4, 3, "o");
	img.set(10, 27, "O");
	img.rect(35, 24, 3, 3, "c");
	// tepe direği ve bez şerit
	img.vline(24, 1, 7, "c");
	img.rect(25, 1, 5, 3, "o");
	img.hline(25, 29, 1, "O");
	// önünde sandık ve çuval
	img.rect(39, 30, 7, 6, "c");
	img.frame(39, 30, 7, 6, "a");
	img.hline(40, 44, 32, "d");
	img.rect(1, 32, 6, 4, "t");
	img.hline(1, 6, 32, "T");
	img.set(3, 31, "t");
	return img;
}


// ---------------- rol tezgâhları 32x32 (Kingdom tarzı alet/silah askıları) ----------------
// ortak iskelet: iki direk ve üst kiriş; kirişteki lamba sarısı şerit etkileşim vurgusudur
function standFrame(img, top) {
	for (const x of [3, 27]) {
		img.rect(x, top + 1, 2, 31 - top, "c");
		img.vline(x, top + 1, 31, "d");
		img.vline(x + 1, top + 1, 31, "b");
	}
	img.rect(1, top, 30, 2, "d");
	img.hline(1, 30, top, "y");
	img.hline(1, 30, top + 2, "a");
}

// silah askısı: dört tüfek dik durur, direkte miğfer, yerde cephane sandığı
function weaponRack() {
	const img = new Img(32, 32);
	standFrame(img, 9);
	img.hline(5, 26, 22, "b"); // alt destek çıtası
	img.hline(5, 26, 23, "a");
	for (const x of [8, 13, 18, 23]) {
		img.vline(x, 2, 14, "m"); // namlu
		img.set(x, 2, "N");
		img.set(x, 3, "M");
		img.rect(x - 1, 13, 3, 5, "M"); // gövde
		img.vline(x - 1, 13, 17, "N");
		img.vline(x + 1, 13, 17, "m");
		img.set(x, 15, "k"); // tetik boşluğu
		img.rect(x - 1, 18, 3, 9, "c"); // dipçik
		img.vline(x - 1, 18, 26, "d");
		img.vline(x + 1, 18, 26, "b");
		img.hline(x - 1, x + 1, 27, "a");
	}
	// direkte asılı miğfer
	img.rect(1, 5, 6, 3, "M");
	img.hline(2, 5, 4, "M");
	img.hline(2, 4, 5, "N");
	img.hline(0, 7, 8, "m");
	// cephane sandığı
	img.rect(10, 26, 12, 6, "u");
	img.hline(10, 21, 26, "U");
	img.frame(10, 26, 12, 6, "q");
	img.hline(11, 20, 26, "U");
	img.rect(15, 28, 2, 2, "y");
	return img;
}

// alet tezgâhı: koyu pano üstünde açık renkli üç alet, masa, altta dişli ve sandık
function toolBench() {
	const img = new Img(32, 32);
	// pano
	img.rect(3, 2, 26, 14, "a");
	img.frame(3, 2, 26, 14, "b");
	img.hline(3, 28, 2, "y");
	// İngiliz anahtarı
	img.rect(7, 7, 2, 7, "N");
	img.vline(8, 7, 13, "M");
	img.rect(6, 4, 4, 3, "N");
	img.rect(7, 4, 2, 2, "a"); // ağız
	img.set(9, 6, "M");
	// çekiç
	img.rect(14, 7, 2, 7, "e");
	img.vline(15, 7, 13, "d");
	img.rect(12, 4, 7, 3, "N");
	img.hline(12, 18, 6, "M");
	img.set(12, 4, "M");
	// testere
	img.poly([[21, 5], [27, 5], [27, 11]], "N");
	img.line(21, 5, 27, 11, "M");
	img.rect(24, 4, 4, 3, "o");
	img.hline(24, 27, 4, "O");
	// masa
	img.rect(1, 16, 30, 3, "d");
	img.hline(1, 30, 16, "e");
	img.hline(1, 30, 18, "b");
	for (const x of [3, 26]) {
		img.rect(x, 19, 3, 13, "c");
		img.vline(x, 19, 31, "d");
		img.vline(x + 2, 19, 31, "b");
	}
	img.hline(6, 25, 27, "c"); // alt raf
	img.hline(6, 25, 28, "a");
	// rafta dişli
	img.rect(8, 21, 6, 6, "M");
	img.frame(8, 21, 6, 6, "m");
	img.rect(10, 23, 2, 2, "a");
	for (const [x, y] of [[10, 20], [11, 20], [7, 23], [7, 24], [14, 23], [14, 24]]) img.set(x, y, "M");
	// rafta kırmızı alet çantası
	img.rect(17, 22, 8, 5, "X");
	img.hline(17, 24, 22, "x");
	img.hline(19, 22, 21, "q");
	img.rect(20, 24, 2, 1, "y");
	return img;
}

// iş önlüğü askısı: iki önlük, direkte baret, yerde alet sepeti
function apronRack() {
	const img = new Img(32, 32);
	standFrame(img, 7);
	const apron = (x, body, hi, lo) => {
		img.vline(x + 3, 9, 10, "k"); // kanca
		img.rect(x + 2, 11, 3, 2, body); // boyun
		img.rect(x, 13, 7, 11, body);
		img.vline(x, 13, 23, hi);
		img.vline(x + 6, 13, 23, lo);
		img.hline(x, x + 6, 24, "q");
		img.rect(x + 2, 17, 3, 3, lo); // cep
		img.hline(x + 2, x + 4, 17, "a");
	};
	apron(7, "o", "O", "r");
	apron(17, "T", "p", "t");
	// direkte baret
	img.rect(1, 3, 6, 3, "y");
	img.hline(2, 5, 2, "y");
	img.hline(2, 4, 3, "Y");
	img.hline(0, 7, 6, "w");
	// alet sepeti
	img.rect(10, 27, 12, 5, "c");
	img.hline(10, 21, 27, "d");
	img.frame(10, 27, 12, 5, "b");
	img.vline(14, 28, 30, "b");
	img.vline(18, 28, 30, "b");
	img.rect(12, 24, 2, 3, "e"); // çekiç sapı
	img.rect(11, 23, 4, 2, "M");
	return img;
}

const single = (fn) => (R) => [{ name: "idle", fps: 1, loop: true, frames: [fn(R)] }];

export const OBJECTS = [
	{ id: "wood_pickup", w: 16, h: 16, anims: wood },
	{ id: "metal_pickup", w: 16, h: 16, anims: metal },
	{ id: "food_pickup", w: 16, h: 16, anims: food },
	{ id: "ammo_pickup", w: 16, h: 16, anims: ammo },
	{ id: "medicine_pickup", w: 16, h: 16, anims: medicine },
	{ id: "fuel_pickup", w: 16, h: 16, anims: fuel },
	{ id: "supply_cache", w: 32, h: 32, anims: supplyCache },
	{ id: "debris", w: 48, h: 40, anims: debris },
	{ id: "barricade", w: 64, h: 56, anims: barricade },
	{ id: "broken_bridge", w: 80, h: 32, anims: brokenBridge },
	{ id: "checkpoint_gate", w: 64, h: 64, anims: checkpointGate },
	{ id: "locked_door", w: 48, h: 72, anims: lockedDoor },
	{ id: "vehicle_wreck", w: 64, h: 28, anims: single((R) => truck(R, false)) },
	{ id: "vehicle", w: 64, h: 28, anims: single((R) => truck(R, true)) },
	{ id: "vehicle_sign", w: 16, h: 32, anims: single(vehicleSign) },
	{ id: "document", w: 16, h: 16, anims: documentPickup },
	{ id: "story_point", w: 16, h: 32, anims: single(storyPoint) },
	{ id: "survivor_camp", w: 48, h: 36, anims: single(survivorCamp) },
	{ id: "stand_weapon", w: 32, h: 32, anims: single(weaponRack) },
	{ id: "stand_tool", w: 32, h: 32, anims: single(toolBench) },
	{ id: "stand_apron", w: 32, h: 32, anims: single(apronRack) },
];

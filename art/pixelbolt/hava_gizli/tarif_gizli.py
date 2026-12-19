#!/usr/bin/env python3
"""A4: gizli oda çizimlerinin Pixelbolt tariflerini yazar (KARARLAR 43, 60).
  secret_wall.json   çatlak duvar        (idle: kapalı, çatlaktan sızan ışık titrer; open: yıkık delik)
  secret_hatch.json  kilitli bodrum kapağı (idle / open)
  secret_tunnel.json çökmüş tünel ağzı     (idle / open)
Kare 48x48, alt satır zemin. Renkler ../palette.json anahtarları. Izgara burada kodla kurulur,
görüntüyü Pixelbolt üretir (build.sh). Çalıştır: python3 tarif_gizli.py"""
import json, os, random

W, H = 48, 48

class Canvas:
	def __init__(self) -> None:
		self.px = [["." for _ in range(W)] for _ in range(H)]
	def set(self, x: int, y: int, c: str) -> None:
		if 0 <= x < W and 0 <= y < H:
			self.px[y][x] = c
	def get(self, x: int, y: int) -> str:
		return self.px[y][x] if 0 <= x < W and 0 <= y < H else "."
	def rect(self, x0: int, y0: int, x1: int, y1: int, c: str) -> None:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				self.set(x, y, c)
	def hline(self, x0: int, x1: int, y: int, c: str) -> None:
		self.rect(x0, y, x1, y, c)
	def vline(self, x: int, y0: int, y1: int, c: str) -> None:
		self.rect(x, y0, x, y1, c)
	def copy(self) -> "Canvas":
		n = Canvas()
		n.px = [row[:] for row in self.px]
		return n
	def rows(self) -> list:
		return ["".join(r) for r in self.px]

def bricks(cv: Canvas, x0: int, y0: int, x1: int, y1: int, seed: int) -> None:
	"""Beton blok duvar: blok 8x5, harç '1', blok '2', üst-sol vurgu '3', ara sıra koyu '1'."""
	rnd = random.Random(seed)
	cv.rect(x0, y0, x1, y1, "1")
	row = 0
	y = y0
	while y <= y1:
		off = 0 if row % 2 == 0 else 4
		x = x0 - off
		while x <= x1:
			bx0, bx1 = max(x, x0), min(x + 6, x1)
			by0, by1 = y, min(y + 3, y1)
			if bx0 <= bx1:
				base = "2" if rnd.random() > 0.15 else "q"
				cv.rect(bx0, by0, bx1, by1, base)
				if base == "2":
					cv.hline(bx0, bx1, by0, "3")
					if rnd.random() < 0.35:
						cv.set(rnd.randint(bx0, bx1), rnd.randint(by0 + 1, by1), "1")
			x += 8
		y += 5
		row += 1

def crack(cv: Canvas, pts: list, c: str = "k") -> None:
	for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
		n = max(abs(x1 - x0), abs(y1 - y0), 1)
		for i in range(n + 1):
			cv.set(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)

# ---------------------------------------------------------------- çatlak duvar
def wall() -> dict:
	base = Canvas()
	bricks(base, 4, 8, 43, 47, 7)
	# üst kırık kenar
	for x in range(4, 44):
		cut = [0, 1, 0, 2, 1, 0, 0, 1, 3, 1, 0, 0, 2, 0, 1][x % 15]
		for y in range(8, 8 + cut):
			base.set(x, y, ".")
	# yan gölge (sağ yüz)
	base.vline(43, 8, 47, "q")
	base.vline(4, 8, 47, "3")
	closed = base.copy()
	path = [(24, 9), (22, 14), (25, 19), (21, 25), (24, 31), (20, 37), (23, 43), (22, 47)]
	crack(closed, path, "k")
	crack(closed, [(25, 19), (30, 22), (33, 21)], "n")
	crack(closed, [(21, 25), (16, 28), (13, 27)], "n")
	crack(closed, [(24, 31), (28, 34)], "n")
	leaks = [(23, 16), (22, 26), (23, 33), (21, 39), (23, 44)]
	f0, f1 = closed.copy(), closed.copy()
	for i, (x, y) in enumerate(leaks):
		f0.set(x, y, "F" if i % 2 else "r")
		f1.set(x, y, "f" if i % 2 == 0 else "F")
	# açık: düzensiz delik, içeride sıcak loş ışık ve sandık; dibinde moloz
	op = base.copy()
	for y in range(18, 48):
		half = 9 if y > 24 else 4 + (y - 18)
		wob = [0, 1, 0, -1, 1, 0][y % 6]
		for x in range(23 - half + wob, 24 + half + wob):
			op.set(x, y, "n")
	for y in range(18, 48):
		for x in range(5, 43):
			if op.get(x, y) == "n" and op.get(x - 1, y) not in ("n", "k"):
				op.set(x - 1, y, "k")
			if op.get(x, y) == "n" and op.get(x + 1, y) not in ("n", "k"):
				op.set(x + 1, y, "q")
	# iç ışık ve sandık
	op.rect(18, 40, 29, 46, "q")
	op.rect(19, 37, 27, 46, "b")
	op.hline(19, 27, 37, "c")
	op.hline(19, 27, 41, "a")
	op.vline(23, 37, 46, "a")
	op.set(30, 44, "F"); op.set(31, 43, "F"); op.set(30, 43, "r"); op.set(16, 45, "r")
	# moloz
	for x, y, c in [(12, 46), (13, 45), (14, 46), (33, 46), (34, 45), (35, 46), (36, 46), (11, 46)] and [
			(12, 46, "2"), (13, 45, "3"), (14, 46, "2"), (33, 46, "2"), (34, 45, "3"), (35, 46, "1"), (36, 46, "2"), (11, 46, "1"),
			(13, 46, "1"), (34, 46, "2")]:
		op.set(x, y, c)
	return _recipe("secret_wall", [("idle-0", f0, 1400), ("idle-1", f1, 160), ("open-0", op, 1000)])

# ---------------------------------------------------------------- bodrum kapağı
def hatch() -> dict:
	base = Canvas()
	# beton kaide
	base.rect(3, 36, 44, 47, "2")
	base.hline(3, 44, 36, "3")
	base.vline(44, 36, 47, "q")
	base.hline(3, 44, 47, "1")
	for x in (10, 22, 35):
		base.set(x, 40, "1"); base.set(x + 1, 41, "1")
	closed = base.copy()
	# eğik iki kanatlı kapı (sol alçak, sağ yüksek): y 24..35
	for x in range(6, 42):
		top = 35 - int((x - 6) * 11 / 35)
		for y in range(top, 36):
			closed.set(x, y, "c" if (x // 5) % 2 == 0 else "b")
		closed.set(x, top, "d")
	# tahta araları ve metal bantlar
	for x in range(6, 42):
		top = 35 - int((x - 6) * 11 / 35)
		if x % 5 == 4:
			for y in range(top + 1, 36):
				closed.set(x, y, "a")
	for y in (29, 33):
		for x in range(6, 42):
			if closed.get(x, y) in ("c", "b", "a", "d"):
				closed.set(x, y, "m")
	# orta ek yeri (iki kanat arası) ve kilit
	closed.vline(24, 30, 35, "k")
	closed.rect(22, 30, 26, 33, "m")
	closed.rect(23, 31, 25, 33, "M")
	closed.set(24, 32, "k")
	closed.set(23, 29, "m"); closed.set(25, 29, "m"); closed.set(24, 28, "m")
	f0, f1 = closed.copy(), closed.copy()
	for (x, y) in [(24, 34), (24, 35)]:
		f0.set(x, y, "F"); f1.set(x, y, "f")
	f1.set(24, 30, "F")
	# açık: kanatlar dik açılmış, aralık karanlık, merdiven ve dipte loş ışık
	op = base.copy()
	op.rect(8, 30, 39, 36, "k")
	op.rect(9, 31, 38, 36, "n")
	for i, y in enumerate((32, 34, 36)):
		op.hline(10 + i * 3, 37 - i * 3, y, "q")
	op.set(23, 35, "F"); op.set(24, 35, "f"); op.set(25, 35, "F"); op.set(24, 34, "F")
	# sol kanat dik
	op.rect(4, 14, 8, 35, "c")
	op.vline(4, 14, 35, "d"); op.vline(8, 14, 35, "b")
	for y in (19, 28):
		op.hline(4, 8, y, "m")
	# sağ kanat dik
	op.rect(39, 12, 43, 35, "b")
	op.vline(39, 12, 35, "c"); op.vline(43, 12, 35, "a")
	for y in (17, 27):
		op.hline(39, 43, y, "m")
	op.rect(40, 22, 42, 24, "M")
	return _recipe("secret_hatch", [("idle-0", f0, 1600), ("idle-1", f1, 180), ("open-0", op, 1000)])

# ---------------------------------------------------------------- çökmüş tünel
def tunnel() -> dict:
	base = Canvas()
	rnd = random.Random(11)
	# taş kemer: dış yarıçap 21, iç 13, merkez (24, 30); kemerin altı düz duvar
	cx, cy = 24, 28
	for y in range(5, 48):
		for x in range(2, 46):
			dx, dy = x - cx, y - cy
			if y > cy:
				dy = 0
			d2 = dx * dx + dy * dy
			if d2 <= 21 * 21:
				base.set(x, y, "2" if d2 > 13 * 13 else "n")
	# kemer taşları (harç)
	for y in range(5, 48):
		for x in range(2, 46):
			if base.get(x, y) == "2":
				dx, dy = x - cx, max(y - cy, 0) * 0 + (y - cy if y <= cy else 0)
				if (x + y * 3) % 7 == 0 or (y % 6 == 0 and y > cy):
					base.set(x, y, "1")
				elif base.get(x - 1, y) == "." or base.get(x, y - 1) == ".":
					base.set(x, y, "3")
	# kilit taşı
	base.rect(22, 5, 26, 8, "3"); base.hline(22, 26, 8, "1")
	closed = base.copy()
	# moloz yığını + çapraz kalaslar
	for y in range(20, 48):
		for x in range(11, 38):
			if closed.get(x, y) == "n":
				h = 47 - y
				if h < 16 - abs(x - 24) // 2 + rnd.randint(-1, 1):
					closed.set(x, y, rnd.choice("2213q"))
	crack(closed, [(12, 22), (36, 40)], "c")
	crack(closed, [(12, 23), (36, 41)], "b")
	crack(closed, [(36, 21), (12, 39)], "c")
	crack(closed, [(36, 22), (12, 40)], "b")
	gaps = [(20, 25), (29, 27), (24, 31)]
	f0, f1 = closed.copy(), closed.copy()
	for i, (x, y) in enumerate(gaps):
		f0.set(x, y, "F" if i != 1 else "r")
		f1.set(x, y, "f" if i != 1 else "F")
	# açık: moloz kenarlara itilmiş, içeride karanlık ve uzakta asılı lamba ışığı
	op = base.copy()
	for x, h in [(11, 4), (12, 5), (13, 3), (14, 2), (34, 2), (35, 3), (36, 5), (37, 4)]:
		for y in range(47 - h, 48):
			op.set(x, y, rnd.choice("213"))
	op.hline(15, 33, 47, "q")
	op.vline(24, 16, 22, "m")
	op.set(24, 23, "F"); op.set(23, 24, "F"); op.set(25, 24, "F"); op.set(24, 24, "f")
	op.set(22, 26, "r"); op.set(26, 26, "r"); op.set(24, 27, "r")
	crack(op, [(14, 46), (20, 41)], "b")
	return _recipe("secret_tunnel", [("idle-0", f0, 1500), ("idle-1", f1, 170), ("open-0", op, 1000)])

def _recipe(name: str, frames: list) -> dict:
	out = []
	for fname, cv, dur in frames:
		rows = cv.rows()
		assert len(rows) == H and all(len(r) == W for r in rows)
		out.append({"name": fname, "duration": dur, "ops": [{"op": "grid", "x": 0, "y": 0, "rows": rows}]})
	return {
		"version": 1, "name": name, "width": W, "height": H,
		"palette": {"$ref": "../palette.json"},
		"sheet": {"columns": len(out), "padding": 0, "scale": 1},
		"frames": out,
		"animations": {
			"idle": {"frames": ["idle-0", "idle-1"], "loop": True},
			"open": {"frames": ["open-0"], "loop": False},
		},
	}

def main() -> None:
	here = os.path.dirname(os.path.abspath(__file__))
	for r in (wall(), hatch(), tunnel()):
		p = os.path.join(here, r["name"] + ".json")
		with open(p, "w", encoding="utf-8") as f:
			json.dump(r, f, ensure_ascii=False, indent="\t")
			f.write("\n")
		print(p)

if __name__ == "__main__":
	main()

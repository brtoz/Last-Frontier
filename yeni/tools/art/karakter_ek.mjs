// Yeni oyunun karakterleri: aletsiz köylü/başıboş (villager), Ece (ece), Leyla (leyla) ve Tüküren (spitter, eski çizimin yerine).
// karakter.sh bu parçayı kök `tools/art/karakter_kaynak.mjs`in GEÇİCİ KOPYASINA ekler; kök dosya değişmez.
Object.assign(ANIM, {
	villager: { idle: [4, 5, true], walk: [6, 10, true], work: [6, 8, true], injured: [2, 6, false], sit: [2, 2, true] },
	ece: { idle: [4, 5, true], walk: [6, 10, true], point: [4, 6, false], sit: [2, 2, true] },
	leyla: { idle: [4, 5, true], walk: [6, 10, true], point: [4, 6, false], sit: [2, 2, true], work: [6, 5, true] },
	spitter: { idle: [4, 5, true], walk: [6, 7, true], hazir: [4, 4, false], attack: [6, 10, false], hit: [2, 10, false], death: [6, 10, false] },
});
// Leyla: tepede topuz, gözlük, uzun beyaz önlük
const TOPUZ = grid([
	"...DDDD",
	"..DeffeD",
	"..DdeedDDDDD",
	"...DDeefffffDD",
	"..DdeeffFFFffeD",
	".DddeeffFFffffeD",
	".DddeeefffffeedD",
	".DdeeyyyzzzzzzX",
	".DdeyyzzzMMzMMX",
	".DdTTTTTTMETMETX",
	".DdxyyzzzTTzTTZX",
	"..DxyyzzzzzzzX",
	"..DxxyyyzzzzyX",
	"...XxxyyzxxxyX",
	"....XXxyyyyyX",
	"......XXXXXX",
], 16);
const LONG_HAIR = grid([
	".....DDDDDDD",
	"...DDeefffffDD",
	"..DdeeffFFFffeD",
	".DddeSSffFfffeeD",
	".DdSSeSSfffffedD",
	"DdSTTSeeeffeeedD",
	"DdSTtSeyyyzzzeD",
	"DdSttSyyzzzzzzX",
	"DddSSyyzzxxxzzX",
	"DddexyyzzzEzzzzX",
	"DddxxyyzzzzzzzZX",
	"DddexyyzzzzzzzX",
	"DddexyyyzzzzzyX",
	"DdddexxyyzxxxyX",
	"DdddeXxyyyyyyX",
	".DddeDXXxxxXX",
], 16);
const WOOL_HAT = grid([
	"......VVVVV",
	"....VVaaaaaVV",
	"...VvaaaAAAaaV",
	"..VvvaaaaAAaaaV",
	"..VvvaaaaaaaaaV",
	".VvvvvaaaaaaaaaV",
	".VVvVvVaVaVaVaVV",
	".VvVvVaVaVaVaVaV",
	".DdeeyyzzxxxzzX",
	"DddexyyzzzEzzzzX",
	"DddxxyyzzzzzzzZX",
	".DdxxyyzzzzzzzX",
	".DdxxyyyzzzzzyX",
	"..DxxxyyzxxxyX",
	"...XxxyyyyyyX",
	"....XXXxxxXX",
], 16);
Object.assign(UNIT_ROLES, {
	leyla: {
		pal: { i: "#8d897d", j: "#c6c2b2", l: "#efeada", p: "#2c3338", q: "#424c52", o: "#5d6a70", s: "#b8323c", t: "#d6453d", M: "#b9d3d6", x: "#7d4a30", y: "#b87a50", z: "#dea678", Z: "#efc39a",
			D: "#120c0d", d: "#21181a", e: "#33272a", f: "#4b393b", F: "#6a5352" },
		extraRamps: [["s", "t"]], hipRamp: 1, head: TOPUZ, tool: null, height: 30,
	},
	villager: {
		pal: { i: "#4c463c", j: "#6f6655", l: "#968a72", p: "#332c2a", q: "#4c423d", o: "#695c52", v: "#5a3a2c", a: "#8a5a40", A: "#b07c58" },
		extraRamps: [["v", "a", "A"]], head: WOOL_HAT, tool: null, height: 30,
	},
	ece: {
		pal: { i: "#39463a", j: "#566650", l: "#7d8d6c", p: "#2b2d36", q: "#3f424d", o: "#585c68", S: "#1d1c20", t: "#c4622d", m: "#4b5560", M: "#9aacb8", a: "#d9973c", A: "#ffe9a0" },
		extraRamps: [["m", "M"], ["a", "A"]], head: LONG_HAIR, height: 30,
		// el feneri: ızgarası tutulan elin altından sarkar
		tool: { rows: grid(["..TTT", ".T...T", ".TTTTT", ".TaAaT", ".TAAAT", ".TaAaT", ".TTTTT", "TTTTTTT"], 7), anchor: [3, 0] },
	},
});
function yeniKisi(id) {
	const eski = UNIT_ROLES[id];
	const { src, rig } = govde(id === "leyla" ? "doctor" : id, eski, id);
	const A = ANIM[id];
	const alet = (a) => (eski.tool ? { tool: a } : {});
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 33, stride: 13, lift: 3, bob: 1 });
	// yerde oturma: kalça alçak, dizler yukarıda, kollar dizde
	const otur = (n) => ({ chest: 276 + n, nearThigh: -28, nearShin: 88, farThigh: -18, farShin: 78, nearBoot: -60, farBoot: -60,
		nearUpper: -226, nearFore: -30, farUpper: -232, farFore: -30, ...alet(-90) });
	authored(src, rig, "sit", A.sit, [[otur(0), { dy: 9 }], [otur(2), { dy: 9 }]]);
	if (id === "leyla") {                                    // yatağın başında diz çöker, iki eliyle sarar
		const diz = { nearThigh: -5, nearShin: 95, farThigh: 5, farShin: 85, nearBoot: -180, farBoot: -180 };
		const sar = (u, f, ch) => [{ ...diz, chest: ch, nearUpper: u, nearFore: f, farUpper: u - 8, farFore: f }, { dy: 6 }];
		authored(src, rig, "work", A.work, [sar(-232, -30, 286), sar(-226, -20, 288), sar(-220, -12, 291), sar(-226, -20, 290), sar(-234, -34, 287), sar(-238, -38, 285)]);
	} else if (A.work) {
		const u = (a, f, ch, dx = 0) => [{ nearUpper: a, nearFore: f, farUpper: a + 8, farFore: f, chest: ch }, { dx }];
		authored(src, rig, "work", A.work, [u(-250, -40, 274), u(-270, -45, 268, -1), u(-250, -25, 278), u(-228, -8, 290, 1), u(-222, -8, 292, 1), u(-236, -25, 282)]);
	}
	if (A.injured) motion(src, "injured", A.injured, { template: "hurt" });
	if (A.point) authored(src, rig, "point", A.point, [
		[{ nearUpper: -225, nearFore: -30, ...alet(120) }, {}],
		[{ chest: 266, nearUpper: -275, nearFore: -15, ...alet(200) }, {}],
		[{ chest: 266, nearUpper: -292, nearFore: -5, ...alet(207) }, {}],
		[{ chest: 266, nearUpper: -290, nearFore: -8, ...alet(208) }, {}],
	]);
	return { cat: "units", src };
}
BUILDERS.villager = () => yeniKisi("villager");
BUILDERS.ece = () => yeniKisi("ece");
BUILDERS.leyla = () => yeniKisi("leyla");

// Tüküren: kambur, iri; soluk hasta önlüğü, çıplak bacak, boğazından sarkan kese. Yürüyenin koyu giysili düz siluetinden ayrılır.
BUILDERS.spitter = () => {
	const palette = { k: "#141a18", ...ZSKIN, ...ZRED,
		i: "#5f6a63", j: "#97a398", l: "#cdd3c2",                                 // hasta önlüğü
		p: "#33413c", q: "#52635a", o: "#74897a",                                 // çıplak bacak
		b: "#26302c", c: "#3f4e47", w: "#5b6d62", d: "#26302c", e: "#3a4640",
		g: "#566b1e", G: "#93b02e", m: "#d3e25a", M: "#f4f7a6" };
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"], ["g", "G", "m", "M"]];
	const CH = 312, UP = -200;
	const c = {
		head: ["k"], headBig: { rows: [
			"...kkkkkkk",
			".kkyyzzzzzkk",
			".kyyzzZZzzzzk",
			"kyyzzZZzzzzzzk",
			"kyyzzzzxxxxzzk",
			"kxyyzzzxkrkxzzk",
			"kxyyzzzzxxxzzzk",
			".kxyyzzzzzzzzzkk",
			".kxyyyzzzzkkkkkk",
			"..kxyyyzzkRRgGk",
			"..kxxyyyzkgGmk",
			"...kxxyyyykkkkk",
			"....kkxxyyyyzk",
			"......kkkkkkk",
		], anchor: [4, 13] }, torso: 7, legs: 5, hipW: 8, chestW: [8, 9], chestAngle: CH, headAngle: 74, upperAngle: UP, foreAngle: -14, farArmOffset: 10,
		thighAngle: 78, shinAngle: 20, farThighAngle: 98, farShinAngle: 8, armL: 7,
		foreRamp: 0, handRows: [".kk.", "kzZk", "kyzk", ".kk."], farHandRows: [".kk.", "kyzk", "kxyk", ".kk."],
		bootRows: ["kyyk..", "kyzzzk", "kkkkkk"], farBootRows: ["kxxk..", "kxyyyk", "kkkkkk"], shinRamp: 2,
		extraParts: {
			k1: { rows: [".kkkk.", "kgGGGk", "kgGmGk", ".kgGk.", "..kk.."], anchor: [2, 0] },
			k0: { rows: ["kkkk", "kgGk", ".kk."], anchor: [1, 0] },
			k2: { rows: ["..kkkk..", ".kGGGGk.", "kgGGmmGk", "kgGmMmGk", "kggGmGGk", ".kgGGGk.", "..kkkk.."], anchor: [3, 1] },
			k3: { rows: ["..kkkkkk..", ".kGGmmmGk.", "kgGmmMMmGk", "kgGmMMMmGk", "kgGmMMMmGk", "kggGmmmGGk", ".kgGGGGGk.", "..kkkkkk.."], anchor: [4, 1] },
		},
		overHead: [{ name: "sac", part: "k1", attach: ["chest", "neck"] }],
	};
	const { src, rig } = zombieSource("spitter", 48, palette, ramps, c);
	const A = ANIM.spitter;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 10, stride: 7, lift: 1, bob: 1 });
	motion(src, "hit", A.hit, { template: "hurt" });
	const sp = (ch, hd, sac, kol) => ({ chest: ch, head: hd, sac: { part: sac }, nearUpper: kol, farUpper: kol + 14 });
	authored(src, rig, "hazir", A.hazir, [                    // doğrulur, geriye yaslanır; kese basamak basamak şişer
		[sp(290, 84, "k1", -190), {}],
		[sp(274, 98, "k2", -165), {}],
		[sp(262, 110, "k3", -140), { dx: -1 }],
		[sp(256, 116, "k3", -130), { dx: -2 }],
	]);
	authored(src, rig, "attack", A.attack, [                  // boşalır: gövde öne savrulur, kese söner
		[sp(310, 66, "k2", -215), { dx: 1 }],
		[sp(326, 52, "k0", -225), { dx: 2 }],
		[sp(326, 52, "k0", -225), { dx: 2 }],
		[sp(322, 58, "k0", -215), { dx: 1 }],
		[sp(318, 66, "k0", -205), {}],
		[sp(314, 72, "k1", -200), {}],
	]);
	zombieDeath(src, rig, A.death, 6, { head: 74 });
	return { cat: "zombies", src };
};

// Kemal: kır saç, kır bıyık, alnında sarı gözlük; kahverengi gömlek üstünde turuncu askılı tulum. Elinde ingiliz anahtarı.
ANIM.kemal = { idle: [4, 5, true], walk: [6, 10, true], work: [6, 8, true], point: [4, 6, false], sit: [2, 2, true] };
UNIT_ROLES.kemal = {
	pal: { i: "#453d38", j: "#64584c", l: "#857562", p: "#944a20", q: "#c26a2c", o: "#e0914a", a: "#e0a83a", A: "#ffe08a", m: "#4b5560", M: "#9aacb8",
		D: "#33343a", d: "#57585c", e: "#85857f", f: "#b0aea4", F: "#d6d3c6" },
	extraRamps: [["a", "A"], ["m", "M"]], height: 30, tool: WRENCH,
	head: grid([
		"....DDfDDDDfD",
		"...DeeffFfffeDD",
		"..DdeeffTTTTTTT",
		".DddeeeTaAATaAAT",
		".DTTTTTTaaATaaAT",
		"DddeeeffTTTTTTT",
		"DdddeeeffffffeeD",
		"DddeeyyyzzzzzzX",
		"DdeeyyzzfffzzffX",
		"DddxyyzzzEzzzEzX",
		"DdxxyyzzzzzzzzZX",
		".DxxyyzfffffffFX",
		".DxxyyfffFFFfffX",
		".XxxxyyyzxxxxyX",
		"..XxxyyyyyyyyX",
		"...XXXxxxxXXX",
	], 16),
};
BUILDERS.kemal = () => {
	const { src, rig } = govde("worker", { ...UNIT_ROLES.kemal }, "kemal");
	src.parts.jacket.rows = [                                // tulumun göğüslüğü önde, askısı omuzda; sırtta gömlek
		"...IIIIPPPII...",
		".IIjllPooqPlII.",
		"IijjllPoqPllljI",
		"IijjlPooqPlljjI",
		"IiijjPoqPPPPPPI",
		"IiijPooqPooooqP",
		"IiiPPoqqoooooqP",
		"IiPqqqqooPPPPoP",
		"IiPqqqqooPqqPoP",
		"PqqqqqqooPPPPoP",
		"PppqqqqooooooqP",
		"PpppqqqqoooooqP",
		".PppPqqqqqqqqP.",
	];
	for (const q of src.poses) q.parts = q.parts.filter((n) => n.name !== "bib");
	rig.base = rig.base.filter((n) => n.name !== "bib");
	const A = ANIM.kemal;
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 33, stride: 13, lift: 3, bob: 1 });
	const egil = { nearThigh: 60, nearShin: 45, farThigh: 100, farShin: 35, nearBoot: -195, farBoot: -225 };
	const sik = (t, u) => [{ ...egil, chest: 292, nearUpper: u, nearFore: -30, tool: t, farUpper: -230, farFore: -40 }, { dy: 2 }];
	authored(src, rig, "work", A.work, [sik(-60, -240), sik(-30, -245), sik(0, -250), sik(30, -252), sik(0, -250), sik(-30, -245)]);
	const goster = (u, f, t) => [{ chest: 268, nearUpper: u, nearFore: f, tool: t }, {}];          // anahtarı uzatıp yanı gösterir
	authored(src, rig, "point", A.point, [goster(-225, -30, -60), goster(-268, -14, -12), goster(-280, -4, -4), goster(-278, -5, -4)]);
	const otur = (n) => [{ chest: 276 + n, nearThigh: -28, nearShin: 88, farThigh: -18, farShin: 78, nearBoot: -60, farBoot: -60,
		nearUpper: -226, nearFore: -30, farUpper: -232, farFore: -30, tool: -70 }, { dy: 9 }];
	authored(src, rig, "sit", A.sit, [otur(0), otur(2)]);
	return { cat: "units", src };
};

// İri: kamburunda ve ön kollarında kaynamış sac, başı omuzlarının arasında. Karanlıkta kapanık yürür (mermi saca çarpar);
// ışıkta doğrulur, ön koluyla gözünü kapatır, yumuşak karnı açılır.
ANIM.iri = { idle: [4, 4, true], walk: [6, 5, true], idle_goz: [4, 4, true], walk_goz: [6, 4, true], attack: [8, 12, false], hit: [2, 10, false], death: [8, 9, false] };
BUILDERS.iri = () => {
	const palette = { k: "#121614", x: "#2f3a38", y: "#4b5753", z: "#6d7c74", Z: "#98a79a", ...ZRED,
		i: "#36413f", j: "#505f59", l: "#a39c86",                                 // gövde; en açığı karnın soluk derisi
		p: "#262629", q: "#383a3f", o: "#50535a",
		b: "#1c1e1c", c: "#302e2a", w: "#48443e", d: "#26302c", e: "#3a4640",
		g: "#3a2620", G: "#6b3f28", s: "#6a6f6e", S: "#a7ada6" };                 // paslı sac
	const ramps = [["x", "y", "z", "Z"], ["i", "j", "l"], ["p", "q", "o"], ["b", "c", "w"], ["d", "e"], ["R", "r"], ["g", "G"], ["s", "S"]];
	const CH = 318, UP = -232;
	const c = {
		head: ["k"], headBig: { rows: [
			"....kkkkkkk",
			"..kkyyzzzzzkk",
			".kyyzzzZZzzzzk",
			".kyzzzzzzzzzzzk",
			"kyyzzxxxxxxxxxk",
			"kxyzxkkrrkkrrkk",
			"kxyyzxxxxxxxxxk",
			"kxxyyzzzzzzzzzk",
			".kxyyzkkkkkkkkk",
			".kxxykZkZkkZkZk",
			"..kxxykkkkkkkkk",
			"..kkxxyyyyyyyk",
			"....kkkkkkkkk",
		], anchor: [4, 11] }, torso: 14, legs: 9, shinL: 8, hipY: 20, hipW: 11, chestW: [13, 16], legW: [8, 7], shinW: [7, 7],
		chestAngle: CH, headAngle: 78, upperAngle: UP, foreAngle: -22, farArmOffset: 10,
		thighAngle: 78, shinAngle: 14, farThighAngle: 98, farShinAngle: 6,
		armL: 9, armW: [7, 6], foreW: [7, 8], upperRamp: 0, foreRamp: 0,
		handRows: [".kkkk.", "kyzZZk", "kyzzZk", "kyyzzk", "kxyyzk", ".kkkk."], farHandRows: [".kkkk.", "kxyyzk", "kxyyzk", "kxxyyk", "kxxxyk", ".kkkk."],
		bootRows: ["kccck...", "kcccwcck", "kcccccwk", "kkkkkkkk"], farBootRows: ["kbbbk...", "kbbbcbbk", "kbbbbbck", "kkkkkkkk"], bootAnchor: [2, 1],
		extraParts: {
			kambur: { rows: [
				".....gggggggg.....",
				"...ggGGsssSSSgg...",
				"..gGGGssssSSSSsg..",
				".gGGGsssssssSSSsg.",
				"gGGggGGssssggsSSsg",
				"gGgssgGGssgSSgsssg",
				"gGGggGGGGssggssssg",
				"gGGGGGgGGGGGGGsssg",
				".gGGGGGgggGGGGGsg.",
				"..ggGGGGGGGGGGgg..",
				"....gggggggggg....",
			], anchor: [8, 8] },
			govde: { rows: [                                 // gövde kemiği en çok 16 piksel olur; fıçı göğüs üstüne giydirilir
				"....kkkkkkkk....",
				"..kkijjjjjjjkk..",
				".kiijjjjjjjjjjk.",
				"kiiijjjjjjjjjjjk",
				"kiiijjjjjjjjjjjk",
				"kiiiijjjjjjjjjjk",
				"kiiiiijjjjjjjjik",
				".kiiiiijjjjjjik.",
				".kiiiiiiijjiiik.",
				"..kiiiiiiiiiik..",
				"...kkkkkkkkkk...",
			], anchor: [7, 8] },
			karin: { rows: [".jjjj.", "jlllj", "jlRlRj", "jllllj", "jlRlRj", "jllllj", ".jllj."], anchor: [3, 2] },
			bilek: { rows: ["gggggg", "gGsSSg", "gGssSg", "gGGssg", "gggggg"], anchor: [1, 2] },
			gash: { rows: ["RrR", ".Rr"], anchor: [0, 0] },
		},
		onChest: [{ name: "govde", part: "govde", attach: ["chest", "root"], angle: 90 }, { name: "kambur", part: "kambur", attach: ["chest", "back"], angle: 40 }, { name: "gash", part: "gash", attach: ["chest", "front"] }],
		nearHeld: [{ name: "bilek", part: "bilek", attach: ["nearFore", "mid"], angle: -90 }],
		origin: [29, 64],
	};
	const { src, rig } = zombieSource("iri", 64, palette, ramps, c);
	for (const p of ["fore", "farFore"]) src.parts[p].points.mid = [5, 0];
	src.parts.chest.points.root = [0, 0];
	const A = ANIM.iri;
	sway(src, rig, A.idle, CH, UP, 2);
	motion(src, "walk", A.walk, { template: "walk", speed: 10, stride: 10, lift: 2, bob: 1 });
	motion(src, "hit", A.hit, { template: "hurt" });
	const goz = (n, ek = {}) => ({ chest: 276 + n, head: 96 + n, kambur: -8, gash: { part: "karin" }, nearUpper: -304 + n, nearFore: -96, farUpper: -205 - 3 * n, farFore: -30, ...ek });
	authored(src, rig, "idle_goz", A.idle_goz, [[goz(0), {}], [goz(-2), {}], [goz(-4), {}], [goz(-2), {}]]);
	const adim = (yakin, uzak, n, dx = 0) => [goz(n, { nearThigh: 84 + yakin, nearShin: yakin > 6 ? 26 : 8, farThigh: 94 + uzak, farShin: uzak > 6 ? 26 : 4 }), { dx }];
	authored(src, rig, "walk_goz", A.walk_goz, [adim(-14, 12, 0), adim(-6, 6, -3), adim(6, -6, -2), adim(12, -14, 0), adim(6, -6, -3), adim(-6, 6, -2)]);
	const cift = (u, f, ch, hd = 78) => ({ chest: ch, head: hd, nearUpper: u, nearFore: f, farUpper: u + 8, farFore: f });
	authored(src, rig, "attack", A.attack, [
		[cift(-262, -40, 306), {}],
		[cift(-325, -40, 280, 98), { dx: -1 }],
		[cift(-348, -24, 268, 106), { dx: -2 }],
		[cift(-300, -10, 296), {}],
		[cift(-232, -5, 330, 64), { dx: 2 }],
		[cift(-224, -5, 332, 62), { dx: 2 }],
		[cift(-226, -20, 326), { dx: 1 }],
		[cift(-230, -24, 320), {}],
	]);
	zombieDeath(src, rig, A.death, 9, { head: 84 });
	return { cat: "zombies", src };
};

// Selim: kırklarında; kısa siyah saç, kısa kara sakal; dik yakalı haki kazak üstünde koyu yelek. Elinde bir şey taşımaz; kartı yalnız uzatırken görünür.
ANIM.selim = { idle: [4, 5, true], walk: [6, 10, true], point: [4, 6, false], sit: [2, 2, true] };
UNIT_ROLES.selim = {
	pal: { i: "#4d4a34", j: "#70694a", l: "#968c66", p: "#2a2a2e", q: "#3e3e43", o: "#56565b", g: "#26282b", h: "#393c40", n: "#54585b", a: "#e6e0cc", A: "#fffbea",
		D: "#0e0d10", d: "#1d1b1f", e: "#2d2a2e", f: "#403b3e", F: "#5a5355", x: "#6e432c", y: "#a56e4b", z: "#ca946c", Z: "#dfb088" },
	extraRamps: [["g", "h", "n"], ["a", "A"]], tool: null, height: 31,
	head: grid([
		".....DDDDDDD",
		"...DDeefffeeDD",
		"..DdeefffFffeeD",
		".DddeeefffffeedD",
		".DdddeeeeeffeedD",
		".DddeeeyyzzzzedD",
		".DddeyyyzzzzzzX",
		".DdeyyzzdddzdddX",
		".DdxyyzzzEzzzEzX",
		".DdxxyyzzzzzzzZX",
		".DdddyyzzzzzzzX",
		"..DdddeyddddddX",
		"..DddddeddxxddD",
		"...DddddeddddD",
		"....DDddddddD",
		"......DDDDDD",
	], 16),
};
BUILDERS.selim = () => {
	const { src, rig } = govde("villager", { ...UNIT_ROLES.selim, extraRamps: UNIT_ROLES.selim.extraRamps }, "selim");
	src.parts.jacket.rows = [                                // önü açık koyu yelek; kollar ve yaka kazağın
		"...IIjlljljI...",
		".UUghIjllIhnUU.",
		"UgghhUjllUhhnnU",
		"UgghhUjllUhhnnU",
		"UgghhhUjjUhhnnU",
		"UgghhhUjjUhhnnU",
		"UgghhhUjjUhhnnU",
		"UgghhhUjjUhhnnU",
		"UggghhUjjUhhhnU",
		"UggghhUjjUhhhnU",
		"UggghhUjjUhhhhU",
		"UUUUUUUjjUUUUUU",
		".IiiijjjjjjjjI.",
	];
	const A = ANIM.selim;
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 33, stride: 13, lift: 3, bob: 1 });
	const uzat = (u, f) => [{ chest: 270, nearUpper: u, nearFore: f }, {}];
	authored(src, rig, "point", A.point, [uzat(-215, -40), uzat(-252, -26), uzat(-264, -14), uzat(-262, -15)]);
	const otur = (n) => [{ chest: 278 + n, nearThigh: -28, nearShin: 88, farThigh: -18, farShin: 78, nearBoot: -60, farBoot: -60,
		nearUpper: -226, nearFore: -30, farUpper: -232, farFore: -30 }, { dy: 9 }];
	authored(src, rig, "sit", A.sit, [otur(0), otur(2)]);
	return { cat: "units", src };
};

// Selim'in silahlısı: bizimkinin duruşu; miğfer yerine koyu bere, mavi yerine toprak rengi uzun kaban, kolunda turuncu bez.
ANIM.komsu = { idle: [4, 5, true], walk: [6, 10, true], attack: [6, 12, false], injured: [2, 6, false] };
UNIT_ROLES.komsu = {
	pal: { i: "#3f2f25", j: "#614836", l: "#84654b", p: "#2b2725", q: "#403935", o: "#594f48", g: "#17181b", h: "#292a2f", n: "#43444a", m: "#3b4650", M: "#7f93a0", s: "#b0501f", t: "#ee8a3a",
		D: "#1b1210", d: "#33231d", e: "#4b352a", f: "#63483a", F: "#7d5f4d" },
	extraRamps: [["g", "h", "n"], ["s", "t"]], tool: RIFLE, height: 32,
	head: grid([
		"................",
		"...UUUUUUUU",
		".UUghhhnnnhUU",
		"UgghhhhhnnnhhUU",
		"UggghhhhhhhhhhhU",
		".UUgggghhhhhhUU",
		".DUUUUUUUUUUUU",
		".DdeyyyzzzzzzX",
		".DdeyyzzdddzdX",
		".DdxyyzzzEzzzzX",
		".DdxyyzzzzzzzZX",
		".DdxyyzzzzzzzX",
		"..DxyyyddddddX",
		"..XxxyydxxxdyX",
		"...XxxydddddX",
		"....XXXXXXXX",
	], 16),
};
BUILDERS.komsu = () => {
	const { src, rig } = govde("soldier", { ...UNIT_ROLES.komsu }, "komsu");
	src.parts.vest.rows = ["IIIIIIIIIIII", "IijjjlljjjlI", "IijjUUUUjjlI", "IiijjjljjjlI", "IiijjjljjjjI", "IiiijjljjjjI", "IIIIIIIIIII."];
	src.parts.bez = { ...src.parts.vest, rows: ["sttttt", "sttttt", "sssttt"], anchor: [2, 5] };
	const ekle = (l, n) => l.splice(l.findIndex((q) => q.name === "nearFore") + 1, 0, n);
	ekle(rig.base, { name: "bez", part: "bez", attach: ["nearUpper", "end"], angle: -92 });
	for (const q of src.poses) ekle(q.parts, { name: "bez", part: "bez", attach: { part: "nearUpper", point: "end" }, angle: -92 });
	const A = ANIM.komsu;
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 33, stride: 13, lift: 3, bob: 1 });
	motion(src, "injured", A.injured, { template: "hurt" });
	const nisan = (u = -258, f = -8, t = -2, ch = 270) => ({ chest: ch, nearUpper: u, nearFore: f, tool: t, farUpper: u - 12, farFore: f - 30 });
	authored(src, rig, "attack", A.attack, [[nisan(-225, -20, -40), {}], [nisan(), {}], [nisan(), {}], [nisan(-262, -6, -8, 266), { dx: -1 }], [nisan(-260, -8, -4, 268), {}], [nisan(), {}]]);
	return { cat: "units", src };
};

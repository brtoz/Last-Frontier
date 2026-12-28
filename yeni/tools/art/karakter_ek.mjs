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

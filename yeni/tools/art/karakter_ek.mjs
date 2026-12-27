// Yeni oyunun iki karakteri: aletsiz köylü/başıboş (villager) ve Ece (ece).
// karakter.sh bu parçayı kök `tools/art/karakter_kaynak.mjs`in GEÇİCİ KOPYASINA ekler; kök dosya değişmez.
Object.assign(ANIM, {
	villager: { idle: [4, 5, true], walk: [6, 10, true], work: [6, 8, true], injured: [2, 6, false], sit: [2, 2, true] },
	ece: { idle: [4, 5, true], walk: [6, 10, true], point: [4, 6, false], sit: [2, 2, true] },
});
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
	const { src, rig } = govde(id, eski);
	const A = ANIM[id];
	const alet = (a) => (eski.tool ? { tool: a } : {});
	motion(src, "idle", A.idle, { template: "idle" });
	motion(src, "walk", A.walk, { template: "walk", speed: 33, stride: 13, lift: 3, bob: 1 });
	// yerde oturma: kalça alçak, dizler yukarıda, kollar dizde
	const otur = (n) => ({ chest: 276 + n, nearThigh: -28, nearShin: 88, farThigh: -18, farShin: 78, nearBoot: -60, farBoot: -60,
		nearUpper: -226, nearFore: -30, farUpper: -232, farFore: -30, ...alet(-90) });
	authored(src, rig, "sit", A.sit, [[otur(0), { dy: 9 }], [otur(2), { dy: 9 }]]);
	if (A.injured) motion(src, "injured", A.injured, { template: "hurt" });
	if (A.work) {
		const u = (a, f, ch, dx = 0) => [{ nearUpper: a, nearFore: f, farUpper: a + 8, farFore: f, chest: ch }, { dx }];
		authored(src, rig, "work", A.work, [u(-250, -40, 274), u(-270, -45, 268, -1), u(-250, -25, 278), u(-228, -8, 290, 1), u(-222, -8, 292, 1), u(-236, -25, 282)]);
	}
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

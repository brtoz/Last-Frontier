#!/usr/bin/env python3
"""A4: ekipman ikonlarının Pixelbolt tarifini yazar -> art/pixelbolt/hava_gizli/equipment_icons.json
Her kare bir ikon (16x16). Çizim: tools yok, elle ızgara. Çalıştır: python3 tarif_ikon.py"""
import json, os

PAL = {
	"k": "#0d0b14", "a": "#4a3526", "b": "#6e4e34", "c": "#9a7448", "d": "#c9a46a",
	"m": "#3b4650", "n": "#7f93a0", "o": "#c4ced6", "y": "#f5c542", "Y": "#ffe9a0",
	"r": "#d6453d", "R": "#8e2a34", "p": "#f2ead8", "P": "#cfc4b8", "B": "#4f86b8",
	"i": "#2f4f7a", "f": "#e8742a", "e": "#e8923a", "F": "#a8421e", "s": "#433a52",
	"t": "#6a5f72", "W": "#b08a30", "g": "#4f7a44", "G": "#2f4a33",
}

ICONS = {
	"fener": [
		"................",
		"......kkkk......",
		".....k....k.....",
		".....k....k.....",
		"....kkkkkkkk....",
		"....knnnnnmk....",
		"....kkkkkkkk....",
		"....kYYyyyWk....",
		"....kYyyyyWk....",
		"....kYyfyyWk....",
		"....kyyfyyWk....",
		"....kkkkkkkk....",
		"....knnnnnmk....",
		"...kkkkkkkkkk...",
		"................",
		"................",
	],
	"buyuk_canta": [
		"................",
		".....kkkkkk.....",
		"....kk....kk....",
		"....k......k....",
		"..kkkkkkkkkkkk..",
		".kcddddddddddck.",
		".kcddddddddddck.",
		".kckkkkkkkkkkck.",
		".kcccccyycccccbk",
		".kcccccyycccccbk",
		".kcccccccccccbbk",
		".kakkkkkkkkkkabk",
		".kacccccccccaabk",
		".kaaaaaaaaaaaabk",
		"..kkkkkkkkkkkkk.",
		"................",
	],
	"durbun": [
		"................",
		"................",
		"..kkkk....kkkk..",
		".knnnmk..knnnmk.",
		".knoomkkkknoomk.",
		".knnnmkmmknnnmk.",
		".knnnmkkkknnnmk.",
		"kknnnmkk.knnnmkk",
		"kmnnnnmk.kmnnnnmk"[:16],
		"kmnnnnmk.kmnnnnm",
		"kmmmmmmk.kmmmmmm",
		"kBBBBBBk.kBBBBBB",
		"kiiiiiik.kiiiiii",
		"kkkkkkkk.kkkkkkk",
		"................",
		"................",
	],
	"alet_cantasi": [
		"................",
		"................",
		".....kkkkkk.....",
		".....k....k.....",
		"..kkkkkkkkkkkk..",
		".keeeeeeeeeeeek.",
		".kffffffffffffk.",
		".kkkkkkkkkkkkkk.",
		".kffffkyykffffk.",
		".kffffkyykffffk.",
		".kffffkkkkffffk.",
		".kFFFFFFFFFFFFk.",
		".kFFFFFFFFFFFFk.",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
	],
	"saglam_botlar": [
		"................",
		"....kkkkkk......",
		"....kcddck......",
		"....kckkck......",
		"....kcddck......",
		"....kckkck......",
		"....kcddck......",
		"....kcccck......",
		"....kcccckkk....",
		"....kccccccckk..",
		"....kcccccccccck",
		"...kbbbbbbbbbbbk",
		"...kaaaaaaaaaaak",
		"...kkkkkkkkkkkkk",
		"................",
		"................",
	],
	"sahra_cantasi": [
		"................",
		"................",
		"......kkkk......",
		".....kk..kk.....",
		"..kkkkkkkkkkkk..",
		".kppppppppppppk.",
		".kpppppkkppppPk.",
		".kpppppkrkpppPk.",
		".kppkkkkrkkkpPk.",
		".kppkrrrrrrkpPk.",
		".kppkkkkrkkkpPk.",
		".kpppppkrkpppPk.",
		".kPPPPPkkkPPPPk.",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
	],
	"gaz_maskesi": [
		"................",
		"....kkkkkkkk....",
		"...kttttttttk...",
		"..kttkkttkkttk..",
		"..ktkYyktkYyktk.",
		"..ktkyykt kyyktk"[:16],
		"..ktkkkttkkkkttk",
		"..kttttttttttttk",
		"...ktttkkktttk..",
		"....kttknkttk...",
		".....kknnnkk....",
		"....kmnnnnnmk...",
		"....kmnkknnmk...",
		"....kmmmmmmmk...",
		".....kkkkkkk....",
		"................",
	],
	"telsiz_yukseltici": [
		"..k..k....k.....",
		".k..k.....k.....",
		".k..k.....k.....",
		".k..k.....k.....",
		"..k..k....k.....",
		"........kkkkk...",
		"..........knk...",
		".....kkkkkknkk..",
		"....kmmmmmmmmk..",
		"....kmyymooomk..",
		"....kmmmmmmmmk..",
		"....kmnknknknk..",
		"....kmknknknmk..",
		"....kmmmmmmmmk..",
		".....kkkkkkkk...",
		"................",
	],
}

# Düzeltmeler: bazı satırlar elle 16'ya getirilir.
ICONS["durbun"] = [
	"................",
	"................",
	"..kkkk....kkkk..",
	".knnnmk..knnnmk.",
	".knoomkkkknoomk.",
	".knnnmkmmknnnmk.",
	".knnnmkkkknnnmk.",
	".knnnmk..knnnmk.",
	"kmnnnnmkkmnnnnmk",
	"kmnoonmkkmnoonmk",
	"kmnnnnmkkmnnnnmk",
	"kmmmmmmkkmmmmmmk",
	"kBBBBBBkkBBBBBBk",
	"kiiiiiikkiiiiiik",
	"kkkkkkkkkkkkkkkk",
	"................",
]
ICONS["gaz_maskesi"] = [
	"................",
	"....kkkkkkkk....",
	"...kttttttttk...",
	"..kttkkttkkttk..",
	"..ktkYykkYyktk..",
	"..ktkyykkyyktk..",
	"..kttkkttkkttk..",
	"..kttttttttttk..",
	"...ktttkktttk...",
	"....kttkktk.k...",
	".....kknnkk.....",
	"....kmnnnnmk....",
	"....kmnkknmk....",
	"....kmmmmmmk....",
	".....kkkkkk.....",
	"................",
]
ICONS["gaz_maskesi"][9] = "....kttkkttk...."

ORDER = ["fener", "buyuk_canta", "durbun", "alet_cantasi", "saglam_botlar", "sahra_cantasi", "gaz_maskesi", "telsiz_yukseltici"]

def main() -> None:
	frames = []
	for name in ORDER:
		rows = ICONS[name]
		assert len(rows) == 16, name
		for i, r in enumerate(rows):
			assert len(r) == 16, f"{name} satır {i}: {len(r)}"
			for ch in r:
				assert ch == "." or ch in PAL, f"{name}: bilinmeyen renk {ch!r}"
		frames.append({"name": name, "duration": 1000, "ops": [{"op": "grid", "x": 0, "y": 0, "rows": rows}]})
	recipe = {
		"version": 1, "name": "equipment_icons", "width": 16, "height": 16,
		"palette": PAL, "sheet": {"columns": len(ORDER), "padding": 0, "scale": 1},
		"frames": frames,
		"animations": {n: {"frames": [n], "loop": False} for n in ORDER},
	}
	out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "equipment_icons.json")
	with open(out, "w", encoding="utf-8") as f:
		json.dump(recipe, f, ensure_ascii=False, indent="\t")
		f.write("\n")
	print(out)

if __name__ == "__main__":
	main()

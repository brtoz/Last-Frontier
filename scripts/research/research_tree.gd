class_name ResearchTree
extends Resource
## Teknoloji ağacının tamamı (GDD 10): dallar ve araştırmalar. Dosya: data/research/research_tree.tres.
## Araştırma ekranı (R) dalları bu sırayla gösterir.

## Dal kimliği → görünen ad (sıra ekrandaki sıradır).
const BRANCHES := {
	&"defense": "Savunma",
	&"production": "Üretim",
	&"health": "Sağlık",
	&"engineering": "Mühendislik",
	&"military": "Askerî",
}

@export var researches: Array[ResearchData] = []

static func branch_title(branch: StringName) -> String:
	return BRANCHES.get(branch, String(branch))

func find(id: StringName) -> ResearchData:
	for r in researches:
		if r != null and r.id == id:
			return r
	return null

## Bir daldaki araştırmalar (verideki sırayla).
func in_branch(branch: StringName) -> Array[ResearchData]:
	var out: Array[ResearchData] = []
	for r in researches:
		if r != null and r.branch == branch:
			out.append(r)
	return out

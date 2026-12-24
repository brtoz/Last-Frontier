class_name ResearchTree
extends Resource
## Teknoloji ağacının tamamı (GDD 10): dallar ve araştırmalar. Dosya: data/research/research_tree.tres.
## Araştırma ekranı (R) dalları bu sırayla gösterir.

## Dal kimliği → görünen ad (sıra ekrandaki sıradır).
const BRANCHES := {
	&"defense": "Savunma",  # i18n
	&"production": "Üretim",  # i18n
	&"health": "Sağlık",  # i18n
	&"engineering": "Mühendislik",  # i18n
	&"military": "Askerî",  # i18n
}

@export var researches: Array[ResearchData] = []

@export_group("Yönlendirme")
## Görev satırının ve Araştırma Masası'nın sırayla önerdiği araştırmalar (`ResearchManager.suggested`).
@export var guide_order: Array[StringName] = []
## Öneri bu günden başlar; öncesinde araştırma yalnız menüden başlatılır.
@export var guide_from_day := 10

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

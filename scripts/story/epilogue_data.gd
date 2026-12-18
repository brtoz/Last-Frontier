class_name EpilogueData
extends Resource
## Final ve sonsöz metinleri (HIKAYE: Final). Dosya: data/story/epilogue.tres.
## StoryDirector sonsözü şu parçalardan birleştirir (paragraflar arasında boş satır):
## giriş (final) → kurtarılan kişi sayısı → Karar 1 → Kemal → Leyla → kapanış (final).
## Metinlerde "%d" kurtarılan kişi sayısıyla değiştirilir (yalnız kurtarılanlar paragrafında).

@export_group("Başlıklar")
@export var title_yeni_safak := "Yeni Şafak"
@export var title_kapali_kapilar := "Kapalı Kapılar"

@export_group("Giriş ve kapanış")
@export_multiline var intro_yeni_safak := ""
@export_multiline var intro_kapali_kapilar := ""
@export_multiline var outro_yeni_safak := ""
@export_multiline var outro_kapali_kapilar := ""

@export_group("Kurtarılanlar")
## Bu sayıdan az kurtarılan: "az" metni.
@export var rescued_few_below := 5
## Bu sayı ve fazlası: "çok" metni. Arası: "orta".
@export var rescued_many_from := 12
@export_multiline var rescued_few := ""
@export_multiline var rescued_mid := ""
@export_multiline var rescued_many := ""

@export_group("Karar 1 (Selim)")
@export_multiline var choice1_help_yeni_safak := ""
@export_multiline var choice1_help_kapali_kapilar := ""
@export_multiline var choice1_force_yeni_safak := ""
@export_multiline var choice1_force_kapali_kapilar := ""

@export_group("Usta Kemal")
@export_multiline var kemal_alive := ""
@export_multiline var kemal_dead := ""
@export_multiline var kemal_missing := ""

@export_group("Dr. Leyla")
@export_multiline var leyla_alive_yeni_safak := ""
@export_multiline var leyla_alive_kapali_kapilar := ""
@export_multiline var leyla_dead := ""
@export_multiline var leyla_missing := ""

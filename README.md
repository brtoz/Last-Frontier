# Son Sınır

Oyun projesi. Oyun, Oyun Tasarım Belgesi'ne (GDD) göre bölümlere ayrılır ve her bölüm ayrı bir oturumda geliştirilir.

## Durum

| Konu | Durum |
|---|---|
| GDD | v0.2 eklendi (`docs/gdd/gdd.md`) |
| Oyun motoru | Godot 4.x, GDScript, Android |
| Bölüm planı | Onaylandı (`docs/bolumler/PLAN.md`) |
| Ortak temel | Tamam: Godot projesi, autoload'lar, `docs/MIMARI.md` |
| Dalga 1 | Tamam, main'e birleştirildi (A Oyuncu, B İnşa, C Zombi) |
| Art Bible | Tamam, onaylandı (`docs/ART-BIBLE.md`) |
| Dalga 2 | Tamam, main'e birleştirildi (D Birlikler, E Arayüz) |
| Dalga 3 | Tamam, main'e birleştirildi (F Kayıt) |
| MVP | Tüm bölümler tamam; Android cihaz testi bekliyor |
| Aşama 5 | Tamam: bölgeler, ekonomi, birlikler, arayüz, keşif tehlikeleri main'de (`docs/bolumler/ENTEGRASYON-ASAMA5-A.md`); cihazda denenmedi |
| Aşama 6 | Plan ve hikâye onaylandı; ortak temel tamam; Dalga A: M Görev, N Teknoloji, O Zombiler 2, P Dünya 2 (`docs/bolumler/PLAN-ASAMA6.md`, `docs/HIKAYE.md`) |

## Klasörler

- `docs/gdd/`: Oyun Tasarım Belgesi
- `docs/bolumler/`: Her bölümün görev tanımı (hangi oturum, hangi model, neyi yapacak)
- `docs/CALISMA-DUZENI.md`: Oturumlar arası çalışma ve birleştirme kuralları
- `docs/MIMARI.md`: Sistemler arası sözleşmeler ve klasör sahipliği
- `docs/KARARLAR.md`: Kullanıcının onayladığı tasarım kararları
- `tools/check.sh`, `tools/test.sh`: Ekransız Godot kontrolü ve testler

Godot 4.4 projesi kök klasördedir (`project.godot`). Ana sahne: `scenes/world/test_map.tscn`.

# Son Sınır

Oyun projesi. Oyun, Oyun Tasarım Belgesi'ne (GDD) göre bölümlere ayrılır ve her bölüm ayrı bir oturumda geliştirilir.

## Durum

| Konu | Durum |
|---|---|
| GDD | v0.2 eklendi (`docs/gdd/gdd.md`) |
| Oyun motoru | Godot 4.x, GDScript, Android |
| Bölüm planı | Onaylandı (`docs/bolumler/PLAN.md`) |
| Ortak temel | Tamam: Godot projesi, autoload'lar, `docs/MIMARI.md` |
| Dalga 1 | A, B, C oturumları |
| Yan iş | G. Art Bible oturumu |

## Klasörler

- `docs/gdd/`: Oyun Tasarım Belgesi
- `docs/bolumler/`: Her bölümün görev tanımı (hangi oturum, hangi model, neyi yapacak)
- `docs/CALISMA-DUZENI.md`: Oturumlar arası çalışma ve birleştirme kuralları
- `docs/MIMARI.md`: Sistemler arası sözleşmeler ve klasör sahipliği
- `docs/KARARLAR.md`: Kullanıcının onayladığı tasarım kararları
- `tools/check.sh`, `tools/test.sh`: Ekransız Godot kontrolü ve testler

Godot 4.4 projesi kök klasördedir (`project.godot`). Ana sahne: `scenes/world/test_map.tscn`.

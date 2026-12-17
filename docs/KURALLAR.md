# Son Sınır: Oturum Kuralları

Bu repo birden çok oturumla geliştirilir. Kullanıcı yalnızca **koordinatör** oturumla konuşur; bölüm oturumları koordinatöre rapor verir.

## Önce oku
1. `docs/gdd/gdd.md`: tasarımın tek kaynağı. GDD'de olmayan özellik ekleme; çelişki görürsen raporla.
2. `docs/MIMARI.md`: sistemler arası sözleşmeler ve klasör sahipliği. `docs/KARARLAR.md`: onaylı tasarım kararları.
3. `docs/bolumler/<senin-bölümün>.md`: görev tanımın.

## Teknik
- Godot 4.4, GDScript, statik tipler kullan (`var x: int`, `-> void`). Girintide sekme (tab).
- Hedef yalnızca Android, landscape, dokunmatik. Fare/klavyeye bağımlı mekanik yazma (klavye yalnızca masaüstü testi için).
- Görüntü 640x360, pixel art, `gl_compatibility` render. Görseller şimdilik yer tutucu (`ColorRect`/`Polygon2D`).
- Denge değerleri sabit kodlanmaz: bölümün kendi `data/` dosyasında veya `@export` ile tutulur.

## Test
- `tools/check.sh`: Godot'u (gerekirse indirir) ekransız açar, betik hatalarını yakalar, ana sahneyi çalıştırır.
- `tools/test.sh`: `tests/test_*.gd` testlerini çalıştırır. Her bölüm kendi `tests/test_<bolum>.gd` dosyasını ekler (`func run() -> int`, örnek: `tests/test_core.gd`).
- İkisi de TEMİZ olmadan iş bitti sayılmaz. Android cihaz testini kullanıcı yapar; raporda "cihazda denenmedi" diye belirt.

## Git
- Kendi dalında çalış (`bolum/<ad>`). `main`'e asla doğrudan gönderme; koordinatör birleştirir.
- Yalnızca kendi bölümünün klasörlerine yaz (`docs/MIMARI.md` → Sahiplik). Ortak dosyalarda izin verilen tek değişiklik: `EventBus`'ta kendi bloğuna sinyal eklemek ve `test_map.tscn`'de kendi kapsayıcı düğümüne sahne örneği eklemek.
- Çekirdek dosyada (`scripts/core/`, `scripts/components/`, `resource_manager.gd`) değişiklik gerekirse yapma; raporuna "çekirdek değişiklik isteği" olarak yaz.
- Küçük, anlamlı commit'ler.

## Rapor
İş bitince `docs/bolumler/<bolum>-RAPOR.md` yaz: ne yapıldı, nasıl test edildi, bilinen eksikler, çekirdek değişiklik istekleri, diğer bölümlerin bilmesi gerekenler (yeni sinyaller, gruplar, sahneler). Sonra dalı gönder.

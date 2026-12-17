# B. Ekonomi ve İnşa

**Dal:** `bolum/insa` · **GDD:** 7, 8, 18.1 (Kaynak, İnşaat, Dünya)

## Yapılacaklar
1. Toplanabilir kaynaklar (`scenes/world/pickups/`): odun ve metal nesneleri, `Interactable` alt sınıfı. Etkileşimde `ResourceManager.add()`; miktar `@export`. Tükenince kaybolur. Haritaya yerleşimden uzaklaştıkça artan sayıda birkaç tane yerleştir (`Pickups` kapsayıcısı) ki keşif anlamlı olsun (GDD 3.4).
2. İnşa noktası (`scenes/buildings/build_site.tscn`): `Interactable` alt sınıfı, `build_sites` grubunda, hangi binayı kuracağı `@export`. Etkileşimde maliyeti `spend()` ile öder, `Job` oluşturup `JobBoard.post()` eder, `EventBus.construction_started` yayar. İnşaat sürerken ilerleme görünür (basit çubuk). `job.completed` → bina oluşur, `EventBus.building_completed`. Yetersiz kaynakta `can_interact` false değil, prompt eksik kaynağı söyler ve etkileşim bir şey yapmaz.
3. İki bina (MVP):
   - **Savunma Duvarı**: `StaticBody2D`, katman 5 (buildings), `buildings` grubu, `HealthComponent`. Zombileri durdurur (zombiler 5. katmanla çarpışır; oyuncu ve birlikler çarpışmaz).
   - **Gözetleme Kulesi**: `buildings` grubu, `HealthComponent`, askerlerin savunma noktası olarak kullanacağı bir `Marker2D` ("DefendPoint") taşır. Askeri mantık D'nindir; sen yalnızca noktayı ve kule listesini sağla.
   Can sıfırlanınca bina yıkılır (`EventBus.building_destroyed`) ve inşa noktası yeniden kullanılabilir olur.
4. Üç inşa noktası: solda duvar (yaklaşık x = -350), sağda duvar (x = +350), ortada kule (x = -120 civarı). `BuildSites` altına koy.
5. Bina verileri (`data/buildings/`): ad, maliyet, iş miktarı, can. `Resource` (.tres) veya tek `.gd` sözlük; kesin değerler tahmin (GDD 21).
6. D (işçiler) henüz yok: inşa noktasında `@export var debug_auto_build := false` ile işin kendiliğinden ilerlemesini sağla; test haritasında açık bırak, raporda belirt.
7. Kayıt sözleşmesi (`docs/MIMARI.md`): inşa noktaları ve binalar durumlarını (boş / inşa ediliyor + ilerleme / tamam + can) kaydedebilmeli.
8. `tests/test_insa.gd`: maliyet ödeme, yetersiz kaynak, iş tamamlanınca bina oluşması, binanın yıkılması.

## Kapsam dışı
İşçi yapay zekâsı (D), HUD/inşaat ekranı (E), bina geliştirme/seviye (MVP sonrası).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.

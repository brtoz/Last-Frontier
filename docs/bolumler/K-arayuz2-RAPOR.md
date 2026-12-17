# K. Arayüz Genişlemesi: Rapor

**Dal:** `bolum/arayuz2` (taban: `entegrasyon/asama5-a`) · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (13 dosya) · **cihazda denenmedi** (gerçek dokunma/güvenli alan Android'de doğrulanmalı). xvfb ile 1280x720 (640x360 ölçekli) ekran görüntülerine bakıldı: HUD, bildirimler ve 4 sekme okunaklı, kontrollerle çakışmıyor.

## Ne yapıldı
E'nin HUD ve yönetim ekranı genişletildi, yeniden yazılmadı. Yalnız `scripts/ui/`, `tests/` ve bu rapor değişti.

**HUD (`scripts/ui/hud.gd`)**
- 6 kaynak, 3'lü iki satır (renkli kare + "Ad miktar/kapasite"). Kapasite yoksa yalnız miktar. Kapasiteye ulaşan kaynak LAMP (sarı), mühimmat `ammo_low_threshold` (10) altında BAD (kırmızı). `resource_capacity_changed` dinlenir.
- Bölge satırı "Bölge: <ad>" (`RegionManager.current_region`, `region_entered`). Bölge yoksa gizli.
- Bildirim satırı: panelin altında en çok 3 satır, 4 sn sonra kaybolur, aynı metin tekrar gelirse süresi yenilenir. Olaylar: `region_unlocked`, `food_distributed` (doydu / aç kaldı), `cache_opened` (+kaynaklar), `obstacle_cleared`, `unit_injured`, `unit_died`. `notify(text, color)` dışarıdan da kullanılabilir.
- Dışa açılan ayarlar: `shown_resources`, `ammo_low_threshold`, `notice_duration`, `max_notices`.

**Yönetim ekranı (`scripts/ui/management_menu.gd`)** dört sekmeli (düğmeler ≥32 px, her sayfa kaydırılabilir):
- **Birlikler:** toplam, 4 rol sayısı (0 olsa da), "Yaralı: N  Aç: N" (`get_units()` varsa), dönüşüm düğmeleri `UnitManager.ROLE_CHANGES`'ten üretilir ("İşçi → Asker", "Asker → İşçi"), `can_change_role` false ise pasif.
- **Kaynaklar:** 6 kaynak "miktar / kapasite" ("sınırsız"), dolu/düşük mühimmat renkli.
- **Binalar:** inşa noktaları soldan sağa; üretim binası için "çalışıyor | işçi bekliyor | depo dolu | girdi yok, işçi a/b, parti %N" (`get_status`, `active_workers`, `batch_ratio`); boş noktada ön şart nedeni ("Mühendislik Atölyesi gerekli", ardından "Mühendis gerekli").
- **Bölgeler:** açık (buradasın) / kilitli + `unlock_hint`.
- Kaydet/Yükle/Kapat başlık satırına alındı. Panel artık tam opak.
- Sistem yoksa: UnitManager yoksa Birlikler sekmesi gizlenir, bölge yoksa Bölgeler sekmesi gizlenir; seçili sekme gizlenirse ilk görünüre geçilir. Hata yok.

## Test
`tests/test_arayuz2.gd` (~90 kontrol): 6 kaynak, kapasite, dolu ve düşük mühimmat renkleri; bölge adı ilk değer ve sinyal; her bildirim türü, üst sınır, süre dolması, tekrar; 4 rol, dönüşüm çağrısı ve pasiflik, yaralı/aç sayıları, sekme geçişi; kaynak miktar/kapasite; gerçek `BuildSite` ve `ProductionBuilding` ile üretim durumu (işçisiz, çalışan, depo dolu) ve ön şart nedenleri; bölge listesi ve açılınca güncelleme; eksik sistem durumları; HUD/bildirimlerin gerçek `TouchControls` ile çakışmaması ve menünün ekrana sığması.

**`test_arayuz.gd`'de bilinçli iki değişiklik:** (1) "yiyecek HUD'da gizli" beklentisi "görünür" oldu (6 kaynak istendi); (2) rol satırı sayısı 2 → 4 (doktor ve mühendis her zaman listelenir). Gerisi değişmedi.

## Kararlar (onay bekliyor)
1. Kaynak kısa adları tam yazıldı ("Mühimmat"); 640 px'te panel yaklaşık 260 px geniş, sağ üstteki menü butonuna yer kalıyor.
2. Mühimmat uyarı eşiği 10 (HUD `@export`; yönetim ekranında sabit `AMMO_LOW`). Denge verisi değil, ama değer tahmin.
3. Menüdeki dönüşüm düğmesi metni "İşçi → Asker" (eski "İşçiyi Asker Yap" yerine; ROLE_CHANGES genişleyince ek ekleme gerektirmesin diye).
4. Bildirimler oyun duraklıyken (menü açık) ilerlemez, menü kapanınca kalan süreyle devam eder.
5. `unit_healed`, `region_entered` için bildirim yok (istenmedi, gürültü olur).

## Bilinen eksikler
- Yer tutucu görünüm (simge yok, renkli kareler). Menü açıkken HUD'un sol kenarı panelin yanından görünüyor (karartma altında).
- Yönetim ekranı açıkken içerik yalnız olay/açılışta yenilenir; oyun duraklı olduğundan yeterli.
- Birlik başına yaralı/aç ayrımı rol bazında gösterilmiyor, yalnız toplam.

## Çekirdek / başka bölüm isteği
Yok.

## Diğer bölümler için
- Yeni sinyal, grup veya sahne yok. `test_map.tscn` değişmedi.
- L (tehlikeler): HUD bildirimi için `get_tree().get_first_node_in_group(...)` grubu yok; gerekirse `Hud.notify(text, color)` çağrılabilir (HUD düğümüne `UI/Hud` yoluyla erişilir). Yeni olay sinyali eklerseniz haber verin, bildirim satırı eklenir.

# K. Arayüz Genişlemesi

**Dal:** `bolum/arayuz2` · **GDD:** 15.1, 15.2, 6, 7, 8 · **Temel dal:** `entegrasyon/asama5-a`

Önce oku: `docs/MIMARI.md`, `docs/KARARLAR.md`, `docs/ART-BIBLE.md` (UI, palet), `docs/bolumler/E-arayuz-RAPOR.md` (mevcut HUD/menü), `H-dunya-RAPOR.md`, `I-ekonomi-RAPOR.md`, `J-birlik2-RAPOR.md`, `ENTEGRASYON-ASAMA5-A.md`.

E'nin HUD, yönetim ekranı ve Game Over'ı mevcut; onları genişlet, yeniden yazma. L (keşif tehlikeleri) aynı anda başka oturumda geliştiriliyor; onun dosyalarına dokunma.

## Yapılacaklar
1. **HUD kaynakları:** 6 kaynak (odun, metal, yiyecek, mühimmat, ilaç, yakıt) ve depo kapasitesi (`ResourceManager.get_capacity`, `-1` sınırsız; `EventBus.resource_capacity_changed`). 640x360'ta okunaklı ve dokunmatik kontrollerle çakışmayan sıkı bir düzen (ör. iki satır, simge + sayı; dolu kaynak farklı renkte). Mühimmat düşükken uyarı rengi.
2. **HUD bölge bilgisi:** bulunulan bölgenin adı (`RegionManager.current_region.display_name`, `EventBus.region_entered`); bölge açılınca kısa bildirim (`EventBus.region_unlocked`). Önemli olaylar için kısa, kendiliğinden kaybolan bildirim satırı: yiyecek dağıtımı ve aç kalanlar (`food_distributed(fed, hungry)`), depo açıldı (`cache_opened`), engel temizlendi (`obstacle_cleared`), birlik yaralandı/öldü.
3. **Yönetim ekranı (GDD 15.2):**
   - 4 rol (`UnitManager.ROLES`) ve sayıları; dönüşüm butonları `ROLE_CHANGES`'e göre (şu an yalnız işçi↔asker), `can_change_role` false ise pasif.
   - Yaralı ve aç birlik sayıları (birliklerde `injured`, `hungry` alanları; `get_units()`).
   - Kaynaklar: miktar / kapasite.
   - Binalar: ad, durum; üretim binaları için durum (`ProductionBuilding.get_status()`, çalışan sayısı `active_workers()`, ilerleme `batch_ratio()`); ön şartı karşılanmayan inşaat noktaları için neden (ör. "Mühendislik Atölyesi gerekli", "Mühendis gerekli").
   - Açık/kilitli bölgeler ve kilit ipucu (`RegionManager.regions()`, `is_unlocked`, `RegionData.for_id(id).unlock_hint`).
   Ekran 640x360'a sığmazsa sekmeli yap (ör. Birlikler / Kaynaklar / Binalar / Bölgeler). Dokunmatik dostu (en az ~32 px yükseklik).
4. Bulunamayan sistemler (null) hata vermez; ilgili bölüm gizlenir.
5. `tests/test_arayuz2.gd`: 6 kaynak + kapasite gösterimi, bölge adı güncellemesi, bildirim satırı, 4 rol ve dönüşüm butonlarının durumu, üretim durumu metni. Mevcut `test_arayuz.gd` beklentileri bilinçli bir değişiklik dışında geçmeye devam etmeli; değiştirirsen raporda yaz.

## Sahiplik
`scripts/ui/` (touch_controls hariç), `scenes/ui/` (touch_controls hariç), `assets/ui/`, `tests/test_arayuz2.gd`, `docs/bolumler/K-arayuz2-RAPOR.md`. Başka bölümün betiğinde değişiklik gerekirse yapma; raporda istek olarak yaz.

## Kapsam dışı
İnşaat ekranı (GDD 15.3), görev ekranı, ayarlar, harita ekranı.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ; mümkünse xvfb ile 640x360 ekran görüntüsüne bakılmış; rapor yazıldı, dal gönderildi.

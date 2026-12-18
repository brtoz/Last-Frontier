# U. Ses

**Dal:** `bolum/ses` · **GDD:** 14 (tamamı)

Önce oku: `docs/MIMARI.md` (Ses sözleşmesi, Ayarlar, Sahiplik), `docs/KARARLAR.md`, `docs/bolumler/PLAN-ASAMA7.md`, `scripts/audio/` (koordinatörün iskeleti).

Gerçek sesleri koordinatör ElevenLabs ile üretip `assets/audio/` altına koyacak. Sen sistemi kur; denemek için testte kodla üretilen kısa `AudioStreamWAV` kullan. `assets/` klasörüne yazma. S, W ve T aynı anda geliştiriliyor.

## Yapılacaklar
1. **AudioManager'ı geliştir** (`scripts/audio/audio_manager.gd`, API'yi bozmadan): oyuncu/sahne havuzu (her seste yeni düğüm açma yerine), müzik ve ortam için yumuşak geçiş (crossfade, `@export` süre), aynı karede aynı sesin çoklanmasını engelleme, kamera uzaklığına göre 2B ses (çok uzaktaki zombi sesi çalmasın), duraklatmada (oyun durunca) SFX'in durması ama müziğin sürmesi.
2. **Ses düzenleyicisi** (`scenes/systems/audio_director.tscn`, `test_map` → `Systems`): EventBus olaylarını seslere bağlar. Liste: inşaat başladı/tamamlandı, bina yıkıldı, kaynak toplandı (türüne göre), kurtarma, zombi öldü, dalga başladı (uyarı), birlik yaralandı/öldü, görev başladı/bitti, belge bulundu, diyalog açıldı, araştırma bitti, araç yolculuğu, Game Over, final. Olayı olmayan sesler (adım, silah ateşi, zombi saldırısı, Spitter tükürüğü, Denek 0 kükremesi, arayüz düğmeleri) için ilgili betiklere tek satırlık `AudioManager.play_sfx(...)` ekle (adımda oran sınırı).
3. **Müzik:** gündüz (sakin, melankolik) ↔ gece (gergin) geçişi `day_started/night_started`; önemli hikâye anlarında `story` (karar diyalogları, Denek 0 gecesi), final gecesinde ve final ekranında `final`, ana menüde `menu` (W menüyü kurunca çağırır).
4. **Ortam:** bölgeye göre ortam döngüsü (`region_entered` / oyuncunun bölgesi; orman, şehir, rüzgâr...), gece ortamı; yağmur için `@export` (hava olayı yoksa kapalı).
5. **Ses tablosu:** `data/audio/sound_bank.tres` içine kullandığın her kimliği boş `SoundEntry` (dosyasız) olarak yaz ve raporda **kimlik listesi + kısa tarif** ver (ör. `sfx_hammer`: "ahşaba çekiç vuruşu, kısa, 0.3 sn"); koordinatör bu listeyle üretecek.
6. `tests/test_ses.gd`: olay → ses eşlemesi (sahte bank ile çalınan kimlikler), müzik durum geçişleri (gündüz/gece/hikâye/final), ortamın bölgeyle değişmesi, eşzamanlı sınır ve oran sınırı, duraklatmada davranış, dosyasız kimliklerin sessiz kalması, Settings ses düzeyleri.

## Kapsam dışı
Ses dosyası üretimi (koordinatör), ayarlar ekranı (W).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/U-ses-RAPOR.md` (ses kimliği listesi ve tarifleri, müzik/ortam listesi, süre ve döngü bilgisi), dal gönderildi. Cihazda denenmedi diye belirt.

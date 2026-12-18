# Aşama 7, Dalga A: Entegrasyon Raporu

Dal: `entegrasyon/asama7-a`. Birleşen bölümler: S (görsel), U (ses), W (menü), T (performans), V1 (karakter varlıkları), V2 (bina ve nesne varlıkları), V3 (arka plan, efekt, ikon varlıkları). `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ (29 test dosyası). **Cihazda denenmedi.**

## Birleştirme
- Çakışmalar yalnızca `test_map.tscn` başlığı (`load_steps`) ve `docs/pixelbolt/URETIM-KAYDI.md` (her bölüm kendi kısmını ekledi; ikisi de tutuldu).

## Koordinatörün eklediği ve düzelttiği
- **Sesler (ElevenLabs, KARARLAR 40):** 5 müzik, 11 ortam, 41 efekt, 1 arayüz sesi `assets/audio/<sfx|music|ambience>/` altında OGG (toplam ~7,8 MB). Ses düzeyi eşitlendi (loudnorm: efekt -16, müzik -18, ortam -22 LUFS). `data/audio/sound_bank.tres` dolduruldu: `sfx_step` ve `sfx_build_start` iki varyantlı. Üretilen iki ek ses (`sfx_zombie_groan`, `amb_zombies_far`) eklenmedi.
- **Çekirdek istekleri:**
  - `Perf` autoload (T);
  - `import_etc2_astc=true`, `max_physics_steps_per_frame=4`, `snap_2d_vertices_to_pixel=true` (T, S);
  - `VisualComponent.set_frames()`; `VisualKit.apply_frames` buna yönlendirildi (S);
  - `test_map.gd` eski CanvasModulate kodu kaldırıldı (S);
  - `SaveManager.game_scene_path`: oyun sahnesi ana sahne yerine yoluyla tanınır (W).
- **Tek kalite tablosu:** `VisualKit` ışık, gölge ve parçacık değerlerini `PerfQuality`'den okur (S ve T iki ayrı tablo tutuyordu). Parallax katman sayıları zaten uyumluydu (T gökyüzünü de sayıyor).
- **Hatalar:**
  - `PerfRuntime` ertelenmiş çağrıda silinmiş düğüm hatası: nesne yerine kimlik taşınıyor.
  - Çıkışta "resources still in use": `AudioManager._exit_tree` çalan döngüleri bırakıp ses sunucusuna bir tur bekletiyor.
  - Silinmiş hedefte `is` hatası: `CharacterAnimator._update_facing`, `AudioDirector._play_simple`.
  - Test çalıştırıcısı yüklenemeyen test dosyasında sonsuza kadar bekliyordu; artık başarısız sayıp geçiyor.
  - `test_gorsel.gd`: varlıklar geldiği için "kare yok" durumları `frames_override` (null) ile sınanıyor.
- `MIMARI.md`: `App`, `Perf` autoload; `set_frames`; `PerfQuality`; yeni gruplar.

## Bot denemeleri (`sim_story.gd`, depoya girmez; oyun sahnesi doğrudan açılarak)
- Zorla + teslim: 7. günde **"Kapalı Kapılar"**, betik hatası yok.
- Yardım + yayın: hazırlıksız 7. gün finalinde üs düşüyor (Aşama 6'daki gibi beklenen; bot hikâyeyi gerçekçi olmayan hızda bitiriyor). Final 12. güne ertelenince **"Yeni Şafak"**, betik hatası ve kaynak sızıntısı yok.

## Ekran görüntüleri (xvfb, 1280x720)
Ana menü, oyun başlangıcı, duraklatma menüsü, tüm binalar kurulu üs (gündüz/akşam/gece), ölçüm sahnesinde gece savaşı. Bina, karakter, parallax (başlangıç), kamp ateşi ve akşam ışığı birlikte doğru çiziliyor.

## Kalan işler (Dalga B önerisi)
- V3 efekt karelerini (kan, toz, kıvılcım, tükürük, namlu, patlama) S'nin `Fx` parçacıklarının yerine/yanına bağlamak; kamp ateşi ve lamba için `campfire`/`lamp_flame`.
- Ana menü ve arayüz hâlâ yer tutucu çizimli: V3 ikonları (`assets/ui/icon_*.png`) HUD'a, menüye arka plan.
- İsteğe bağlı: pencere ışıklarının gece parlaması (ayrı ışık katmanı, V2/V3 önerisi); zemin karolarını (V2) haritaya bağlamak.
- Debug APK ve cihaz ölçümü (T'nin "Cihazda ölçülmesi gerekenler" listesi).

## Onay bekleyen kararlar
Bölüm raporlarında: S 12, T 6, U 5, V1 7, V2 10, V3 11. W'nin iki önerisinden `_is_game_scene` uygulandı; ipucu bayrağının `Settings`'e taşınması bekliyor.

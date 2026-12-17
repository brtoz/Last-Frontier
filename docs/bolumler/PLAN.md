# Bölme Planı (MVP)

Kapsam: GDD Bölüm 18 (MVP). MVP dışındaki sistemler (hikâye, teknoloji ağacı, bölgeler, doktor/mühendis) bu turda yapılmaz.

## Aşama 0: Ortak temel (koordinatör oturum)

Tüm bölümler buna dayanır; bitmeden paralel iş başlamaz.

- Godot 4 projesi, GDD 17.3 klasör yapısı, Android landscape ayarları, giriş eylemleri (input map)
- `docs/KURALLAR.md`: tüm oturumlar için kod kuralları ve GDD Bölüm 20 kuralları
- `docs/MIMARI.md`: sistemler arası sözleşmeler (hangi autoload, hangi sinyal, hangi fonksiyon)
- Autoload iskeletleri: `EventBus` (ortak sinyaller), `GameState`, `ResourceManager`, `DayNightManager`
- Ortak bileşenler: `HealthComponent`, `Interactable` temel sınıfı
- Boş test haritası sahnesi (`scenes/world/test_map.tscn`) ve yer tutucu (renkli kutu) görseller

## Dalga 1 (paralel, 3 oturum)

| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| A. Oyuncu ve Kontroller | `bolum/oyuncu` | - | Oyuncu hareketi, kamera takibi, dokunmatik joystick, etkileşim butonu, etkileşim sistemi, oyuncu ölümü sinyali |
| B. Ekonomi ve İnşa | `bolum/insa` | - | Odun/metal toplanabilir nesneler, üç inşa noktası, iki bina (MVP: Depo + Gözetleme Kulesi/Duvar), inşaat süreci (işçi bekleyen iş kuyruğu) |
| C. Zombiler ve Dalgalar | `bolum/zombi` | - | Walker ve Runner, zombi durum makinesi, WaveManager (gece başlayınca dalga), hasar alma/verme |

## Dalga 2 (Dalga 1 birleştikten sonra)

| Bölüm | Dal | - | Kapsam | Bağımlı |
|---|---|---|---|---|
| D. Birlikler | `bolum/birlik` | - | UnitManager, işçi ve asker yapay zekâsı (durum makinesi), basit görev atama, askerlerin otomatik saldırısı | B, C |
| E. Arayüz | `bolum/arayuz` | - | HUD (kaynak, gün/saat, sağlık), temel yönetim ekranı, Game Over ve yeniden başlatma, güvenli alan | A, B |

## Dalga 3

| Bölüm | Dal | - | Kapsam | Bağımlı |
|---|---|---|---|---|
| F. Kayıt | `bolum/kayit` | - | SaveManager: manuel/otomatik kayıt, bozulmaya karşı yedek dosya, uygulama duraklatılınca kayıt | Hepsi |

## Paralel yan iş (istenirse)

| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| G. Art Bible | `bolum/sanat` | - | `docs/ART-BIBLE.md` (pixel ölçeği, karakter boyu, palet, animasyon kare sayıları, sprite sheet düzeni) |

## Sınırlar

- Bulut oturumları Android cihazda test edemez. Godot'u başsız (headless) çalıştırıp betik hatası ve sahne yükleme kontrolü yapabilirler; cihaz testi kullanıcıdadır.
- Gerçek pixel art üretimi (Pixelbolt) bu planın dışındadır; kod yer tutucu görsellerle yazılır.

# Bölme Planı: Aşama 7 (Grafik, Ses, Cila ve APK)

Durum: **onaylandı** (2026-12-18).

Kapsam: GDD 19 Aşama 7 ve kullanıcı kararları.
- Gerçek grafikler PixelLab ile (GDD 13, Art Bible).
- Sesler ElevenLabs ile (GDD 14).
- Ana menü ve ayarlar; Android uyumu (GDD 15.5, 17.5).
- Performans (GDD 17.6) ve arayüz düzenlemeleri.
- APK aşamanın sonunda.

Kapsam dışı: Google Play yayını (sonraki aşama, cihaz testlerinden sonra).

## Varlık üretimi (koordinatör, Dalga A ile paralel)
PixelLab ve ElevenLabs yalnızca koordinatör oturumuna bağlı. Varlıkları koordinatör üretir:
1. Palete eşler, boyut ve pivotu Art Bible'a göre düzeltir.
2. `assets/<kat>/<id>/` altına koyar.
3. `docs/pixelbolt/URETIM-KAYDI.md` dosyasına yazar.

Bölümler, varlıklar gelene kadar aynı adlarla yer tutucu sprite sheet kullanır, gelince yalnızca dosya değişir.

| Grup | İçerik | Yaklaşık adet |
|---|---|---|
| Karakterler | Oyuncu: idle, walk, run, interact, injured, death | 1 × 6 animasyon |
| Birlikler | İşçi, asker, doktor, mühendis: idle, walk, work, attack, defend, injured, death | 4 × 7 |
| Zombiler | Walker, Runner, Brute, Spitter, Denek 0: idle, walk, run, attack, hit, death | 5 × 6 |
| Binalar | 9 bina; her biri için inşaat, sağlam, hasarlı, yıkık, 2-3 seviye görünümü | ~45 görsel |
| Çevre | 9 bölge için 3-4 katmanlı parallax arka plan; zemin; kaynak noktaları, depolar, engeller, araç, belge, hikâye noktaları | ~60 |
| Arayüz | Kaynak (6), rol (4) ve bina ikonları; 6 karakter portresi; düğme çerçeveleri | ~30 |
| Efektler | Namlu ışığı, kan, toz, kıvılcım, Spitter tükürüğü, Denek 0 kükremesi | ~8 |
| Ses (ElevenLabs) | Oyun sesleri (inşaat, toplama, adım, silah, zombi, yaralanma, arayüz): ~30; ortam (rüzgâr, yağmur, orman, şehir, gece): 6 döngü; müzik: gündüz, gece, hikâye anı, final (4 parça) | ~40 |

## Aşama 0: Ortak temel (koordinatör)
- **Görsel sözleşmesi:** her varlık sahnesinde bir `Visual` düğümü (`VisualComponent`, `scripts/components/`).
  - İçinde `AnimatedSprite2D` ve `assets/<kat>/<id>/<id>_frames.tres` (`SpriteFrames`).
  - Animasyon adları GDD 13.3'teki gibi (`idle`, `walk`...).
  - `play(anim)`, `face(dir)`. Kare dosyası yoksa mevcut yer tutucu görünüm kalır, böylece oyun hiçbir aşamada bozulmaz.
- **Ses sözleşmesi:** `AudioManager` autoload.
  - Ses kanalları: Music, SFX, Ambience, UI.
  - `play_sfx(id, position)`, `play_ui(id)`, `set_music(state)` (gündüz, gece, hikâye, final), `set_ambience(region_id)`.
  - Ses tablosu: `data/audio/sound_bank.tres` (kimlik → dosyalar, ses düzeyi, eşzamanlı sınır).
- **Ayarlar:** `Settings` autoload (`user://settings.cfg`).
  - Kanal başına ses düzeyi, grafik kalitesi (düşük/orta/yüksek), FPS sınırı (30/60).
  - Sinyal `settings_changed`.
- Yer tutucu sprite sheet'ler ve sessiz yer tutucu sesler, böylece bölümler beklemeden çalışır.
- `MIMARI.md` sözleşmeleri, sahiplik, görev dosyaları.

## Dalga A (paralel, 4 oturum)
| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| S. Görsel Entegrasyon | `bolum/gorsel` | - | Oyuncu, birlik ve zombi durumlarını animasyonlara bağlamak. Binalarda inşaat aşamaları, hasar, yıkım ve seviye görünümleri. 9 bölgenin parallax arka planları. Gündüz/gece renk geçişi ve ışıklar (lamba, ateş; düşük kalitede kapalı). Efektler (namlu, kan, toz). Toplanabilir, depo, engel, araç ve hikâye noktası sprite'ları. |
| U. Ses | `bolum/ses` | - | `AudioManager`'ın uygulanması. EventBus olaylarına ses bağlantıları. Müzik durumları ve geçişler (gündüz, gece, hikâye anı, final). Bölge ortam sesleri. Eşzamanlı ses sınırı ve havuz. |
| W. Menü ve Android | `bolum/menu` | - | Ana menü (Devam, Yeni Oyun, Ayarlar). Duraklatma menüsü. Ayarlar ekranı. Android yaşam döngüsü (arka plana alınınca duraklat ve kaydet; geri tuşu). Güvenli alan ve farklı en-boy oranları (19.5:9, 4:3). İlk bölüm için kısa dokunmatik ipuçları. |
| T. Performans | `bolum/performans` | - | Ölçüm sahnesi (60 zombi, 25 birlik, tüm binalar) ve kare süresi raporu. Uzak bölgelerde işlemin kapatılması, nesne havuzu, fizik azaltma. `Settings` kalite seviyelerinin ışık, parçacık ve parallax katmanlarına bağlanması. Düşük donanım hedefi (GDD 17.6: 60, en az 30 FPS). |

## Dalga B (Dalga A ve varlıklar birleştikten sonra)
| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| X1. Cila: Arayüz (KARARLAR 46) | `bolum/cila-arayuz` | - | İkonlar HUD'a, rol/bina ikonları, portreler, ana menü çizimi, HUD düzeni, ipucu bayrağı Settings'e. Görev: `X1-cila-arayuz.md` |
| X2. Cila: Oyun (KARARLAR 46) | `bolum/cila-oyun` | - | Efekt kareleri, kamp ateşi/lamba, pencere ışıkları, zemin, Leyla'nın notları, `add_extra`, bölüm kilitleri, LOAD_ORDER. Görev: `X2-cila-oyun.md` |
| ~~X. Cila ve Arayüz İkonları~~ (ikiye bölündü) | | | Arayüzde ikonlar (kaynak, rol, bina). Diyalogda portreler. HUD düzeni. Bilinen eksikler: Leyla ölünce diyalog alternatifi; O'nun resmî ek saldırı API'si; HIKAYE'deki bölüm kilitleri (Çiftlik, Araştırma Masası). |
| APK (koordinatör) | | | Android dışa aktarma şablonu ve debug imzalı APK. Kullanıcı telefonda dener; bulgulara göre düzeltme turu. |

## Riskler ve notlar
- **PixelLab erişimi:** servis yanıt veriyor, ama istekler şu an kimlik bilgisi olmadan gidiyor ("Missing Authorization header"). Grafik üretimi başlamadan bu çözülmeli. Bölümler yer tutucularla beklemeden çalışabilir.
- PixelLab ve ElevenLabs kredisi harcanır. Önce birkaç örnek (oyuncu, Walker, bir bina, bir müzik parçası) üretilip onaya sunulur, sonra toplu üretime geçilir.
- Üretilen her varlık palete eşlenir, gerekirse elle düzeltilir (Art Bible 9). Tutarsız çıktı tekrar üretilir.
- APK aşamanın sonunda olduğu için cihaza özgü sorunlar (dokunma, güvenli alan, performans) geç görülür. T ve W masaüstünde farklı çözünürlük ve en-boy oranlarıyla dener.
- Paralel 4 oturum kullanım sınırına takılabilir. Oturumlar ara commit gönderir.

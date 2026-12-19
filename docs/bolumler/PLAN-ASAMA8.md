# Bölme Planı: Aşama 8 (Yayın Hazırlığı)

Durum: **onaylandı** (2026-12-19).

Kapsam: GDD 19 Aşama 7'nin kalan maddeleri (cihaz testleri, AAB, Google Play yayını) ve kullanıcı kararları:
- Ücretsiz, reklamsız (KARARLAR 48).
- Türkçe + İngilizce (KARARLAR 49).
- Denge cihaz testinden sonra (KARARLAR 50).
- Play Console hesabı şimdilik yok: yayın paketi hazırlanır, yükleme hesap açılınca kullanıcı tarafından yapılır (KARARLAR 51).

## Aşama 0: Ortak temel (koordinatör)
**Yerelleştirme sözleşmesi** (`MIMARI.md`):
- Godot `TranslationServer` ve gettext `.po` dosyaları, `locale/` klasöründe.
- Anahtar Türkçe kaynak metnin kendisi; Türkçe dosyası gerekmez, kaynak dil Türkçe.
- Arayüz metinleri: `locale/en_ui.po`.
- Veri metinleri: `locale/en_content.po`. Kapsam: diyalog, belge, görev, araştırma, bina, bölge, sonsöz, ipucu.
- Görünen her metin `tr()` ile çizilir. Veriden gelen metin, ekrana basılırken `tr()` ile çevrilir; `.tres` dosyaları Türkçe kalır.
- Biçimli metinler `"%s metal eksik"` gibi kalıp anahtarla çevrilir.
- `Settings.language`: ilk açılışta cihaz dili `tr` ise Türkçe, değilse İngilizce. Ayarlardan değiştirilebilir.

## Dalga A (paralel)
| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| Y1. Yerelleştirme Altyapısı ve Arayüz | `bolum/dil-arayuz` | - | `tr()` dönüşümü: HUD, menüler, ekranlar, istemler, `management_menu`, diyalog kutusu, veri metinlerini basan yerler. Ayarlara dil seçimi. Oyun adı her dilde "Son Sınır" kalır (KARARLAR 52); başlık çizimi değişmez. Metin taşma denetimi (İngilizce metinler 640x360'a sığmalı). Kaynak metin çıkarma betiği (`tools/i18n/extract.gd`). `en_ui.po`. Test: her iki dilde ekranlarda boş/çevrilmemiş metin kalmaması, dil değişiminin anında uygulanması. |
| Y2. İçerik Çevirisi | `bolum/dil-icerik` | - | `en_content.po`: 55 diyalog, 10 not diyaloğu, 17 belge, görevler, araştırmalar, binalar, bölgeler, sonsözler, telsiz yayınları. Ton: kısa, sade, gerilimli (HIKAYE). Karakter adları korunur. Test: `.tres` içindeki her görünen metnin `.po`'da karşılığı var. Y1'in betiği gelmeden kendi çıkarma betiğiyle başlar, sonra uyumlar. |
| Yayın paketi (koordinatör) | | | Kalıcı yayın anahtarı (kullanıcıya teslim, yedeklenmeli). Gradle ile AAB, hedef SDK Play'in güncel şartına göre. Mağaza metinleri TR/EN (kısa ve uzun açıklama). 512 px simge, 1024x500 tanıtım görseli, ekran görüntüleri. Gizlilik politikası (veri toplanmıyor). İçerik derecelendirmesi yanıt taslağı (şiddet: çizgi film tarzı zombi). Play Console adım adım yükleme rehberi (`docs/YAYIN.md`). |

## Dalga B (KARARLAR 54: cihaz bulgusu olmadan)
Kullanıcı cihaz testi yapmadan devam etmeyi seçti. Z1 (cihaz düzeltmeleri) yalnızca bilinen yükleme döngüsü olarak koordinatörde yapıldı. Z2 yerine **Z. Denge** oturumu (`Z-denge.md`, `bolum/denge`) bota göre hafif denge yapar.

### Eski plan
| Bölüm | Kapsam |
|---|---|
| Z1. Cihaz düzeltmeleri | Dokunma, akıcılık, okunabilirlik, çentik/güvenli alan bulguları. Gerekirse kalite eşikleri. |
| Z2. Denge | Gece kayıpları, final gecesi, kaynak akışı. Kullanıcının deneyimine göre; bot yardımcı ölçüm. |
| Son APK/AAB | Sürüm 1.0.0, yeniden derleme, son bot ve test turu. |

## Riskler ve notlar
- **Yayın anahtarı:** kaybolursa uygulama güncellenemez. Play App Signing önerilir; yükleme anahtarı kullanıcıya verilir ve depoya girmez.
- **AAB derlemesi:** Gradle ve Android derleme şablonu gerekir. Hedef SDK Godot 4.4.1'in desteklediğinden yüksekse ayar elle yükseltilir ve denenir.
- **Uygulama kimliği:** `com.sonsinir.oyun`, yayından sonra değişmez.
- **Oyun adı:** her dilde ve mağazada "Son Sınır" (KARARLAR 52); hikâyedeki "Son Sınır" yayını çeviride özel ad olarak kalır.
- Y1 ve Y2 aynı `.po` sözleşmesini kullandığı için birbirini beklemez. Çakışma yalnızca `locale/` klasöründe olabilir: Y1 `en_ui.po`'ya, Y2 `en_content.po`'ya yazar.

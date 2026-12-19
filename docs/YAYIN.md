# Google Play'e yayın rehberi (Son Sınır)

Bu rehber, Play Console hesabı açıldığında (KARARLAR 51) yayını adım adım anlatır. Paketin hazırlanması koordinatörde; yükleme yalnızca hesap sahibi tarafından yapılabilir.

## Hazır olanlar (depoda `store/`)
| Dosya | Ne için |
|---|---|
| `store/magaza-tr.md`, `store/magaza-en.md` | Ad, kısa ve tam açıklama (TR/EN) |
| `store/gorseller/simge_512.png` | Uygulama simgesi 512x512 |
| `store/gorseller/tanitim_1024x500.png` | Tanıtım görseli 1024x500 |
| `store/ekran/tr/*.png`, `store/ekran/en/*.png` | Telefon ekran görüntüleri (1280x720; İngilizceler Y1 sonrası) |
| `store/gizlilik-politikasi.md` | Gizlilik politikası metni (herkese açık bir adreste yayınlanmalı, aşağıda) |
| `store/gizlilik-politikasi.html` | Aynı metnin TR+EN web sayfası |
| `store/derecelendirme-ve-veri.md` | İçerik derecelendirmesi ve Veri güvenliği yanıtları |
| `export/son-sinir-release.aab` | Yüklenecek paket (koordinatör üretir, depoya girmez) |

## Paket bilgileri
- Uygulama kimliği: `com.sonsinir.oyun` (ilk yüklemeden sonra değiştirilemez).
- Min SDK 24 (Android 7), hedef SDK 36 (Android 16), arm64-v8a + armeabi-v7a.
- İzin yok. Sürüm adı/kodu `export_presets.cfg` → `version/name`, `version/code` (her yüklemede kod artmalı).
- Derleme: `tools/export_android.sh aab-release` (JDK 17, Android SDK 36, yükleme anahtarı ortam değişkenleriyle).

## Yükleme anahtarı
- `son-sinir-upload.keystore` + şifre koordinatör tarafından üretildi ve kullanıcıya teslim edildi; **depoda yok**. İki güvenli yerde yedekle.
- Play App Signing kullanılır (varsayılan): Google asıl imza anahtarını saklar, bu dosya yalnızca "yükleme anahtarı"dır. Kaybolursa Play Console → Uygulama bütünlüğü üzerinden sıfırlama istenebilir.

## Adımlar
1. **Hesap:** play.google.com/console → geliştirici hesabı (kişisel), 25 $ tek seferlik ücret, kimlik doğrulama. Doğrulama birkaç gün sürebilir.
2. **Uygulama oluştur:** Ad "Son Sınır", varsayılan dil Türkçe, tür **Oyun**, **Ücretsiz**. Beyanları onayla.
3. **Mağaza girişi:** `store/magaza-tr.md`'yi gir; "Çeviri ekle" → İngilizce (ABD) için `store/magaza-en.md`. Simge, tanıtım görseli, en az 2 ekran görüntüsü (her dile kendi görüntüleri). Kategori Strateji, iletişim e-postası.
4. **Gizlilik politikası adresi:** `store/gizlilik-politikasi.html` sayfasını herkese açık bir adreste yayınla ve adresi mağaza girişindeki "Gizlilik politikası" alanına yaz.
5. **Uygulama içeriği:** `store/derecelendirme-ve-veri.md`'deki yanıtlarla derecelendirme anketi, veri güvenliği, reklam (yok), hedef kitle (13+).
6. **Kapalı test (yeni kişisel hesaplar için zorunlu):** Google, Kasım 2023'ten sonra açılan kişisel hesaplarda üretime çıkmadan önce **en az 12 test kullanıcısının 14 gün boyunca** kapalı teste katılmasını istiyor. Test → Kapalı test → yeni kanal → AAB'yi yükle → test kullanıcılarının e-posta listesi → katılım bağlantısını paylaş. 14 gün dolunca Console'dan üretim erişimi istenir (birkaç soruya cevap).
7. **Üretim:** Üretim → Yeni sürüm → AAB yükle (veya testteki sürümü yükselt), sürüm notu ("İlk sürüm"), ülkeler (tümü ya da seçili), incelemeye gönder. İnceleme genelde birkaç gün sürer.
8. **Güncelleme:** `version/code` artır, `tools/export_android.sh aab-release`, yeni sürüm olarak yükle.

## Kontrol listesi (yüklemeden önce)
- [ ] Cihaz testi bulguları düzeltildi (Aşama 8 Dalga B), sürüm 1.0.0.
- [ ] İngilizce ekran görüntüleri `store/ekran/en/`.
- [ ] Gizlilik politikası herkese açık adreste.
- [ ] `export/son-sinir-release.aab` yayın anahtarıyla imzalı (`jarsigner -verify`).

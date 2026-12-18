# W. Menü ve Android

**Dal:** `bolum/menu` · **GDD:** 15.1, 15.5, 16 (kayıt), 17.5

Önce oku: `docs/MIMARI.md` (Ayarlar, Kayıt sözleşmesi, Sahiplik), `docs/KARARLAR.md` (özellikle 14: yeni oyun kaydı siler), `docs/ART-BIBLE.md` (arayüz bölümü), raporlar `F-kayit-RAPOR.md`, `K-arayuz2-RAPOR.md`, `R-arayuz3-RAPOR.md`. Mevcut arayüz stili `scripts/ui/ui_style.gd`.

S, U ve T aynı anda geliştiriliyor. Hedef Android dokunmatik, 640x360; düğmeler en az 32 px yüksek.

## Yapılacaklar
1. **Ana menü** (`scenes/ui/menu/main_menu.tscn`, ana sahne olacak): başlık, **Devam** (kayıt varsa; `SaveManager`), **Yeni Oyun** (kayıt varsa onay sorar, kaydı siler), **Ayarlar**, **Çıkış** (Android'de uygulamayı kapatır). Arka planda basit atmosfer (yer tutucu). Oyuna geçiş `test_map.tscn`; yüklemede kayıt okunur. `AudioManager.set_music(&"menu")`.
2. **Duraklatma menüsü:** HUD'daki menü düğmesinin yanına ya da yönetim menüsüne "Duraklat" (Devam, Ayarlar, Kaydet ve Ana Menü). Oyun duraklar (`get_tree().paused`).
3. **Ayarlar ekranı** (menüden ve duraklatmadan açılır): Ana ses, Müzik, Efekt, Ortam, Arayüz kaydırıcıları; grafik kalitesi (Düşük/Orta/Yüksek); FPS sınırı (30/60). `Settings` API'sini kullanır, anında uygulanır.
4. **Android yaşam döngüsü** (`scripts/app/`, autoload `App`; kaydını `project.godot`'a sen ekle, raporda yaz): uygulama arka plana alınınca (`NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`) oyunu duraklat ve otomatik kaydet; geri gelince duraklatma menüsü açık kalsın. Android **geri tuşu** (`ui_cancel` / `NOTIFICATION_WM_GO_BACK_REQUEST`): açık pencereyi kapatır, yoksa duraklatma menüsünü açar; ana menüde çıkış onayı. `quit_on_go_back` kapalı.
5. **Güvenli alan ve en-boy oranları:** `DisplayServer.get_display_safe_area()` ile HUD ve dokunmatik kontrollerin kenar boşluğu (çentik); 19.5:9 ve 4:3'te arayüz taşmasın (stretch ayarını gerekirse `expand` ile birlikte değerlendir, Art Bible'daki tam sayı ölçek kuralını koru ve raporda öner).
6. **İlk oyun ipuçları:** Bölüm 1 sırasında kısa dokunmatik ipuçları (hareket, Kullan düğmesi, inşa, yönetim menüsü); bir kez gösterilir, Ayarlar'da sıfırlanabilir.
7. `tests/test_menu.gd`: ana menü düğmeleri (kayıt var/yok), yeni oyun onayı ve kayıt silme, ayar kaydırıcılarının Settings'i değiştirmesi, duraklatma, geri tuşu davranışı (açık pencere → kapat, yoksa duraklat), arka plana alınınca kayıt isteği, güvenli alan kenar boşluğu hesabı, ipuçlarının bir kez gösterilmesi.

## Kapsam dışı
Ses üretimi, sprite'lar, mağaza/yayın.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/W-menu-RAPOR.md`, dal gönderildi. Cihazda denenmedi diye belirt.

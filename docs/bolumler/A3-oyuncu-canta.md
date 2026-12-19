# A3. Oyuncu: Koşu ve Çanta

**Dal:** `bolum/oyuncu2` · **GDD:** 5.2, 5.3, 2

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md`.
- `docs/MIMARI.md`: Sahiplik, Aşama 9 sözleşmesi, Dokunmatik kontroller.
- `docs/KARARLAR.md` (59, 60).
- Raporlar: `A-oyuncu-RAPOR.md`, `I-ekonomi-RAPOR.md`, `M-gorev-RAPOR.md`, `X1-RAPOR.md`.

Aynı anda çalışan oturumlar: A1 (birlikler), A2 (binalar), A4 (hava, ekipman).

## Yapılacaklar
1. **Koşu:**
   - Joystick %85'ten fazla itilince oyuncu koşar (hız ×1,6). Masaüstünde Shift tuşu yalnızca test içindir.
   - Dayanıklılık 100 + `Equipment.bonus(&"stamina_max")`. Koşarken saniyede 20 azalır, yürürken ya da dururken saniyede 12 dolar.
   - Sıfıra inince 2 saniye koşamaz.
   - `run` animasyonu kullanılır.
   - Sinyal: `EventBus.player_stamina_changed`.
   - Değerler veride ya da `@export` olarak tutulur.
2. **Çanta** (KARARLAR 59):
   - Toplanabilir kaynaklar (`scenes/world/pickups/`, `resource_pickup.gd`) stoğa değil çantaya girer.
   - Kapasite 20 + `Equipment.bonus(&"bag_capacity")` birim.
   - Çanta doluyken pickup toplanamaz. İstem: "Çanta dolu".
   - Oyuncu yerleşim alanına girince çanta depoya boşalır: `ResourceManager.add` ve `EventBus.bag_deposited`. Yerleşim alanı duvarların içidir ya da mevcut "üste/yerleşimde" tanımıdır; doğrusunu bul.
   - Depo kapasitesi doluysa artan kaynak çantada kalır.
   - Görev ödülleri, depo (cache) ödülleri ve hikâye ödülleri çantayı atlar, doğrudan stoğa girer. Hangi yolların stoğa gittiğini listele.
   - Çanta kayda girer: oyuncunun kayıt verisine `bag` eklenir. Eski kayıtta çanta boş başlar.
   - Sinyal: `EventBus.bag_changed`.
3. **Görev ve ipucu uyumu:**
   - Kaynak toplama görevlerinin sayımı depoya teslimde yapılmalı. `quest_manager.gd` hangi sinyali dinliyor, bul. Gerekirse `bag_deposited`'i de say ya da stoğa girişi say. Bu `scripts/quests/` içinde en küçük değişiklik olur.
   - Toplama ipuçları ve öğretici metinler çantadan söz etmeli. Metinler Türkçe yazılır; çevirisini B1 yapar.
4. **Dokunmatik göstergeler:**
   - Joystick yanında dayanıklılık halkası ve çanta göstergesi (dolu/kapasite).
   - Göstergeler dokunmatik kontrollerin parçasıdır (`scripts/ui/touch_controls/`) ve güvenli alana uyar.
   - Çizim sade olsun; HUD'u X1 tarzında tut.
5. **Fener (A4 ekipmanı):** `Equipment.has(&"fener")` ise gece oyuncunun çevresinde ışık olur. Işık oyuncu sahnesinde, `PointLight2D` ya da mevcut ışık yöntemiyle yapılır. Kimliği A4 ile `fener` olarak sabitlendi.
6. **Bot sürücüsü:** `tools/sim/sim_story.gd` koordinatörün dosyasıdır. Botun toplama ve teslim davranışı için gerekenleri raporda yaz. Küçük bir uyarlama yaparsan raporla.
7. `tests/test_oyuncu2.gd`:
   - Koşu ve dayanıklılık azalıp doluyor; tükenince bekleme süresi.
   - Ekipman bonusları uygulanıyor.
   - Pickup çantaya giriyor; dolunca toplanamıyor.
   - Yerleşimde boşalıyor; depo doluyken çantada kalıyor.
   - Ödüller çantayı atlıyor.
   - Görev sayımı doğru.
   - Kayıt geri geliyor; eski kayıt açılıyor.

## Sahiplik
`scripts/player/`, `scenes/player/`, `scripts/ui/touch_controls/`, `scenes/ui/touch_controls/`, `assets/characters/`, `scenes/world/pickups/`, `scripts/economy/resource_pickup.gd`.

İstisna: `scripts/quests/` içinde toplama sayımı için en küçük ekleme.

## Kurallar
- Mevcut testleri güncellerken davranış değişikliğini raporda açıkla. Örnek: pickup artık doğrudan stoğa girmiyor.
- Ekran görüntüsü: koşarken dayanıklılık halkası, dolu çanta istemi.
- `override.cfg` ile `test.sh` asla birlikte çalıştırılmaz.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- Rapor `docs/bolumler/A3-RAPOR.md` yazıldı.
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.

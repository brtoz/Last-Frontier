# A2. Binalar ve Nüfus

**Dal:** `bolum/binalar2` · **GDD:** 8.2, 8.3

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md`.
- `docs/MIMARI.md`: Sahiplik, Yerleşim sözleşmesi (Aşama 9), Teknoloji sözleşmesi, bina seviyeleri.
- `docs/ART-BIBLE.md`.
- `docs/KARARLAR.md` (43, 61, 63).
- Raporlar: `I-ekonomi-RAPOR.md`, `N-teknoloji-RAPOR.md`, `V2-RAPOR.md`, `X2-RAPOR.md` (ışık katmanları, kilitler).

Aynı anda çalışan oturumlar:
- A1: `scripts/ai/units/`.
- A3: `scripts/player/`, pickups.
- A4: hava, gizli alanlar.

## Yapılacaklar
1. **Yedi yeni bina** (`data/buildings/*.tres`, `scenes/buildings/*.tscn`). Mevcut bina sistemi kullanılır: maliyet, iş, seviye, araştırma şartı ve kilit.
   - **Kışla:**
     - İşçiyi askere çevirme Kışla kuruluyken yapılabilir. Şu anki çevirme yolunu bul ve Kışla şartına bağla.
     - Eski kayıtta Kışla yoksa ve asker varsa askerler korunur.
     - Askerlere hasar çarpanı verir: +%10, seviye 2'de +%20. Çarpan `TechManager.add` ile değil, kendi okuma noktasıyla uygulanır (kayıt yeniden kurulumu araştırma düğümünde olduğu için). Yöntemi raporla.
   - **Odun Atölyesi ve Metal Atölyesi:** Bir işçi çalışıyorsa her gün doğumunda odun/metal üretir. Mevcut Çiftlik üretim modelini kullan, `production_speed` okunur. Seviye üretimi artırır.
   - **İlaç Deposu:** İlaç kapasitesini artırır (mevcut kapasite modeli).
   - **Tamir İstasyonu:** Mühendis kurar. Gündüz hasarlı binaları yavaşça onarır (`repair_speed`).
   - **Jeneratör:** Gün başına 2 yakıt harcar. Çalışırken atölyelere +%15 hız verir ve gece ışıklarını yakar.
     - Mevcut `jenerator` araştırmasındaki yakıt bakımıyla (`ResearchData.upkeep`) çift harcama olmamalı. Tek modele indir ve hangi modeli seçtiğini raporla.
     - Yakıt bitince durur.
   - **Karargâh:**
     - Yeni oyunda seviye 1 olarak kurulu gelir. Yerleşim merkezine yakın, mevcut kamp ateşinin yanında durur.
     - Seviye 2 ve 3 kaynakla yükseltilir.
     - Seviyeyi `Settlement.set_hq_level(level)` ile bildirir; yüklemede de bildirir.
     - 1.0.0 kaydında Karargâh yoksa yüklemeden sonra seviye 1 olarak eklenir.
2. **Nüfus sınırı** (KARARLAR 63).
   - Sınır doluyken normal hayatta kalan kurtarılamaz. İstem: "Yer yok: Karargâh'ı geliştir".
   - Hikâye karakterleri `Settlement.can_accept_survivor(true)` ile sınırı aşar. `story_survivor.gd` ve Kemal, Leyla, Selim, Erdem alanları buna dahildir.
   - Kurtarma yolu `scripts/ai/units/survivor.gd` ve `scenes/world/regions/story_survivor.gd` içindedir. Bu dosyalarda yalnız sınır denetimi eklenir (istisna).
3. **Görseller:**
   - Her bina için Pixelbolt çizimi, V2/X2 araç zinciriyle (`tools/art/build_bina.sh`).
   - Seviye görünümleri, ışık katmanı ve yıkık hâl.
   - Serbest renk kullanılır (KARARLAR 43).
4. **Yerleşim:**
   - Yeni inşa noktaları `test_map` → `BuildSites` altına eklenir.
   - Konumlar mevcut binalarla çakışmamalı ve duvarların içinde olmalı. Karargâh ve Kışla merkeze yakın durur.
   - Kilit isteniyorsa X2 kilit modeli kullanılır, örneğin Kışla `bolum2_tamam`. Onay bekleyen karar olarak yaz.
5. `tests/test_binalar2.gd`:
   - Her bina inşa edilir ve yükseltilir.
   - Atölye üretimi doğru.
   - Jeneratör yakıtı tek kez harcanıyor.
   - Tamir İstasyonu onarıyor.
   - Kışla şartı ve hasar çarpanı.
   - Karargâh ile nüfus sınırı; sınır doluyken kurtarma engellenir, hikâye karakteri geçer.
   - Eski kayıtta Karargâh ekleniyor.
   - Kayıt geri geliyor.

## Sahiplik
`scripts/buildings/`, `scenes/buildings/`, `data/buildings/`, `data/economy/`, `assets/buildings/`, `art/pixelbolt/buildings/`, `tools/art/build_bina.sh`.

İstisnalar:
- `test_map` → `BuildSites`.
- `survivor.gd` ve `story_survivor.gd` içinde sınır denetimi.
- `data/research/jenerator.tres` (jeneratör birleştirmesi).
- `scripts/economy/economy_manager.gd` (üretim/kapasite).

## Kurallar
- Görseller yalnızca Pixelbolt ile üretilir (`npx -y pixelbolt@0.26.0 ...`, KARARLAR 43).
- Ekran görüntüsü (xvfb, 1280x720): gündüz ve gece yeni binalar.
- Bot denemesi için A1'deki kurala uy: `override.cfg` ile `test.sh` asla birlikte olmaz.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- Rapor `docs/bolumler/A2-RAPOR.md` yazıldı.
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.

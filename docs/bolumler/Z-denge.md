# Z. Denge (Aşama 8, Dalga B)

**Dal:** `bolum/denge` · **KARARLAR:** 37, 38, 50

Önce oku: `docs/MIMARI.md`, `docs/KARARLAR.md` (özellikle 30, 32, 36, 37, 38, 50), `docs/bolumler/ENTEGRASYON-ASAMA7-B.md` ve `ENTEGRASYON-ASAMA8-A.md` ("Bot denemeleri"), raporlar `O-zombi2-RAPOR.md`, `J-birlik2-RAPOR.md`, `I-ekonomi-RAPOR.md`, `N-teknoloji-RAPOR.md`.

Kullanıcı cihaz testi yapmadan devam etmeyi seçti (KARARLAR 50'nin yerine). Denge bu yüzden **bota göre ve hafif** yapılır: oyun karakteri değişmez, yalnızca aşırı zorluk yumuşar.

## Gözlem (bot, `tools/sim/sim_story.gd`)
- Bot kaynakları sürekli dolduruyor; yani ekonomi değil, **gece savaşı ve birlik davranışı** zor.
- Yardım + yayın, final 12. güne ertelenmiş: birlikler her gece 3-8 kayıp veriyor, 19 birlik 12. güne 1 birliğe iniyor, üs 12-13. gecede düşüyor. Main'de de aynı (Dalga B'den gelmiyor).
- Zorla + teslim 7-8. günde "Kapalı Kapılar" ile bitiyor (son gece yok).

## Yapılacaklar
1. **Ölç:** Önce neden öldüklerini bul. Hangi birlik, hangi zombi türü, duvar mı düşüyor, askerler duvar dışında mı kalıyor, doktor iyileştiriyor mu? Botu ve oyunu bir kez daha izleyerek kısa bir tablo çıkar (gece başına ölüm, ölen rol, öldüren tür, duvar canı). Sorun bir hata (ör. birliklerin duvar dışında dövüşmesi, iyileştirmenin işlememesi) ise **önce onu düzelt**: hata düzeltmesi denge değişikliğinden önce gelir.
2. **Hedefler** (bot, kayıt silinmiş, farklı tohumlar; her biri en az 3 koşu):
   - Yardım + yayın, `final_day=12`: en az 2/3 koşuda "Yeni Şafak".
   - 7-11. gecelerde ortalama ≤ 2 birlik kaybı.
   - Zorla + teslim: "Kapalı Kapılar", betik hatası yok.
   - Yardım + yayın, varsayılan final günü: sonuç ne olursa olsun betik hatası yok (raporla).
   - İlk 6 gün kabaca aynı zorlukta kalır; kolaylaşma geç oyunda olur.
3. **Değişiklik araçları** (veri öncelikli; sabit kodlanmış değer varsa `data/`'ya taşı):
   - Dalga eğrisi ve tür karışımı: `data/zombies/wave_config.tres`.
   - Zombi canı ve hasarı: `data/zombies/*.tres`.
   - Birlik canı, hasarı ve iyileşme: `data/units/unit_stats.tres`.
   - Duvar ve kule canı / seviyeleri: `data/buildings/`.
   - Araştırma etkileri: `data/research/`.
   - Her değişikliği küçük adımlarla yap ve botla yeniden ölç. KARARLAR'daki sayılarla (37: final 45, normal üst sınır 44, 8. günden sonra +1; 38) çelişen değişiklikleri raporda **açıkça** öner.
4. `tests/test_denge.gd`: değiştirdiğin değerlerin veriden okunduğu, dalga eğrisinin hedef aralıkta kaldığı (gün başına sayı tablosu), düzeltilen hatanın testi.

## Kurallar
- Bot: `tools/sim/sim_story.gd` (kullanımı dosyanın başında). Her koşudan önce kaydı sil, yoksa eski kayıt yüklenebilir. `override.cfg`'yi depoya koyma, işin bitince sil.
- Davranış hatası düzeltmesi dışında oyun koduna dokunma; denge veride.
- Rapor: önce/sonra tablosu (gece başına kayıp, final sonucu, koşu sayısı) ve **her değişiklik eski → yeni değeriyle**, "onay bekleyen kararlar" olarak.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/Z-RAPOR.md`, dal gönderildi. Cihazda denenmedi diye belirt.

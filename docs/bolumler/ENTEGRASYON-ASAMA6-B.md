# Aşama 6, Dalga B entegrasyonu (Q, R)

Dal: `entegrasyon/asama6-b` (main 0094bb2 + bolum/hikaye + bolum/arayuz3). Çakışma yok.

## Birleştirme ve çekirdek
- Q'nun isteği: `SaveManager.LOAD_ORDER`'a `story_director` (player'dan sonra, quests'ten önce).
- `MIMARI.md`: Q'nun bayrakları, `story_director` ve `dialogue_box` grupları.
- Hikâye testinde bulunan iki kilitlenme ve bir denge sorunu kullanıcı kararıyla düzeltildi:
  1. **Mühendis kilidi (KARARLAR 33):** Kemal ölünce oyunda mühendis kalmıyor, Hastane kapısı açılmıyordu. Artık Mühendislik Atölyesi kuruluyken işçi → mühendis (tek yönlü). `UnitManager.ROLE_CHANGES`, yeni `has_building()`. Yönetim menüsüne kendiliğinden üçüncü düğme geldi; `test_arayuz`/`test_arayuz2` düğme sırası güncellendi.
  2. **Uzak iş kilidi (KARARLAR 36):** Şehir Merkezi barikatı (~9500 px) gündüz bitmeden ulaşılamıyor, işçi her akşam dönüp ertesi gün baştan yürüyordu. Birlikler duvar dışında işe gidip dönerken 2,5 kat hızlı (`UnitStats.outside_radius`, `outside_speed_mult`).
  3. **Geç oyun dengesi (KARARLAR 37):** final 80 → 45 zombi, 8. günden sonra günlük ek artış 2 → 1, normal dalga üst sınırı 60 → 44 (final en büyük dalga kalır).
  4. **Final hiç bitmiyordu (KARARLAR 38):** gece 90 sn, 45 zombinin hepsi şafaktan önce öldürülemiyor, final her gece tekrar ediyordu. `DayNightManager.night_hold`: final gecesi dalga temizlenene kadar sabah olmaz (güvenlik sınırı gece süresinin 2 katı). Yükleme anında tutma geri gelmez (kayıt final gecesi ortasında alınırsa o gece normal biter, final ertesi gece tekrar).
- `test_entegrasyon.gd`: mühendis yetiştirme ve duvar dışı hız testleri.

## Test
- `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ. Not: `test_kesif.gd`'deki "menzile giren oyuncuya saldırıldı" kontrolü bir kez düştü, tekrarında geçti (zamanlamaya bağlı, kararsız test).
- **Uçtan uca hikâye** (`sim_story.gd`, depoya girmez): kaynakları doldurur, oyuncuyu ölümsüz tutar, hedeflere ışınlanıp etkileşir, kararları diyalog kutusundan seçer; birlikler ve geceler gerçek.
  - Zorla + teslim: 8. günde "Kapalı Kapılar" finali, sonsöz kararlara göre doğru birleşiyor (21 kurtarılan, Sanayi'den haber yok, Kemal yaşıyor, Leyla laboratuvarda).
  - Yardım + yayın: düzeltmelerden önce 6. ve 9. bölümde kilitleniyordu. Son koşu: 10. bölüm 7. günde; bot finali 12. güne kadar bekletince final gecesi (45) temizlendi, **"Yeni Şafak"** geldi, sonsöz doğru (21 kurtarılan, Selim'in fabrikası, Kemal ve Leyla yaşıyor). Hazırlıksız (7. gün) finalde üs düşüyor; ışınlanan bot hikâyeyi gerçekçi olmayan hızda bitirdiği için bu beklenen.
  - İki koşuda da betik hatası yok.
- Ekran görüntüleri: diyalog kutusu, HUD görev satırı, Görevler, Araştırma, final ekranı.
- Cihazda denenmedi.

## Bilinen eksikler
- O'dan resmî ek saldırı API'si yok; Q `WaveManager.plan`'a doğrudan ekliyor (`wave_started` sayısına girmiyor).
- Leyla 8-10. bölümler arasında ölürse diyaloglarda yine konuşuyor (sonsöz doğru).
- HIKAYE'deki "bölüm X açar" kilitleri (Çiftlik, Araştırma Masası) uygulanmadı.

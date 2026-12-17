# Bölme Planı: Aşama 5 (Dünya ve Keşif)

Kapsam: GDD Bölüm 19 Aşama 5 (büyük harita, bölge sistemi, yeni kaynaklar, kurtarılabilir insanlar, yeni binalar) ve kullanıcının onayladığı kararlar (`docs/KARARLAR.md` 17-20).
Kapsam dışı: hikâye, görevler, teknoloji ağacı, bina seviyeleri (Aşama 6); Brute, Spitter (sonraya); Hastane, Sanayi, Yer Altı, Şehir Merkezi, Son Sığınak bölgeleri.

## Dünya düzeni (öneri)
Bölgeler yatayda yan yana durur; yerleşim ortadaki Başlangıç bölgesindedir.

| Sıra (soldan sağa) | Bölge | Öne çıkan kaynak | Açılma şartı (GDD 3.3) |
|---|---|---|---|
| 1 | Orman | odun, yiyecek | Yol üzerindeki enkazın temizlenmesi |
| 2 | **Başlangıç Yerleşimi** | az odun/metal | Açık |
| 3 | Terk Edilmiş Kasaba | yiyecek, metal, ilaç, hayatta kalanlar | Açık (mevcut sağ taraf) |
| 4 | Askerî Kontrol Noktası | mühimmat, yakıt, metal | Yıkık köprünün onarılması |

Gece dalgaları yerleşime göre sabit uzaklıktan (±1900 px) gelmeye devam eder; harita büyüse de gece savunması aynı ölçekte kalır.

## Aşama 0: Ortak temel (koordinatör)
- `Region` sahne biçimi ve `RegionManager`: bölge sınırları, oyuncunun bulunduğu bölge, kilitli/açık bölgeler, uzak bölgelerde işlemenin durdurulması (GDD 17.6 bölgesel yükleme).
- Test haritasının bölgeli `world.tscn`'e dönüştürülmesi (mevcut içerik Başlangıç + Kasaba'nın başına taşınır).
- Yeni sinyaller ve sözleşmeler (`docs/MIMARI.md`): bölge girişi/açılması, engel temizlendi, depo kapasitesi, yiyecek eksikliği, yaralanma/iyileşme, mühimmat.

## Dalga A (paralel, 3 oturum)
| Bölüm | Dal | - | Kapsam |
|---|---|---|---|
| H. Dünya ve Bölgeler | `bolum/dunya` | - | 4 bölgenin düzeni (yer tutucu görseller, ART-BIBLE'a göre parallax arka plan), engeller (enkaz, köprü) ve açılma: kaynak öder + işçi işi, bölgelere kaynak noktaları ve hayatta kalanlar (doktor ve mühendis adayları dahil), terk edilmiş depolar (GDD 7.2). |
| I. Ekonomi Genişlemesi | `bolum/ekonomi` | - | Yiyecek, mühimmat, ilaç, yakıt; Depo (kapasite), Gıda Üretim Alanı, Mühimmat Atölyesi, Hastane ve Mühendislik Atölyesi binaları; üretim (binada çalışan işçiyle); gün doğumunda kişi başı 1 yiyecek tüketimi ve eksikliğin bildirilmesi. |
| J. Birlikler Genişlemesi | `bolum/birlik2` | - | Doktor (yaralıyı tedavi, ilaç kullanır, Hastanede çalışır), Mühendis (gelişmiş binaları kurar, duvar/bina onarır), Yaralı durumu (GDD 6.5-6.6), açlığın etkisi (yavaş çalışma, düşük hasar), askerlerin mühimmat tüketmesi (mühimmat yoksa zayıf yakın dövüş). İşçilerin onarım işi (GDD 6.1). |

## Dalga B (Dalga A birleştikten sonra)
| Bölüm | Dal | - | Kapsam | Bağımlı |
|---|---|---|---|---|
| K. Arayüz Genişlemesi | `bolum/arayuz2` | - | HUD'da 6 kaynak + depo kapasitesi, yönetimde 4 rol ve dönüşümler, üretim bilgileri (GDD 15.2), bulunulan bölge, açık bölgeler, açlık/yaralı göstergeleri | H, I, J |
| L. Keşif Tehlikeleri | `bolum/kesif` | - | Gündüz bölgelerde dolaşan Walker/Runner grupları (GDD 3.4), uzaklığa göre artan risk ve ödül | H |

## Notlar
- Gündüz süresi (180 sn) büyük haritada kısa kalabilir; Dalga A birleştikten sonra simülasyonla bakılıp önerilecek (GDD 4.4).
- Kayıt: her yeni sistem kayıt sözleşmesini kendisi uygular; `SaveManager` yükleme sırası entegrasyonda koordinatörce güncellenir.
- Bulut oturumları cihazda test edemez; APK hâlâ derlenmedi.
